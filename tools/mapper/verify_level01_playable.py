#!/usr/bin/env python3
"""Independent RAM trace checks for the interactive Level 1 preview.

The test distinguishes actual input / motion from simple boot and display.
Captures are produced under openMSX by capture_penguin_playable.tcl and
capture_penguin_jump.tcl; no GitHub Action is required.
"""
import argparse
from pathlib import Path

def sample(directory, stem):
    b = (directory / f'{stem}.bin').read_bytes()
    assert len(b) >= 16 and b[0] == 0xC7, (directory, stem, b.hex())
    return dict(x=b[1], y=b[2], scroll=b[3] + 256*b[4],
                stick=b[5], trigger=b[6], frame=b[7]+256*b[8],
                grounded=b[9], overruns=b[10]+256*b[11],
                camera_row=b[12], failures=b[13],
                row_uploads=b[14], sprites=b[15])

def main():
    p = argparse.ArgumentParser()
    p.add_argument('capture', type=Path)
    a = p.parse_args()
    d = a.capture
    base, held, released = (sample(d, k) for k in ('base','held','released'))
    before, rising, settling = (sample(d, k) for k in ('before','rising','settling'))
    assert base['x'] == 176 and base['y'] == 96 and base['grounded'] == 1, base
    assert held['stick'] == 3 and held['x'] > base['x'] + 8, (base,held)
    assert released['stick'] == 0 and released['frame'] > held['frame'], (held,released)
    assert released['scroll'] > base['scroll'], (base,released)
    assert before['grounded'] == 1 and rising['trigger'] != 0, (before,rising)
    assert rising['y'] < before['y'] and rising['grounded'] == 0, (before,rising)
    assert settling['y'] == before['y'] and settling['grounded'] == 1, (before,settling)
    assert all(x['failures'] == 0 for x in (base,held,released,before,rising,settling))
    assert all(x['overruns'] == 0 for x in (base,held,released,before,rising,settling)), (base,held,released)
    assert all(x['sprites'] == 1 for x in (base,held,released,before,rising,settling))
    print('PASS',d,'right',base['x'],'->',held['x'],
          'jump',before['y'],'->',rising['y'],'->',settling['y'],
          'scroll',base['scroll'],'->',released['scroll'],
          'VBlank overruns 0')

if __name__=='__main__': main()
