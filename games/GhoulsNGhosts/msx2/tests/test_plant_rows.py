"""Check type 0B background-name updates and persistence on real game captures.
Run plant_rows_route.tcl with ZONE=0 and LOG=prefix for both ROMs.
Usage: test_plant_rows.py SMS known_bad_prefix candidate_prefix
The full 9-bit Mode 4 name index is required; pre-GNG13H low-bank
plant captures are historical negative controls, not golden images.
"""
from pathlib import Path
import hashlib
import os
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from wide import patterns
from check_bitmap import normalize_pair_backups


def expected_pixels(vram, event, scroll):
    addr = int.from_bytes(event[1:3], 'little')
    assert event[0] == 1 and event[3] in (4, 8)
    assert 0x7800 <= addr < 0x7f00 and not addr & 1
    names = event[4:4+event[3]]
    assert all(0x93 <= k <= 0xa9 and f == 1 for k, f in zip(names[::2], names[1::2]))
    x = (addr & 0x3e) * 4
    y = ((addr-0x7800)//64*8-scroll) % 224
    result = {}
    for i, (name, attr) in enumerate(zip(names[::2], names[1::2])):
        k = name | ((attr & 1) << 8)
        for r in range(8):
            raw = vram[k*32+r*4:k*32+r*4+4]
            for col in range(8):
                index = sum(((v >> (7-col)) & 1) << plane for plane, v in enumerate(raw))
                result[(x+i*8+col,y+r)] = {2:0,3:2,4:1,13:0}.get(index,index)
    return x, result


def read_pixel(vram, page, x, y):
    assert page in (2,3) and 0 <= x < 256 and 0 <= y < 192
    v = vram[(page-2)*32768+y*128+x//2]
    return (v >> (4 if x % 2 == 0 else 0)) & 15


def audit(prefix, source, bitmap_pairs=False):
    path = Path(prefix)
    files = sorted(path.parent.glob(path.name+'-row-*.bin'))
    assert len(files) == 6
    bad = total = 0
    final = {}
    for f in files:
        data = f.read_bytes()
        assert len(data) == 65573
        event, state, scroll, vram = data[:12], data[12:36], data[36], data[37:]
        start, expected = expected_pixels(source,event,scroll)
        origin = int.from_bytes(state[1:3],'little')
        world = origin+(start-origin)%256
        for (x,y), ink in expected.items():
            final[(world+x-start,y)] = ink
        assert state[8], 'expected prepared back page'
        pages = ((state[0],state[1]),(state[0]^1,state[3]))
        for page, low in pages:
            dx = (start-low)%256
            assert dx+event[3]*4 <= 256
            n = sum(read_pixel(vram,page,dx+x-start,y) != ink for (x,y),ink in expected.items())
            total += len(expected)
            bad += n
            print(f.stem,page,dx,len(expected),n)
    assert total == 2304 and len(final) == 640
    persist = []
    for f in sorted(path.parent.glob(path.name+'-persist-*.bin')):
        data = f.read_bytes()
        assert len(data) == 67705
        state, overlays, backup = data[:24],data[57:121],data[121:2169]
        if bitmap_pairs:
            backup = normalize_pair_backups(overlays, backup)
        vram = bytearray(data[2169:])
        page, origin = state[0], int.from_bytes(state[1:3],'little')
        # Undo saved overlays in reverse order, independently of the plant writer.
        assert overlays[0] <= 16
        for j in reversed(range(overlays[0])):
            dx,dy = overlays[32+2*j:34+2*j]
            for y in range(16):
                at = (page-2)*32768+(dy+y)*128+dx//2
                src = y*128+8*j
                vram[at:at+5] = backup[src:src+5]
        assert all(0<=x-origin<256 for x,y in final)
        n = sum(read_pixel(vram,page,x-origin,y) != ink for (x,y),ink in final.items())
        persist.append(n)
        print(f.stem,origin,state[9],len(final),n,'overlays',overlays[0])
    assert len(persist) == 4
    return bad, total, persist


if __name__ == '__main__':
    sms, base, candidate = sys.argv[1:]
    rom = Path(sms).read_bytes()
    assert hashlib.sha256(rom).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    source = patterns(rom,0)
    a = audit(base,source)
    b = audit(candidate,source,bitmap_pairs=os.environ.get('GNG_BITMAP_PAIR')=='1')
    trace = Path(base+'.trace').read_bytes()
    assert len(trace) == 1153000 and trace == Path(candidate+'.trace').read_bytes()
    assert a[0] > 0 or any(a[2]), a
    assert b == (0,2304,[0]*4), b
    print('PASS: plant rows in both pages; persistent terrain at four origins; identical simulation',len(trace))
