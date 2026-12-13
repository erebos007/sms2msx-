"""Compare the original player and actor records, without injecting game state."""

from pathlib import Path
import tempfile, sys

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root / "tests/framework"))
from openmsx_session import run_openmsx

out = root / "build/gng"
stride = 1 + 0x480
for start, delay in [(0, 0), (130, 90)]:
    reference = (out / f"ref-{start}.bin").read_bytes()
    for mapper in ("ASCII16", "ASCII8"):
        for mode in ("s5", "s4"):
            name = f"gng-{mapper.lower()}-{mode}"
            result = out / f"{name}-{start}.bin"
            with tempfile.TemporaryDirectory() as work:
                script = Path(work) / "actors.tcl"
                script.write_text(
                    "set delay "
                    + str(delay)
                    + "\nset f [open {"
                    + str(result)
                    + "} wb]\n"
                    + r"""
set throttle off
set started 0
set ticks 0
debug set_bp 0xb7a9 {!$started && [debug read memory 0xe707]==9 && [debug read memory 0xc049]==$delay} {
 set started 1
 keymatrixdown 8 129
 after time 0.4 {keymatrixup 8 1}
}
debug set_bp 0x1984 {$started && [debug read memory 0]==195} {
 puts -nonewline $f [debug read_block memory 0xc049 1]
 puts -nonewline $f [debug read_block memory 0xc300 1152]
 if {[incr ticks]==300} {close $f; exit}
}
after time 22 {close $f; exit}
"""
                )
                run_openmsx(Path(work), out / (name + ".rom"), script, mapper)
            data = result.read_bytes()
            assert len(data) == 300 * stride and len(reference) >= len(data), len(data)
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
