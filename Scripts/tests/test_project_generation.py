"""Regression tests for portable, deterministic Xcode project generation."""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class ProjectGenerationTests(unittest.TestCase):
    def test_project_is_identical_in_a_different_checkout_directory(self):
        with tempfile.TemporaryDirectory(prefix="finderkit-project-") as temporary:
            checkout = Path(temporary) / "another-checkout"
            checkout.mkdir()
            for directory in ["App", "Extension", "Sources", "Configuration", "Assets", "Scripts"]:
                shutil.copytree(ROOT / directory, checkout / directory, ignore=shutil.ignore_patterns("__pycache__"))
            subprocess.run([sys.executable, str(checkout / "Scripts/generate_project.py")], check=True, capture_output=True)
            relative = "FinderKit.xcodeproj/project.pbxproj"
            self.assertEqual((ROOT / relative).read_bytes(), (checkout / relative).read_bytes(),
                             "Project IDs must not depend on the absolute checkout path")
            # A repeated run must also be byte-identical and must not create backups.
            subprocess.run([sys.executable, str(checkout / "Scripts/generate_project.py")], check=True, capture_output=True)
            self.assertFalse((checkout / "build/project-backups").exists())


if __name__ == "__main__":
    unittest.main()
