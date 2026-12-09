#!/usr/bin/env python3
"""Stage the converted ending art in a separate cartridge bank."""

import argparse
import json
from pathlib import Path

from generate_level01_button2_bank3 import array, read


def build(assets, bank):
    report = json.loads((assets / "postmap_manifest.json").read_text())
    count = report["pattern_count"]
    if not 1 <= count <= 146:
        raise ValueError("post-map tile IDs outside SCREEN 4 range")
    size = count * 8
    pnt = read(assets / "postmap_pnt.bin", 14 * 32)
    if max(pnt) >= count:
        raise ValueError("post-map PNT references missing pattern")
    if bank.suffix == ".asm":
        lines = ["SECTION CODE_6"]
        tables = (
            ("pl_postmap_patterns", read(assets / "postmap_patterns.bin", size)),
            ("pl_postmap_colors", read(assets / "postmap_colors.bin", size)),
            ("pl_postmap_pnt", bytes(tile + 110 for tile in pnt)),
        )
        for label, data in tables:
            lines.extend((f"PUBLIC {label}", f"{label}:"))
            for offset in range(0, len(data), 24):
                values = ",".join(str(value) for value in data[offset:offset+24])
                lines.append(f"    defb {values}")
            lines.extend((f"PUBLIC {label}_end", f"{label}_end:"))
        bank.write_text("\n".join(lines) + "\n")
        return
    lines = [
        "#include <stdint.h>",
        "#pragma bank 6",
        '#include "vdp_burst.h"',
    ]
    for name in ("patterns", "colors"):
        data = read(assets / f"postmap_{name}.bin", size)
        lines += array(f"postmap_{name}", data)
    lines += array("postmap_pnt", bytes(tile + 110 for tile in pnt))
    lines += [
        "static void upload_postmap_section(uint32_t base, const uint8_t *src) {",
        " uint16_t off;",
        " /* The sprite/terrain display is blank during setup, and bank 6",
        "  * remains mapped throughout the fixed-bank VDP writes. */",
        f" for(off=0;off+128U<={size}U;off+=128U)",
        "  sms2msx_vdp_upload_ram_atomic(base+off,src+off,128);",
        *([f" sms2msx_vdp_upload_ram_atomic(base+off,src+off,{size % 128});"]
          if size % 128 else []),
        "}",
        "void pl_postmap_upload_gfx(void) {",
        " uint32_t base;",
        " for(base=0x2370UL;base<0x4000UL;base+=0x800UL) {",
        "  upload_postmap_section(base,postmap_patterns);",
        "  upload_postmap_section(base+0x4000UL,postmap_colors);",
        " }",
        "}",
        "void pl_postmap_stage_row(uint16_t row, uint8_t *dst) {",
        " uint8_t i;",
        " if(row>=110U && row<124U) {",
        "  const uint8_t *src=postmap_pnt+(row-110U)*32U;",
        "  for(i=0;i<32;++i) dst[i]=src[i];",
        " } else {",
        "  for(i=0;i<32;++i) dst[i]=110U;",
        " }",
        "}",
    ]
    bank.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assets", type=Path, required=True)
    parser.add_argument("--bank", type=Path, required=True)
    args = parser.parse_args()
    build(args.assets, args.bank)
