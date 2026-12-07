import io
import unittest
from contextlib import redirect_stdout
from unittest import mock

from vibedemo import cli


def run(status, body):
    with mock.patch.object(cli, "_cfg") as cfg, \
         mock.patch.object(cli.GitHub, "_request", return_value=(status, body)):
        cfg.return_value.github_token = "t"
        cfg.return_value.github_owner = "vmeoc"
        cfg.return_value.app_repo = "vibe-demo-app"
        cfg.return_value.repo_full_name = "vmeoc/vibe-demo-app"
        out = io.StringIO()
        with redirect_stdout(out):
            code = cli.cmd_check_token(None)
        return code, out.getvalue()


class CheckTokenTest(unittest.TestCase):
    def test_ok(self):
        code, out = run(200, {"permissions": {"push": True}, "private": True})
        self.assertEqual(code, 0)
        self.assertIn("private", out)

    def test_read_only(self):
        code, out = run(200, {"permissions": {"push": False}})
        self.assertEqual(code, 1)
        self.assertIn("Contents: Read and write", out)

    def test_no_access(self):
        code, out = run(404, {"message": "Not Found"})
        self.assertIn("no access", out)

    def test_bad_token(self):
        code, out = run(401, {"message": "Bad credentials"})
        self.assertIn("Bad credentials", out)


if __name__ == "__main__":
    unittest.main()
