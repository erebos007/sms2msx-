"""Check real charge publications against the selected ROM sprite record.
Only magic selection is injected; charge and release are keyboard events.
"""
import sys
import tempfile
from pathlib import Path
ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / 'tests/framework'))
from openmsx_session import run_openmsx
from test_spell_effect_cells import SCRIPT

CAPTURE = SCRIPT.replace('set pending 1\n', '''set pending 1
 set charge [b 0xc048]
 set pose [b 0xc317]
 set state [b 0xc031]
 set flash [expr {$charge>=63 && $state==0 && [b 0xc2d6]==63 && [b 0xc2d7]==63}]
''').replace('puts $f [list $tick [b 0xc048] [b 0xc317] [b 0xe78d] $dx $dy $raw $source $inks', 'puts $f [list $tick $charge $pose $state $flash [b 0xe78d] [binary encode hex [debug read_block {VDP palette} 0 32]]')


def audit(lines, rom):
    seen = {0: 0, 1: 0}
    palettes = set()
    for line in lines:
        t, charge, pose, state, flash, cached, pal, sat, sct, patterns = line.split()
        charge, pose, state, flash, cached = map(int, (charge, pose, state, flash, cached))
        n = pose & 127
        if charge < 63 or state or not (n < 22 or n == 81):
            continue
        expected = pose + (82 if n < 22 else 23) if flash else pose
        assert cached == expected, (t, charge, pose, flash, cached, expected)
        off = 0x80800 + 4 * expected
        bank, lo, hi, cells = rom[off:off+4]
        start = bank * 8192 + (hi-160)*256 + lo
        count = rom[start+1]
        assert bank and count and cells
        p = start+2+2*count
        assert bytes.fromhex(patterns)[:32*count] == rom[p:p+32*count], (t, 'patterns')
        assert bytes.fromhex(sct)[:16*count] == rom[p+32*count:p+48*count], (t, 'SCT')
        palettes.add(pal)
        seen[flash] += 1
    assert min(seen.values()) >= 2, seen
    assert len(palettes) == 1, 'shared palette changed during charge'
    print(f'PASS: {seen[0]} normal and {seen[1]} flash publications; exact pattern/SCT, common palette unchanged')


if __name__ == '__main__':
    path = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT / 'build/gng/gng-ascii8-s5.rom'
    with tempfile.TemporaryDirectory() as name:
        work = Path(name)
        script = work / 'charge.tcl'
        script.write_text(CAPTURE.replace('open trace', f'open {{{work}/trace}}'))
        run_openmsx(work, path, script, 'ASCII8')
        data = (work/'trace').read_text()
        if len(sys.argv)>2:
            Path(sys.argv[2]).write_text(data)
        audit(data.splitlines(), path.read_bytes())
