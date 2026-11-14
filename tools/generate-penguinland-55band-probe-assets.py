#!/usr/bin/env python3
"""Generate the private real-asset header for the Penguin Land 55-band ROM probe."""
from pathlib import Path
import argparse
import base64
import hashlib
import io
import json
import zipfile

def c_array(name: str, data: bytes) -> str:
    lines = [f"static const unsigned char {name}[{len(data)}] = {{"]
    for i in range(0, len(data), 16):
        lines.append("    " + ", ".join(f"0x{x:02x}" for x in data[i:i+16]) + ",")
    lines.append("};")
    return "\n".join(lines)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("asset_zip", type=Path)
    ap.add_argument("--output", type=Path, default=Path("build/generated/penguinland_level01_assets.h"))
    args = ap.parse_args()

    if args.asset_zip.suffix == ".b64":
        archive_data = base64.b64decode(args.asset_zip.read_text().strip(), validate=True)
        archive = zipfile.ZipFile(io.BytesIO(archive_data))
    else:
        archive = zipfile.ZipFile(args.asset_zip)
    with archive as z:
        patterns = z.read("level01_patterns_v9938_packed_90.bin")
        tilemap = z.read("level01_tilemap_v9938_compact.bin")

    if len(patterns) != 90 * 32:
        raise SystemExit(f"Unexpected pattern data size: {len(patterns)}")
    if len(tilemap) != 32 * 110 * 2:
        raise SystemExit(f"Unexpected tilemap size: {len(tilemap)}")

    ids = [int.from_bytes(tilemap[i:i+2], "little") & 0x0fff
           for i in range(0, len(tilemap), 2)]
    if max(ids) >= 90:
        raise SystemExit(f"Tilemap references pattern {max(ids)}; expected <90")

    args.output.parent.mkdir(parents=True, exist_ok=True)
    text = (
        "/* Generated from the private Level 1 V9938 runtime asset pack. */\n"
        + c_array("penguin_patterns", patterns)
        + "\n\n"
        + c_array("penguin_tilemap", tilemap)
        + "\n"
    )
    args.output.write_text(text)
    report = {
        "asset_zip": args.asset_zip.name,
        "patterns_bytes": len(patterns),
        "patterns_sha256": hashlib.sha256(patterns).hexdigest(),
        "tilemap_bytes": len(tilemap),
        "tilemap_sha256": hashlib.sha256(tilemap).hexdigest(),
        "tilemap_entries": len(ids),
        "max_pattern_id": max(ids),
        "bands": 55,
        "commands": 55 * 64,
        "generated_header_bytes": args.output.stat().st_size,
    }
    report_path = args.output.with_suffix(".json")
    report_path.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))

if __name__ == "__main__":
    main()
