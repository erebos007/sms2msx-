#!/usr/bin/env python3
"""Generate the V9938 gameplay palette from the SMS round-start CRAM writes."""
import argparse
import sys
from pathlib import Path

from augment_level01_c0_assets import ROM_SHA, require

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "extract"))
from convert_sms_cram_to_v9938 import c_array, convert


def build(rom, out):
    require(rom, 131072, ROM_SHA, "original SMS ROM")
    palettes = []
    for level in (1, 2):
        cram = bytearray(rom[0x209A:0x20AA])
        position = 0x1FCC0 + 3 * (level - 1)
        cram[0], cram[10] = rom[position:position + 2]
        palettes.append(c_array(convert(cram)).replace(
            "level01_v9938_palette", f"level{level:02d}_v9938_play_palette"
        ))
    out.write_text("\n".join(palettes))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sms-rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    build(args.sms_rom.read_bytes(), args.out)
