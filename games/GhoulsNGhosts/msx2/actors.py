"""Compare the original player and actor records, with optional injected pad stream."""

from pathlib import Path
from check_bitmap import check_page
import tempfile, sys

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
stride = 1 + 0x480
cases = [("actions", 90)] if "--actions" in sys.argv else [(0, 0), (130, 90)]
if "--route" in sys.argv:
    cases = [("route", 90)]
if "--ladder" in sys.argv:
    cases = [("second", 90)]
for start, delay in cases:
    count = {"actions": 600, "route": 1800, "second": 1800}.get(start, 300)
    pad = (out / f"{start}.pad").read_bytes() if isinstance(start, str) else b""
    assert len(pad) == (count if isinstance(start, str) else 0)
    reference = (out / f"ref-{start}.bin").read_bytes()
    for mapper in ("ASCII8",):
        for mode in ("s5",):
            name = f"gng-{mapper.lower()}-{mode}"
            result = out / f"{name}-{start}.bin"
            with tempfile.TemporaryDirectory() as work:
                pages = Path(work) / "pages.bin"
                script = Path(work) / "actors.tcl"
                script.write_text(
                    f"set contacts [open {{{Path(work)/'contacts'}}} w]\n"
                    f"set pages [open {{{pages}}} wb]\nset count {count}\nset pad {{{pad.hex()}}}\nset delay "
                    + str(delay)
                    + "\nset f [open {"
                    + str(result)
                    + "} wb]\n"
                    + r"""
set throttle off
set started 0
set ticks 0
set previous -1
set prev 8
debug set_bp 0xb7a9 {!$started && [debug read memory 0xe707]==9 && [debug read memory 0xc049]==$delay} {
 set started 1
 keymatrixdown 8 129
 after time 0.4 {keymatrixup 8 1}
}
if {$count==1800} {
 foreach addr {0x2f5f 0x2f67 0x2f72 0x2f7a} {
  debug set_bp $addr {$ticks>0 && ([reg PC]==0x2f7a || !([reg F]&1))} {
   puts $contacts "CONTACT $ticks [reg PC] [reg IX] [expr {[reg F]&1}]"
  }
 }
}
debug set_bp 0x1984 {$started && [debug read memory 0]==195} {
 if {$pad ne ""} {
  set held [scan [string range $pad [expr {2*$ticks}] [expr {2*$ticks+1}]] %x]
  debug write memory 0xc12f $held
  debug write memory 0xc130 [expr {$held & ~$prev}]
  set prev $held
 }
 if {[debug read memory 0xe760] && [debug read memory 0xe76a]!=$previous} {
  set previous [debug read memory 0xe76a]
  set page [debug read memory 0xe761]
  puts -nonewline $pages [debug read_block memory 0xe761 3]
  puts -nonewline $pages [debug read_block {VDP regs} 0 3]
  puts -nonewline $pages [debug read_block VRAM [expr {32768*$page}] 24576]
 puts -nonewline $pages [debug read_block memory 0xe790 64]
 puts -nonewline $pages [debug read_block VRAM 129024 2048]
 }
 puts -nonewline $f [debug read_block memory 0xc049 1]
 puts -nonewline $f [debug read_block memory 0xc300 1152]
 if {[incr ticks]==$count} {close $contacts; close $pages; close $f; exit}
}
after time 115 {close $contacts; close $pages; close $f; exit}
"""
                )
                run_openmsx(Path(work), out / (name + ".rom"), script, mapper)
                if start == "route":
                    contacts = (Path(work) / "contacts").read_text().splitlines()
                    with (out / "ref-route.log").open() as source:
                        expected = [
                            r.strip()
                            for r in source
                            if r.startswith("CONTACT ") and int(r.split()[1]) < count
                        ]
                    print(
                        name,
                        "contacts",
                        len(contacts),
                        len(expected),
                        "hits",
                        sum(r.endswith(" 1") for r in contacts),
                        flush=True,
                    )
                    (out / (name + ".contacts")).write_text("\n".join(contacts) + "\n")
                    assert contacts and contacts == expected, (
                        contacts[:2],
                        expected[:2],
                    )
                raw = pages.read_bytes()
                if mode == "s5":
                    cart = (out / (name + ".rom")).read_bytes()
                    assert len(raw) % 26694 == 0
                    positions = []
                    opened = set()
                    for i in range(0, len(raw), 26694):
                        x = int.from_bytes(raw[i + 1 : i + 3], "little")
                        # Undo only the blits actually recorded by the V9938 worker.
                        pixels = bytearray(raw[i+6:i+24582])
                        state = raw[i+24582:i+24646]
                        backup = raw[i+24646:i+26694]
                        assert state[0] <= 16
                        for j in reversed(range(state[0])):
                            dx,dy=state[32+2*j:34+2*j]
                            for y in range(16):
                                at=(dy+y)*128+dx//2
                                src=y*128+8*j
                                pixels[at:at+5]=backup[src:src+5]
                        chest = check_page(
                            cart, x, raw[i], raw[i + 3 : i + 6], pixels
                        )
                        if chest and chest[1] and x <= chest[0]:
                            opened.add(chest[0])
                        positions.append(x)
                    if start == "route":
                        assert opened == {608, 1648}, opened
                    assert len(positions) > 1 and max(positions) >= (256 if pad else 40)
                    print(
                        name,
                        len(positions),
                        "pages OK, max X",
                        max(positions),
                        flush=True,
                    )
            data = result.read_bytes()
            assert len(data) == count * stride and len(reference) >= len(data), len(
                data
            )
            mismatch = next(
                (k for k, (a, b) in enumerate(zip(data, reference)) if a != b), None
            )
            print(
                name,
                delay,
                reference[0],
                data[0],
                (divmod(mismatch, stride) if mismatch is not None else "OK"),
                flush=True,
            )
            if mismatch is not None:
                tick, j = divmod(mismatch, stride)
                addr = 0xC049 if j == 0 else 0xC300 + j - 1
                raise AssertionError(
                    f"{name} tick {tick+1} {addr:04X}: SMS {reference[mismatch]:02X}, MSX {data[mismatch]:02X}"
                )
