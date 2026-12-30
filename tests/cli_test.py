"""Exercise the real MoonACH CLI, including exit codes and redirected output."""

import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
WASM = ROOT / "_build/wasm-gc/debug/build/cmd/main/main.wasm"
PAYROLL = ROOT / "examples/payroll_ppd.ach"


def run_cli(*args, status=0):
    result = subprocess.run(
        ["moonrun", str(WASM), *map(str, args)], cwd=ROOT,
        capture_output=True, text=True, encoding="utf-8", timeout=30,
    )
    if result.returncode != status:
        raise AssertionError(
            f"{args}: expected exit {status}, got {result.returncode}\n"
            f"{result.stderr}\n{result.stdout[:600]}"
        )
    return result.stdout


class CliTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(dir=ROOT / "_build")
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name) / "input.ach"
        self.data = Path(tmp.name) / "input.json"

    def test_example_round_trip(self):
        report = json.loads(run_cli())
        self.assertTrue(report["valid"])
        self.assertEqual(report["total_credit_cents"], 525050)
        self.data.write_text(run_cli("inspect", PAYROLL), encoding="utf-8")
        rebuilt = run_cli("from-json", self.data)
        self.assertEqual(rebuilt.splitlines(), PAYROLL.read_text("ascii").splitlines())
        self.path.write_text(rebuilt, encoding="ascii")
        self.assertEqual(json.loads(run_cli("validate", self.path)), report)

    def test_amounts_and_validation_fail_closed(self):
        payroll = json.loads(run_cli("inspect", PAYROLL))
        entry = payroll["batches"][0]["entries"][0]
        for value in (-123, 123.9, 10000000001, "xx", None):
            with self.subTest(value=value):
                entry["amount"] = value
                self.data.write_text(json.dumps(payroll), encoding="utf-8")
                output = run_cli("from-json", self.data, status=1)
                self.assertIn("batches[0].entries[0].amount", output)
                self.assertFalse(output.startswith("101"))
        entry["amount"] = 350000
        payroll["file_header"]["file_creation_date"] = "260231"
        self.data.write_text(json.dumps(payroll), encoding="utf-8")
        failure = json.loads(run_cli("from-json", self.data, status=1))
        self.assertFalse(failure["valid"])
        self.assertIn("ACH005", {i["code"] for i in failure["issues"]})

    def test_all_valid_files_survive_cli_json_conversion(self):
        examples = sorted((ROOT / "tests/corpus/valid").glob("*.ach"))
        self.assertGreaterEqual(len(examples), 65)
        for example in examples:
            with self.subTest(example=example.name):
                self.data.write_text(run_cli("inspect", example), encoding="utf-8")
                rebuilt = run_cli("from-json", self.data)
                self.assertEqual(rebuilt.splitlines(), example.read_text("ascii").splitlines())

    def test_errors_are_valid_json(self):
        rows = PAYROLL.read_text("ascii").splitlines()
        for symbol in ('"', "\\"):
            rows[1] = symbol + rows[1][1:]
            self.path.write_text("\n".join(rows) + "\n", encoding="ascii")
            error = json.loads(run_cli("validate", self.path, status=1))
            self.assertFalse(error["valid"])
            self.assertIn(symbol, error["parse_error"])

    def test_adv_control_cannot_wrap(self):
        example = ROOT / "tests/corpus/valid/58_adv_credit_advice.ach"
        rows = example.read_text("ascii").splitlines()
        rows[4] = rows[4][:31] + "18446744073709551616" + rows[4][51:]
        self.path.write_text("\n".join(rows) + "\n", encoding="ascii")
        error = json.loads(run_cli("validate", self.path, status=1))
        self.assertIn("line 5, col 32", error["parse_error"])

    def test_format_and_merge(self):
        fixed = run_cli("format", "examples/bad_hash.ach")
        self.path.write_text(fixed, encoding="ascii")
        report = json.loads(run_cli("validate", self.path, status=1))
        self.assertEqual([i["code"] for i in report["issues"]], ["ACH032"])
        merged = run_cli("merge", PAYROLL, "examples/return_r01.ach")
        self.path.write_text(merged, encoding="ascii")
        report = json.loads(run_cli("validate", self.path))
        self.assertEqual(report["batch_count"], 2)
        self.assertEqual(report["total_debit_cents"], 89900)
        self.assertEqual(report["total_credit_cents"], 525050)


if __name__ == "__main__":
    unittest.main()
