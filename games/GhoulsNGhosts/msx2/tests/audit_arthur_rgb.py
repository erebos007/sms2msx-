"""Private input audit: check all 76 non-spell poses against original pixels.
Usage: audit_arthur_rgb.py sms crop.zip converter.py baseline.rom reference.rom outputdir
Outputs an RGB sheet and machine-readable metrics before any full build.
"""
import collections
import json
from pathlib import Path
import struct
import sys
from PIL import Image, ImageDraw
HERE = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE.parents[2] / 'tools')]
from arthur_rgb import ArthurRGB, sms_pixels


def unpack(record):
    n = record[1]
    pixels = {}
    scan = collections.Counter()
    for i in range(n):
        y, x = struct.unpack_from('bb', record, 2 + i * 2)
        scan.update(range(y, y + 16))
        start = 2 + 2 * n + 32 * i
        for r in range(16):
            c = record[2 + 34 * n + 16 * i + r]
            mask = record[start + r] * 256 + record[start + 16 + r]
            assert c < 16
            for k in range(16):
                if mask & (0x8000 >> k) and c:
                    assert (x + k, y + r) not in pixels
                    pixels[x + k, y + r] = c
    return pixels, max(scan.values(), default=0)


def stored(cart, key):
    bank, addr = struct.unpack_from('<BH', cart, 0x80800 + key * 4)
    off = bank * 8192 + addr - 0xa000
    return cart[off:off + 2 + 50 * cart[off + 1]]


def main():
    sms, art, converter, old, historical, dest = map(Path, sys.argv[1:])
    dest.mkdir(parents=True, exist_ok=True)
    rom = sms.read_bytes()
    a = ArthurRGB(rom, art, converter)
    old, historical = old.read_bytes(), historical.read_bytes()
    pal = a.palettes[0]
    stats = collections.Counter()
    report = []
    sheet = Image.new('RGB', (12 * 144, 13 * 116), (31, 55, 39))
    d = ImageDraw.Draw(sheet)
    for n in a.mapping:
        for mirror in (False, True):
            first, source = sms_pixels(rom, n, mirror)
            source = {(x-first[0], y-first[1]): v for (x,y),v in source.items()}
            key = n + 128 * mirror
            before, peak0 = unpack(stored(old, key))
            ref, _ = unpack(stored(historical, key))
            after, peak = unpack(a.record(n, mirror))
            assert after.keys() == source.keys(), (n, mirror)
            assert all(after[k] == 12 for k,v in source.items() if v==1)
            assert peak <= 6
            assert not ({4,11,15} & set(after.values()))
            stats.update(poses=1,pixels=len(source), old_missing=len(source.keys()-before.keys()),
                         old_extra=len(before.keys()-source.keys()), new_missing=0,
                         old_violet=sum(c in (4,11) for c in before.values()),
                         new_violet=0, old_slots=stored(old,key)[1], new_slots=a.record(n,mirror)[1])
            report.append(dict(pose=n,mirror=mirror,peak=peak,old_peak=peak0,
                               old_missing=len(source.keys()-before.keys())))
            if mirror: continue
            # 3 adjacent 48px panels: 07A, accepted 02B, candidate.
            ox=(n%12)*144; oy=(n//12)*116
            d.text((ox+2,oy+1),f'{n:02d}: 07A / 02B / 07B',fill='white')
            x0=min(x for x,y in source); y0=min(y for x,y in source)
            for i,pixels in enumerate((before,ref,after)):
                for (x,y),c in pixels.items():
                    if 0<=x-x0<48 and 0<=y-y0<48:
                        d.point((ox+i*48+x-x0,oy+17+y-y0),fill=pal[c])
    sheet=sheet.crop((0,0,sheet.width,7*116)); sheet.resize((sheet.width*2,sheet.height*2),Image.Resampling.NEAREST).save(dest/'arthur-comparison.png')
    result=dict(stats=stats, mapping={str(n):a.mapping[n] for n in (0,22,44,64,70,71,81)},
                crop_votes=a.evidence, poses=report)
    (dest/'arthur-audit.json').write_text(json.dumps(result,indent=2))
    print(dict(stats)); print('Peak', max(p['peak'] for p in report))

if __name__ == '__main__': main()
