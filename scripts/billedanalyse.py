#!/usr/bin/env python3
import argparse
import hashlib
import json
import math
import pathlib
import struct
import sys
import tempfile
import zlib

MAKS_FILBYTES = 24 * 1024 * 1024
MAKS_CHUNK = 8 * 1024 * 1024
MAKS_INPUT_PIXELS = 8_000_000
MAKS_INPUT_SIDE = 4096
FELT_BREDDE = 320
FELT_HOJDE = 240
MAKS_KONTAKT_BILLEIDER = 4
MAKS_UDSNIT_BREDDE = 512
MAKS_UDSNIT_HOJDE = 512
PNG_SIGNATUR = b"\x89PNG\r\n\x1a\n"


class Billedfejl(Exception):
    pass


def kraev(betingelse, besked):
    if not betingelse:
        raise Billedfejl(besked)


class PngInput:
    def __init__(self, path):
        self.path = path
        self.file = path.open("rb")
        self.digest = hashlib.sha256()
        self.size = 0

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        self.file.close()

    def read(self, size):
        data = self.file.read(size)
        self.digest.update(data)
        self.size += len(data)
        kraev(self.size <= MAKS_FILBYTES, f"{self.path.name}: filen overstiger {MAKS_FILBYTES} bytes")
        return data


def laes_praecist(kilde, size, besked):
    data = kilde.read(size)
    kraev(len(data) == size, besked)
    return data


def png_chunks(kilde):
    signatur = kilde.read(len(PNG_SIGNATUR))
    kraev(signatur == PNG_SIGNATUR, f"{kilde.path.name}: ugyldig PNG-signatur")
    first = True
    while True:
        header = kilde.read(8)
        kraev(header, f"{kilde.path.name}: manglende IEND")
        kraev(len(header) == 8, f"{kilde.path.name}: afkortet chunkhoved")
        length, kind = struct.unpack(">I4s", header)
        kraev(length <= MAKS_CHUNK, f"{kilde.path.name}: for stor PNG-chunk")
        payload = laes_praecist(kilde, length, f"{kilde.path.name}: afkortet {kind!r}-chunk")
        expected_crc = struct.unpack(
            ">I", laes_praecist(kilde, 4, f"{kilde.path.name}: manglende CRC")
        )[0]
        actual_crc = zlib.crc32(kind + payload) & 0xFFFFFFFF
        kraev(actual_crc == expected_crc, f"{kilde.path.name}: CRC-fejl i {kind!r}")
        kraev(not first or kind == b"IHDR", f"{kilde.path.name}: IHDR skal være første chunk")
        first = False
        yield kind, payload
        if kind == b"IEND":
            kraev(length == 0, f"{kilde.path.name}: IEND har indhold")
            kraev(not kilde.read(1), f"{kilde.path.name}: data efter IEND")
            return


def parse_ihdr(path, payload):
    kraev(len(payload) == 13, f"{path.name}: ugyldig IHDR-længde")
    width, height, depth, color_type, compression, filtering, interlace = struct.unpack(
        ">IIBBBBB", payload
    )
    kraev(width > 0 and height > 0, f"{path.name}: tomt billede")
    kraev(width <= MAKS_INPUT_SIDE and height <= MAKS_INPUT_SIDE, f"{path.name}: billedsiden overstiger {MAKS_INPUT_SIDE}")
    kraev(width * height <= MAKS_INPUT_PIXELS, f"{path.name}: billedet overstiger {MAKS_INPUT_PIXELS} billedpunkter")
    kraev(depth == 8 and color_type in (2, 6), f"{path.name}: kun 8-bit RGB og RGBA understøttes")
    kraev(compression == 0 and filtering == 0 and interlace == 0, f"{path.name}: PNG-varianten understøttes ikke")
    channels = 3 if color_type == 2 else 4
    return {
        "width": width,
        "height": height,
        "channels": channels,
        "mode": "RGB" if channels == 3 else "RGBA",
        "stride": width * channels,
    }


def inspect_png(path):
    info = None
    saw_idat = False
    saw_iend = False
    with PngInput(path) as kilde:
        for kind, payload in png_chunks(kilde):
            if kind == b"IHDR":
                kraev(info is None, f"{path.name}: dubleret IHDR")
                info = parse_ihdr(path, payload)
            elif kind == b"IDAT":
                kraev(info is not None, f"{path.name}: IDAT før IHDR")
                saw_idat = True
            elif kind == b"IEND":
                saw_iend = True
        digest = kilde.digest.hexdigest()
        size = kilde.size
    kraev(info is not None and saw_idat and saw_iend, f"{path.name}: ufuldstændig PNG")
    return info, digest, size


def paeth(left, above, upper_left):
    estimate = left + above - upper_left
    left_distance = abs(estimate - left)
    above_distance = abs(estimate - above)
    upper_left_distance = abs(estimate - upper_left)
    if left_distance <= above_distance and left_distance <= upper_left_distance:
        return left
    if above_distance <= upper_left_distance:
        return above
    return upper_left


def unfilter_row(filter_type, row, previous, channels):
    if filter_type == 0:
        return
    kraev(filter_type in (1, 2, 3, 4), f"ugyldig PNG-filtertype {filter_type}")
    for index in range(len(row)):
        left = row[index - channels] if index >= channels else 0
        above = previous[index]
        upper_left = previous[index - channels] if index >= channels else 0
        if filter_type == 1:
            predictor = left
        elif filter_type == 2:
            predictor = above
        elif filter_type == 3:
            predictor = (left + above) // 2
        else:
            predictor = paeth(left, above, upper_left)
        row[index] = (row[index] + predictor) & 0xFF


def transform_png(path, consumer_factory):
    info = None
    consumer = None
    previous = None
    pending = bytearray()
    row_index = 0
    saw_idat = False
    saw_iend = False
    decompressor = zlib.decompressobj()

    with PngInput(path) as kilde:
        def process_rows():
            nonlocal pending, previous, row_index
            while info is not None and len(pending) >= info["stride"] + 1:
                kraev(row_index < info["height"], f"{path.name}: flere billedrækker end IHDR angiver")
                filter_type = pending[0]
                row = bytearray(pending[1 : info["stride"] + 1])
                del pending[: info["stride"] + 1]
                try:
                    unfilter_row(filter_type, row, previous, info["channels"])
                except Billedfejl as fejl:
                    raise Billedfejl(f"{path.name}: {fejl}") from fejl
                consumer.add_row(row, row_index)
                previous = row
                row_index += 1

        for kind, payload in png_chunks(kilde):
            if kind == b"IHDR":
                kraev(info is None, f"{path.name}: dubleret IHDR")
                info = parse_ihdr(path, payload)
                previous = bytearray(info["stride"])
                consumer = consumer_factory(info)
            elif kind == b"IDAT":
                kraev(info is not None, f"{path.name}: IDAT før IHDR")
                saw_idat = True
                data = payload
                while data:
                    before = data
                    try:
                        decoded = decompressor.decompress(data, 65_536)
                    except zlib.error as fejl:
                        raise Billedfejl(f"{path.name}: ugyldig komprimeret PNG-data: {fejl}") from fejl
                    pending.extend(decoded)
                    process_rows()
                    data = decompressor.unconsumed_tail
                    kraev(decoded or data != before, f"{path.name}: PNG-dekodning gik i stå")
                    kraev(not decompressor.unused_data, f"{path.name}: data efter komprimeret PNG-strøm")
            elif kind == b"IEND":
                saw_iend = True
                kraev(saw_idat, f"{path.name}: PNG uden IDAT")
                kraev(decompressor.eof, f"{path.name}: afkortet komprimeret PNG-strøm")
                pending.extend(decompressor.flush())
                process_rows()
            elif info is None:
                raise Billedfejl(f"{path.name}: chunk før IHDR")

        digest = kilde.digest.hexdigest()
        size = kilde.size

    kraev(info is not None and consumer is not None and saw_iend, f"{path.name}: ufuldstændig PNG")
    kraev(row_index == info["height"] and not pending, f"{path.name}: PNG-pixeldata passer ikke til IHDR")
    consumer.finish()
    return info, digest, size


class Canvas:
    def __init__(self, width, height):
        self.width = width
        self.height = height
        self.pixels = bytearray(bytes((24, 24, 24, 255)) * (width * height))

    def set_row(self, y, x, values):
        start = (y * self.width + x) * 4
        self.pixels[start : start + len(values)] = values


class KontaktForbruger:
    def __init__(self, canvas, info, tile_index, columns):
        self.canvas = canvas
        self.source_width = info["width"]
        self.source_height = info["height"]
        self.channels = info["channels"]
        scale = min(FELT_BREDDE / self.source_width, FELT_HOJDE / self.source_height, 1.0)
        self.width = max(1, int(self.source_width * scale))
        self.height = max(1, int(self.source_height * scale))
        tile_x = (tile_index % columns) * FELT_BREDDE
        tile_y = (tile_index // columns) * FELT_HOJDE
        self.offset_x = tile_x + (FELT_BREDDE - self.width) // 2
        self.offset_y = tile_y + (FELT_HOJDE - self.height) // 2
        self.next_y = 0

    def add_row(self, row, source_y):
        while self.next_y < self.height and self.next_y * self.source_height // self.height == source_y:
            output = bytearray(self.width * 4)
            for x in range(self.width):
                source_x = x * self.source_width // self.width
                target = x * 4
                if self.channels == 4:
                    source = source_x * 4
                    output[target : target + 4] = row[source : source + 4]
                else:
                    source = source_x * 3
                    output[target : target + 3] = row[source : source + 3]
                    output[target + 3] = 255
            self.canvas.set_row(self.offset_y + self.next_y, self.offset_x, output)
            self.next_y += 1

    def finish(self):
        kraev(self.next_y == self.height, "Kontaktarkets rækkeomregning er ufuldstændig")


class UdsnitForbruger:
    def __init__(self, info, x, y, width, height):
        kraev(x >= 0 and y >= 0, "Udsnittets koordinater skal være ikke-negative")
        kraev(width > 0 and height > 0, "Udsnittet skal have positiv størrelse")
        kraev(width <= MAKS_UDSNIT_BREDDE and height <= MAKS_UDSNIT_HOJDE, f"Udsnittet må højst være {MAKS_UDSNIT_BREDDE}×{MAKS_UDSNIT_HOJDE} billedpunkter")
        kraev(x + width <= info["width"] and y + height <= info["height"], "Udsnittet ligger uden for billedet")
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.channels = info["channels"]
        self.canvas = Canvas(width, height)

    def add_row(self, row, source_y):
        if not self.y <= source_y < self.y + self.height:
            return
        output = bytearray(self.width * 4)
        for x in range(self.width):
            source_x = self.x + x
            target = x * 4
            if self.channels == 4:
                source = source_x * 4
                output[target : target + 4] = row[source : source + 4]
            else:
                source = source_x * 3
                output[target : target + 3] = row[source : source + 3]
                output[target + 3] = 255
        self.canvas.set_row(source_y - self.y, 0, output)

    def finish(self):
        pass


def png_chunk(kind, payload):
    crc = zlib.crc32(kind + payload) & 0xFFFFFFFF
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", crc)


def write_png(canvas, path):
    stride = canvas.width * 4
    raw = bytearray((stride + 1) * canvas.height)
    for y in range(canvas.height):
        raw_start = y * (stride + 1)
        pixel_start = y * stride
        raw[raw_start] = 0
        raw[raw_start + 1 : raw_start + 1 + stride] = canvas.pixels[pixel_start : pixel_start + stride]
    header = struct.pack(">IIBBBBB", canvas.width, canvas.height, 8, 6, 0, 0, 0)
    data = b"".join(
        (
            PNG_SIGNATUR,
            png_chunk(b"IHDR", header),
            png_chunk(b"IDAT", zlib.compress(bytes(raw), 6)),
            png_chunk(b"IEND", b""),
        )
    )
    with path.open("xb") as file:
        file.write(data)
    return hashlib.sha256(data).hexdigest(), len(data)


def output_directory(path):
    if path is None:
        return pathlib.Path(tempfile.mkdtemp(prefix="dragemod-billedanalyse-"))
    path = pathlib.Path(path)
    kraev(not path.exists(), f"Uddatamappen findes allerede: {path}")
    path.mkdir(parents=True)
    return path


def source_record(path, info, digest, size):
    return {
        "fil": path.name,
        "sha256": digest,
        "bytes": size,
        "bredde": info["width"],
        "hoejde": info["height"],
        "format": info["mode"],
    }


def write_manifest(directory, operation, sources, result_path, result_digest, result_size, canvas, transformation):
    manifest = {
        "version": 1,
        "operation": operation,
        "kilder": sources,
        "resultat": {
            "fil": result_path.name,
            "sha256": result_digest,
            "bytes": result_size,
            "bredde": canvas.width,
            "hoejde": canvas.height,
            "format": "RGBA",
        },
        "transformation": transformation,
    }
    path = directory / "manifest.json"
    with path.open("x", encoding="utf-8") as file:
        file.write(json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
    return path


def command_info(args):
    lines = []
    for path in args.billeder:
        info, digest, size = inspect_png(path)
        lines.append(
            f"{path.name}: {info['width']}×{info['height']} {info['mode']}, {size} bytes, sha256={digest}"
        )
    return lines


def command_kontaktark(args):
    paths = args.billeder
    kraev(1 <= len(paths) <= MAKS_KONTAKT_BILLEIDER, f"Kontaktark tager fra 1 til {MAKS_KONTAKT_BILLEIDER} billeder")
    columns = min(2, len(paths))
    rows = math.ceil(len(paths) / columns)
    canvas = Canvas(columns * FELT_BREDDE, rows * FELT_HOJDE)
    sources = []
    placements = {}
    for index, path in enumerate(paths):
        def factory(info, index=index):
            consumer = KontaktForbruger(canvas, info, index, columns)
            placements[index] = {
                "x": consumer.offset_x,
                "y": consumer.offset_y,
                "bredde": consumer.width,
                "hoejde": consumer.height,
            }
            return consumer

        info, digest, size = transform_png(path, factory)
        record = source_record(path, info, digest, size)
        record["felt"] = index + 1
        record["placering"] = placements[index]
        sources.append(record)
    directory = output_directory(args.uddata)
    result_path = directory / "kontaktark.png"
    result_digest, result_size = write_png(canvas, result_path)
    manifest_path = write_manifest(
        directory,
        "kontaktark",
        sources,
        result_path,
        result_digest,
        result_size,
        canvas,
        {
            "skalering": "nærmeste nabo, kun nedskalering",
            "feltbredde": FELT_BREDDE,
            "felthoejde": FELT_HOJDE,
            "laeseretning": "venstre mod højre, derefter næste række",
        },
    )
    return [
        f"Kontaktark: {result_path} ({canvas.width}×{canvas.height}, {len(paths)} billeder)",
        f"Manifest: {manifest_path}",
    ]


def command_udsnit(args):
    holder = {}

    def factory(info):
        consumer = UdsnitForbruger(info, args.x, args.y, args.bredde, args.hoejde)
        holder["consumer"] = consumer
        return consumer

    info, digest, size = transform_png(args.billede, factory)
    consumer = holder["consumer"]
    directory = output_directory(args.uddata)
    result_path = directory / "udsnit.png"
    result_digest, result_size = write_png(consumer.canvas, result_path)
    manifest_path = write_manifest(
        directory,
        "udsnit",
        [source_record(args.billede, info, digest, size)],
        result_path,
        result_digest,
        result_size,
        consumer.canvas,
        {"x": args.x, "y": args.y, "bredde": args.bredde, "hoejde": args.hoejde, "skalering": "ingen"},
    )
    return [
        f"Detaljeudsnit: {result_path} ({consumer.canvas.width}×{consumer.canvas.height}, originale billedpunkter)",
        f"Manifest: {manifest_path}",
    ]


def build_parser():
    parser = argparse.ArgumentParser(description="Resurselet PNG-analyse til dragemodifikationens visuelle validering")
    subparsers = parser.add_subparsers(dest="command", required=True)

    info = subparsers.add_parser("info", help="Kontrollér PNG-struktur og vis metadata")
    info.add_argument("billeder", nargs="+", type=pathlib.Path)
    info.set_defaults(function=command_info)

    contact = subparsers.add_parser("kontaktark", help="Lav ét overbliksark med højst fire billeder")
    contact.add_argument("billeder", nargs="+", type=pathlib.Path)
    contact.add_argument("--uddata", type=pathlib.Path)
    contact.set_defaults(function=command_kontaktark)

    crop = subparsers.add_parser("udsnit", help="Lav ét detaljeudsnit uden skalering")
    crop.add_argument("billede", type=pathlib.Path)
    crop.add_argument("--uddata", type=pathlib.Path)
    crop.add_argument("--x", type=int, required=True)
    crop.add_argument("--y", type=int, required=True)
    crop.add_argument("--bredde", type=int, required=True)
    crop.add_argument("--hoejde", type=int, required=True)
    crop.set_defaults(function=command_udsnit)
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        for line in args.function(args):
            print(line)
        return 0
    except (Billedfejl, OSError) as fejl:
        print(f"Fejl: {fejl}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
