"""Check real in-place commands, edge source safety and clean previous pages."""
from collections import Counter
from pathlib import Path
import struct
import sys

from audit_bitmap_pair import pair_page, audit_commands
from audit_snapshot import audit_route, rows
from audit_dirty_overlap import read_page, bounds


def inplace_audit(cart, prefix):
    counts = Counter()
    decisions = []
    issued = []
    for row in rows(prefix, '.inplace'):
        if row[0]=='edge':
            _, tick, part, safe, ce = row
            assert int(part)*32 <= int(safe)
            counts['edge_chunks'] += 1
            counts['edge_chunks_during_CE'] += ce=='1'
            continue
        assert row[0] in ('command','decision')
        _, tick, origin, target, cached, data = row
        origin, target, cached = map(int,(origin,target,cached))
        sx, sy, dx, dy, width, height, colour, arg, op = struct.unpack('<6H3B', bytes.fromhex(data))
        right = target>origin
        assert cached == (2*origin-target)&255 and op==0xd0
        if row[0]=='decision':
            old,new = read_page(cart,2*origin-target),read_page(cart,target)
            changed = bounds(old,new,0 if right else 32,sy%256,height,columns=14)
            assert width==((changed[-1]-changed[0]+1)*16 if changed else 0)
            if changed:
                left,right_x = changed[0]*16,(changed[-1]+1)*16-2
                assert (sx,dx,arg)==((left+32,left,0) if right else (right_x,right_x+32,4))
                decisions.append(data)
            counts['starts'] += sy%256==0
            counts['empty_stripes'] += width==0
        elif sy//256==dy//256:
            assert sy==dy and height in (16,32,48)
            if width==224:
                assert (sx,dx,arg)==((32,0,0) if right else (222,254,4))
            counts['inplace_stripes'] += 1
            counts['inplace_bytes'] += width*height//2
            if not decisions:
                counts['starts'] += sy%256==0
            issued.append(data)
        else:
            assert width==16 and height==192 and sy//256==((dy//256)^1)
            assert (sx,dx,arg)==((240,224,0) if right else (0,16,0))
            counts['narrow_columns'] += 1
            counts['narrow_bytes'] += width*height//2
    old = Path(str(prefix)+'.oldpages').read_bytes()
    if decisions:
        assert decisions==issued
    size = 24578
    assert len(old)==counts['starts']*size
    for pos in range(0,len(old),size):
        origin = int.from_bytes(old[pos:pos+2],'little')
        assert old[pos+2:pos+size]==read_page(cart,origin), f'Previous page was not clean at origin {origin}'
    assert counts['narrow_columns']>0 and counts['edge_chunks_during_CE']>0
    print(prefix.name, dict(counts))


def main(base, candidate, directory, profile):
    for zone in (0,1):
        ref = directory/f'bitmappair-{zone}'
        trial = directory/f'{profile}-{zone}'
        witness = Path(str(ref)+'.trace').read_bytes()
        assert len(witness)==800*1153 and witness==Path(str(trial)+'.trace').read_bytes()
        audit_route(base,ref,page_oracle=pair_page)
        audit_route(candidate,trial,page_oracle=pair_page)
        audit_commands(trial)
        if zone==1:
            inplace_audit(candidate,trial)
        else:
            assert not rows(trial,'.inplace')


if __name__ == '__main__':
    main(Path(sys.argv[1]).read_bytes(),Path(sys.argv[2]).read_bytes(),Path(sys.argv[3]),
         sys.argv[4] if len(sys.argv)>4 else 'inplace')
