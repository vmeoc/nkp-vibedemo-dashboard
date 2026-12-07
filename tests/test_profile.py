import io
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from vibedemo import cli


class ProfileTest(unittest.TestCase):
    def run_profile(self, app_dir, name, force=False):
        cfg = SimpleNamespace(app_repo_dir=app_dir)
        out = io.StringIO()
        with mock.patch.object(cli, "_cfg", return_value=cfg), redirect_stdout(out):
            code = cli.cmd_profile(SimpleNamespace(name=name, force=force))
        return code, out.getvalue()

    def test_list(self):
        code, out = self.run_profile(Path("/tmp"), None)
        self.assertEqual(code, 0)
        self.assertIn("static-web", out)

    def test_copy_replaces_on_hold_page_but_keeps_ai_page(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            (app / "app").mkdir()
            (app / "app" / "index.html").write_text("<h1>Demo on hold</h1>")
            code, out = self.run_profile(app, "static-web")
            self.assertEqual(code, 0)
            self.assertIn("{{PAGE TITLE}}", (app / "app" / "index.html").read_text())
            self.assertTrue((app / "app" / "assets" / "vibe.css").is_file())
            self.assertIn("How to fill the page", out)
            (app / "app" / "index.html").write_text("<h1>my page</h1>")
            code, out = self.run_profile(app, "static-web")
            self.assertEqual((app / "app" / "index.html").read_text(), "<h1>my page</h1>")
            self.assertIn("Kept your existing index.html", out)

    def test_unknown(self):
        code, out = self.run_profile(Path("/tmp"), "nope")
        self.assertEqual(code, 2)

    def test_skeleton_placeholders_are_unique_enough(self):
        page = (cli.PROFILES_DIR / "static-web" / "files" / "index.html").read_text()
        self.assertNotIn("{{EYEBROW}}", page)
        self.assertIn('href="assets/vibe.css"', page)
        self.assertIn('src="assets/vibe.js"', page)


if __name__ == "__main__":
    unittest.main()
