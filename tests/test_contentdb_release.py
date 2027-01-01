import hashlib
import importlib.util
import io
import json
import pathlib
import tempfile
import unittest
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("contentdb_release", ROOT / "scripts" / "contentdb_release.py")
release = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(release)
COMMIT = "0123456789abcdef0123456789abcdef01234567"


class FakeResponse:
    def __init__(self, body):
        self.body = body

    def __enter__(self):
        return self

    def __exit__(self, *arguments):
        return False

    def read(self):
        return self.body


class FakeOpener:
    def __init__(self, responses):
        self.responses = list(responses)
        self.calls = []

    def __call__(self, request, timeout):
        self.calls.append(request)
        if not self.responses:
            raise AssertionError("Uventet netværkskald")
        method, url, body = self.responses.pop(0)
        if request.get_method() != method or request.full_url != url:
            raise AssertionError(f"Uventet kald: {request.get_method()} {request.full_url}")
        return FakeResponse(body)


def archive_bytes():
    output = io.BytesIO()
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in release.REQUIRED_FILES:
            archive.writestr("dragemod/" + name, b"test")
    return output.getvalue()


def request_payload():
    return {
        "method": "git",
        "name": "1.0.0",
        "title": "1.0.0",
        "ref": COMMIT,
        "release_notes": "",
    }


def write_request(directory, payload=None):
    path = pathlib.Path(directory) / "request.json"
    path.write_text(json.dumps(payload or request_payload()), encoding="utf-8")
    return path


def json_body(value):
    return json.dumps(value).encode("utf-8")


def api_responses(data, digest=None, processing=False):
    payload = request_payload()
    package_url = "https://content.luanti.org/api/packages/storefyr/dragemod"
    download_url = "https://cdn.content.luanti.org/releases/7.zip"
    responses = [
        (
            "POST",
            package_url + "/releases/new/",
            json_body({"success": True, "task": "/tasks/123", "release": {"id": 7}}),
        )
    ]
    if processing:
        responses.append(("GET", package_url + "/releases/7/", json_body({"id": 7, "commit": None, "url": None, "sha256": None})))
    responses.extend(
        [
            (
                "GET",
                package_url + "/releases/7/",
                json_body(
                    {
                        "id": 7,
                        "commit": payload["ref"],
                        "url": download_url,
                        "sha256": digest or hashlib.sha256(data).hexdigest(),
                    }
                ),
            ),
            ("GET", download_url, data),
        ]
    )
    return responses


class ValidationTests(unittest.TestCase):
    def test_current_configuration_is_valid(self):
        conf, metadata = release.validate(ROOT)
        self.assertEqual(conf["name"], "dragemod")
        self.assertEqual(metadata["ai_disclosure"], "GENERATED")
        self.assertEqual(len(release.source_strings(ROOT)), 16)
        self.assertEqual(release.validate_screenshot(ROOT), (960, 720))

    def test_missing_danish_translation_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            (root / "locale").mkdir()
            (root / "init.lua").write_text('S("Dragon")\n', encoding="utf-8")
            (root / "movement.lua").write_text("", encoding="utf-8")
            (root / "locale" / "template.txt").write_text("Dragon=\n", encoding="utf-8")
            (root / "locale" / "dragemod.dk.tr").write_text("Dragon=\n", encoding="utf-8")
            errors = release.validate_translations(root)
        self.assertTrue(any("Manglende dansk oversættelse" in error for error in errors))

    def test_request_requires_release_name_and_full_commit(self):
        payload = request_payload()
        payload["name"] = "first-release"
        with self.assertRaises(release.ReleaseError):
            release.validate_request(payload)
        payload = request_payload()
        payload["ref"] = "main"
        with self.assertRaises(release.ReleaseError):
            release.validate_request(payload)
        payload = request_payload()
        payload["name"] = "1" * 31
        with self.assertRaises(release.ReleaseError):
            release.validate_request(payload)


class ArchiveTests(unittest.TestCase):
    def test_archive_contains_only_runtime_files(self):
        names = release.inspect_archive_bytes(archive_bytes())
        self.assertIn("dragemod/init.lua", names)
        self.assertIn("dragemod/CREDITS.md", names)

    def test_archive_rejects_development_files(self):
        output = io.BytesIO()
        with zipfile.ZipFile(output, "w") as archive:
            for name in release.REQUIRED_FILES:
                archive.writestr("dragemod/" + name, b"test")
            archive.writestr("dragemod/tests/run.lua", b"test")
        with self.assertRaises(release.ReleaseError):
            release.inspect_archive_bytes(output.getvalue())

    def test_archive_rejects_parent_paths(self):
        output = io.BytesIO()
        with zipfile.ZipFile(output, "w") as archive:
            archive.writestr("dragemod/../secret", b"test")
        with self.assertRaises(release.ReleaseError):
            release.inspect_archive_bytes(output.getvalue())


class WorkflowTests(unittest.TestCase):
    def test_workflow_has_reusable_ci_and_manual_publish_gate(self):
        workflow = (ROOT / ".github" / "workflows" / "contentdb.yml").read_text(encoding="utf-8")
        ci = (ROOT / ".github" / "workflows" / "ci.yml").read_text(encoding="utf-8")
        self.assertIn("uses: ./.github/workflows/ci.yml", workflow)
        self.assertIn("workflow_call", ci)
        self.assertIn("if: ${{ github.event_name == 'workflow_dispatch' && inputs.publish }}", workflow)
        self.assertIn("environment: contentdb-production", workflow)
        self.assertIn("secrets.CONTENTDB_API_TOKEN", workflow)
        self.assertIn("vars.CONTENTDB_AUTHOR", workflow)


class PublishTests(unittest.TestCase):
    def test_publish_waits_and_verifies_download(self):
        data = archive_bytes()
        opener = FakeOpener(api_responses(data, processing=True))
        with tempfile.TemporaryDirectory() as directory:
            result = release.publish(
                ROOT,
                write_request(directory),
                "storefyr",
                "test-token",
                "true",
                opener=opener,
                sleep=lambda _: None,
                attempts=3,
                head=COMMIT,
            )
        self.assertEqual(result["id"], 7)
        self.assertEqual(json.loads(opener.calls[0].data), request_payload())
        self.assertEqual(opener.calls[0].get_header("Authorization"), "Bearer test-token")
        self.assertIsNone(opener.calls[1].get_header("Authorization"))
        self.assertNotIn("test-token", str(result))

    def test_publish_requires_approval_and_credentials(self):
        with tempfile.TemporaryDirectory() as directory:
            path = write_request(directory)
            with self.assertRaises(release.ReleaseError):
                release.publish(ROOT, path, "storefyr", "test-token", "false")
            with self.assertRaises(release.ReleaseError):
                release.publish(ROOT, path, "storefyr", "", "true")

    def test_publish_rejects_different_head(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(release.ReleaseError):
                release.publish(
                    ROOT,
                    write_request(directory),
                    "storefyr",
                    "test-token",
                    "true",
                    head="ffffffffffffffffffffffffffffffffffffffff",
                )

    def test_publish_rejects_wrong_remote_checksum(self):
        data = archive_bytes()
        opener = FakeOpener(api_responses(data, digest="0" * 64))
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(release.ReleaseError):
                release.publish(
                    ROOT,
                    write_request(directory),
                    "storefyr",
                    "test-token",
                    "true",
                    opener=opener,
                    sleep=lambda _: None,
                    attempts=1,
                    head=COMMIT,
                )

    def test_publish_timeout_includes_task(self):
        data = archive_bytes()
        package_url = "https://content.luanti.org/api/packages/storefyr/dragemod"
        opener = FakeOpener(
            [
                (
                    "POST",
                    package_url + "/releases/new/",
                    json_body({"success": True, "task": "/tasks/123", "release": {"id": 7}}),
                ),
                ("GET", package_url + "/releases/7/", json_body({"id": 7, "commit": None, "url": None, "sha256": None})),
            ]
        )
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaisesRegex(release.ReleaseError, "/tasks/123"):
                release.publish(
                    ROOT,
                    write_request(directory),
                    "storefyr",
                    "test-token",
                    "true",
                    opener=opener,
                    sleep=lambda _: None,
                    attempts=1,
                    head=COMMIT,
                )


if __name__ == "__main__":
    unittest.main()
