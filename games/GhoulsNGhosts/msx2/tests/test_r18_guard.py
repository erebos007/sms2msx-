"""Audit actual R18 writes and page captures from r18_route.tcl.
Usage: test_r18_guard.py base.rom base_prefix candidate.rom candidate_prefix
This is a corridor-specific test, not a physical V9938 corruption test.
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from check_bitmap import check_capture, CAPTURE_SIZE


def audit(rom, prefix):
    writes = [list(map(int, row.split())) for row in Path(prefix).read_text().splitlines()]
    frames = [row.split() for row in Path(prefix+'.camera').read_text().splitlines()]
    assert writes and frames
    assert all(int(f[5]) == int(f[6]) % 16 for f in frames), 'published correction mismatch'
    assert all(int(f[7]) in (2,3) for f in frames)
    origins = [int(f[4]) for f in frames]
    shown = [x + ((int(f[5])+8)%16-8) for f,x in zip(frames,origins)]
    errors = [abs(int(f[2])-x) for f,x in zip(frames,shown)]
    steps = [b-a for a,b in zip(shown,shown[1:])]
    flips = sum(a!=b for a,b in zip(origins,origins[1:]))
    left = sum(b<a for a,b in zip(origins,origins[1:]))
    assert left > 0 and flips > left
    pages = Path(prefix+'.pages').read_bytes()
    assert len(pages) == (flips+1)*CAPTURE_SIZE
    for at in range(0,len(pages),CAPTURE_SIZE):
        check_capture(rom, pages[at:at+CAPTURE_SIZE])
    stats = dict(writes=len(writes), busy=sum(r[1] for r in writes),
                 busy_change=sum(r[1] and r[2]!=r[3] for r in writes),
                 frames=len(frames), flips=flips, left_flips=left,
                 pages=len(pages)//CAPTURE_SIZE, avg_error=round(sum(errors)/len(errors),2),
                 max_error=max(errors), repeats=steps.count(0),
                 jumps_gt2=sum(abs(s)>2 for s in steps), max_jump=max(map(abs,steps)))
    print(prefix, stats)
    return stats


if __name__ == '__main__':
    old, base, new, candidate = sys.argv[1:]
    a = audit(Path(old).read_bytes(), base)
    b = audit(Path(new).read_bytes(), candidate)
    assert a['busy_change'] > 0 and b['busy'] == 0
    assert a['flips'] == b['flips'] and a['left_flips'] == b['left_flips']
    trace = Path(base+'.trace').read_bytes()
    assert len(trace) == 800*1153 and trace == Path(candidate+'.trace').read_bytes()
    print('PASS: idle-only R18 writes, verified pages and reversals, identical simulation', len(trace))
