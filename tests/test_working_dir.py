import tempfile
import unittest
from pathlib import Path

from vibedemo.cli import check_working_dir
from vibedemo.config import Config


def make_app(root: Path) -> Path:
    root.mkdir(parents=True)
    (root / "contract.yaml").write_text("app: x\n")
    (root / ".git").mkdir()
    (root / "app").mkdir()
    return root


class WorkingDirTest(unittest.TestCase):
    def cfg(self, app_dir):
        return Config(env={"MODE": "simulated", "APP_REPO_DIR": str(app_dir)}, env_file=Path("/nonexistent"))

    def test_same_folder_and_subfolder_ok(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = make_app(Path(tmp, "vibe-demo-app"))
            self.assertEqual(check_working_dir(self.cfg(app), app), "")
            self.assertEqual(check_working_dir(self.cfg(app), app / "app"), "")

    def test_other_app_repo_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = make_app(Path(tmp, "vibe-demo-app"))
            other = make_app(Path(tmp, "vibe-app-demo"))
            msg = check_working_dir(self.cfg(app), other)
            self.assertIn("WRONG FOLDER", msg)
            self.assertIn("vibe-app-demo", msg)

    def test_outside_any_app_repo_ok(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = make_app(Path(tmp, "vibe-demo-app"))
            self.assertEqual(check_working_dir(self.cfg(app), Path(tmp)), "")


if __name__ == "__main__":
    unittest.main()
