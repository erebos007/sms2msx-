#!/usr/bin/env python3
"""Summarize Gearsystem CRAM upload traces against the pinned Penguin Land manifest."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from typing import Any

CRAM_RE = re.compile(r"\[VDP\] CRAM\[\$([0-9A-Fa-f]{2})\] <- \$([0-9A-Fa-f]{2})")
MAPPER_RE = re.compile(
    r"\[MAP\] SEGA ROM Addr:\$([0-9A-Fa-f]{4}) Value:\$([0-9A-Fa-f]{2}) Banks:((?:\$[0-9A-Fa-f]{3}/?){6})"
)


def extract_trace_lines(report: dict[str, Any]) -> list[str]:
    # Gearsystem returns an absolute sequence number for the first retained
    # trace line. Merge overlapping snapshots by that sequence so a scenario
    # can safely collect post-step traces at multiple breakpoints.
    sequenced: dict[int, str] = {}
    unsequenced: list[str] = []
    for step in report.get("steps", []):
        # A post-step snapshot supersedes the pre-step snapshot for the same
        # operation; this is important when a debugger step executes a CRAM
        # upload after the breakpoint observation.
        observations = step.get("post_step_observations") or step.get("observations", {})
        for tool_name, result in observations.items():
            if tool_name != "get_trace_log":
                continue
            for block in result.get("content", []):
                raw = block.get("text")
                if not isinstance(raw, str):
                    continue
                try:
                    payload = json.loads(raw)
                except json.JSONDecodeError:
                    continue
                snapshot = [x for x in payload.get("lines", []) if isinstance(x, str)]
                start = payload.get("start")
                if isinstance(start, int):
                    for index, line in enumerate(snapshot):
                        sequenced[start + index] = line
                else:
                    unsequenced.extend(snapshot)
    return [sequenced[index] for index in sorted(sequenced)] + unsequenced


def parse_cram_uploads(lines: list[str]) -> list[bytes]:
    uploads: list[bytes] = []
    current: list[int] = []
    for line in lines:
        match = CRAM_RE.search(line)
        if not match:
            continue
        index, value = int(match.group(1), 16), int(match.group(2), 16)
        if index == 0:
            if len(current) == 32:
                uploads.append(bytes(current))
            current = [value]
        elif len(current) == index:
            current.append(value)
        else:
            if len(current) == 32:
                uploads.append(bytes(current))
            current = []
    if len(current) == 32:
        uploads.append(bytes(current))
    return uploads


def parse_mapper_events(lines: list[str]) -> list[dict[str, Any]]:
    events = []
    for line in lines:
        match = MAPPER_RE.search(line)
        if not match:
            continue
        banks = [int(x, 16) for x in re.findall(r"\$([0-9A-Fa-f]{3})", match.group(3))]
        events.append({
            "address": match.group(1).upper(),
            "value": match.group(2).upper(),
            "banks_8k": banks,
            "page1_4000_7fff_banks_8k": banks[2:4],
        })
    return events


def analyze(report: dict[str, Any], manifest: dict[str, Any]) -> dict[str, Any]:
    lines = extract_trace_lines(report)
    expected = {
        block["sha256"].lower(): block["file"]
        for block in manifest.get("blocks", [])
        if block.get("transfer") == "SMS VDP CRAM write"
    }
    uploads = []
    seen = set()
    for payload in parse_cram_uploads(lines):
        digest = hashlib.sha256(payload).hexdigest()
        name = expected.get(digest)
        if name:
            seen.add(name)
        uploads.append({
            "sha256": digest,
            "matched_asset": name,
            "bytes": len(payload),
            "data_hex": payload.hex(),
        })
    mapper_events = parse_mapper_events(lines)
    page1_maps = [tuple(e["page1_4000_7fff_banks_8k"]) for e in mapper_events]
    return {
        "scenario_id": report.get("scenario_id"),
        "status": report.get("status"),
        "gameplay_validation": report.get("gameplay_validation"),
        "trace_line_count": len(lines),
        "cram_upload_count": len(uploads),
        "cram_uploads": uploads,
        "observed_cram_assets": sorted(seen),
        "unobserved_cram_assets": sorted(set(expected.values()) - seen),
        "mapper_event_count": len(mapper_events),
        "mapper_events": mapper_events,
        "page1_mapping_observed": bool(page1_maps),
        "page1_4000_7fff_mapping_stable": bool(page1_maps) and len(set(page1_maps)) == 1,
        "page1_4000_7fff_mappings_8k": [list(x) for x in sorted(set(page1_maps))],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path, help="Gearsystem scenario report.json")
    parser.add_argument("manifest", type=Path, help="initial_vdp_extraction_manifest.json")
    parser.add_argument("--output", type=Path, help="optional JSON output path")
    args = parser.parse_args()
    result = analyze(json.loads(args.report.read_text()), json.loads(args.manifest.read_text()))
    encoded = json.dumps(result, indent=2) + "\n"
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(encoded)
    print(encoded, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
