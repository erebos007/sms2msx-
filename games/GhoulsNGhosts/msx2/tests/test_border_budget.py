"""Optimistic permanent border-mask admission on captured GNG SATs.
Usage: test_border_budget.py capture.sat [...]. Geometry, not RGB occlusion.
"""
from collections import Counter
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT/'tests/framework'))
from sprite_scanline import admitted


def audit(path):
    stats = Counter()
    peaks = Counter()
    for row in path.read_text().splitlines():
        t, n, pose, *data = row.split()
        t, n, pose = map(int, (t, n, pose))
        regs, sat, sct, pat = map(bytes.fromhex, data)
        assert (regs[0], regs[1]&3, regs[9]&128, regs[23], regs[18]&240) == (6,2,0,0,0)
        assert len(sat)==128 and len(sct)==512 and len(pat)==1024
        assert 0<=n<=128 and n%4==0 and (n==128 or sat[n]==216)
        assert all(sat[i]!=216 for i in range(0,n,4))
        attrs = [tuple(sat[i:i+4]) for i in range(0,n,4)]
        assert all(not x&0xf0 for x in sct[:4*n]), 'EC/CC not modeled'
        correction = (regs[18]+8)%16-8
        # Fixed 240px opening; left=8+correction, right=8-correction.
        # A zero-width mask uses no slot. Otherwise 12 sprites per edge.
        mask_count = 1 if correction == -8 else 2
        reserved = 12*mask_count
        rows = [admitted(attrs,y,16,32) for y in range(192)]
        peak = max(map(len, rows))
        peaks[peak] += 1
        stats.update(publications=1, sprites=len(attrs),
                     slot_overflow=len(attrs)+reserved>32,
                     scanline_overflow=peak+mask_count>8,
                     geometry_fits=len(attrs)+reserved<=32 and peak+mask_count<=8,
                     one_side_fits=len(attrs)+12<=32 and peak+1<=8)
        lost = base = one = outside = 0
        for y, indices in enumerate(rows):
            for rank,i in enumerate(indices):
                sy,x,p,_ = attrs[i]
                r = (y-sy-1)%256
                assert p%4==0
                bits = (pat[p*8+r]<<8)|pat[p*8+16+r]
                if not bits or not sct[i*16+r]&15:
                    continue
                if not any(8<=x+j-correction<248 and x+j<256 and bits&(0x8000>>j) for j in range(16)):
                    outside += 1
                    continue
                if rank>=8:
                    base += 1
                    continue
                # Front-priority masks must occupy the initial SAT slots.
                if i+reserved>=32 or rank+mask_count>=8:
                    lost += 1
                # Same central aperture, reserve only one edge for comparison.
                if i+12>=32 or rank+1>=8:
                    one += 1
        stats.update(extra_lost_rows=lost, baseline_lost_rows=base,
                     extra_affected=bool(lost), one_side_extra_lost_rows=one,
                     one_side_affected=bool(one), outside_aperture_rows=outside)
    assert stats['publications']>0
    print(path.name, dict(stats), 'geometric peak distribution:', dict(sorted(peaks.items())))
    return stats


if __name__ == '__main__':
    total = Counter()
    for arg in sys.argv[1:]:
        total.update(audit(Path(arg)))
    assert total['publications']>0
    print('TOTAL', dict(total))
