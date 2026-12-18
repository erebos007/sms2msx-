"""Measure exact resident actor prefixes from live painter captures.

No proposed runtime speed-up is credited by this diagnostic. The keys are
reconstructed from the incoming cells and checked against the actual saved
positions. HUD changes and lost ownership invalidate reuse.
"""
from collections import Counter
from pathlib import Path
import sys


def actor_keys(cells, correction, zone):
    keys = []
    for pos in range(0, 192, 3):
        y, raw_x, tile = cells[pos:pos+3]
        if y == 0xd0:
            break
        if y >= 177 or not 0x78 <= tile < (0xf8 if zone == 0 else 210):
            continue
        x = (raw_x + correction - 8) & 255
        clip = 0
        if x >= 247:
            if raw_x >= 16:
                continue
            clip = (-x) & 255
            if clip >= 8:
                continue
            x = 0
        if len(keys) < 16:
            keys.append((x, y+1, tile, clip))
    return keys


def record_positions(keys):
    return bytes(value for key in keys for value in key[:2])


def common_prefix(before, after):
    count = 0
    for left, right in zip(before, after):
        if left != right:
            break
        count += 1
    return count


def audit(path, zone):
    counts = Counter()
    previous_page = None
    previous_keys = []
    for line in path.read_text().splitlines():
        (tick, start, page, correction, used, owner, hud_before, before_records, cells,
         end, new_used, fallback, hud_after, after_records, compacted) = line.split()
        page, correction, used, owner, new_used, fallback = map(int, (page, correction, used, owner, new_used, fallback))
        keys = actor_keys(bytes.fromhex(cells), correction, zone) if fallback == 0 else []
        assert len(keys) == new_used
        assert record_positions(keys) == bytes.fromhex(after_records)[:2*new_used]
        counts['painter_calls'] += 1
        counts['backup_rectangles'] += new_used
        if used:
            counts['live_at_entry'] += 1
            counts['erase_rectangles'] += used
        if (used and new_used and page == owner == previous_page and hud_before == hud_after
                and len(previous_keys) >= used
                and record_positions(previous_keys[:used]) == bytes.fromhex(before_records)[:2*used]):
            counts['eligible_live_calls'] += 1
            keep = common_prefix(previous_keys[:used], keys)
            counts['retained_prefix_rectangles'] += keep
            counts['calls_with_prefix'] += bool(keep)
            counts['exact_actor_generation_hits'] += keep == used == new_used
        previous_page, previous_keys = page, keys
    print(path.name, dict(counts))


if __name__ == '__main__':
    for name in sys.argv[1:]:
        path = Path(name)
        zone = int(path.stem.rsplit('-', 1)[-1])
        audit(path, zone)
