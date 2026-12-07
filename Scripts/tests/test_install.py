"""Exercise install replacement flow without touching real apps or Launch Services."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class InstallTests(unittest.TestCase):
    def test_upgrade_preserves_backup_and_finishes_with_non_ascii_message(self):
        with tempfile.TemporaryDirectory(prefix="finderkit-install-test-") as temporary:
            root = Path(temporary)
            project = root / "project"
            (project / "Scripts").mkdir(parents=True)
            shutil.copy2(ROOT / "Scripts/install.sh", project / "Scripts/install.sh")
            source = project / "build/FinderKit.app"
            source.mkdir(parents=True)
            (source / "version").write_text("new")
            destination = root / "Applications with spaces"
            old = destination / "FinderKit.app"
            old.mkdir(parents=True)
            (old / "version").write_text("old")
            commands = root / "commands"
            commands.mkdir()
            # Substitute only the OS integration boundary, not the script under test.
            scripts = {"codesign": "exit 0", "ditto": 'cp -R "$1" "$2"',
                       "open": 'printf "%s" "$1" > "$OPEN_LOG"'}
            for name, body in scripts.items():
                path = commands / name
                path.write_text("#!/bin/bash\nset -e\n" + body + "\n")
                path.chmod(0o755)
            log = root / "opened.txt"
            env = {**os.environ, "PATH": str(commands) + ":/usr/bin:/bin", "OPEN_LOG": str(log)}
            result = subprocess.run(["/bin/bash", str(project / "Scripts/install.sh"), str(destination)],
                                    env=env, text=True, errors="replace", capture_output=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertTrue((destination / "FinderKit.app").is_dir(), result.stdout + result.stderr)
            self.assertEqual((destination / "FinderKit.app/version").read_text(), "new")
            backups = list(destination.glob("FinderKit.backup.*.app"))
            self.assertEqual(len(backups), 1)
            self.assertEqual((backups[0] / "version").read_text(), "old")
            self.assertEqual(log.read_text(), str(destination / "FinderKit.app"))
            self.assertIn("旧版本已备份", result.stdout)


if __name__ == "__main__":
    unittest.main()
