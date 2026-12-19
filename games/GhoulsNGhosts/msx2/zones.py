"""Contrôle injecté au même PC que tests/trace.patch de SMS Plus GX."""

from pathlib import Path
import sys, tempfile, os, shutil

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx
from check_wide import check_view

out = Path(os.environ.get("GNG_VERIFY_DIR", root / "build/gng"))
mapper = sys.argv[2] if len(sys.argv) > 2 else "ASCII16"
suffix = sys.argv[3] if len(sys.argv) > 3 else ""
assert suffix in ("", "-s4", "-s5")
folder = out / ("zones-" + mapper + suffix)
folder.mkdir(exist_ok=True)
wide = mapper == "ASCII8" and suffix == "-s5"
all_scroll = "--all-scroll" in sys.argv
jumps = "--jumps" in sys.argv
scroll = "--scroll" in sys.argv or all_scroll or jumps
assert wide or not scroll
# Stop on RET after R#2 publication. At the SAT hook the next column may
# already be dirty and will only be drawn at the next presentation.
publish = 0
if wide:
    line = next(
        r for r in (out / "wide.map").read_text().splitlines() if r.startswith("set14 ")
    )
    publish = int(line.split("$")[1].split()[0], 16) - 1
    assert (out / "wide.bin").read_bytes()[publish - 0x8000] == 0xC9
selection = next((int(arg.split('=')[1]) for arg in sys.argv if arg.startswith('--zone=')), None)
for zone in ((selection,) if selection is not None else range(2,22) if all_scroll else (3,6,12,20) if scroll else range(22)):
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        tcl = w / "zone.tcl"
        tcl.write_text(
            f"set w {{{w}}}\nset zone {zone}\nset publish {publish}\nset scroll {int(scroll)}\nset jumps {int(jumps)}\n"
            + r"""
set throttle off
set once 0
set dumped 0
debug set_bp 0x4414 {(!$once) && ([debug read memory 0] == 195)} {
 set once 1
 debug write memory 0xc06b $zone
}
debug set_bp 0x448d {$once && !$dumped} {
 set dumped 1
 set f [open "$w/ram" wb]
 puts -nonewline $f [debug read_block memory 0xd500 2304]
 puts -nonewline $f [debug read_block memory 0xc2c0 32]
 close $f
}
after time 6.2 {keymatrixdown 8 1}
after time 6.6 {keymatrixup 8 1}

set views 0
set last -1
set snapshot {}
set queue_snapshot {}
set pause_trigger 0
set overflow_trigger 0
proc wait_for_resume {} {
 if {[debug read memory 0xc13f]&128} {
  after time 0.05 wait_for_resume
 } else {
  keymatrixup 4 32
  if {[info exists ::timing]} {puts $::timing [list resumed [machine_info time]]}
 }
}
proc press_resume {} {
 keymatrixdown 4 32
 after time 0.05 wait_for_resume
}
proc wait_for_pause {} {
 if {[debug read memory 0xc13f]&128} {
  keymatrixup 4 32
  after time 0.5 press_resume
 } else {after time 0.05 wait_for_pause}
}
if {[info exists ::env(WIDE_DEFER_ENTRY)]} {
 debug set_bp $::env(WIDE_DEFER_ENTRY) {$zone>=2 && [debug read memory 0xe707]==32 && [debug read memory 0x8001]==0x4b} {
  set snapshot [debug read_block memory 0xe000 1792]
  if {[info exists ::env(WIDE_QUEUE_DRAIN)]} {
   set queue_snapshot [debug read_block VRAM 0x8000 [expr {4*[debug read memory 0xe766]}]]
   if {[info exists timing]} {puts $timing [list queued [machine_info time] [debug read memory 0xe766]]}
  }
  if {[info exists ::env(WIDE_PAUSE_ON_DEFER)] && !$pause_trigger} {
   set pause_trigger 1
   keymatrixdown 4 32
   after time 0.05 wait_for_pause
   if {[info exists timing]} {puts $timing [list pause [machine_info time]]}
  }
  if {[info exists timing]} {puts $timing [list defer [machine_info time] [debug read memory 0xe74c] [debug read memory 0xe74d] [binary encode hex [debug read_block memory 0xe705 2]]]}
 }
}
if {[info exists ::env(WIDE_QUEUE_OVERFLOW)]} {
 debug set_bp $::env(WIDE_QUEUE_OVERFLOW) {$zone>=2 && [debug read memory 0xe707]==32 && !$overflow_trigger} {
  set overflow_trigger 1
  set x [expr {[debug read memory 0xe705]/8}]
  set y [expr {[debug read memory 0xe706]/8}]
  set rows 8
  set columns 20
  if {[info exists ::env(WIDE_DIRTY_ROWS)]} {set rows $::env(WIDE_DIRTY_ROWS)}
  if {[info exists ::env(WIDE_DIRTY_COLUMNS)]} {set columns $::env(WIDE_DIRTY_COLUMNS)}
  for {set row 0} {$row<$rows} {incr row} {
   for {set col 0} {$col<$columns} {incr col} {
    set addr [expr {0xe000+(($row+$y)%28)*64+($col+$x)%32+32}]
    debug write memory $addr [expr {[debug read memory $addr]|128}]
   }
  }
  if {[info exists timing]} {puts $timing [list overflow_test [machine_info time]]}
 }
}
if {[info exists ::env(WIDE_WINDOW_ENTRY)]} {
 debug set_bp $::env(WIDE_WINDOW_ENTRY) {$zone>=2 && [debug read memory 0xe707]==32 && [debug read memory 0x8001]==0x4b} {
  if {[info exists timing]} {puts $timing [list window [machine_info time] [debug read memory 0xe767] [debug read memory 0xe766] [debug read memory 0xe76a]]}
 }
}
if {[info exists ::env(WIDE_QUEUE_DRAIN)]} {
 debug set_bp $::env(WIDE_QUEUE_DRAIN) {$zone>=2 && [debug read memory 0xe707]==32 && [debug read memory 0x8001]==0x4b} {
  if {$queue_snapshot ne "" && $queue_snapshot ne [debug read_block VRAM 0x8000 [expr {4*[debug read memory 0xe766]}]]} {error "deferred descriptor corruption"}
  if {[info exists ::env(WIDE_QUOTA)]} {
   set cursor [debug read memory 0xe767]
   set limit [debug read memory 0xe766]
   set ce [expr {[debug read {VDP status regs} 2]&1}]
   if {$ce} {error "dirty replay while HMMM is active"}
   set remaining [expr {$limit-$cursor}]
   set chunk [expr {$remaining<$::env(WIDE_QUOTA)?$remaining:$::env(WIDE_QUOTA)}]
   if {$chunk<0} {error "invalid replay cursor"}
   if {[info exists timing]} {puts $timing [list slice [machine_info time] $cursor $chunk $ce]}
   if {$cursor+$chunk==$limit} {set queue_snapshot {}}
   if {[info exists timing]} {puts $timing [list drain [machine_info time] $chunk]}
  } else {
   set queue_snapshot {}
   if {[info exists timing]} {puts $timing [list drain [machine_info time] [debug read memory 0xe766]]}
  }
 }
 debug set_bp 0xac80 {[debug read memory 0xe707]==33 && [debug read memory 0xe74b]} {
  set snapshot {}
  set queue_snapshot {}
  if {[info exists timing]} {puts $timing [list leave [machine_info time] [expr {[debug read {VDP status regs} 2]&1}]]}
 }
}
set jump_count 0
if {$jumps} {
 set deltas {{16 0} {-24 0} {0 16} {0 -24} {24 16} {-40 -32} {120 104} {-128 -112}}
 debug set_bp 0x8000 {$views>0 && [debug read memory 0xe707]==32 && [debug read memory 0x8001]==0x4b && $jump_count<[llength $deltas]} {
  lassign [lindex $deltas $jump_count] dx dy
  debug write memory 0xc037 [expr {([debug read memory 0xe705]+$dx+256)%256}]
  debug write memory 0xc03b [expr {([debug read memory 0xe706]+$dy+224)%224}]
  incr jump_count
 }
}
if {[info exists ::env(GNG_ZONE_TIMING_DIR)]} {
 set timing [open "$::env(GNG_ZONE_TIMING_DIR)/zone$zone.tsv" w]
 set render_start -1
 proc byte {a} {debug read memory $a}
 debug set_bp 0x1984 {$dumped && [byte 0xc06b]==$zone && [byte 0]==195} {
  puts $timing [list tick [machine_info time]]
 }
 debug set_bp 0x8000 {$dumped && $zone>=2 && [byte 0xe707]==32 && [byte 0x8001]==0x4b} {
  set render_start [machine_info time]
 }
 debug set_bp $publish {$render_start>=0 && [byte 0xe707]==32 && [byte 0x8001]==0x4b} {
  puts $timing [list render [machine_info time] [expr {[machine_info time]-$render_start}]]
  set render_start -1
 }
 if {[info exists ::env(WIDE_SPRITE_DELTA)]} {
  debug set_bp $::env(WIDE_SPRITE_DELTA) {$zone>=2 && [byte 0xe707]==32 && [byte 0x8001]==0x60 && [byte 0xe74c]} {
   set dx [expr {([byte 0xc037]-[byte 0xe76d])&255}]
   set dy [expr {[byte 0xc03b]%224-[byte 0xe76e]}]
   if {$dy>112} {incr dy -224}
   if {$dy< -112} {incr dy 224}
   if {[byte 0xe777]!=$dx || [byte 0xe778]!=($dy&255)} {error "wide sprite compensation mismatch"}
   puts $timing [list delta [machine_info time] $dx $dy]
  }
 }
 if {[info exists ::env(WIDE_EXPOSED_ENTRY)]} {
  debug set_bp $::env(WIDE_EXPOSED_ENTRY) {$zone>=2 && [byte 0xe707]==32 && [byte 0x8001]==0x4b} {
   puts $timing [list edge [machine_info time] [expr {[debug read {VDP status regs} 2]&1}]]
  }
 }
 if {[info exists ::env(WIDE_FENCE_ENTRY)]} {
  debug set_bp $::env(WIDE_FENCE_ENTRY) {$zone>=2 && [byte 0xe707]==32 && [byte 0x8001]==0x4b} {
   set count 0
   set names [debug read_block memory 0xe000 1792]
   binary scan $names cu* attr
   set x [expr {[byte 0xe705]/8}]
   set y [expr {[byte 0xe706]/8}]
   for {set row 0} {$row<25} {incr row} {
    for {set col 0} {$col<32} {incr col} {
     set i [expr {(($row+$y)%28)*64+($col+$x)%32+32}]
     if {[lindex $attr $i]&128} {incr count}
    }
   }
   puts $timing [list fence [machine_info time] $count [expr {[debug read {VDP status regs} 2]&1}]]
  }
 }
}

if {$publish} {
debug set_bp $publish {[debug read memory 0xe707]==32 && [debug read memory 0x8001]==0x4b && $dumped && $zone>=2 && [debug read memory 0xe74b]==$zone && $views<24} {
 set xy [debug read_block memory 0xe705 2]
 set page [expr {([debug read {VDP regs} 2] >> 5) & 3}]
 if {$page>=2 && $page<=3 && $xy ne $last} {
  set last $xy
  set f [open "$w/view$views" wb]
  puts -nonewline $f $xy
  if {[info exists timing]} {puts $timing [list view $views [binary encode hex $xy] $page [expr {$snapshot ne ""}] [debug read memory 0xe74c] [debug read memory 0xe74d]]}
  if {$snapshot ne ""} {
   puts -nonewline $f $snapshot
   set snapshot {}
  } else {
   puts -nonewline $f [debug read_block memory 0xe000 1792]
  }
  puts -nonewline $f [debug read_block VRAM [expr {32768*$page}] 25600]
  close $f
  incr views
 }
}
}
if {$scroll} {after time 10 {keymatrixdown 8 128}}
after time [expr {$scroll ? 21 : 13}] {
 set f [open "$w/result" w]
 puts $f "[debug read memory 0xc06b] [debug read memory 0xe748] [debug read {VDP regs} 1] [debug read {VDP regs} 0]"
 close $f
 set f [open "$w/state" w]
 puts $f "[debug read memory 0xc031] [debug read memory 0xc13f] [debug read memory 0xc300] [debug read memory 0xe74b] [debug read memory 0xe78e] [debug read memory 0xe76a]"
 close $f
 if {[info exists timing]} {close $timing}
 if {$jumps} {set f [open "$w/jumps" w]; puts $f $jump_count; close $f}
 exit
}
"""
        )
        run_openmsx(w, out / ("gng-" + mapper.lower() + suffix + ".rom"), tcl, mapper)
        if wide and zone >= 2:
            cart = (out / "gng-ascii8-s5.rom").read_bytes()
            views = sorted(w.glob("view*"), key=lambda path: int(path.name[4:]))
            if os.environ.get("GNG_ZONE_CAPTURE_DIR"):
                folder=Path(os.environ["GNG_ZONE_CAPTURE_DIR"])/str(zone)
                folder.mkdir(parents=True,exist_ok=True)
                for view in views: shutil.copyfile(view,folder/view.name)
            assert views, zone
            if scroll and not all_scroll and not jumps and not os.environ.get("WIDE_PAUSE_ON_DEFER") and zone != 20:
                assert len(views) >= 4, zone
            for v in views:
                errors = check_view(cart, zone, v.read_bytes())
                assert not errors, (zone, v.name, len(errors), errors[:1])
            print(zone, len(views), "VRAM views OK", flush=True)
            if jumps:
                assert int((w / "jumps").read_text()) == 8, zone
        src = Path(sys.argv[1]) / f"{zone:02d}"
        expected = b"".join(
            (src / (name + ".bin")).read_bytes()
            for name in ["metatiles", "terrain", "palette"]
        )
        assert (w / "ram").read_bytes() == expected, zone

        result = (w / "result").read_text().strip()
        print(zone, "2336 bytes OK", result, flush=True)
        expected_mode = (
            6 if (mapper == "ASCII8" or zone in (0, 1)) and suffix == "-s5" else 4
        )
        expected_result=f"{zone} 0 {98 if mapper=='ASCII8' and suffix=='-s5' else 96} {expected_mode}"
        if result != expected_result:
            print("terminal state", (w/"state").read_text().strip(), flush=True)
        if all_scroll and wide:
            z, misses, r1, r0 = map(int,result.split())
            # Ending on a transient legacy sprite-size frame is possible
            # during the live traversal. All captured viewports remain exact.
            assert (z, misses, r0)==(zone,0,expected_mode) and r1 in (96,98), result
        else:
            assert result == expected_result, result
