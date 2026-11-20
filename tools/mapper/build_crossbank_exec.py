#!/usr/bin/env python3
"""Deterministic 128 KiB ASCII8/ASCII16 Z80 cross-bank CALL+RET probe.

A tiny hand-encoded Z80 bootstrap occupies physical bank 0 and uses BIOS
RSLREG/EXPTBL/SLTTBL/ENASLT to map cartridge CPU page 2. The routine at
offset +0x1000 in every physical 8 KiB segment returns its unique signature.
No z88dk C banked-linker claim is made: this is raw Z80 code execution.
"""
from pathlib import Path
import hashlib
import argparse

cli = argparse.ArgumentParser()
cli.add_argument("--out", type=Path, required=True)
out = cli.parse_args().out
out.mkdir(parents=True, exist_ok=True)

for kind in ("ascii8", "ascii16"):
    bootstrap = bytearray(0x2000)
    bootstrap[:4] = bytes((0x41, 0x42, 0x10, 0x40))
    pc = 0x10

    def emit(*opcodes):
        global pc
        bootstrap[pc:pc + len(opcodes)] = bytes(opcodes)
        pc += len(opcodes)

    def lda(value):
        emit(0x3E, value)

    def store(addr):
        emit(0x32, addr & 0xFF, addr >> 8)

    def load(addr):
        emit(0x3A, addr & 0xFF, addr >> 8)

    def call(addr):
        emit(0xCD, addr & 0xFF, addr >> 8)

    def compare(expected):
        emit(0xFE, expected, 0x28, 0x04)  # CP imm; JR Z +4
        emit(0x21, 0x02, 0xC0, 0x34)      # INC (0xC002) on mismatch

    emit(0xF3)  # DI; this diagnostic is intentionally interrupt-free
    # Source-equivalent to the proven MSX slot bootstrap:
    # RSLREG(0138), EXPTBL[FCC1], SLTTBL[FCC5], ENASLT(0024).
    emit(0xCD, 0x38, 0x01, 0x0F, 0x0F, 0xE6, 0x03,
         0x4F, 0x06, 0x00, 0x21, 0xC1, 0xFC, 0x09,
         0x7E, 0xE6, 0x80, 0xB1, 0x4F, 0x11, 0x04, 0x00,
         0x19, 0x7E, 0xE6, 0x0C, 0xB1, 0x26, 0x80, 0xCD, 0x24, 0x00)
    lda(0)
    store(0xC002)
    if kind == "ascii8":
        for i in range(16):
            a, b = i, 15 - i
            lda(a); store(0x7000)
            lda(b); store(0x7800)
            call(0x9000); store(0xC020 + 2 * i); compare(0xA0 + a)
            call(0xB000); store(0xC021 + 2 * i); compare(0xA0 + b)
            load(0x9003); compare(0xA0 + a)
            load(0xB003); compare(0xA0 + b)
    else:
        for i in range(8):
            lda(i); store(0x7000)
            call(0x9000); store(0xC020 + 2 * i); compare(0xA0 + 2 * i)
            call(0xB000); store(0xC021 + 2 * i); compare(0xA1 + 2 * i)
            load(0x9003); compare(0xA0 + 2 * i)
            load(0xB003); compare(0xA1 + 2 * i)
    lda(0xA5); store(0xC000)
    lda(0x5A); store(0xC001)
    lda(8 if kind == "ascii8" else 16); store(0xC003)
    lda(0xD3); store(0xC004)
    loop = 0x4000 + pc
    emit(0xC3, loop & 0xFF, loop >> 8)
    assert pc < 0x1000, (kind, pc)

    rom = bytearray([0xFF] * 131072)
    for segment in range(16):
        offset = segment * 0x2000 + 0x1000
        # LD A,segment_tag; RET; raw data segment_tag
        rom[offset:offset + 4] = bytes((0x3E, 0xA0 + segment,
                                        0xC9, 0xA0 + segment))
    # Copy ONLY the assembled bootstrap. Do not zero bank-resident routines.
    rom[:pc] = bootstrap[:pc]
    dest = out / f"{kind}_crossbank.rom"
    dest.write_bytes(rom)
    print(kind, f"bootstrap={pc-0x10}", f"sha256={hashlib.sha256(rom).hexdigest()}")
