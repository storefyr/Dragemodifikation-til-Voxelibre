import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "vibe_app_server_preflight.sh"


class VibeAppServerPreflightTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="vibe-preflight-test-")
        self.addCleanup(self.temp.cleanup)
        self.work = pathlib.Path(self.temp.name)
        self.repo = self.work / "repo"
        self.server = self.work / "server"
        self.home = self.work / "home"
        self.bin = self.home / ".local" / "bin"
        self.state = self.work / "state"
        for directory in (self.repo / "scripts", self.server, self.bin, self.home, self.state):
            directory.mkdir(parents=True, exist_ok=True)
        self.script = self.repo / "scripts" / SCRIPT.name
        shutil.copy2(SCRIPT, self.script)
        (self.repo / "scripts" / "pr_grundleje_kontrol.py").write_text("", encoding="utf-8")
        self.call_log = self.work / "calls.log"
        self.server_cwd_log = self.work / "server-cwd.log"
        self.server_args_log = self.work / "server-args.log"
        self.server_stdin_log = self.work / "server-stdin.log"
        self.stdin_consumed_log = self.work / "stdin-consumed.log"
        self.write_executable(
            self.bin / "python3",
            """#!/bin/sh
printf '%s\n' "$*" >> "$CALL_LOG"
case " $* " in
  *" --start "*) exit "${MOCK_START_STATUS:-0}" ;;
  *" --verify-start "*) exit "${MOCK_VERIFY_STATUS:-0}" ;;
esac
exit 0
""",
        )
        for command in ("git", "gh"):
            self.write_executable(self.bin / command, "#!/bin/sh\nexit 0\n")
        self.write_executable(
            self.server / "vibe-app-server",
            """#!/bin/sh
printf '%s\n' "$PWD" > "$SERVER_CWD_LOG"
printf '%s\n' "$@" > "$SERVER_ARGS_LOG"
printf '{"jsonrpc":"2.0","method":"test"}\n'
""",
        )

    def write_executable(self, path, content):
        path.write_text(content, encoding="utf-8")
        path.chmod(0o755)

    def run_wrapper(self, *arguments, start_status=0, verify_status=0, cwd=None, extra_env=None, input_text=None):
        env = os.environ.copy()
        env.update(
            {
                "PATH": "/usr/bin:/bin",
                "HOME": str(self.home),
                "XDG_STATE_HOME": str(self.state),
                "CALL_LOG": str(self.call_log),
                "SERVER_CWD_LOG": str(self.server_cwd_log),
                "SERVER_ARGS_LOG": str(self.server_args_log),
                "SERVER_STDIN_LOG": str(self.server_stdin_log),
                "STDIN_CONSUMED_LOG": str(self.stdin_consumed_log),
                "MOCK_START_STATUS": str(start_status),
                "MOCK_VERIFY_STATUS": str(verify_status),
            }
        )
        if extra_env:
            env.update(extra_env)
        return subprocess.run(
            [str(self.script), *arguments],
            cwd=cwd or self.server,
            env=env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            input=input_text,
            check=False,
        )

    def calls(self):
        return self.call_log.read_text(encoding="utf-8").splitlines()

    def test_server_start_bevarer_protokol_argumenter_og_mappe(self):
        result = self.run_wrapper("--alpha", "two words")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, '{"jsonrpc":"2.0","method":"test"}\n')
        self.assertEqual(result.stderr, "")
        self.assertEqual(self.server_cwd_log.read_text(encoding="utf-8").strip(), str(self.server))
        self.assertEqual(
            self.server_args_log.read_text(encoding="utf-8").splitlines(),
            ["--alpha", "two words"],
        )
        calls = self.calls()
        self.assertEqual(len(calls), 2)
        self.assertIn("--start", calls[0])
        self.assertIn("--verify-start", calls[1])
        self.assertRegex(calls[0], r"vibe/app-server-\d{8}T\d{6}-\d+")
        self.assertNotIn("--multiplex", result.stdout)
        logs = list((self.state / "vibe-preflight").glob("*.log"))
        self.assertEqual(len(logs), 1)
        self.assertEqual(logs[0].stat().st_mode & 0o777, 0o600)
        self.assertIn("SESSION_ID=", logs[0].read_text(encoding="utf-8"))

    def test_appdir_bruges_når_launchmappen_er_forkert(self):
        appdir = self.work / "appdir"
        server_dir = appdir / "resources" / "bin" / "vibe-app-server"
        server_dir.mkdir(parents=True)
        shutil.copy2(self.server / "vibe-app-server", server_dir / "vibe-app-server")
        result = self.run_wrapper(cwd=self.repo, extra_env={"APPDIR": str(appdir)})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.server_cwd_log.read_text(encoding="utf-8").strip(),
            str(server_dir),
        )
        log = next((self.state / "vibe-preflight").glob("*.log"))
        self.assertIn(f"SERVER_DIR={server_dir}", log.read_text(encoding="utf-8"))

    def test_nyeste_montering_bruges_som_fallback(self):
        mount = self.work / "mount"
        server_dir = mount / "resources" / "bin" / "vibe-app-server"
        server_dir.mkdir(parents=True)
        shutil.copy2(self.server / "vibe-app-server", server_dir / "vibe-app-server")
        self.write_executable(
            self.bin / "ls",
            """#!/bin/sh
if [ "${1:-}" = "-dt" ]; then
  printf '%s\\n' "$FAKE_MOUNT"
else
  exec /usr/bin/ls "$@"
fi
""",
        )
        result = self.run_wrapper(
            cwd=self.repo,
            extra_env={"APPDIR": "", "FAKE_MOUNT": str(mount)},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.server_cwd_log.read_text(encoding="utf-8").strip(),
            str(server_dir),
        )

    def test_preflight_forbruger_ikke_jsonrpc_stdin(self):
        self.write_executable(
            self.bin / "python3",
            """#!/bin/sh
dd bs=1 count=1 2>/dev/null >> "$STDIN_CONSUMED_LOG"
printf '%s\n' "$*" >> "$CALL_LOG"
exit 0
""",
        )
        self.write_executable(
            self.server / "vibe-app-server",
            """#!/bin/sh
IFS= read -r line
printf '%s\n' "$line" > "$SERVER_STDIN_LOG"
printf '{"jsonrpc":"2.0","method":"test"}\n'
""",
        )
        payload = '{"jsonrpc":"2.0","method":"test"}\n'
        result = self.run_wrapper(input_text=payload)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.server_stdin_log.read_text(encoding="utf-8"), payload)
        self.assertEqual(self.stdin_consumed_log.read_text(encoding="utf-8"), "")

    def test_startfejl_starter_ikke_serveren(self):
        result = self.run_wrapper(start_status=1)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")
        self.assertIn("Vibe-preflight mislykkedes", result.stderr)
        self.assertFalse(self.server_cwd_log.exists())
        self.assertEqual(len(self.calls()), 1)

    def test_verifikationsfejl_starter_ikke_serveren(self):
        result = self.run_wrapper(verify_status=1)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")
        self.assertFalse(self.server_cwd_log.exists())
        self.assertEqual(len(self.calls()), 2)

    def test_preflight_only_stopper_før_serverstart(self):
        result = self.run_wrapper("--preflight-only", cwd=self.repo)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Preflight bestået", result.stdout)
        self.assertIn("SESSION_ID=", result.stdout)
        self.assertIn("BRANCH=vibe/app-server-", result.stdout)
        self.assertFalse(self.server_cwd_log.exists())
        self.assertEqual(len(self.calls()), 2)


if __name__ == "__main__":
    unittest.main()
