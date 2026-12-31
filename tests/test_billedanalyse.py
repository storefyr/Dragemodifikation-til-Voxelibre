import contextlib
import hashlib
import io
import json
import pathlib
import shutil
import struct
import sys
import tempfile
import unittest
import zlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import billedanalyse as analyse


def pixel(x, y, channels):
    values = ((x * 17) % 256, (y * 29) % 256, ((x + y) * 13) % 256)
    if channels == 3:
        return values
    return values + ((255 - x * 7 - y * 11) % 256,)


def paeth(left, above, upper_left):
    estimate = left + above - upper_left
    distances = (abs(estimate - left), abs(estimate - above), abs(estimate - upper_left))
    if distances[0] <= distances[1] and distances[0] <= distances[2]:
        return left
    if distances[1] <= distances[2]:
        return above
    return upper_left


def filter_row(filter_type, row, previous, channels):
    result = bytearray(len(row))
    for index, value in enumerate(row):
        left = row[index - channels] if index >= channels else 0
        above = previous[index]
        upper_left = previous[index - channels] if index >= channels else 0
        if filter_type == 0:
            predictor = 0
        elif filter_type == 1:
            predictor = left
        elif filter_type == 2:
            predictor = above
        elif filter_type == 3:
            predictor = (left + above) // 2
        else:
            predictor = paeth(left, above, upper_left)
        result[index] = (value - predictor) & 0xFF
    return result


def chunk(kind, payload):
    crc = zlib.crc32(kind + payload) & 0xFFFFFFFF
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", crc)


def write_fixture(path, width, height, channels=4):
    raw = bytearray()
    previous = bytes(width * channels)
    for y in range(height):
        row = bytearray()
        for x in range(width):
            row.extend(pixel(x, y, channels))
        filter_type = y % 5
        raw.append(filter_type)
        raw.extend(filter_row(filter_type, row, previous, channels))
        previous = row
    color_type = 2 if channels == 3 else 6
    header = struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0)
    compressed = zlib.compress(bytes(raw))
    idat_chunks = b"".join(
        chunk(b"IDAT", compressed[offset : offset + 97])
        for offset in range(0, len(compressed), 97)
    )
    data = b"".join(
        (
            analyse.PNG_SIGNATUR,
            chunk(b"IHDR", header),
            idat_chunks,
            chunk(b"IEND", b""),
        )
    )
    path.write_bytes(data)


def read_output(path):
    data = path.read_bytes()
    if data[:8] != analyse.PNG_SIGNATUR:
        raise AssertionError("Ugyldig outputsignatur")
    offset = 8
    compressed = bytearray()
    width = height = None
    while offset < len(data):
        length = struct.unpack(">I", data[offset : offset + 4])[0]
        kind = data[offset + 4 : offset + 8]
        payload = data[offset + 8 : offset + 8 + length]
        expected_crc = struct.unpack(">I", data[offset + 8 + length : offset + 12 + length])[0]
        if zlib.crc32(kind + payload) & 0xFFFFFFFF != expected_crc:
            raise AssertionError("CRC-fejl i output")
        if kind == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", payload)
            if (depth, color_type, interlace) != (8, 6, 0):
                raise AssertionError("Uventet outputformat")
        elif kind == b"IDAT":
            compressed.extend(payload)
        offset += length + 12
    raw = zlib.decompress(bytes(compressed))
    stride = width * 4
    rows = []
    cursor = 0
    for _ in range(height):
        if raw[cursor] != 0:
            raise AssertionError("Uddata skal bruge filter 0")
        cursor += 1
        rows.append(bytes(raw[cursor : cursor + stride]))
        cursor += stride
    if cursor != len(raw):
        raise AssertionError("Overskydende outputdata")
    return width, height, rows


def output_pixel(rows, x, y):
    return tuple(rows[y][x * 4 : x * 4 + 4])


class BilledanalyseTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dragemod-billedanalyse-test-")
        self.addCleanup(self.temp.cleanup)
        self.work = pathlib.Path(self.temp.name)

    def run_cli(self, *args):
        stdout = io.StringIO()
        stderr = io.StringIO()
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            status = analyse.main([str(arg) for arg in args])
        return status, stdout.getvalue(), stderr.getvalue()

    def fixture(self, name, width=7, height=6, channels=4):
        path = self.work / name
        write_fixture(path, width, height, channels)
        return path

    def test_udsnit_bevarer_native_pixels_for_alle_filtre(self):
        source = self.fixture("kilde.png")
        original = source.read_bytes()
        output = self.work / "uddata"
        status, stdout, stderr = self.run_cli(
            "udsnit", source, "--uddata", output, "--x", 2, "--y", 1, "--bredde", 4, "--hoejde", 4
        )
        self.assertEqual(status, 0, stderr)
        self.assertIn("originale billedpunkter", stdout)
        width, height, rows = read_output(output / "udsnit.png")
        self.assertEqual((width, height), (4, 4))
        for y in range(height):
            for x in range(width):
                self.assertEqual(output_pixel(rows, x, y), pixel(x + 2, y + 1, 4))
        self.assertEqual(source.read_bytes(), original)
        manifest_text = (output / "manifest.json").read_text(encoding="utf-8")
        manifest = json.loads(manifest_text)
        self.assertEqual(manifest["transformation"]["skalering"], "ingen")
        self.assertEqual(manifest["kilder"][0]["sha256"], hashlib.sha256(original).hexdigest())
        self.assertNotIn(str(source), manifest_text)
        result = output / "udsnit.png"
        self.assertEqual(manifest["resultat"]["sha256"], hashlib.sha256(result.read_bytes()).hexdigest())

    def test_rgb_konverteres_til_uigennemsigtig_rgba(self):
        source = self.fixture("rgb.png", width=5, height=5, channels=3)
        output = self.work / "rgb-uddata"
        status, _, stderr = self.run_cli(
            "udsnit", source, "--uddata", output, "--x", 0, "--y", 0, "--bredde", 5, "--hoejde", 5
        )
        self.assertEqual(status, 0, stderr)
        _, _, rows = read_output(output / "udsnit.png")
        for y in range(5):
            for x in range(5):
                self.assertEqual(output_pixel(rows, x, y), pixel(x, y, 3) + (255,))

    def test_kontaktark_har_fast_budget_og_sporbart_manifest(self):
        sources = [self.fixture(f"kilde-{index}.png", width=16, height=12) for index in range(4)]
        output = self.work / "kontakt"
        status, _, stderr = self.run_cli("kontaktark", *sources, "--uddata", output)
        self.assertEqual(status, 0, stderr)
        width, height, rows = read_output(output / "kontaktark.png")
        self.assertEqual((width, height), (640, 480))
        manifest_text = (output / "manifest.json").read_text(encoding="utf-8")
        manifest = json.loads(manifest_text)
        self.assertEqual([source["felt"] for source in manifest["kilder"]], [1, 2, 3, 4])
        self.assertEqual(manifest["resultat"]["bredde"], 640)
        self.assertEqual(manifest["resultat"]["hoejde"], 480)
        for index in range(4):
            x = (index % 2) * 320 + (320 - 16) // 2
            y = (index // 2) * 240 + (240 - 12) // 2
            self.assertEqual(output_pixel(rows, x, y), pixel(0, 0, 4))
            self.assertEqual(
                manifest["kilder"][index]["placering"],
                {"x": x, "y": y, "bredde": 16, "hoejde": 12},
            )
        for source in sources:
            self.assertNotIn(str(source), manifest_text)

    def test_kontaktark_nedskalerer_med_naermeste_nabo(self):
        source = self.fixture("stor.png", width=640, height=480)
        output = self.work / "nedskaleret"
        status, _, stderr = self.run_cli("kontaktark", source, "--uddata", output)
        self.assertEqual(status, 0, stderr)
        width, height, rows = read_output(output / "kontaktark.png")
        self.assertEqual((width, height), (320, 240))
        for x, y in ((0, 0), (1, 1), (17, 23), (319, 239)):
            self.assertEqual(output_pixel(rows, x, y), pixel(x * 2, y * 2, 4))

    def test_kontaktark_afviser_fem_kilder(self):
        sources = [self.fixture(f"kilde-{index}.png", width=2, height=2) for index in range(5)]
        status, _, stderr = self.run_cli("kontaktark", *sources, "--uddata", self.work / "for-mange")
        self.assertEqual(status, 1)
        self.assertIn("1 til 4", stderr)
        self.assertFalse((self.work / "for-mange").exists())

    def test_udsnit_afviser_over_budget_og_outputkollision(self):
        source = self.fixture("bred.png", width=513, height=1)
        too_large = self.work / "for-stor"
        status, _, stderr = self.run_cli(
            "udsnit", source, "--uddata", too_large, "--x", 0, "--y", 0, "--bredde", 513, "--hoejde", 1
        )
        self.assertEqual(status, 1)
        self.assertIn("højst", stderr)
        self.assertFalse(too_large.exists())
        collision = self.work / "findes"
        collision.mkdir()
        status, _, stderr = self.run_cli(
            "udsnit", source, "--uddata", collision, "--x", 0, "--y", 0, "--bredde", 1, "--hoejde", 1
        )
        self.assertEqual(status, 1)
        self.assertIn("findes allerede", stderr)

    def test_crc_fejl_afvises(self):
        source = self.fixture("crc.png")
        data = bytearray(source.read_bytes())
        data[data.index(b"IDAT") + 4] ^= 1
        source.write_bytes(data)
        status, _, stderr = self.run_cli("info", source)
        self.assertEqual(status, 1)
        self.assertTrue("CRC-fejl" in stderr or "ugyldig komprimeret" in stderr)

    def test_info_og_ugyldig_signatur(self):
        source = self.fixture("info.png", width=3, height=2, channels=3)
        status, stdout, stderr = self.run_cli("info", source)
        self.assertEqual(status, 0, stderr)
        self.assertIn("3×2 RGB", stdout)
        self.assertIn(hashlib.sha256(source.read_bytes()).hexdigest(), stdout)
        invalid = self.work / "billede.jpg"
        invalid.write_bytes(b"\xff\xd8\xff\xe0" + bytes(32))
        status, _, stderr = self.run_cli("info", invalid)
        self.assertEqual(status, 1)
        self.assertIn("ugyldig PNG-signatur", stderr)

    def test_standardoutputmapper_er_entydige(self):
        source = self.fixture("entydig.png", width=2, height=2)
        status, first, stderr = self.run_cli("kontaktark", source)
        self.assertEqual(status, 0, stderr)
        status, second, stderr = self.run_cli("kontaktark", source)
        self.assertEqual(status, 0, stderr)
        first_dir = pathlib.Path(first.splitlines()[0].split(": ", 1)[1]).parent
        second_dir = pathlib.Path(second.splitlines()[0].split(": ", 1)[1]).parent
        self.addCleanup(shutil.rmtree, first_dir, True)
        self.addCleanup(shutil.rmtree, second_dir, True)
        self.assertNotEqual(first_dir, second_dir)
        self.assertTrue((first_dir / "manifest.json").is_file())
        self.assertTrue((second_dir / "manifest.json").is_file())


if __name__ == "__main__":
    unittest.main()
