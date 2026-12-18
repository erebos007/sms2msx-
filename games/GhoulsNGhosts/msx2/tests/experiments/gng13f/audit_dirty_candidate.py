"""Verify narrowed and omitted HMMM geometry and final page captures."""
from collections import Counter
from pathlib import Path
import struct
import sys

from audit_dirty_overlap import bounds, read_page
from audit_snapshot import audit_route, rows


def verify_decisions(cart, prefix, allow_full_tail=False):
    counts = Counter()
    issued = []
    for row in rows(prefix, '.decisions'):
        tick, status, origin, target, cached, flag, desc = row
        origin, target, cached, flag = map(int, (origin, target, cached, flag))
        assert status == '0'
        sx, sy, dx, dy, width, height, ink, arg, op = struct.unpack('<6H3B', bytes.fromhex(desc))
        assert op == 0xd0 and sx % 16 == dx % 16 == width % 16 == 0
        assert sy % 256 == dy % 256
        shift = target-origin
        assert shift in (-16, 16)
        old_origin = 2*origin-target
        old_sx = 16 if shift == 16 else 0
        old_dx = old_sx ^ 16
        assert bool(flag) == bool(cached and cached == old_origin & 255)
        if flag:
            old, new = read_page(cart, old_origin), read_page(cart, target)
            dirty = bounds(old, new, old_dx, sy % 256, height)
            assert width == ((dirty[-1]-dirty[0]+1)*16 if dirty else 0)
            if dirty:
                assert (sx, dx) == (old_sx+16*dirty[0], old_dx+16*dirty[0])
        else:
            assert (sx, dx, width) == (old_sx, old_dx, 240)
        counts['decisions'] += 1
        counts['full_bytes'] += 120*height
        counts['actual_bytes'] += width*height//2
        counts['eligible'] += bool(flag)
        counts['empty'] += width == 0
        if width:
            issued.append([tick, str(origin), str(target), str(cached), desc])
    observed = rows(prefix, '.overlap')
    if allow_full_tail:
        # After the sticky mutation invalidation, the original scrolling
        # worker resumes; it never submits a narrowed command.
        assert observed[:len(issued)] == issued
        assert all(struct.unpack('<6H3B', bytes.fromhex(row[4]))[4] == 240
                   for row in observed[len(issued):])
        counts['post_mutation_full_stripes'] += len(observed)-len(issued)
    else:
        assert observed == issued
    assert counts['actual_bytes'] < counts['full_bytes']
    print(prefix.name, dict(counts))


def main(base, candidate, directory, profile):
    for zone in (0, 1):
        ref = directory / f'base-{zone}'
        trial = directory / f'{profile}-{zone}'
        witness = Path(str(ref) + '.trace').read_bytes()
        assert len(witness) == 800*1153 and witness == Path(str(trial) + '.trace').read_bytes()
        audit_route(base, ref)
        audit_route(candidate, trial)
        if zone == 1 or profile in ('dirtybanked', 'dirtysuffix', 'dirtyarea', 'dirtyareasuffix'):
            verify_decisions(candidate, trial, allow_full_tail=zone == 0)
        else:
            assert not rows(trial, '.decisions')


if __name__ == '__main__':
    main(Path(sys.argv[1]).read_bytes(), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]),
         sys.argv[4] if len(sys.argv)>4 else 'dirtycandidate')
