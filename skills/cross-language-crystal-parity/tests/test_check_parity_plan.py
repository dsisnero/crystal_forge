"""Offline size-gate tests; curated roadmaps must never be rewritten by a gate."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SKILL = Path(__file__).resolve().parents[1]
SCRIPT = SKILL / "scripts/check_parity_plan.py"


class ParityPlanSizeTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="parity-plan-size-")
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.plan = self.root / "plans/parity.md"
        self.plan.parent.mkdir()

    def check(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.root), *args],
            text=True, capture_output=True, check=False,
        )

    def test_line_boundary_and_failure_preserve_the_plan(self):
        self.plan.write_text("handoff\n" * 200)
        self.assertEqual(self.check().returncode, 0)
        before = b"handoff\n" * 201
        self.plan.write_bytes(before)
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("201 lines", result.stderr)
        self.assertIn("200 lines", result.stderr)
        self.assertEqual(self.plan.read_bytes(), before)

    def test_utf8_bytes_not_character_count(self):
        self.plan.write_bytes(("é" * 8000).encode("utf-8"))
        self.assertEqual(self.check().returncode, 0)
        self.plan.write_bytes(("é" * 8000 + "\n").encode("utf-8"))
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("16001 bytes", result.stderr)
        self.assertIn("16000 bytes", result.stderr)

    def test_unterminated_final_line_and_crlf_count_as_lines(self):
        self.plan.write_bytes(b"handoff\r\n" * 199 + b"next")
        self.assertEqual(self.check().returncode, 0)
        self.plan.write_bytes(b"handoff\r\n" * 200 + b"next")
        self.assertEqual(self.check().returncode, 1)

    def test_missing_plan_fails_unless_optional_and_is_never_created(self):
        self.assertEqual(self.check().returncode, 1)
        self.assertEqual(self.check("--if-present").returncode, 0)
        self.assertFalse(self.plan.exists())

    def test_configured_plan_is_resolved_from_project_root(self):
        custom = self.root / "planning/live.md"
        custom.parent.mkdir()
        custom.write_text("# Current work\n")
        self.assertEqual(self.check("--plan", "planning/live.md").returncode, 0)
        env = dict(os.environ, PORT_PARITY_PLAN="planning/live.md")
        result = subprocess.run([sys.executable, str(SCRIPT), str(self.root)],
                                env=env, capture_output=True, check=False)
        self.assertEqual(result.returncode, 0)

    def test_linked_detail_does_not_expand_the_live_entrypoint(self):
        detail = self.root / "plans/parity/history.md"
        detail.parent.mkdir()
        detail.write_text("archived feature\n" * 1000)
        self.plan.write_text("# Where we are\n\n[Prior features](parity/history.md)\n")
        self.assertEqual(self.check().returncode, 0)
        self.assertEqual(len(detail.read_text().splitlines()), 1000)

    def test_invalid_utf8_is_reported_without_a_traceback(self):
        self.plan.write_bytes(b"\xff")
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("Traceback", result.stderr)

    def test_project_baseline_checks_the_same_size_budget(self):
        repo = SKILL.parents[1]
        setup = repo / "skills/crystal-forge-setup-project"
        for name in ("ameba.yml", "rumdl.toml"):
            (self.root / ("." + name)).write_text((setup / ("templates." + name)).read_text())
        (self.root / "Makefile").write_text("".join(name + ":\n\ttrue\n" for name in
                                                   ("install", "update", "format", "lint", "test", "clean")))
        (self.root / ".gitignore").write_text(".crystal-cache/\n")
        (self.root / "README.md").write_text("Crystal port of https://example.test/upstream\n\n"
                                           "## Upstream README Highlights\n\nupstream README\n")
        docs = self.root / "docs"
        docs.mkdir()
        for name in ("architecture", "development", "coding-guidelines", "testing", "pr-workflow"):
            (docs / (name + ".md")).write_text("# " + name + "\n")
        (docs / "resuming.md").write_text("# Resume\n\nWhere we are; git status\n")
        (self.root / "AGENTS.md").write_text("# Demo\n\n**How to resume:** plans/parity.md\n"
                                            "source of truth vendor/upstream\n\n## Principles\n\n"
                                            "## Session continuity\n\nDefinition of done; port: feature\n")
        verifier = repo / "skills/initialize-crystal-porting-project/scripts/verify_initialized_project_baseline.sh"
        self.plan.write_text("# Where we are\n")
        result = subprocess.run(["bash", str(verifier), str(self.root)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.plan.write_text("pending feature\n" * 201)
        result = subprocess.run(["bash", str(verifier), str(self.root)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn("201 lines", result.stderr)

    def test_inventory_and_bootstrap_reject_oversize_before_writing_manifests(self):
        self.plan.write_text("pending feature\n" * 201)
        for name in ("check_port_inventory.sh", "ensure_parity_plan.sh"):
            result = subprocess.run(
                ["bash", str(SKILL / "scripts" / name), str(self.root)],
                env=dict(os.environ, PORT_PARSER="regex"),
                text=True, capture_output=True, check=False,
            )
            self.assertEqual(result.returncode, 1, (name, result.stderr))
            self.assertIn("201 lines", result.stderr, name)
            self.assertFalse((self.root / "plans/inventory").exists())


if __name__ == "__main__":
    unittest.main()
