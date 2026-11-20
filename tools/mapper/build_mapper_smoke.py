#!/usr/bin/env python3
"""Assemble independent 128 KiB ASCII8 and ASCII16 hardware mapper probes.

Only first 8 KiB contains executable bootstrap; all 16 physical 8 KiB
segments have distinctive bytes at +0x1000. The bootstrap selects every bank
and writes byte-level readbacks to RAM for emulator verification.
"""
import argparse
import hashlib
import subprocess
from pathlib import Path

SEGMENT_BYTES = 8192
TOTAL_BYTES = 131072

def build(kind: str, out: Path, z80asm: str) -> None:
    assert kind in ("ascii8", "ascii16")
    out.mkdir(parents=True, exist_ok=True)
    source = ["org 0x4000", "defb 0x41,0x42", "defw init", "defs 12,0", "init:",
              "di", "ld a,0", "ld (0xc000),a", "ld (0xc001),a", "ld (0xc002),a",
              "ld (0xc003),a", "ld (0xc004),a", "ld (0xc005),a",
              # Canonical expanded-slot-safe page 2 ENASLT from MSX.org article.
              "call 0x0138", "rrca", "rrca", "and 3", "ld c,a", "ld b,0",
              "ld hl,0xfcc1", "add hl,bc", "ld a,(hl)", "and 0x80", "or c",
              "ld c,a", "ld de,4", "add hl,de", "ld a,(hl)", "and 0x0c",
              "or c", "ld h,0x80", "call 0x0024"]
    if kind == "ascii8":
        for i in range(16):
            a, b = i, 15 - i
            source.extend([
                f"ld a,{a}", "ld (0x7000),a", f"ld a,{b}", "ld (0x7800),a",
                "ld a,(0x9000)", f"ld (0xc020+{2*i}),a", f"cp {0xa0+a}",
                f"jr z,ok_a_{i}", "ld hl,0xc002", "inc (hl)", f"ok_a_{i}:",
                "ld a,(0xb000)", f"ld (0xc020+{2*i+1}),a", f"cp {0xa0+b}",
                f"jr z,ok_b_{i}", "ld hl,0xc002", "inc (hl)", f"ok_b_{i}:",
            ])
        mapper_id, count = 8, 16
    else:
        for i in range(8):
            source.extend([
                f"ld a,{i}", "ld (0x7000),a",
                "ld a,(0x9000)", f"ld (0xc020+{2*i}),a", f"cp {0xa0+2*i}",
                f"jr z,ok_a_{i}", "ld hl,0xc002", "inc (hl)", f"ok_a_{i}:",
                "ld a,(0xb000)", f"ld (0xc020+{2*i+1}),a", f"cp {0xa0+2*i+1}",
                f"jr z,ok_b_{i}", "ld hl,0xc002", "inc (hl)", f"ok_b_{i}:",
            ])
        mapper_id, count = 16, 8
    source.extend(["ld a,0xa5", "ld (0xc000),a", "ld a,0x5a", "ld (0xc001),a",
                   f"ld a,{mapper_id}", "ld (0xc003),a", f"ld a,{count}",
                   "ld (0xc004),a", "ld a,0xd2", "ld (0xc005),a", "finished:",
                   "jp finished"])
    asm = out / f"{kind}.asm"
    asm.write_text("\n".join(source) + "\n")
    bootstrap = out / f"{kind}.bin"
    subprocess.run([z80asm, "-b", f"-o={bootstrap}", str(asm)], check=True)
    code = bootstrap.read_bytes()
    assert code[:4] == b"AB\x10@", code[:4]
    assert len(code) < SEGMENT_BYTES, len(code)
    rom = bytearray(TOTAL_BYTES)
    for seg in range(16):
        start = seg * SEGMENT_BYTES
        rom[start:start+SEGMENT_BYTES] = bytes([0x40+seg]) * SEGMENT_BYTES
        rom[start+0x1000] = 0xa0+seg
    rom[:len(code)] = code
    target = out / f"{kind}_128k.rom"
    target.write_bytes(rom)
    print(kind, "bootstrap",len(code), "rom",len(rom), "sha256",hashlib.sha256(rom).hexdigest())

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--z80asm',required=True)
    args=p.parse_args()
    for k in ('ascii8','ascii16'): build(k,args.out,args.z80asm)

if __name__=='__main__':main()
