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


class CliGuardTest(unittest.TestCase):
    def run_cli(self, argv, cwd, env):
        import os
        from vibedemo import cli
        old_cwd, old_env = os.getcwd(), dict(os.environ)
        try:
            os.chdir(cwd)
            os.environ.update(env)
            return cli.main(argv)
        finally:
            os.chdir(old_cwd)
            os.environ.clear()
            os.environ.update(old_env)

    def test_ci_validate_explicit_file_not_blocked(self):
        # Reproduces the GitHub runner: cwd is the app repo, APP_REPO_DIR default points elsewhere
        with tempfile.TemporaryDirectory() as tmp:
            app = make_app(Path(tmp, "vibe-demo-app"))
            (app / "contract.yaml").write_text(
                "app: x\nowner: t\nenv: dev\narchi: stateless\nport: 8080\nsize: S\nprotection: none\ntracing: false\n")
            env = {"MODE": "simulated", "APP_REPO_DIR": str(Path(tmp, "elsewhere"))}
            self.assertEqual(self.run_cli(["validate", "contract.yaml"], app, env), 0)
            env["GITHUB_ACTIONS"] = "true"
            self.assertNotEqual(self.run_cli(["validate"], app, env), 6)  # guard skipped in CI

    def test_wrong_folder_still_blocked_locally(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = make_app(Path(tmp, "vibe-demo-app"))
            env = {"MODE": "simulated", "APP_REPO_DIR": str(Path(tmp, "elsewhere"))}
            make_app(Path(tmp, "elsewhere"))
            self.assertEqual(self.run_cli(["status", "show"], app, env), 6)


if __name__ == "__main__":
    unittest.main()
