"""Offline regression tests for the GitHub projection."""
from datetime import datetime, timedelta, timezone
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from issue_context import load_snapshot, render
from sync_issues import build_snapshot, parse_dependencies, write_snapshot


def issue(n, body, state="open"):
    return {"title": f"QUETZIA-{n:03d} · title", "number": n, "body": body,
            "state": state, "updated_at": "2026-12-26T00:00:00Z", "assignees": []}


class ProjectionTests(unittest.TestCase):
    def setUp(self):
        self.snapshot = build_snapshot([
            [issue(1, "## Dependencias\n\nSin dependencias previas.\n\n## Alcance\nPRIVATE_BODY", "closed")],
            [{"pull_request": {}, "title": "QUETZIA-003"}, issue(
                2, "## Dependencias\n\n- QUETZIA-001 (#1)\n- QUETZIA-999 (#999)\n\n## Alcance\nTarget")],
        ], "test")

    def test_projection_and_filtered_output(self):
        self.assertEqual(list(self.snapshot["issues"]), ["QUETZIA-001", "QUETZIA-002"])
        output = render(self.snapshot, "QUETZIA-002")
        self.assertIn("QUETZIA-001: #1 closed", output)
        self.assertIn("QUETZIA-999: UNKNOWN", output)
        self.assertIn("Target", output)
        self.assertNotIn("PRIVATE_BODY", output)
        self.assertNotIn("Target", render(self.snapshot, None))

    def test_unknown_dependencies(self):
        self.assertIsNone(parse_dependencies("Unknown"))
        self.assertIsNone(parse_dependencies("## Dependencias\nReview external work"))
        self.assertEqual(parse_dependencies("## Dependencias\nSin dependencias previas.\n## Alcance"), [])

    def test_duplicates_empty_and_wrong_repo(self):
        item = issue(1, "")
        for payload in [[], [item, item], [dict(item, repository_url="https://api.github.com/repos/other/repo")]]:
            with self.assertRaises(ValueError):
                build_snapshot(payload, "test")

    def test_body_integrity(self):
        self.snapshot["issues"]["QUETZIA-002"]["body"] = "changed"
        with self.assertRaises(ValueError):
            render(self.snapshot, "QUETZIA-002")

    def test_atomic_replacement_and_stale_policy(self):
        with tempfile.TemporaryDirectory() as tmp:
            cache = Path(tmp) / "snapshot.json"
            write_snapshot(cache, self.snapshot)
            self.assertEqual(load_snapshot(cache, 24, False)[0], self.snapshot)
            self.snapshot["synced_at"] = (datetime.now(timezone.utc) - timedelta(days=2)).isoformat()
            write_snapshot(cache, self.snapshot)
            with self.assertRaises(ValueError):
                load_snapshot(cache, 24, False)
            self.assertGreater(load_snapshot(cache, 24, True)[1], 24)
            self.assertEqual([p.name for p in cache.parent.iterdir()], ["snapshot.json"])

    def test_failed_import_preserves_snapshot(self):
        with tempfile.TemporaryDirectory() as tmp:
            cache, bad = Path(tmp) / "cache.json", Path(tmp) / "bad.json"
            write_snapshot(cache, self.snapshot)
            before = cache.read_bytes()
            bad.write_text(json.dumps([]))
            result = subprocess.run([sys.executable, str(Path(__file__).with_name("sync_issues.py")),
                                     "--cache", str(cache), "--input", str(bad)], capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(cache.read_bytes(), before)

if __name__ == "__main__":
    unittest.main()
