#!/usr/bin/env python3
import argparse
import hashlib
import io
import json
import os
import pathlib
import re
import subprocess
import sys
import struct
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
API_BASE = "https://content.luanti.org"
COMMIT_RE = re.compile(r"^[0-9a-f]{40}$")
RELEASE_NAME_RE = re.compile(r"^[A-Za-z]*\.?\d+([\.\-/][\dA-Za-z]+)*$")
REQUIRED_FILES = (
    "init.lua",
    "movement.lua",
    "gait.lua",
    "mod.conf",
    "LICENSE",
    "CREDITS.md",
    "screenshot.png",
    "locale/dragemod.dk.tr",
    "models/dragemod_drage.b3d",
    "models/dragemod_halsbaand.obj",
    "models/dragemod_usynlig.obj",
    "textures/dragemod_drage.png",
    "textures/dragemod_halsbaand.png",
    "textures/dragemod_sadel.png",
    "textures/dragemod_usynlig.png",
    "licenses/mobs_mc-LICENSE-media.md",
    "licenses/VoxeLibre-LEGAL.md",
    "licenses/mcl_mobs-MIT.txt",
)
FORBIDDEN_PREFIXES = ("docs/", "tests/", "scripts/", ".github/")
FORBIDDEN_FILES = {"README.md", "locale/template.txt"}


class ReleaseError(Exception):
    pass


def read_conf(path):
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        key, separator, value = line.partition("=")
        if separator:
            result[key.strip()] = value.strip()
    return result


def read_locale(path):
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        key, separator, value = line.partition("=")
        if not separator:
            raise ReleaseError(f"Ugyldig oversættelseslinje i {path}: {line}")
        result[key] = value
    return result


def source_strings(root):
    strings = []
    for name in ("init.lua", "movement.lua"):
        text = (root / name).read_text(encoding="utf-8")
        strings.extend(re.findall(r'\bS\("([^"]*)"', text))
    return strings


def validate_translations(root):
    errors = []
    strings = source_strings(root)
    expected = set(strings)
    if len(strings) != len(expected):
        errors.append("Kildestrengene skal være entydige")
    template = read_locale(root / "locale" / "template.txt")
    danish = read_locale(root / "locale" / "dragemod.dk.tr")
    if set(template) != expected:
        errors.append("Oversættelsesskabelonen matcher ikke kildestrengene")
    if set(danish) != expected:
        errors.append("Den danske oversættelse matcher ikke kildestrengene")
    for key, value in template.items():
        if value:
            errors.append(f"Skabelonværdien skal være tom: {key}")
    for key, value in danish.items():
        if not value:
            errors.append(f"Manglende dansk oversættelse: {key}")
    for value in expected:
        if re.search(r"[æøåÆØÅ]", value):
            errors.append(f"Engelsk kildestreng indeholder danske tegn: {value}")
    return errors


def validate_screenshot(root):
    data = (root / "screenshot.png").read_bytes()
    if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
        raise ReleaseError("screenshot.png skal være en gyldig PNG-fil")
    dimensions = struct.unpack(">II", data[16:24])
    if dimensions[0] < 920 or dimensions[1] < 517:
        raise ReleaseError("screenshot.png skal være mindst 920×517 pixels")
    return dimensions


def validate(root=ROOT):
    errors = []
    required_root = [".cdb.json", ".gitattributes", "CREDITS.md", *REQUIRED_FILES]
    for name in required_root:
        if not (root / name).is_file():
            errors.append(f"Påkrævet fil mangler: {name}")
    if errors:
        raise ReleaseError("\n".join(errors))
    validate_screenshot(root)
    conf = read_conf(root / "mod.conf")
    metadata = json.loads((root / ".cdb.json").read_text(encoding="utf-8"))
    if conf.get("name") != "dragemod":
        errors.append("mod.conf skal have navnet dragemod")
    for key in ("title", "description", "supported_games", "min_minetest_version"):
        if not conf.get(key):
            errors.append(f"mod.conf mangler {key}")
    if re.search(r"[æøåÆØÅ]", conf.get("title", "") + conf.get("description", "")):
        errors.append("ContentDB-titel og beskrivelse skal være engelsk")
    games = {value.strip() for value in conf.get("supported_games", "").split(",")}
    if not {"voxelibre", "mineclone2"}.issubset(games):
        errors.append("supported_games skal omfatte voxelibre og mineclone2")
    if not re.fullmatch(r"\d+\.\d+", conf.get("min_minetest_version", "")):
        errors.append("min_minetest_version skal have formatet major.minor")
    dependencies = {value.strip() for value in conf.get("depends", "").split(",")}
    required_dependencies = {"mcl_mobs", "mobs_mc", "mcl_player", "mcl_mobitems", "mcl_init"}
    if not required_dependencies.issubset(dependencies):
        errors.append("mod.conf mangler påkrævede VoxeLibre-afhængigheder")
    expected_metadata = {
        "type": "MOD",
        "name": conf.get("name"),
        "title": conf.get("title"),
        "short_description": conf.get("description"),
        "dev_state": "ACTIVELY_DEVELOPED",
        "ai_disclosure": "GENERATED",
    }
    for key, value in expected_metadata.items():
        if metadata.get(key) != value:
            errors.append(f".cdb.json felt {key} matcher ikke den påkrævede værdi")
    required_licenses = {"GPL-3.0-or-later", "CC-BY-SA-4.0", "MIT"}
    if set(metadata.get("licenses", [])) != required_licenses:
        errors.append(".cdb.json licenser matcher ikke kode- og medieproveniens")
    if "VoxeLibre" not in metadata.get("long_description", ""):
        errors.append("Den lange beskrivelse skal forklare VoxeLibre-kravet")
    for key in ("website", "issue_tracker", "translation_url"):
        if not metadata.get(key):
            errors.append(f".cdb.json mangler {key}")
    errors.extend(validate_translations(root))
    credits = (root / "CREDITS.md").read_text(encoding="utf-8")
    for marker in ("22i", "XSSheep", "Vibe Code", "mistral-5-0-flash", "4492ce6ff8d856daa4567abe2ea689f4e7a39842"):
        if marker not in credits:
            errors.append(f"CREDITS.md mangler kreditmarkøren {marker}")
    attributes = (root / ".gitattributes").read_text(encoding="utf-8")
    for marker in ("/docs/** export-ignore", "/tests/** export-ignore", "/scripts/** export-ignore", "/README.md export-ignore"):
        if marker not in attributes:
            errors.append(f".gitattributes mangler {marker}")
    if errors:
        raise ReleaseError("\n".join(errors))
    return conf, metadata


def inspect_archive_bytes(data, package="dragemod"):
    try:
        archive = zipfile.ZipFile(io.BytesIO(data))
    except zipfile.BadZipFile as error:
        raise ReleaseError(f"Ugyldigt zip-arkiv: {error}") from error
    with archive:
        names = archive.namelist()
        normalized = set()
        for name in names:
            path = pathlib.PurePosixPath(name)
            if path.is_absolute() or ".." in path.parts or "\\" in name:
                raise ReleaseError(f"Usikker sti i arkivet: {name}")
            folded = name.casefold()
            if folded in normalized:
                raise ReleaseError(f"Filnavne kolliderer efter casefold: {name}")
            normalized.add(folded)
        prefix = package.rstrip("/") + "/"
        for name in REQUIRED_FILES:
            if prefix + name not in names:
                raise ReleaseError(f"Arkivet mangler {prefix + name}")
        for name in names:
            if not name.startswith(prefix):
                raise ReleaseError(f"Uventet arkivrod: {name}")
            relative = name[len(prefix):]
            if relative.startswith(FORBIDDEN_PREFIXES) or relative in FORBIDDEN_FILES or relative.startswith("."):
                raise ReleaseError(f"Udviklingsfil i releasearkivet: {name}")
        return sorted(names)


def inspect_archive(path, package="dragemod"):
    return inspect_archive_bytes(pathlib.Path(path).read_bytes(), package)


def run_git(root, arguments):
    result = subprocess.run(
        ["git", "-C", str(root), *arguments],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode:
        raise ReleaseError(result.stderr.strip()[:500])
    return result.stdout.strip()


def create_archive(root, output, ref="HEAD"):
    validate(root)
    commit = run_git(root, ["rev-parse", "--verify", f"{ref}^{{commit}}"])
    output.mkdir(parents=True, exist_ok=True)
    archive_path = output / "dragemod.zip"
    raw_path = output / "git-archive.zip"
    run_git(root, ["archive", "--format=zip", "--prefix=dragemod/", f"--output={raw_path}", commit])
    with zipfile.ZipFile(raw_path) as source, zipfile.ZipFile(archive_path, "w") as target:
        for info in source.infolist():
            if not info.is_dir():
                target.writestr(info, source.read(info.filename))
    raw_path.unlink()
    names = inspect_archive(archive_path)
    data = archive_path.read_bytes()
    metadata = {
        "commit": commit,
        "sha256": hashlib.sha256(data).hexdigest(),
        "size": len(data),
        "files": names,
    }
    metadata_path = output / "archive.json"
    metadata_path.write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Releasearkiv bestået: {len(names)} filer, {len(data)} bytes")
    print(f"SHA-256: {metadata['sha256']}")
    return metadata


def validate_request(payload):
    if not isinstance(payload, dict) or payload.get("method") != "git":
        raise ReleaseError("Requesten skal bruge method = git")
    if set(payload) != {"method", "name", "title", "ref", "release_notes"}:
        raise ReleaseError("Requesten har ukendte eller manglende felter")
    name = payload.get("name")
    ref = payload.get("ref")
    if not isinstance(name, str) or len(name) > 30 or not RELEASE_NAME_RE.fullmatch(name):
        raise ReleaseError("Ugyldigt releasenavn")
    if not isinstance(ref, str) or not COMMIT_RE.fullmatch(ref):
        raise ReleaseError("Git-referencen skal være en fuld commit-SHA")
    if not isinstance(payload.get("title"), str) or not 1 <= len(payload["title"]) <= 100:
        raise ReleaseError("Ugyldig releasetitel")
    if not isinstance(payload.get("release_notes"), str) or len(payload["release_notes"]) > 5000:
        raise ReleaseError("Ugyldige release notes")
    return payload


def create_preview(root, output, release_name, ref, title=None, notes=""):
    _, metadata = validate(root)
    payload = {
        "method": "git",
        "name": release_name,
        "title": title or release_name,
        "ref": ref,
        "release_notes": notes,
    }
    validate_request(payload)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Publiceringsrequest for {metadata['name']} skrevet til {output}")
    return payload


class ContentDBClient:
    def __init__(self, author, package, token, opener=None):
        self.author = urllib.parse.quote(author, safe="")
        self.package = urllib.parse.quote(package, safe="")
        self.token = token
        self.opener = opener or urllib.request.urlopen

    def open(self, request):
        try:
            with self.opener(request, timeout=30) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            detail = error.read(500).decode("utf-8", errors="replace")
            raise ReleaseError(f"ContentDB returnerede HTTP {error.code}: {detail}") from error
        except urllib.error.URLError as error:
            raise ReleaseError(f"ContentDB-forbindelse fejlede: {error.reason}") from error

    def request_json(self, method, path, payload=None, authenticated=False):
        headers = {"Accept": "application/json"}
        data = None
        if payload is not None:
            data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            headers["Content-Type"] = "application/json"
        if authenticated:
            headers["Authorization"] = f"Bearer {self.token}"
        request = urllib.request.Request(API_BASE + path, data=data, headers=headers, method=method)
        body = self.open(request)
        try:
            return json.loads(body)
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise ReleaseError("ContentDB returnerede ugyldig JSON") from error

    def download(self, url):
        request = urllib.request.Request(url, headers={"Accept": "application/zip"})
        return self.open(request)


def publish(root, request_path, author, token, approved, opener=None, sleep=time.sleep, attempts=120, head=None):
    if approved != "true":
        raise ReleaseError("Publicering kræver udtrykkelig manuel godkendelse")
    if not author or not token:
        raise ReleaseError("CONTENTDB_AUTHOR og CONTENTDB_API_TOKEN skal være sat")
    _, metadata = validate(root)
    payload = validate_request(json.loads(request_path.read_text(encoding="utf-8")))
    current_head = head or run_git(root, ["rev-parse", "HEAD"])
    if current_head != payload["ref"]:
        raise ReleaseError("Den kontrollerede HEAD matcher ikke publiceringsrequesten")
    client = ContentDBClient(author, metadata["name"], token, opener)
    package_path = f"/api/packages/{client.author}/{client.package}"
    response = client.request_json("POST", package_path + "/releases/new/", payload, authenticated=True)
    release = response.get("release", {})
    release_id = release.get("id")
    if not response.get("success") or not isinstance(release_id, int):
        raise ReleaseError("ContentDB oprettede ikke en release")
    task = response.get("task", "")
    print(f"ContentDB-release {release_id} venter på import")
    if task:
        print(f"Opgave: {urllib.parse.urljoin(API_BASE, task)}")
    current = {}
    for _ in range(attempts):
        current = client.request_json("GET", f"{package_path}/releases/{release_id}/")
        commit = current.get("commit")
        if commit and commit != payload["ref"]:
            raise ReleaseError(f"ContentDB brugte commit {commit} i stedet for {payload['ref']}")
        if commit and current.get("url") and current.get("sha256"):
            break
        sleep(5)
    else:
        raise ReleaseError(f"ContentDB-importen blev ikke færdig i tide; se opgave {task}")
    data = client.download(current["url"])
    digest = hashlib.sha256(data).hexdigest()
    if digest != current["sha256"]:
        raise ReleaseError("Den downloadede releases kontrolsum afviger fra ContentDBs metadata")
    inspect_archive_bytes(data, metadata["name"])
    print(f"ContentDB-publicering verificeret: {current['url']}")
    print(f"SHA-256: {digest}")
    return current


def main(argv=None):
    parser = argparse.ArgumentParser(description="Kontrollér og publicér ContentDB-releases")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("check")
    archive_parser = commands.add_parser("archive")
    archive_parser.add_argument("--output", type=pathlib.Path, required=True)
    archive_parser.add_argument("--ref", default="HEAD")
    preview_parser = commands.add_parser("preview")
    preview_parser.add_argument("--output", type=pathlib.Path, required=True)
    preview_parser.add_argument("--release-name", required=True)
    preview_parser.add_argument("--ref", required=True)
    preview_parser.add_argument("--title")
    preview_parser.add_argument("--notes", default="")
    publish_parser = commands.add_parser("publish")
    publish_parser.add_argument("--request", type=pathlib.Path, required=True)
    args = parser.parse_args(argv)
    try:
        if args.command == "check":
            validate()
            print(f"ContentDB-kontrol bestået: {len(source_strings(ROOT))} kildestreng og komplet dansk oversættelse")
        elif args.command == "archive":
            create_archive(ROOT, args.output, args.ref)
        elif args.command == "preview":
            create_preview(ROOT, args.output, args.release_name, args.ref, args.title, args.notes)
        elif args.command == "publish":
            publish(
                ROOT,
                args.request,
                os.environ.get("CONTENTDB_AUTHOR", ""),
                os.environ.get("CONTENTDB_API_TOKEN", ""),
                os.environ.get("CONTENTDB_PUBLISH_APPROVED", ""),
            )
    except (ReleaseError, json.JSONDecodeError) as error:
        print(f"ContentDB-fejl: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
