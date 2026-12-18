"""Measure the exact SCREEN4 representability of the current terrain.

No assets are emitted. Pixel loss is a lower bound with the current palette;
tile residency is measured independently for each 64-line viewport bank.
"""
from collections import Counter
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
from check_bitmap import read_page


def pixels(row):
    return tuple(value for byte in row for value in (byte>>4, byte&15))


def tiles(page):
    return [tuple(page[(y+r)*128+x:(y+r)*128+x+4] for r in range(8))
            for y in range(0,192,8) for x in range(0,128,4)]


def audit(cart, start, end):
    world = {}
    max_bank_tiles = [0,0,0]
    worst_rows = worst_loss = 0
    for origin in range(start,end+1,16):
        page = tiles(read_page(cart,origin))
        bad = loss = 0
        for i,tile in enumerate(page):
            world[(origin//8+i%32,i//32)] = tile
            for row in tile:
                colours = Counter(pixels(row))
                bad += len(colours)>2
                loss += 8-sum(n for _,n in colours.most_common(2))
        worst_rows = max(worst_rows,bad)
        worst_loss = max(worst_loss,loss)
        for bank in range(3):
            max_bank_tiles[bank] = max(max_bank_tiles[bank],len(set(page[bank*256:(bank+1)*256])))
    counts = Counter()
    band_loss = Counter()
    unique = set(world.values())
    for (_,ty),tile in world.items():
        exact = True
        for y,row in enumerate(tile):
            colours = Counter(pixels(row))
            counts[len(colours)] += 1
            loss = 8-sum(n for _,n in colours.most_common(2))
            counts['minimum_changed_pixels'] += loss
            band_loss[(ty*8+y)//16] += loss
            exact &= len(colours)<=2
        counts['exact_tiles'] += exact
    rows = len(world)*8
    print(start,end,'tiles',len(world),'unique',len(unique),'exact tiles',counts['exact_tiles'],
          'rows >2',rows-counts[1]-counts[2],f'/{rows}',
          'minimum changed pixels',counts['minimum_changed_pixels'],
          f'({100*counts["minimum_changed_pixels"]/(rows*8):.3f}%)',
          'max viewport rows >2',worst_rows,'max viewport changed pixels',worst_loss,
          'max distinct tiles per bank',max_bank_tiles)
    print('row palette cardinality',dict(sorted((k,v) for k,v in counts.items() if isinstance(k,int))))
    print('minimum pixel changes per 16-line band',list(band_loss[i] for i in range(12)))


if __name__ == '__main__':
    cart = Path(sys.argv[1]).read_bytes()
    for start,end in ((8,2040),(2312,3576)):
        audit(cart,start,end)
