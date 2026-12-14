import io
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from vibedemo import cli, contract

ROOT = Path(__file__).resolve().parent.parent


class InterviewTest(unittest.TestCase):
    def test_template_contract_is_empty_and_refused(self):
        data = contract.parse((ROOT / "app-template" / "contract.yaml").read_text())
        self.assertEqual(sorted(contract.missing_user_fields(data)),
                         ["env", "owner", "protection", "size", "tracing"])
        _, errors = contract.validate(data)
        self.assertTrue(errors)

    def test_example_contract_is_valid(self):
        _, errors = contract.load(ROOT / "examples" / "contract.example.yaml")
        self.assertEqual(errors, [])

    def test_validate_prints_all_questions(self):
        cfg = SimpleNamespace(app_repo_dir=ROOT / "app-template", mode="live")
        out = io.StringIO()
        with mock.patch.object(cli, "_cfg", return_value=cfg), redirect_stdout(out):
            code = cli.cmd_validate(SimpleNamespace(contract=str(ROOT / "app-template" / "contract.yaml")))
        text = out.getvalue()
        self.assertEqual(code, 3)
        self.assertIn("ONE question per message", text)
        for field, _ in contract.USER_QUESTIONS:
            self.assertIn("-> ", text)
            self.assertIn(field, text)

    def test_no_questions_once_answered(self):
        out = io.StringIO()
        with redirect_stdout(out):
            cli._print_questions(ROOT / "examples" / "contract.example.yaml")
        self.assertEqual(out.getvalue(), "")


if __name__ == "__main__":
    unittest.main()
