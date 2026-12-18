from collections import Counter
from pathlib import Path
import sys


def audit(path):
    counts = Counter()
    for row in path.read_text().splitlines():
        event, tick, *data = row.split()
        counts['objects'] += 1
        if event != 'candidate':
            continue
        counts['adjacent'] += 1
        right,left,weapon = map(int,data[:3])
        if (right,left,weapon)==(32,30,0):
            counts['existing_lance'] += 1
            continue
        rm,lm,rc,lc = map(bytes.fromhex,data[3:])
        if all(not (r and l) or (a&15)==(b&15) for r,l,a,b in zip(rm,lm,rc,lc)):
            counts['compatible_other'] += 1
    print(path.name,dict(counts))


if __name__ == '__main__':
    for name in sys.argv[1:]:
        audit(Path(name))
