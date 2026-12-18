"""GNG fire aftermath: source SAT cells 20/22 must survive pose composition.

Select fire in RAM; hold/release using the keyboard. No SAT or pose injection.
Requires the built ASCII8 game cartridge and the activated DevEnv.
"""
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'tests/framework'))
from openmsx_session import run_openmsx

SCRIPT = r'''
set throttle off
set renderer none
set tick 0
set pending 0
set f [open trace w]
proc b {a} {debug read memory $a}
debug set_bp 0x1984 {[b 0]==195} {
 incr tick
 if {$tick==1} {keymatrixup 8 128}
 if {$tick==8} {debug write memory 0xc045 0; keymatrixdown 8 1}
 if {$tick==94} {keymatrixup 8 1}
 if {$tick==115} {close $f; exit}
}
set sprite_entry 0x8400
if {[info exists ::env(GNG_SPRITE_BURSTS)] || [info exists ::env(GNG_SOURCE_CACHE)]} {set sprite_entry 0x8000}
debug set_bp $sprite_entry {$tick>0 && [b 0xe760] && ($sprite_entry==0x8400 || ([b 0xe707]==32 && [b $sprite_entry]==0x3a && [b [expr {$sprite_entry+1}]]==0x60))} {
 set pending 1
 set raw [binary encode hex [debug read_block memory 0xc200 192]]
 set dx [expr {[b 0xe777]-8}]
 set dy [expr {[b 0xc03b]&7}]
 set source [binary encode hex [debug read_block VRAM 0x38a0 32]]
 set inks [binary encode hex [debug read_block memory 0xefa0 32]]
}
debug set_bp 0x3ce {$pending} {
 set pending 0
 puts $f [list $tick [b 0xc048] [b 0xc317] [b 0xe78d] $dx $dy $raw $source $inks [binary encode hex [debug read_block VRAM 0x1e00 128]] [binary encode hex [debug read_block VRAM 0x1c00 512]] [binary encode hex [debug read_block VRAM 0x4000 1024]]]
}
after time 6.2 {keymatrixdown 8 129}
after time 6.6 {keymatrixup 8 1}
after time 25 {close $f; exit}
'''


def entries(raw, stride, stop):
    for i in range(0, len(raw), stride):
        if raw[i] == stop:
            break
        yield tuple(raw[i:i + stride])


def audit(lines):
    frames = cells = peak = 0
    for line in lines:
        t, charge, pose, cached, dx, dy, *data = line.split()
        if pose != '0' or int(t) < 95:
            continue
        raw, source, inks, sat, sct, patterns = map(bytes.fromhex, data)
        sms = list(entries(raw, 3, 208))
        # The standing pose contains four original 8x16 cells. The fire
        # aftermath appends eight separate cells using the same low ID range.
        if [k for y, x, k in sms] != [6, 4, 2, 0] + [22, 20] * 4:
            continue
        assert cached == pose
        attrs = list(entries(sat, 4, 216))
        assert len(attrs) >= 8, (t, 'missing spell-effect SAT cells', len(attrs))
        start = len(attrs) - 8
        for i, (y, x, k) in enumerate(sms[4:], start):
            sy, sx, pattern, _ = attrs[i]
            assert (sy, sx) == ((y + int(dy)) & 255, (x + int(dx)) & 255), (t, i)
            pos = (k - 20) * 8
            mask = patterns[pattern * 8:pattern * 8 + 32]
            colour = sct[i * 16:i * 16 + 16]
            assert mask == source[pos:pos + 16] + bytes(16), (t, i, 'mask')
            assert colour == bytes(v & 15 for v in inks[pos:pos + 16]), (t, i, 'SCT')
            assert any(m and c for m, c in zip(mask, colour)), (t, i, 'empty effect')
        # Count all SAT entries, including zero-mask rows (conservative).
        active = max(sum((line_y - (y + 1)) % 256 < 16 for y, _, _, _ in attrs)
                     for line_y in range(192))
        assert active <= 8, (t, active)
        peak = max(peak, active)
        frames += 1
        cells += 8
    assert frames >= 3, ('fire aftermath not reached', frames)
    print(f'PASS: {frames} fire aftermath frames; {cells} effect cells; peak {peak}/8 sprites per scanline')


if __name__ == '__main__':
    rom = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / 'build/gng/gng-ascii8-s5.rom'
    with tempfile.TemporaryDirectory() as name:
        work = Path(name)
        script = work / 'charge.tcl'
        script.write_text(SCRIPT.replace('open trace', f'open {{{work}/trace}}'))
        run_openmsx(work, rom, script, 'ASCII8')
        audit((work / 'trace').read_text().splitlines())
