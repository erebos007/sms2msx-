import hashlib
import importlib.util
import json
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "analyze_gearsystem_palette_trace.py"
SPEC = importlib.util.spec_from_file_location("analyze_gearsystem_palette_trace", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


def cram_lines(payload):
    return [f"[VDP] CRAM[${i:02X}] <- ${value:02X}" for i, value in enumerate(payload)]


class GearsystemPaletteTraceTests(unittest.TestCase):
    def test_parse_complete_cram_upload(self):
        payload = bytes(range(32))
        self.assertEqual(MODULE.parse_cram_uploads(cram_lines(payload)), [payload])

    def test_ignore_incomplete_upload(self):
        self.assertEqual(MODULE.parse_cram_uploads(cram_lines(bytes(range(12)))), [])

    def test_match_upload_hash_to_manifest_asset(self):
        payload = bytes(range(32))
        digest = hashlib.sha256(payload).hexdigest()
        report = {
            "scenario_id": "test",
            "status": "execution_completed",
            "gameplay_validation": "not_evaluated",
            "steps": [{
                "observations": {
                    "get_trace_log": {
                        "content": [{"text": json.dumps({"lines": cram_lines(payload)})}]
                    }
                }
            }]
        }
        manifest = {"blocks": [{"file": "palette_test.bin", "sha256": digest, "transfer": "SMS VDP CRAM write"}]}
        result = MODULE.analyze(report, manifest)
        self.assertEqual(result["observed_cram_assets"], ["palette_test.bin"])
        self.assertEqual(result["cram_uploads"][0]["matched_asset"], "palette_test.bin")


    def test_post_step_trace_supersedes_pre_step_trace(self):
        pre_payload = bytes([0x11] * 32)
        post_payload = bytes([0x22] * 32)
        report = {
            "steps": [{
                "observations": {
                    "get_trace_log": {
                        "content": [{"text": json.dumps({"lines": cram_lines(pre_payload)})}]
                    }
                },
                "post_step_observations": {
                    "get_trace_log": {
                        "content": [{"text": json.dumps({"lines": cram_lines(post_payload)})}]
                    }
                }
            }]
        }
        result = MODULE.analyze(report, {"blocks": []})
        self.assertEqual(result["cram_upload_count"], 1)
        self.assertEqual(result["cram_uploads"][0]["data_hex"], post_payload.hex())

    def test_overlapping_trace_snapshots_are_deduplicated(self):
        report = {
            "steps": [
                {"observations": {"get_trace_log": {"content": [{
                    "text": json.dumps({"start": 100, "lines": ["A", "B"]})
                }]}}},
                {"observations": {"get_trace_log": {"content": [{
                    "text": json.dumps({"start": 101, "lines": ["B", "C"]})
                }]}}},
            ]
        }
        self.assertEqual(MODULE.extract_trace_lines(report), ["A", "B", "C"])

    def test_mapper_window_pair_and_stability(self):
        lines = [
            "@0001 [MAP] SEGA ROM Addr:$FFFF Value:$06 Banks:$000/$001/$002/$003/$00C/$00D",
            "@0002 [MAP] SEGA ROM Addr:$FFFF Value:$07 Banks:$000/$001/$002/$003/$00E/$00F",
        ]
        events = MODULE.parse_mapper_events(lines)
        self.assertEqual(len(events), 2)
        self.assertEqual(events[0]["page1_4000_7fff_banks_8k"], [2, 3])
        report = {"steps": [{"observations": {"get_trace_log": {"content": [{"text": json.dumps({"lines": lines})}]}}}]}
        result = MODULE.analyze(report, {"blocks": []})
        self.assertTrue(result["page1_mapping_observed"])
        self.assertTrue(result["page1_4000_7fff_mapping_stable"])
        self.assertEqual(result["page1_4000_7fff_mappings_8k"], [[2, 3]])

    def test_no_mapper_events_is_not_misreported_as_stable(self):
        result = MODULE.analyze({"steps": []}, {"blocks": []})
        self.assertFalse(result["page1_mapping_observed"])
        self.assertFalse(result["page1_4000_7fff_mapping_stable"])


if __name__ == "__main__":
    unittest.main()
