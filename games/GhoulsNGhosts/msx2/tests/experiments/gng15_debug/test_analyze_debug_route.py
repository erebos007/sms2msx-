import tempfile
import unittest
from pathlib import Path
from analyze_debug_route import analyze


class AnalyzeTests(unittest.TestCase):
    def run_case(self, route, writes, zone=7):
        with tempfile.TemporaryDirectory() as d:
            r, w = Path(d)/"route", Path(d)/"writes"
            r.write_text(route)
            w.write_text(writes)
            return analyze(r, w, zone)

    def test_incomplete(self):
        self.assertEqual(self.run_case("", "")["result"], "INCOMPLETE")

    def test_change_never_a_win(self):
        result = self.run_case("10 0 1 2\n", "")
        self.assertEqual(result["result"], "ZONE_CHANGED_UNQUALIFIED")
        self.assertFalse(result["victory_verified"])

    def test_death_state(self):
        result = self.run_case("3600 7 1 2\n", "30 100 200 300 9\n")
        self.assertEqual(result["result"], "LETHAL_STATES_OBSERVED")
        self.assertEqual(result["lethal_writes"], 1)

    def test_stalled(self):
        ticks = range(3390, 3601, 30)
        result = self.run_case("".join(f"{t} 7 1 2\n" for t in ticks), "")
        self.assertEqual(result["result"], "SURVIVAL_ONLY_STALLED_OR_HAZARD")

    def test_active(self):
        result = self.run_case("30 7 1 2\n3600 7 5 6\n", "1 100 200 300 1\n")
        self.assertEqual(result["result"], "SURVIVAL_ONLY")
        self.assertFalse(result["victory_verified"])


if __name__ == "__main__":
    unittest.main()
