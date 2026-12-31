import json
import pathlib
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import genoptagelse


class GenoptagelseTest(unittest.TestCase):
    def setUp(self):
        self.checkpoint = genoptagelse.laes_checkpoint(ROOT / "docs" / "projekt-checkpoint.json")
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

    def test_integreret_grundlag_accepteres(self):
        errors = genoptagelse.valider(self.checkpoint, self.head, self.open_prs(), [])
        self.assertEqual(errors, [])

    def test_main_uden_pr14_pr15_og_pr16_afvises(self):
        missing = [item["sha"] for item in self.required]
        errors = genoptagelse.valider(self.checkpoint, self.head, self.open_prs(), missing)
        self.assertEqual(len(errors), 3)
        for number in (14, 15, 16):
            self.assertTrue(any(f"PR #{number}" in error for error in errors))

    def test_aktuel_pr_paa_en_anden_gren_afvises(self):
        errors = genoptagelse.valider(self.checkpoint, self.head, self.open_prs(), [self.head])
        self.assertEqual(len(errors), 1)
        self.assertIn("Aktuel PR #17", errors[0])
        self.assertIn("mangler som forfader", errors[0])

    def test_flyttet_pr_head_afvises(self):
        open_prs = self.open_prs()
        open_prs[2]["headRefOid"] = "2" * 40
        errors = genoptagelse.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(len(errors), 1)
        self.assertIn("PR #16 er flyttet", errors[0])

    def test_uregistreret_aaben_pr_afvises(self):
        open_prs = self.open_prs()
        open_prs.append({"number": 18, "headRefName": "vibe/ny", "headRefOid": "3" * 40})
        errors = genoptagelse.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(len(errors), 1)
        self.assertIn("Uregistreret åben PR #18", errors[0])

    def test_lukket_kraevet_pr_med_bevaret_forfaelder_accepteres(self):
        open_prs = [self.open_prs()[-1]]
        errors = genoptagelse.valider(self.checkpoint, self.head, open_prs, [])
        self.assertEqual(errors, [])

    def test_tilbagetrukket_head_afvises(self):
        retracted = self.checkpoint["tilbagetrukne_heads"][0]["sha"]
        errors = genoptagelse.valider(self.checkpoint, retracted, self.open_prs(), [])
        self.assertEqual(len(errors), 1)
        self.assertIn("HEAD er tilbagetrukket", errors[0])

    def test_ufuldstendigt_checkpoint_afvises_kontrolleret(self):
        data = json.loads(json.dumps(self.checkpoint))
        del data["aktuel_pr"]
        with tempfile.TemporaryDirectory(prefix="dragemod-checkpoint-test-") as work:
            path = pathlib.Path(work) / "checkpoint.json"
            path.write_text(json.dumps(data), encoding="utf-8")
            with self.assertRaisesRegex(genoptagelse.Genoptagelsesfejl, "Aktuel PR mangler"):
                genoptagelse.laes_checkpoint(path)

    def test_offline_post_omfatter_alle_kraevede_pr(self):
        offline = genoptagelse.offline_pr(self.checkpoint)
        self.assertEqual([pr["number"] for pr in offline], [14, 15, 16])
        errors = genoptagelse.valider(self.checkpoint, self.head, offline, [])
        self.assertEqual(errors, [])


if __name__ == "__main__":
    unittest.main()
