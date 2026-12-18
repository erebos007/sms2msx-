"""Reach the second corridor using keyboard input alone."""

from check_bitmap import CAPTURE_SIZE, check_capture
from pathlib import Path
import tempfile, sys, os

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = Path(os.environ.get("GNG_VERIFY_DIR", root / "build/gng"))
for mapper in ("ASCII8",):
    for mode in ("s5",):
        name = f"gng-{mapper.lower()}-{mode}"
        with tempfile.TemporaryDirectory() as work:
            w = Path(work)
            script = w / "transition.tcl"
            script.write_text(
                "set f [open {"
                + str(w / "states")
                + "} w]\nset pages [open {"
                + str(w / "pages")
                + "} wb]\n"
                + r"""
set throttle off
proc b {a} {debug read memory $a}
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
set previous {}
set t 0
set started 0
debug set_bp 0x238 {[b 0]==195} {
 puts $f "S $t [reg A] [b 0xc06b]"; flush $f
}
debug set_bp 0xb7a9 {!$started && [b 0xe707]==9 && [b 0xc049]==90} {
 set started 1
 keymatrixdown 8 129
 after time 0.4 {keymatrixup 8 1}
 keymatrixdown 4 8
}
debug set_bp 0x1984 {[b 0]==195} {

 set z [b 0xc06b]
 set tag "$z-[b 0xe76a]"
 if {[b 0xe760] && $tag ne $previous} {
  set previous $tag
  puts -nonewline $pages [debug read_block memory 0xe761 3]
  puts -nonewline $pages [debug read_block {VDP regs} 0 3]
  puts -nonewline $pages [debug read_block VRAM [expr {32768*[b 0xe761]}] 24576]
  puts -nonewline $pages [debug read_block memory 0xe790 64]
  puts -nonewline $pages [debug read_block VRAM 129024 2048]
  puts -nonewline $pages [debug read_block VRAM 20480 10240]
 }
 if {[incr t]==1800} {
  puts $f "end $z [w 0xc306] [w 0xc061] [b 0xe748] [debug read {VDP regs} 0]"
  close $pages
  close $f
  exit
 }
 # Hold each tap for two updates so a skipped presentation can sample it.
 set jump 0
 set fire 0
 foreach tick [list $t [expr {$t-1}]] {
  if {$tick in {0 50 100 177 227 286 336 377 436 477 536 550 600 677 736 777 827 877 918 968 1000 1059 1127 1150 1209 1277 1327 1377 1409 1459 1500 1577 1600 1650}} {set jump 1}
  if {$tick in {1609 1621 1633 1645 1657 1669}} {set fire 1}
 }
 if {$jump} {keymatrixdown 4 8} else {keymatrixup 4 8}
 if {$fire} {keymatrixdown 8 1} else {keymatrixup 8 1}
}
after time 55 {close $f; close $pages; exit}
"""
            )
            rom = out / (name + ".rom")
            run_openmsx(w, rom, script, mapper)
            rows = (w / "states").read_text().splitlines()
            raw = (w / "pages").read_bytes()
            size = CAPTURE_SIZE
            print(name, rows, len(raw) // size, flush=True)
            assert [int(r.split()[2]) for r in rows[:-1]] == [0, 2, 3, 4]
            assert rows[-2] == "S 1678 4 1"
            _, zone, x, y, miss, vdp = rows[-1].split()
            assert (zone, y, miss, vdp) == (
                "1",
                "2880",
                "0",
                "6" if mode == "s5" else "4",
            ) and int(x) == 2510
            assert len(raw) % size == 0
            cart = rom.read_bytes()
            origins = []
            for pos in range(0, len(raw), size):
                block = raw[pos : pos + size]
                origin = int.from_bytes(block[1:3], "little")
                origins.append(origin)
                check_capture(cart, block, bitmap_pairs=os.environ.get("GNG_BITMAP_PAIR") == "1")
            if mode == "s5":
                assert len(origins) == 117 and 2312 in origins and max(origins) > 2312
            else:
                assert not origins
