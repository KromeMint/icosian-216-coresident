#!/usr/bin/env python3
"""Regression of both committed RTL oracles against the M16 full silicon capture.

Run from anywhere: python3 analysis/test_check_dump_oracles.py
No board access or external Python packages required.
"""
import os
import subprocess
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import check_dump

DUMP = os.path.join(ROOT, "reports", "v02", "216inj_FWD_silicon_RUN9_FULL_070435Z.txt")


class RTLOracleRegression(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dump, cls.ticks = check_dump.read_dump(DUMP)

    def test_full_capture_and_tick_count(self):
        self.assertEqual(self.ticks, 9)
        self.assertEqual(len(self.dump), 216 * 120)

    def test_forward_oracle_matches_every_node(self):
        expected = check_dump.expected(self.ticks, cell="cell6_fwd_inj.sv")
        self.assertEqual(check_dump.score(self.dump, expected), (25920, 25920))
        dirty = dict(self.dump)
        first = next(iter(dirty))
        dirty[first] = (dirty[first] + 1) % 128
        self.assertEqual(check_dump.score(dirty, expected), (25919, 25920))

    def test_historical_oracle_is_negative_control(self):
        expected = check_dump.expected(self.ticks, cell="cell6_inj.sv")
        self.assertEqual(check_dump.score(self.dump, expected), (25668, 25920))

    def test_cli_reports_selected_source_and_positive_control(self):
        p = subprocess.run([sys.executable, os.path.join(HERE, "check_dump.py"),
                            DUMP, "--cell", "cell6_fwd_inj.sv"],
                           text=True, capture_output=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("oracle: cell6_fwd_inj.sv", p.stdout)
        self.assertIn("sha256:", p.stdout)
        self.assertIn("CONTROL :", p.stdout)
        self.assertIn("FIRED", p.stdout)
        self.assertIn("25920/25920", p.stdout)

    def test_cli_rejects_wrong_source_fingerprint(self):
        p = subprocess.run([sys.executable, os.path.join(HERE, "check_dump.py"),
                            DUMP, "--cell", "cell6_fwd_inj.sv",
                            "--require-rtl-sha256", "0" * 64],
                           text=True, capture_output=True)
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("RTL SHA-256 MISMATCH", p.stdout + p.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
