import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "dragemod-zenity.sh"
APP_ID = "org.luanti.luanti"


class DragemodZenityTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="dragemod-zenity-test-")
        self.work = Path(self.temporary.name)
        self.home = self.work / "home"
        self.fixtures = self.work / "fixtures"
        self.mock_bin = self.work / "bin"
        self.log = self.work / "log"
        self.home.mkdir()
        self.fixtures.mkdir()
        self.mock_bin.mkdir()
        self.log.mkdir()
        self.api_base = "https://example.test/api"
        self.archive_base = "https://example.test/archive"
        self.old = self.make_release("session9-destinationsgodkendt", "1", "a")
        self.new = self.make_release("session10-destinationsgodkendt", "2", "b", "5.18")
        self.write_refs([self.old])
        self.write_mock("curl", r'''#!/bin/sh
set -eu
url=
output=
while [ "$#" -gt 0 ]; do
	case "$1" in
		-o) output=$2; shift 2 ;;
		-H|--connect-timeout|--max-time) shift 2 ;;
		-*) shift ;;
		*) url=$1; shift ;;
	esac
done
printf '%s\n' "$url" >> "$MOCK_LOG/curl.log"
if [ "${MOCK_CURL_FAIL_URL:-}" = "$url" ]; then
	exit 22
fi
case "$url" in
	"$MOCK_API_BASE/git/matching-refs/tags/session?per_page=100") cp "$MOCK_FIXTURES/refs.json" "$output" ;;
	"$MOCK_API_BASE/git/tags/"*) object=${url##*/}; cp "$MOCK_FIXTURES/tag-$object.json" "$output" ;;
	"$MOCK_ARCHIVE_BASE/"*) commit=${url##*/}; cp "$MOCK_FIXTURES/archive-$commit.tar.gz" "$output" ;;
	*) exit 44 ;;
esac
''')
        self.write_mock("flatpak", r'''#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$MOCK_LOG/flatpak.log"
case "${1:-}" in
	info)
		if [ "${2:-}" = "--show-version" ]; then
			printf '%s\n' "${MOCK_LUANTI_VERSION:-5.18.0}"
		fi
		exit "${MOCK_FLATPAK_INFO_STATUS:-0}"
		;;
	ps)
		if [ "${MOCK_LUANTI_RUNNING:-0}" = "1" ]; then
			printf '%s\n' org.luanti.luanti
		fi
		;;
esac
''')
        self.write_mock("zenity", r'''#!/bin/sh
set -eu
printf '%s' "${1:-}" >> "$MOCK_LOG/zenity.log"
for argument in "$@"; do
	printf ' <%s>' "$argument" >> "$MOCK_LOG/zenity.log"
done
printf '\n' >> "$MOCK_LOG/zenity.log"
if [ "${1:-}" = "--question" ]; then
	exit "${MOCK_ZENITY_QUESTION_STATUS:-0}"
fi
exit 0
''')
        self.write_mock("mv", r'''#!/bin/sh
if [ "${MOCK_MV_FAIL:-0}" = "1" ] && [ "$#" -eq 2 ]; then
	case "$1" in
		*/.dragemod-ny-*) exit 1 ;;
	esac
fi
exec /usr/bin/mv "$@"
''')
        self.env = os.environ.copy()
        self.env.update({
            "HOME": str(self.home),
            "PATH": str(self.mock_bin) + os.pathsep + os.environ.get("PATH", ""),
            "DRAGEMOD_API_BASE": self.api_base,
            "DRAGEMOD_ARCHIVE_BASE": self.archive_base,
            "MOCK_API_BASE": self.api_base,
            "MOCK_ARCHIVE_BASE": self.archive_base,
            "MOCK_FIXTURES": str(self.fixtures),
            "MOCK_LOG": str(self.log),
        })
        self.env.pop("DRAGEMOD_TOOLBOX_REEXEC", None)

    def tearDown(self):
        self.temporary.cleanup()

    def write_mock(self, name, content):
        path = self.mock_bin / name
        path.write_text(content, encoding="utf-8")
        path.chmod(0o755)

    def make_release(self, tag, commit_character, object_character, minimum=None, with_settings=False):
        commit = commit_character * 40
        tag_object = object_character * 40
        root_name = f"Dragemodifikation-til-Voxelibre-{commit}"
        source = self.fixtures / f"source-{commit}" / root_name
        source.mkdir(parents=True)
        for name in ("movement.lua", "gait.lua", "README.md", "LICENSE"):
            (source / name).write_text(f"{tag} {name}\n", encoding="utf-8")
        (source / "init.lua").write_text(f"return {json.dumps(tag)}\n", encoding="utf-8")
        mod_conf = "name = dragemod\n"
        if minimum:
            mod_conf += f"min_minetest_version = {minimum}\n"
        (source / "mod.conf").write_text(mod_conf, encoding="utf-8")
        if with_settings:
            (source / "spawn.lua").write_text("return {}\n", encoding="utf-8")
            (source / "settingtypes.txt").write_text(
                "dragemod_fremkomst (Naturlig dragefremkomst) enum normal ingen,sjaelden,normal,hyppig,overbefolket\n",
                encoding="utf-8",
            )
        for directory in ("locale", "models", "textures", "docs", "tests", "scripts"):
            (source / directory).mkdir()
            (source / directory / "markør.txt").write_text(tag, encoding="utf-8")
        archive = self.fixtures / f"archive-{commit}.tar.gz"
        with tarfile.open(archive, "w:gz") as bundle:
            bundle.add(source, arcname=root_name)
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        tag_data = {
            "tag": tag,
            "sha": tag_object,
            "object": {"type": "commit", "sha": commit},
            "message": f"Godkendt indskrivning {commit}.\nArkiv-SHA-256: {digest}\n",
        }
        (self.fixtures / f"tag-{tag_object}.json").write_text(json.dumps(tag_data), encoding="utf-8")
        return {"tag": tag, "commit": commit, "object": tag_object, "digest": digest}

    def write_refs(self, releases):
        refs = [
            {
                "ref": f"refs/tags/{release['tag']}",
                "object": {"type": "tag", "sha": release["object"]},
            }
            for release in releases
        ]
        (self.fixtures / "refs.json").write_text(json.dumps(refs), encoding="utf-8")

    def run_script(self, overrides=None, path=None):
        env = self.env.copy()
        if overrides:
            env.update(overrides)
        if path is not None:
            env["PATH"] = path
        return subprocess.run(
            ["sh", str(SCRIPT)],
            env=env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )

    @property
    def user_path(self):
        return self.home / ".var" / "app" / APP_ID / ".minetest"

    @property
    def destination(self):
        return self.user_path / "mods" / "dragemod"

    def assert_installed(self, release):
        self.assertEqual(
            (self.destination / "init.lua").read_text(encoding="utf-8"),
            f"return {json.dumps(release['tag'])}\n",
        )
        metadata = (self.destination / ".dragemod-version").read_text(encoding="utf-8")
        self.assertIn(f"tag={release['tag']}\n", metadata)
        self.assertIn(f"commit={release['commit']}\n", metadata)
        self.assertTrue((self.destination / "locale" / "markør.txt").is_file())
        self.assertTrue((self.destination / "models" / "markør.txt").is_file())
        self.assertTrue((self.destination / "textures" / "markør.txt").is_file())
        self.assertFalse((self.destination / "docs").exists())
        self.assertFalse((self.destination / "tests").exists())
        self.assertFalse((self.destination / "scripts").exists())

    def install_old(self):
        self.write_refs([self.old])
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(self.old)

    def test_install_update_and_idempotence_preserve_worlds(self):
        world = self.user_path / "worlds" / "børnenes-verden" / "world.mt"
        world.parent.mkdir(parents=True)
        original_world = "gameid = voxelibre\nload_mod_dragemod = false\n"
        world.write_text(original_world, encoding="utf-8")
        other_mod = self.user_path / "mods" / "andet-mod" / "mod.conf"
        other_mod.parent.mkdir(parents=True)
        other_mod.write_text("name = andetmod\n", encoding="utf-8")
        self.install_old()
        self.assertEqual(world.read_text(encoding="utf-8"), original_world)
        self.assertIn("Installér", (self.log / "zenity.log").read_text(encoding="utf-8"))
        self.write_refs([self.old, self.new])
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(self.new)
        self.assertEqual(world.read_text(encoding="utf-8"), original_world)
        self.assertEqual(other_mod.read_text(encoding="utf-8"), "name = andetmod\n")
        backups = list((self.user_path / "dragemod-sikkerhedskopier").glob("dragemod-*/dragemod"))
        self.assertEqual(len(backups), 1)
        self.assertIn(self.old["tag"], (backups[0] / "init.lua").read_text(encoding="utf-8"))
        self.assertIn("Opdatér", (self.log / "zenity.log").read_text(encoding="utf-8"))
        archive_downloads = (self.log / "curl.log").read_text(encoding="utf-8").count("/archive/")
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("allerede opdateret", (self.log / "zenity.log").read_text(encoding="utf-8"))
        self.assertEqual((self.log / "curl.log").read_text(encoding="utf-8").count("/archive/"), archive_downloads)
        self.assertEqual(len(list((self.user_path / "dragemod-sikkerhedskopier").glob("dragemod-*/dragemod"))), 1)

    def test_optional_settings_files_are_installed(self):
        release = self.make_release(
            "session11-destinationsgodkendt",
            "3",
            "c",
            with_settings=True,
        )
        self.write_refs([release])
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(release)
        self.assertEqual((self.destination / "spawn.lua").read_text(encoding="utf-8"), "return {}\n")
        self.assertIn(
            "dragemod_fremkomst",
            (self.destination / "settingtypes.txt").read_text(encoding="utf-8"),
        )

    def test_cancel_running_and_download_failure_preserve_version(self):
        self.install_old()
        self.write_refs([self.old, self.new])
        result = self.run_script({"MOCK_ZENITY_QUESTION_STATUS": "1"})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(self.old)
        self.assertFalse((self.user_path / "dragemod-sikkerhedskopier").exists())
        result = self.run_script({"MOCK_LUANTI_RUNNING": "1"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Luk Luanti", result.stderr)
        self.assert_installed(self.old)
        result = self.run_script({"MOCK_CURL_FAIL_URL": f"{self.archive_base}/{self.new['commit']}"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Hentning fejlede", result.stderr)
        self.assert_installed(self.old)
        self.assertFalse((self.user_path / "dragemod-sikkerhedskopier").exists())

    def test_checksum_failure_preserves_version(self):
        self.install_old()
        self.write_refs([self.old, self.new])
        tag_path = self.fixtures / f"tag-{self.new['object']}.json"
        original = tag_path.read_text(encoding="utf-8")
        data = json.loads(original)
        data["message"] = f"Godkendt indskrivning {self.new['commit']}.\nArkiv-SHA-256: {'0' * 64}\n"
        tag_path.write_text(json.dumps(data), encoding="utf-8")
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("SHA-256", result.stderr)
        self.assert_installed(self.old)
        self.assertFalse((self.user_path / "dragemod-sikkerhedskopier").exists())

    def test_failed_final_move_rolls_back(self):
        self.install_old()
        self.write_refs([self.old, self.new])
        result = self.run_script({"MOCK_MV_FAIL": "1"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("gendannes", result.stderr)
        self.assert_installed(self.old)

    def test_minimum_luanti_version_is_enforced(self):
        self.install_old()
        self.write_refs([self.old, self.new])
        result = self.run_script({"MOCK_LUANTI_VERSION": "5.10.0"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("kræver Luanti 5.18", result.stderr)
        self.assert_installed(self.old)
        self.assertFalse((self.user_path / "dragemod-sikkerhedskopier").exists())

    def test_archive_traversal_is_rejected(self):
        commit = self.new["commit"]
        root_name = f"Dragemodifikation-til-Voxelibre-{commit}"
        source = self.fixtures / f"source-{commit}" / root_name
        archive = self.fixtures / f"archive-{commit}.tar.gz"
        with tarfile.open(archive, "w:gz") as bundle:
            bundle.add(source, arcname=root_name)
            malicious = tarfile.TarInfo(f"{root_name}/../../undgået")
            malicious.size = 1
            bundle.addfile(malicious, io.BytesIO(b"x"))
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        tag_path = self.fixtures / f"tag-{self.new['object']}.json"
        tag_data = json.loads(tag_path.read_text(encoding="utf-8"))
        tag_data["message"] = f"Godkendt indskrivning {commit}.\nArkiv-SHA-256: {digest}\n"
        tag_path.write_text(json.dumps(tag_data), encoding="utf-8")
        self.write_refs([self.new])
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Ugyldig arkivsti", result.stderr)
        self.assertFalse(self.destination.exists())

    def test_newer_local_version_is_not_downgraded(self):
        self.write_refs([self.new])
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(self.new)
        self.write_refs([self.old])
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Ingen nedgradering", (self.log / "zenity.log").read_text(encoding="utf-8"))
        self.assert_installed(self.new)

    def run_toolbox_script(self, default_status):
        host_bin = self.work / "host-bin"
        toolbox_bin = self.work / "toolbox-bin"
        host_bin.mkdir()
        toolbox_bin.mkdir()
        for tool in ("curl", "flatpak", "mv"):
            (host_bin / tool).symlink_to(self.mock_bin / tool)
        for tool in ("python3", "mktemp", "grep", "sed", "head", "cp", "rm", "mkdir", "dirname", "basename", "cat", "env", "sh"):
            source = shutil.which(tool)
            self.assertIsNotNone(source, tool)
            (host_bin / tool).symlink_to(source)
        (toolbox_bin / "zenity").symlink_to(self.mock_bin / "zenity")
        podman = host_bin / "podman"
        podman.write_text(r'''#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$MOCK_LOG/podman.log"
[ "${1:-}" = "ps" ]
printf '%s\n' "${MOCK_TOOLBOX_CONTAINER:-fedora-toolbox-44}"
''', encoding="utf-8")
        podman.chmod(0o755)
        toolbox = host_bin / "toolbox"
        toolbox.write_text(r'''#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$MOCK_LOG/toolbox.log"
[ "${1:-}" = "run" ] && shift
container=
if [ "${1:-}" = "--container" ]; then
	container=$2
	shift 2
fi
if [ -z "$container" ] && [ "${MOCK_TOOLBOX_DEFAULT_STATUS:-0}" -ne 0 ]; then
	printf 'Error: container fedora-toolbox-45 not found\n' >&2
	exit "$MOCK_TOOLBOX_DEFAULT_STATUS"
fi
if [ -n "$container" ] && [ "$container" != "${MOCK_TOOLBOX_CONTAINER:-fedora-toolbox-44}" ]; then
	exit 1
fi
export PATH="$MOCK_TOOLBOX_BIN:$MOCK_HOST_BIN"
exec "$@"
''', encoding="utf-8")
        toolbox.chmod(0o755)
        spawn = toolbox_bin / "flatpak-spawn"
        spawn.write_text(r'''#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$MOCK_LOG/flatpak-spawn.log"
[ "${1:-}" = "--host" ] && shift
exec flatpak "$@"
''', encoding="utf-8")
        spawn.chmod(0o755)
        result = self.run_script(
            {
                "MOCK_HOST_BIN": str(host_bin),
                "MOCK_TOOLBOX_BIN": str(toolbox_bin),
                "MOCK_TOOLBOX_DEFAULT_STATUS": str(default_status),
                "MOCK_TOOLBOX_CONTAINER": "fedora-toolbox-44",
            },
            path=str(host_bin),
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assert_installed(self.old)
        spawn_log = (self.log / "flatpak-spawn.log").read_text(encoding="utf-8")
        self.assertIn("--host flatpak info", spawn_log)
        self.assertIn("--host flatpak ps", spawn_log)
        return result

    def test_toolbox_reexec_uses_host_flatpak(self):
        self.run_toolbox_script(0)
        self.assertIn("DRAGEMOD_TOOLBOX_REEXEC=1", (self.log / "toolbox.log").read_text(encoding="utf-8"))

    def test_toolbox_reexec_finds_existing_container(self):
        self.run_toolbox_script(1)
        toolbox_log = (self.log / "toolbox.log").read_text(encoding="utf-8")
        self.assertIn(
            "run --container fedora-toolbox-44 env DRAGEMOD_TOOLBOX_REEXEC=1 "
            "DRAGEMOD_TOOLBOX_CONTAINER=fedora-toolbox-44",
            toolbox_log,
        )
        self.assertIn("ps -a --format {{.Names}}", (self.log / "podman.log").read_text(encoding="utf-8"))

    def test_help_needs_no_network_or_flatpak(self):
        help_bin = self.work / "help-bin"
        help_bin.mkdir()
        (help_bin / "cat").symlink_to(shutil.which("cat"))
        result = subprocess.run(
            ["/bin/sh", str(SCRIPT), "--help"],
            env={"PATH": str(help_bin), "HOME": str(self.home)},
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Installér eller opdatér", result.stdout)
        self.assertIn("world.mt", result.stdout)


if __name__ == "__main__":
    unittest.main()
