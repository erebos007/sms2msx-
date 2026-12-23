"""Inject chest impact flags and verify all three states on the displayed page."""

from pathlib import Path
import tempfile, sys

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

rom = root / "build/gng/gng-ascii8-s5.rom"
with tempfile.TemporaryDirectory() as work:
    w = Path(work)
    script = w / "chest.tcl"
    script.write_text(f'set f [open {{{w/"pixels"}}} w]\n' + r"""
set throttle off
set t 0
set started 0
proc b {a} {debug read memory $a}
debug set_bp 0xb7a9 {!$started && [b 0xe707]==9 && [b 0xc049]==90} {
 set started 1
 keymatrixdown 8 129
 after time 0.4 {keymatrixup 8 1}
 keymatrixdown 4 8
}
debug set_bp 0x559e {$t>=506 && $t<540} {
 set a [expr {[reg IX]+1}]
 debug write memory $a [expr {[b $a]|64}]
}
debug set_bp 0x1984 {[b 0]==195} {
 if {$t>=502} {
  set x [expr {608-[b 0xe762]-256*[b 0xe763]}]
  set pixels ""
  for {set y 112} {$y<128} {incr y} {
   append pixels [binary encode hex [debug read_block VRAM [expr {32768*[b 0xe761]+128*$y+$x/2}] 8]]
  }
  puts $f "$t $pixels"
 }
 if {$t==488} {keymatrixup 8 128}
 if {[incr t]==551} {close $f; exit}
 set jump 0
 foreach tick [list $t [expr {$t-1}]] {
  if {$tick in {0 50 100 177 227 286 336 377 436 477 536 550}} {set jump 1}
 }
 if {$jump} {keymatrixdown 4 8} else {keymatrixup 4 8}
}
after time 30 {close $f; exit}
""")
    run_openmsx(w, rom, script, "ASCII8")
    frames = {
        int(t): bytes.fromhex(v)
        for t, v in (line.split() for line in (w / "pixels").read_text().splitlines())
    }
    start = 17 * 16384 + 0x1F00
    tiles = rom.read_bytes()[start : start + 256]
    assert frames[505] == tiles[:128] and frames[512] == tiles[128:]
    assert frames[505] != frames[512] and any(frames[512])
    assert all(frames[i] == bytes(128) for i in range(516, 551))
    print("Closed, open, then clear for 35 updates")
