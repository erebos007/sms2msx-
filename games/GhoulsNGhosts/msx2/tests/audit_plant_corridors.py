"""Audit actual type-0B row submissions in both bitmap corridors."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from wide import patterns
from test_plant_rows import read_pixel


def audit(prefix, source):
    files = sorted(prefix.parent.glob(prefix.name+'-plant-*.bin'))
    assert files
    bad = total = events = death = flipped = 0
    for path in files:
        raw = path.read_bytes()
        assert len(raw) == 65576
        event, state, scroll = raw[:12], raw[12:36], raw[36]
        camera, zone = int.from_bytes(raw[37:39], 'little'), raw[39]
        vram = raw[40:]
        assert zone in (0, 1) and event[0] == 1 and event[3] in (4, 8)
        addr = int.from_bytes(event[1:3], 'little')
        y = ((addr-0x7800)//64*8-scroll) % 224
        if 192 <= y < 217:
            continue
        if y >= 217:
            y -= 224
        anchor = camera & ~7
        world = anchor + ((addr & 0x3e)*4-anchor) % 256
        origin = int.from_bytes(state[1:3], 'little')
        pages = [(state[0], origin)]
        if state[8]:
            pages.append((state[0]^1, int.from_bytes(state[3:5], 'little')))
        elif state[23] and (state[23]-(origin&255))%256 in (16,240):
            pages.append((state[0]^1, origin+(16 if (state[23]-origin)%256==16 else -16)))
        names = zip(event[4:4+event[3]:2], event[5:4+event[3]:2])
        chunks = patterns(source, zone)
        for tile, (name, attr) in enumerate(names):
            assert attr in (1, 3) and (0x93<=name<=0xa9 or 0x30<=name<=0x33 or 0x39<=name<=0x3b)
            death += name < 0x93
            flipped += bool(attr&2)
            index = name+256
            for page, page_origin in pages:
                x = world+tile*8-page_origin
                if not 0<=x<=248:
                    continue
                for row in range(8):
                    if not 0 <= y+row < 192:
                        continue
                    bits = chunks[index*32+4*row:index*32+4*row+4]
                    for col in range(8):
                        bit = col if attr&2 else 7-col
                        ink = sum(((v>>bit)&1)<<i for i,v in enumerate(bits))
                        ink = {2:0,3:2,4:1}.get(ink,ink)
                        if zone==0 and ink==13:
                            ink=0
                        total += 1
                        bad += read_pixel(vram,page,x+col,y+row)!=ink
        events += 1
    print(prefix.name, events, 'events', death, 'death tiles', flipped, 'flipped tiles', bad, '/', total)
    return bad, total, death, flipped


if __name__ == '__main__':
    source=Path(sys.argv[1]).read_bytes()
    base, candidate=map(Path,sys.argv[2:4])
    old=audit(base,source)
    new=audit(candidate,source)
    assert new[0]==0 and old[1]==new[1]
    assert base.with_suffix('.trace').read_bytes()==candidate.with_suffix('.trace').read_bytes()
