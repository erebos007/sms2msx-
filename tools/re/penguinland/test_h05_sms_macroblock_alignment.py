#!/usr/bin/env python3
"""Test Z80 low-byte mask BC against SMS 32x32 name-table geometry.
Pure geometry verification; not a ROM, VRAM, or emulator gameplay test.
"""
from collections import defaultdict

NAME_BASE = 0x3800
WIDTH = 32
ROWS = 32

def name_addr(col: int, row: int) -> int:
    assert 0 <= col < WIDTH and 0 <= row < ROWS
    return NAME_BASE + 64 * row + 2 * col

def c2a3_target(hl: int) -> int:
    """1555..155B: LD A,L; AND BCh; LD L,A; LD (C2A3),HL."""
    return (hl & 0xFF00) | ((hl & 0xFF) & 0xBC)

def verify() -> None:
    groups = defaultdict(set)
    for row in range(ROWS):
        for col in range(WIDTH):
            src = name_addr(col, row)
            actual = c2a3_target(src)
            expected = name_addr(col & ~1, row & ~1)
            assert actual == expected, (col, row, hex(actual), hex(expected))
            groups[actual].add((col,row))
            assert (actual & 0x3F) <= 60
            assert NAME_BASE <= actual < 0x4000
            assert actual + 0x40 + 3 < 0x4000
    assert len(groups) == 16 * 16
    assert all(len(cells) == 4 for cells in groups.values())
    assert groups[name_addr(0,0)] == {(0,0),(1,0),(0,1),(1,1)}
    assert groups[name_addr(30,30)] == {(30,30),(31,30),(30,31),(31,31)}
    for row in range(0,ROWS,2):
        for col in range(0,WIDTH,2):
            base=name_addr(col,row)
            assert {name_addr(col,row),name_addr(col+1,row),name_addr(col,row+1),name_addr(col+1,row+1)} == {base,base+2,base+64,base+66}
    print('PASS: 1024 name words collapse to 256 distinct 2x2 macroblock bases')

if __name__ == '__main__':
    verify()
