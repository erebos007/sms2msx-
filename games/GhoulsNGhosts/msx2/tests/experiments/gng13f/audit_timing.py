"""Summarize measured emulated CPU time and actual painter VDP work."""
from collections import Counter, defaultdict
from pathlib import Path
from statistics import mean
import struct
import sys


def audit(path):
    samples = defaultdict(list)
    commands = Counter()
    for line in path.read_text().splitlines():
        event, tick, *values = line.split()
        if event == 'wait':
            samples['wait_paint' if values[1]=='1' else 'wait_other'].append(float(values[0])*1000)
        elif event == 'command':
            _, sy, _, dy, width, height, _, _, op = struct.unpack('<6H3B', bytes.fromhex(values[1]))
            key = ('backup' if dy in (496,1008) else 'restore' if sy in (496,1008) else 'other') if op==0xd0 else 'blit'
            commands[key] += 1
            commands[key+'_pixels'] += width*height
        else:
            samples[event].append(float(values[0])*1000)
    print(path.name)
    for key, values in samples.items():
        print(key, len(values), 'sum/mean/max ms', *(round(v,3) for v in (sum(values),mean(values),max(values))))
    print(dict(commands))


if __name__ == '__main__':
    for name in sys.argv[1:]:
        audit(Path(name))
