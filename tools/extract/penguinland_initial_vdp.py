#!/usr/bin/env python3
"""Extract byte-exact initial Penguin Land SMS VDP assets from the pinned ROM.

The source ROM is user-supplied/private and is never copied into the repository.
Only the extraction code and provenance schema are versioned here.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import struct
from pathlib import Path

ROM_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
ROM_SIZE = 131072

# (output name, mapper bank, CPU source, physical offset, length, VDP destination)
BLOCKS = (
    ("background_patterns.bin", 6, 0x80DC, 0x180DC, 0x1560, 0x2000),
    ("initial_name_table.bin", 6, 0x963C, 0x1963C, 0x0600, 0x3800),
    ("sprite_patterns.bin", 7, 0xA290, 0x1E290, 0x1800, 0x0000),
    ("palette_0492.bin", 0, 0x0492, 0x00492, 0x0020, None),
    ("palette_1CB0.bin", 0, 0x1CB0, 0x01CB0, 0x0020, None),
    ("initial_cram.bin", 0, 0x1E6E, 0x01E6E, 0x0020, None),
    ("palette_209A.bin", 0, 0x209A, 0x0209A, 0x0020, None),
    ("palette_3B67.bin", 0, 0x3B67, 0x03B67, 0x0020, None),
    ("palette_45E2.bin", 1, 0x45E2, 0x045E2, 0x0020, None),
    ("level_palette_triplets.bin", 7, 0xBCC0, 0x1FCC0, 0x0060, None),
)

CRAM_TABLE_CALLS = {
    "palette_0492.bin": "031Eh",
    "palette_1CB0.bin": "1C83h",
    "initial_cram.bin": "1E4Bh",
    "palette_209A.bin": "2075h",
    "palette_3B67.bin": "3B52h",
    "palette_45E2.bin": "4573h",
}

BANKED_CRAM_MAPPING_NOTES = {
    "palette_45E2.bin": {
        "basis": "LD HL,45E2h / CALL 05C8h is present at physical ROM offset 4570h in Sega 16 KiB bank 1. Gearsystem trace run 43974637675 recorded the six 8 KiB mapper segments as 000/001/002/003/00E/00F or 000/001/002/003/00C/00D; the 4000h-7FFFh window therefore remained segments 002/003 (Sega bank 1) through all observed mapper changes.",
        "confidence": "high_runtime_mapping_confirmed",
        "runtime_confirmation": "page-1 mapping confirmed through cold boot, Round Select, level entry and extended idle; execution of the exact 4573h call and upload of palette_45E2.bin have not yet been observed",
        "trace_run_ids": ["43974637675", "43975079095", "43975265725"],
        "page1_mapper_segments_8k": ["02", "03"]
    }
}



def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def cpu_to_physical(bank: int, cpu_address: int) -> int:
    """Map a bank number and its active 16 KiB CPU window to a ROM offset."""
    if bank < 0 or bank > 7:
        raise ValueError("bank must be in 0..7")
    if 0x4000 <= cpu_address <= 0x7FFF:
        window_start = 0x4000
    elif 0x8000 <= cpu_address <= 0xBFFF:
        window_start = 0x8000
    else:
        raise ValueError("banked CPU address must be in 4000h..BFFFh")
    return bank * 0x4000 + (cpu_address - window_start)


def inspect_name_table(data: bytes) -> dict:
    if len(data) != 0x600:
        raise ValueError("initial name table must contain 768 16-bit words")
    words = struct.unpack("<768H", data)
    ids = {word & 0x01FF for word in words}
    return {
        "entry_count": len(words),
        "unique_pattern_ids": len(ids),
        "minimum_pattern_id": min(ids),
        "maximum_pattern_id": max(ids),
        "hflip_entries": sum(bool(word & 0x0200) for word in words),
        "vflip_entries": sum(bool(word & 0x0400) for word in words),
        "palette_bit_entries": sum(bool(word & 0x0800) for word in words),
        "priority_bit_entries": sum(bool(word & 0x1000) for word in words),
    }


def verify_manifest(actual: dict, expected: dict) -> None:
    actual_source = {k: v for k, v in actual.get("source_rom", {}).items() if k != "filename"}
    expected_source = {k: v for k, v in expected.get("source_rom", {}).items() if k != "filename"}
    if actual_source != expected_source:
        raise SystemExit("extraction manifest mismatch in source_rom")
    for key in ("blocks", "unresolved_cram_sources", "initial_name_table_analysis", "partial_vram_image"):
        if actual.get(key) != expected.get(key):
            raise SystemExit(f"extraction manifest mismatch in {key}")


def extract(rom_path: Path, output_dir: Path) -> dict:
    rom = rom_path.read_bytes()
    if len(rom) != ROM_SIZE:
        raise SystemExit(f"ROM size mismatch: expected {ROM_SIZE}, got {len(rom)}")
    actual_hash = sha256(rom)
    if actual_hash != ROM_SHA256:
        raise SystemExit(f"ROM SHA-256 mismatch: expected {ROM_SHA256}, got {actual_hash}")

    output_dir.mkdir(parents=True, exist_ok=True)
    records = []
    vram = bytearray(0x4000)

    for name, bank, cpu, physical, length, destination in BLOCKS:
        computed = cpu_to_physical(bank, cpu) if bank else cpu
        if computed != physical:
            raise SystemExit(
                f"internal provenance error for {name}: {computed:#x} != {physical:#x}"
            )
        payload = rom[physical:physical + length]
        if len(payload) != length:
            raise SystemExit(f"truncated ROM block: {name}")
        (output_dir / name).write_bytes(payload)

        if destination is not None and name in {
            "background_patterns.bin", "initial_name_table.bin", "sprite_patterns.bin"
        }:
            vram[destination:destination + length] = payload

        records.append({
            "file": name,
            "mapper_bank": bank,
            "cpu_source": f"{cpu:04X}h",
            "physical_rom_offset": f"0x{physical:05X}",
            "length_bytes": length,
            "vdp_destination": None if destination is None else f"{destination:04X}h",
            "cram_destination": "00h" if name in CRAM_TABLE_CALLS else None,
            "call_site_cpu": CRAM_TABLE_CALLS.get(name),
            "mapping_note": BANKED_CRAM_MAPPING_NOTES.get(name),
            "sha256": sha256(payload),
            "transfer": (
                "SMS VDP VRAM write" if destination is not None
                else "SMS VDP CRAM write" if name in CRAM_TABLE_CALLS
                else "indexed palette mutation table; not a bulk VDP transfer"
            ),
        })

    # The SAT Y table is terminated before the initial graphics transfers.
    vram[0x3F00] = 0xD0
    (output_dir / "initial_vram_partial.bin").write_bytes(vram)

    name_table = (output_dir / "initial_name_table.bin").read_bytes()
    manifest = {
        "schema_version": 1,
        "source_rom": {
            "filename": rom_path.name,
            "size_bytes": len(rom),
            "sha256": actual_hash,
            "variant": "Penguin Land USA/Europe",
        },
        "extraction": {
            "tool": "tools/extract/penguinland_initial_vdp.py",
            "method": "byte-exact ROM slices from statically traced SMS VDP transfer sites",
            "rom_bytes_committed": False,
        },
        "blocks": records,
        "unresolved_cram_sources": [],
        "initial_name_table_analysis": inspect_name_table(name_table),
        "partial_vram_image": {
            "file": "initial_vram_partial.bin",
            "size_bytes": len(vram),
            "sha256": sha256(vram),
            "populated_ranges": [
                {"start": "0000h", "end_exclusive": "1800h", "source": "sprite_patterns.bin"},
                {"start": "2000h", "end_exclusive": "3560h", "source": "background_patterns.bin"},
                {"start": "3800h", "end_exclusive": "3E00h", "source": "initial_name_table.bin"},
                {"start": "3F00h", "end_exclusive": "3F01h", "source": "SAT terminator D0h"},
            ],
            "all_other_bytes": "zero-filled placeholders; not asserted to match runtime VRAM",
        },
    }
    manifest_path = output_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path, help="user-supplied Penguin Land USA/Europe SMS ROM")
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--expected-manifest", type=Path)
    args = parser.parse_args()
    manifest = extract(args.rom, args.output_dir)
    if args.expected_manifest:
        expected = json.loads(args.expected_manifest.read_text(encoding="utf-8"))
        verify_manifest(manifest, expected)
        print("PASS: extracted assets match the expected provenance manifest")
    print(json.dumps(manifest, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
