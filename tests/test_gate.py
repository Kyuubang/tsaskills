import json
import os
import subprocess
import sys
import tempfile
import unittest

GATE = os.path.join(os.path.dirname(__file__), "..", "skills", "secure-by-default", "scripts", "sarif-gate.py")


def sarif(results, rules=None):
    return {"runs": [{"tool": {"driver": {"name": "t", "rules": rules or []}}, "results": results}]}


def gate(doc, *extra, name="r.sarif"):
    with tempfile.TemporaryDirectory() as d:
        with open(os.path.join(d, name), "w") as f:
            json.dump(doc, f)
        p = subprocess.run([sys.executable, "-I", GATE, d, *extra], capture_output=True, text=True)
        return p.returncode, p.stdout + p.stderr


class GateTest(unittest.TestCase):
    def test_empty_results_pass(self):
        self.assertEqual(gate(sarif([]))[0], 0)

    def test_note_and_low_score_pass(self):
        rules = [{"id": "A", "properties": {"security-severity": "3.1"}}]
        res = [{"ruleId": "A", "message": {"text": "x"}}, {"ruleId": "B", "level": "note", "message": {"text": "y"}}]
        self.assertEqual(gate(sarif(res, rules))[0], 0)

    def test_warning_fails_default_gate(self):
        self.assertEqual(gate(sarif([{"ruleId": "A", "level": "warning", "message": {"text": "x"}}]))[0], 1)

    def test_score_beats_level(self):
        rules = [{"id": "A", "properties": {"security-severity": "9.8"}}]
        code, out = gate(sarif([{"ruleId": "A", "level": "note", "message": {"text": "x"}}], rules))
        self.assertEqual(code, 1)
        self.assertIn("CRITICAL", out)

    def test_max_severity_raises_bar(self):
        res = [{"ruleId": "A", "level": "warning", "message": {"text": "x"}}]
        self.assertEqual(gate(sarif(res), "--max-severity", "medium")[0], 0)

    def test_suppressed_ignored(self):
        res = [{"ruleId": "A", "level": "error", "message": {"text": "x"}, "suppressions": [{"kind": "inSource"}]}]
        self.assertEqual(gate(sarif(res))[0], 0)

    def test_rule_index_lookup(self):
        rules = [{"id": "A", "properties": {"security-severity": "8.0"}}]
        res = [{"ruleIndex": 0, "message": {"text": "x"}}]
        self.assertEqual(gate(sarif(res, rules))[0], 1)

    def test_no_reports_is_error(self):
        with tempfile.TemporaryDirectory() as d:
            p = subprocess.run([sys.executable, "-I", GATE, d], capture_output=True, text=True)
        self.assertEqual(p.returncode, 2)

    def test_corrupt_report_is_error(self):
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, "r.sarif"), "w") as f:
                f.write("{not json")
            p = subprocess.run([sys.executable, "-I", GATE, d], capture_output=True, text=True)
        self.assertEqual(p.returncode, 2)

    def test_zap_json(self):
        zap = {"site": [{"@name": "http://x", "alerts": [
            {"pluginid": "10020", "name": "Missing header", "riskcode": "2", "instances": [{"uri": "http://x/"}]},
            {"pluginid": "10096", "name": "Timestamp", "riskcode": "0", "instances": []}]}]}
        code, out = gate(zap, name="zap.json")
        self.assertEqual(code, 1)
        self.assertIn("Missing header", out)


if __name__ == "__main__":
    unittest.main()
