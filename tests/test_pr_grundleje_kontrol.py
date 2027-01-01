import io
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import pr_grundleje_kontrol as grundleje


class GrundlejeKontrolTest(unittest.TestCase):
    def setUp(self):
        self.checkpoint = grundleje.laes_checkpoint(ROOT / "docs" / "projekt-checkpoint.json")
        self.required = self.checkpoint["krævede_pr"]
        self.head = "1" * 40

    def open_pr(self, item):
        return {
            "number": item["pr"],
            "headRefName": item["branch"],
            "headRefOid": item["sha"],
        }

    def open_prs(self):
        result = [self.open_pr(item) for item in self.required]
        result.append(
            {
                "number": self.checkpoint["aktuel_pr"],
                "headRefName": "vibe/aktuel",
                "headRefOid": self.head,
            }
        )
        return result

    def current_pr(self, state):
        return {
            "number": self.checkpoint["aktuel_pr"],
            "state": state,
            "headRefName": "vibe/aktuel",
            "headRefOid": self.head,
        }

    def test_integreret_grundlag_accepteres(self):
        errors = grundleje.valider(self.checkpoint, self.head, self.open_prs(), [])
        self.assertEqual(errors, [])

    def test_main_uden_integrerede_pr_afvises(self):
        missing = [item["sha"] for item in self.required]
        errors = grundleje.valider(self.checkpoint, self.head, self.open_prs(), missing)
        self.assertEqual(len(errors), len(self.required))
        for item in self.required:
            self.assertTrue(any(f"PR #{item['pr']}" in error for error in errors))

    def test_aktuel_pr_paa_en_anden_gren_afvises(self):
        errors = grundleje.valider(self.checkpoint, self.head, self.open_prs(), [self.head])
        self.assertEqual(len(errors), 1)
        self.assertIn(f"Aktuel PR #{self.checkpoint['aktuel_pr']}", errors[0])
        self.assertIn("mangler som forfader", errors[0])

    def test_merget_aktuel_pr_accepteres_som_integreret_main(self):
        open_prs = [self.open_pr(item) for item in self.required]
        errors = grundleje.valider(
            self.checkpoint,
            self.head,
            open_prs,
            [],
            self.current_pr("MERGED"),
        )
        self.assertEqual(errors, [])

    def test_merget_aktuel_pr_skal_være_forfader(self):
        open_prs = [self.open_pr(item) for item in self.required]
        errors = grundleje.valider(
            self.checkpoint,
            self.head,
            open_prs,
            [self.head],
            self.current_pr("MERGED"),
        )
        self.assertEqual(len(errors), 1)
        self.assertIn(f"Integreret PR #{self.checkpoint['aktuel_pr']}", errors[0])
        self.assertIn("mangler som forfader", errors[0])

    def test_lukket_aktuel_pr_uden_merge_afvises(self):
        open_prs = [self.open_pr(item) for item in self.required]
        errors = grundleje.valider(
            self.checkpoint,
            self.head,
            open_prs,
            [],
            self.current_pr("CLOSED"),
        )
        self.assertEqual(len(errors), 1)
        self.assertIn("lukket uden merge", errors[0])

    def test_null_aktuel_pr_repræsenterer_main_uden_aktiv_pr(self):
        data = json.loads(json.dumps(self.checkpoint))
        data["aktuel_pr"] = None
        with tempfile.TemporaryDirectory(prefix="dragemod-checkpoint-test-") as work:
            path = pathlib.Path(work) / "checkpoint.json"
            path.write_text(json.dumps(data), encoding="utf-8")
            checkpoint = grundleje.laes_checkpoint(path)
        open_prs = [self.open_pr(item) for item in self.required]
        self.assertEqual(grundleje.valider(checkpoint, self.head, open_prs, []), [])
        number = max(item["pr"] for item in self.required) + 1000
        open_prs.append({"number": number, "headRefName": "vibe/ny", "headRefOid": "3" * 40})
        errors = grundleje.valider(checkpoint, self.head, open_prs, [])
        self.assertEqual(len(errors), 1)
        self.assertIn(f"Uregistreret åben PR #{number}", errors[0])

    def test_flyttet_pr_head_afvises(self):
        open_prs = self.open_prs()
        open_prs[2]["headRefOid"] = "2" * 40
        errors = grundleje.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(len(errors), 1)
        self.assertIn("PR #16 er flyttet", errors[0])

    def test_uregistreret_aaben_pr_afvises(self):
        open_prs = self.open_prs()
        number = max(
            [self.checkpoint["aktuel_pr"]]
            + [item["pr"] for item in self.required]
        ) + 1000
        open_prs.append({"number": number, "headRefName": "vibe/ny", "headRefOid": "3" * 40})
        errors = grundleje.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(len(errors), 1)
        self.assertIn(f"Uregistreret åben PR #{number}", errors[0])

    def test_lukket_kraevet_pr_med_bevaret_forfaelder_accepteres(self):
        open_prs = [self.open_prs()[-1]]
        errors = grundleje.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(errors, [])

    def test_tilbagetrukket_head_afvises(self):
        retracted = self.checkpoint["tilbagetrukne_heads"][0]["sha"]
        errors = grundleje.valider(self.checkpoint, retracted, self.open_prs(), [])
        self.assertEqual(len(errors), 1)
        self.assertIn("HEAD er tilbagetrukket", errors[0])

    def test_ufuldstendigt_checkpoint_afvises_kontrolleret(self):
        data = json.loads(json.dumps(self.checkpoint))
        del data["aktuel_pr"]
        with tempfile.TemporaryDirectory(prefix="dragemod-checkpoint-test-") as work:
            path = pathlib.Path(work) / "checkpoint.json"
            path.write_text(json.dumps(data), encoding="utf-8")
            with self.assertRaisesRegex(grundleje.Grundlejefejl, "Aktuel PR"):
                grundleje.laes_checkpoint(path)

    def test_offline_post_omfatter_alle_kraevede_pr(self):
        offline = grundleje.offline_pr(self.checkpoint)
        self.assertEqual(
            [pr["number"] for pr in offline],
            [item["pr"] for item in self.required],
        )
        errors = grundleje.valider(self.checkpoint, self.head, offline, [])
        self.assertEqual(errors, [])

    def test_online_hovedsti_henter_aktuel_pr_gren_foer_forfaderkontrol(self):
        open_prs = self.open_prs()
        calls = []

        def fake_koer(root, arguments, allow_failure=False):
            calls.append(arguments)
            if arguments[:3] == ["gh", "pr", "view"]:
                current = {
                    "number": self.checkpoint["aktuel_pr"],
                    "state": "OPEN",
                    "headRefName": "vibe/aktuel",
                    "headRefOid": self.head,
                }
                return subprocess.CompletedProcess(arguments, 0, json.dumps(current), "")
            if arguments[:2] == ["git", "fetch"]:
                return subprocess.CompletedProcess(arguments, 0, "", "")
            if arguments == ["git", "rev-parse", "HEAD"]:
                return subprocess.CompletedProcess(arguments, 0, self.head + "\n", "")
            if arguments[:3] == ["git", "merge-base", "--is-ancestor"]:
                if arguments[3] == self.head:
                    self.assertIn(["git", "fetch", "origin", "vibe/aktuel"], calls)
                return subprocess.CompletedProcess(arguments, 0, "", "")
            raise AssertionError(arguments)

        with mock.patch.object(
            grundleje, "hent_aabne_pr", return_value=open_prs
        ), mock.patch.object(grundleje, "koer", side_effect=fake_koer), mock.patch(
            "sys.stdout", new=io.StringIO()
        ):
            result = grundleje.main([])

        self.assertEqual(result, 0)

    def test_merget_aktuel_head_hentes_og_kontrolleres_som_sha(self):
        current = self.current_pr("MERGED")
        calls = []

        def fake_koer(root, arguments, allow_failure=False):
            calls.append(arguments)
            if arguments[:3] == ["git", "merge-base", "--is-ancestor"]:
                status = 1 if arguments[3] == self.head else 0
                return subprocess.CompletedProcess(arguments, status, "", "")
            return subprocess.CompletedProcess(arguments, 0, "", "")

        with mock.patch.object(grundleje, "koer", side_effect=fake_koer):
            grundleje.hent_grundlag(ROOT, self.checkpoint, [], current)
            missing = grundleje.manglende_forfaedre(ROOT, self.checkpoint, [], current)

        self.assertEqual(missing, [self.head])
        fetch = ["git", "fetch", "origin", self.head]
        ancestor = ["git", "merge-base", "--is-ancestor", self.head, "HEAD"]
        self.assertIn(fetch, calls)
        self.assertLess(calls.index(fetch), calls.index(ancestor))


class SessionStartTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dragemod-session-start-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name) / "repo"
        self.root.mkdir()
        self.git(["init", "-b", "main"])
        self.git(["config", "user.name", "Test"])
        self.git(["config", "user.email", "test@example.invalid"])
        required = []
        for number in (14, 15, 16):
            path = self.root / f"pr{number}.txt"
            path.write_text(str(number), encoding="utf-8")
            self.git(["add", path.name])
            self.git(["commit", "-m", f"PR {number}"])
            sha = self.git(["rev-parse", "HEAD"]).stdout.strip()
            required.append(
                {
                    "pr": number,
                    "branch": "main",
                    "sha": sha,
                    "formaal": f"Testgrundlag {number}",
                }
            )
        self.checkpoint = {
            "format": 2,
            "depot": "test/depot",
            "standardgren": "main",
            "aktuel_pr": 17,
            "krævede_pr": required,
            "tilbagetrukne_heads": [],
        }
        (self.root / "docs").mkdir()
        (self.root / "docs" / "projekt-checkpoint.json").write_text(
            json.dumps(self.checkpoint), encoding="utf-8"
        )
        (self.root / "scripts").mkdir()
        script = ROOT / "scripts" / "pr_grundleje_kontrol.py"
        (self.root / "scripts" / script.name).write_text(script.read_text(encoding="utf-8"), encoding="utf-8")
        self.git(["add", "."])
        self.git(["commit", "-m", "Checkpoint"])
        self.head = self.git(["rev-parse", "HEAD"]).stdout.strip()
        self.git(["remote", "add", "origin", str(self.root)])
        self.open_prs = [
            {"number": item["pr"], "headRefName": item["branch"], "headRefOid": item["sha"]}
            for item in required
        ]
        self.open_prs.append({"number": 17, "headRefName": "vibe/aktuel", "headRefOid": self.head})
        fake_bin = pathlib.Path(self.temp.name) / "bin"
        fake_bin.mkdir()
        fake_gh = fake_bin / "gh"
        fake_gh.write_text(
            "#!/usr/bin/env python3\nimport os\nimport sys\n\nif sys.argv[1:3] == ['pr', 'view']:\n    print(os.environ['FAKE_GH_CURRENT'])\nelse:\n    print(os.environ['FAKE_GH_OUTPUT'])\n",
            encoding="utf-8",
        )
        fake_gh.chmod(0o755)
        self.env = os.environ.copy()
        self.env["PATH"] = str(fake_bin) + os.pathsep + self.env["PATH"]
        self.oppdater_gh()

    def git(self, arguments):
        result = subprocess.run(
            ["git", *arguments],
            cwd=self.root,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        if result.returncode:
            raise AssertionError(result.stderr)
        return result

    def oppdater_gh(self):
        self.env["FAKE_GH_OUTPUT"] = json.dumps(self.open_prs)
        current = next(
            pr for pr in self.open_prs
            if pr["number"] == self.checkpoint["aktuel_pr"]
        )
        self.env["FAKE_GH_CURRENT"] = json.dumps({**current, "state": "OPEN"})

    def run_cli(self, *arguments):
        return subprocess.run(
            [sys.executable, str(self.root / "scripts" / "pr_grundleje_kontrol.py"), *arguments],
            cwd=self.root,
            env=self.env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )

    def start(self, session="session01", branch="vibe/test-suffix"):
        result = self.run_cli("--start", session, "--branch", branch, "--no-fetch")
        self.assertEqual(result.returncode, 0, result.stderr)
        return result

    def test_start_opretter_gren_og_verificerbar_attestation(self):
        self.start()
        branch = self.git(["branch", "--show-current"]).stdout.strip()
        self.assertEqual(branch, "vibe/test-suffix")
        path = self.root / ".git" / "dragemod-session-session01.json"
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        data = json.loads(path.read_text(encoding="utf-8"))
        self.assertEqual(data["base_head"], self.head)
        self.assertEqual(data["branch"], branch)
        self.assertEqual(len(data["checkpoint_sha256"]), 64)
        self.assertEqual(data["aabne_pr"][-1]["pr"], 17)
        result = self.run_cli("--verify-start", "session01", "--no-fetch")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("attestation verificeret", result.stdout)

    def test_verify_afviser_aendret_head(self):
        self.start()
        (self.root / "aendring.txt").write_text("ny", encoding="utf-8")
        self.git(["add", "aendring.txt"])
        self.git(["commit", "-m", "Ændret HEAD"])
        result = self.run_cli("--verify-start", "session01", "--no-fetch")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("HEAD er ændret", result.stderr)

    def test_verify_afviser_aendret_pr_snapshot(self):
        self.start()
        self.open_prs.append({"number": 18, "headRefName": "vibe/ny", "headRefOid": self.head})
        self.oppdater_gh()
        result = self.run_cli("--verify-start", "session01", "--no-fetch")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("åbne PR'er er ændret", result.stderr)

    def test_start_afviser_beskadiget_arbejdsmappe(self):
        (self.root / "kladde.txt").write_text("ikke committet", encoding="utf-8")
        result = self.run_cli(
            "--start", "session02", "--branch", "vibe/kladder-suffix", "--no-fetch"
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("ren", result.stderr)
        branches = self.git(["branch", "--list", "vibe/kladder-suffix"]).stdout.strip()
        self.assertEqual(branches, "")
        self.assertFalse((self.root / ".git" / "dragemod-session-session02.json").exists())


if __name__ == "__main__":
    unittest.main()
