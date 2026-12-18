"""Measure title, HUD and effective horizontal travel without taking screenshots."""

from collections import Counter
from pathlib import Path
import struct
import sys
import tempfile

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

rom = root / "build/gng/gng-ascii8-s5.rom"


def check_title(vram):
    """Optional independent reference from SMS Plus GX, title with default scores."""
    bank = rom.read_bytes()[30 * 16384 : 31 * 16384]
    different = Counter()
    for i, pointer in enumerate(struct.unpack_from("<768H", bank, 512)):
        # BAB3 alternates the prompt. Test this row during replay instead.
        if i // 32 == 16:
            continue
        tile, flags = vram[0x3800 + i * 2 : 0x3802 + i * 2]
        offset = (tile + 256 * (flags & 1)) * 32
        assert 0x8800 <= pointer <= 0xBFE0
        for j in range(64):
            x = j % 8 if flags & 2 else 7 - j % 8
            y = 7 - j // 8 if flags & 4 else j // 8
            value = sum(((vram[offset + 4 * y + p] >> x) & 1) << p for p in range(4))
            if not flags & 8:
                value = {0: 0, 1: 0, 14: 14, 15: 13}[value]
            packed = bank[pointer - 32768 + j // 2]
            actual = packed & 15 if j % 2 else packed >> 4
            if value != actual:
                different[i // 32, value, actual] += 1
    print("Title index differences", different)
    assert different == {(6, 13, 2): 20}


def check_round(source, page, palette):
    assert len(page) == 24576
    differences = Counter()
    for y in range(192):
        for x in range(256):
            pos = 0x3800 + 64 * (y // 8) + 2 * (x // 8)
            tile, flags = source[pos : pos + 2]
            row = y % 8 if not flags & 4 else 7 - y % 8
            bit = 7 - x % 8 if not flags & 2 else x % 8
            start = 32 * (tile + 256 * (flags & 1)) + 4 * row
            sms = sum(((source[start + k] >> bit) & 1) << k for k in range(4))
            col = source[16384 + sms + 2 * (flags & 8)]
            rgb = (0, 2, 5, 7)
            expected = bytes(
                [16 * rgb[col & 3] + rgb[(col >> 4) & 3], rgb[(col >> 2) & 3]]
            )
            msx = page[128 * y + x // 2] >> (0 if x & 1 else 4) & 15
            if palette[msx * 2 : msx * 2 + 2] != expected:
                differences[y // 8, x // 8, sms, msx] += 1
    print(
        "Round colour differences",
        sum(differences.values()),
        differences.most_common(5),
    )
    assert not differences


if len(sys.argv) >= 2:
    check_title(Path(sys.argv[1]).read_bytes())


with tempfile.TemporaryDirectory() as tmp:
    w = Path(tmp)
    script = w / "capture.tcl"
    script.write_text(f"set w {{{w}}}\n" + r"""
set maxframeskip 0
set minframeskip 0
set throttle off
set f [open "$w/frames" w]
proc b {a} {debug read memory $a}
proc sample {} {
 global f
 if {[b 0xe784]==1 && [debug read {VDP regs} 2]==95} {
   set ink [binary encode hex [debug read_block {VDP palette} 0 32]]
   set prompt [binary encode hex [debug read_block VRAM 81920 1024]]
   puts $f "T [b 0xc049] $ink $prompt"
 }
 if {[b 0xe760]==1} {
   set x [expr {[b 0xe762]+256*[b 0xe763]}]
   set shift [expr {(([debug read {VDP regs} 18]+8)%16)-8}]
   # IDs 56..59 now belong to Arthur overlays. Read both bitmap strips
   # on the page actually selected by R2, including mid-swap samples.
   set base [expr {32768*(([debug read {VDP regs} 2]>>5)&3)}]
   set payload ""
   foreach {y dx} {1 8 65 120} {
     for {set r 0} {$r<16} {incr r} {
       append payload [binary encode hex [debug read_block VRAM [expr {$base+128*($r+$y)+$dx}] 4]]
     }
   }
   puts $f "G $x $shift $payload"
 }
 after frame sample
}
after time 10 {
 set page [open "$w/round" wb]
 puts -nonewline $page [debug read_block VRAM 65536 24576]
 puts -nonewline $page [debug read_block {VDP palette} 0 32]
 close $page
}
after time 4 sample
after time 7.6 {keymatrixdown 8 129}
after time 8.0 {keymatrixup 8 1}
after time 21 {close $f; exit}
""")
    run_openmsx(w, rom, script, "ASCII8")
    if len(sys.argv) >= 3:
        capture = (w / "round").read_bytes()
        check_round(Path(sys.argv[2]).read_bytes(), capture[:-32], capture[-32:])
    palettes = set()
    prompts = set()
    positions = []
    hearts = []
    gauge = 0
    for row in (w / "frames").read_text().splitlines():
        kind, x, r, payload = row.split()
        if kind == "T":
            if 10 < int(x) < 170:
                palettes.add(r)
                prompts.add(any(bytes.fromhex(payload)))
            continue
        shift = int(r)
        positions.append(int(x) + shift)
        hud = bytes.fromhex(payload)
        if hud[:64].hex().count("b") >= 20:
            gauge += 1
        if hud[64:].hex().count("d") >= 8:
            hearts.append(240 - shift)
    travel = Counter(b - a for a, b in zip(positions, positions[1:]))
    print(len(palettes), prompts, len(hearts), gauge, travel)
    assert len(palettes) > 1 and prompts == {True, False}
    assert len(positions) > 400 and max(positions) - min(positions) >= 64
    assert max(map(abs, travel)) <= 2
    assert gauge > 100 and len(hearts) > 100 and all(0 <= x <= 248 for x in hearts)
