#!/usr/bin/env python3
"""Build a corrected-R#8 band0 HMMM ROM and its independent expected output."""
from pathlib import Path
import hashlib
import json
import os
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build" / "band0-validation"
OUT.mkdir(parents=True, exist_ok=True)

band0_archive = Path(os.environ.get(
    "SMS2MSX_BAND0_ARCHIVE",
    "/mnt/data/sms2msx_v11/BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip",
))
checkpoint_archive = Path(os.environ.get(
    "SMS2MSX_CHECKPOINT_ARCHIVE",
    "/mnt/data/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip",
))
if not band0_archive.is_file():
    raise SystemExit(f"Missing band0 archive: {band0_archive}")
if not checkpoint_archive.is_file():
    raise SystemExit(f"Missing checkpoint archive: {checkpoint_archive}")

with zipfile.ZipFile(band0_archive) as z:
    rom = bytearray(z.read("PenguinLand_MSX2_HMMM_band0_direct_upload_readback_v1.rom"))
with zipfile.ZipFile(checkpoint_archive) as z:
    atlas = z.read("level01_hmmm_atlas_page1.bin")
    commands = z.read("band0_commands.bin")

assert len(rom) == 32768
assert len(atlas) == 6144
assert len(commands) == 64 * 15

# Existing uploader at ROM offset 1F00h sets R#14=2 and uploads the atlas.
# Add R#8=08h (VR=1) first, matching the Sony HB-F1's 64K-organized VRAM.
old_writer = bytes.fromhex("f3 3e 02 d3 99 3e 8e d3 99 af d3 99 3e 40 d3 99")
assert rom[0x1F00:0x1F00 + len(old_writer)] == old_writer
writer = bytes.fromhex(
    "f3 3e 08 d3 99 3e 88 d3 99 "
    "3e 02 d3 99 3e 8e d3 99 af d3 99 3e 40 d3 99 "
    "7e d3 98 23 0b 78 b1 20 f7 c9"
)
rom[0x1F00:0x1F00 + len(writer)] = writer

rom_path = OUT / "PenguinLand_band0_R8VR1_readback.rom"
rom_path.write_bytes(rom)

# Independently generate expected SCREEN 5 page-0 bytes from the atlas and
# the 64 R#32..R#46 command records. G4: 2 dots/byte, 128 bytes/line.
expected = bytearray(2048)
coverage = bytearray(2048)
for index in range(64):
    r = commands[index * 15:(index + 1) * 15]
    sx = r[0] | ((r[1] & 0x01) << 8)
    sy = r[2] | ((r[3] & 0x03) << 8)
    dx = r[4] | ((r[5] & 0x01) << 8)
    dy = r[6] | ((r[7] & 0x03) << 8)
    nx = r[8] | ((r[9] & 0x01) << 8)
    ny = r[10] | ((r[11] & 0x03) << 8)
    assert r[14] == 0xD0, f"record {index}: not HMMM"
    assert nx == 8 and ny == 8, f"record {index}: unexpected dimensions {nx}x{ny}"
    assert sy >= 256 and dx % 2 == 0 and sx % 2 == 0
    for row in range(ny):
        src = (sy - 256 + row) * 128 + (sx // 2)
        dst = (dy + row) * 128 + (dx // 2)
        count = nx // 2
        expected[dst:dst + count] = atlas[src:src + count]
        coverage[dst:dst + count] = bytes([coverage[dst + j] + 1 for j in range(count)])

assert all(v == 1 for v in coverage), "expected command rectangles do not cover page0 exactly once"
expected_path = OUT / "band0_expected_page0.bin"
expected_path.write_bytes(expected)

metadata = {
    "base_validation_archive": band0_archive.name,
    "base_validation_archive_sha256": hashlib.sha256(band0_archive.read_bytes()).hexdigest(),
    "checkpoint_archive": checkpoint_archive.name,
    "checkpoint_archive_sha256": hashlib.sha256(checkpoint_archive.read_bytes()).hexdigest(),
    "atlas_sha256": hashlib.sha256(atlas).hexdigest(),
    "command_table_sha256": hashlib.sha256(commands).hexdigest(),
    "rom": rom_path.name,
    "rom_sha256": hashlib.sha256(rom).hexdigest(),
    "expected_page0_sha256": hashlib.sha256(expected).hexdigest(),
    "commands": 64,
    "bytes_covered": 2048,
    "expected_generation": "For each 15-byte R#32-R#46 HMMM record, copy NX/2 bytes for NY rows from atlas[(SY-256+row)*128+SX/2] to page0[(DY+row)*128+DX/2].",
}
(OUT / "build_metadata.json").write_text(json.dumps(metadata, indent=2) + "\n")
print(json.dumps(metadata, indent=2))
