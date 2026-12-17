"""Private SMS source and GNG08A/GNG08B ROMs: audit flash record coverage."""
from collections import Counter
from pathlib import Path
import sys
from audit_arthur_rgb import unpack, stored, sms_pixels


def audit(sms, old, cart):
    stats = Counter()
    peak = 0
    for n in (*range(22), 81):
        for mirror in (False, True):
            first, src = sms_pixels(sms, n, mirror)
            src = {(x-first[0], y-first[1]): v for (x,y),v in src.items()}
            key = n + 128*mirror
            flashkey = key + (82 if n < 22 else 23)
            normal, _ = unpack(stored(cart, key))
            flash, p = unpack(stored(cart, flashkey))
            assert normal.keys() == flash.keys() == src.keys()
            assert all(flash[k] == 12 for k,v in src.items() if v == 1)
            assert p <= 6
            peak = max(peak, p)
            stats.update(records=1, pixels=len(src),
                         source_flash=sum(v in (6,7) for v in src.values()),
                         white_flash=sum(v in (6,7) and flash[k]==1 for k,v in src.items()),
                         normal_white=sum(v in (6,7) and normal[k]==1 for k,v in src.items()),
                         other_changed=sum(v not in (6,7) and flash[k]!=normal[k] for k,v in src.items()))
    assert stats['source_flash'] == stats['white_flash']
    assert stats['records'] == 46
    for i in range(512):
        if old[0x80800+i*4]:
            assert stored(old, i) == stored(cart, i), i
    print(dict(stats), 'peak', peak)


if __name__ == '__main__':
    audit(*(Path(p).read_bytes() for p in sys.argv[1:]))
