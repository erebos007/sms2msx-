"""Summarize actual GnG14L keyboard boss route logs without mutating game state.

Supports dev_boss_combat_route.tcl and extended diagnostic actors/tick rows.
All positions, actor states and game-state bytes are observations, not semantics.
"""
import argparse
import json
from pathlib import Path
import re

ACTOR_RE = re.compile(r'\{([0-9a-f]{2})\s+(\d+)(?:\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+))?\}')


def analyze(text):
    summary = {'ticks_sampled': 0, 'transitions': [], 'actor_4b_first_tick': None,
               'last_tick': None, 'last_zone': None, 'termination': 'unobserved',
               'player_x_range': None, 'longest_x_plateau_samples': 0,
               'actor_types_seen': [], 'raw_state_changes': []}
    xs = []
    actor_ids = set()
    for line in text.splitlines():
        fields = line.split()
        if not fields:
            continue
        typ = fields[0]
        if typ == 'tick' and len(fields) >= 5:
            t, zone, x = map(int, fields[1:4])
            summary.update(last_tick=t, last_zone=zone)
            summary['ticks_sampled'] += 1
            xs.append(x)
        elif typ == 'actors' and len(fields) >= 3:
            tick = int(fields[1])
            for actor in ACTOR_RE.finditer(line):
                ident = actor.group(1).lower()
                actor_ids.add(ident)
                if ident == '4b' and summary['actor_4b_first_tick'] is None:
                    summary['actor_4b_first_tick'] = tick
        elif typ == 'state' and len(fields) >= 4:
            summary['raw_state_changes'].append(tuple(map(int, fields[1:4])))
        elif typ == 'transition' and len(fields) >= 4:
            row = tuple(map(int, fields[1:4]))
            summary['transitions'].append(row)
            summary.update(last_tick=row[0], last_zone=row[2], termination='transition')
        elif typ in ('end', 'TIMEOUT'):
            summary['termination'] = typ.lower()
            if len(fields) >= 2:
                summary['last_tick'] = int(fields[1])
    if xs:
        longest = current = 1
        for i in range(1, len(xs)):
            current = current + 1 if xs[i] == xs[i - 1] else 1
            longest = max(longest, current)
        summary['player_x_range'] = [min(xs), max(xs)]
        summary['longest_x_plateau_samples'] = longest
    summary['actor_types_seen'] = sorted(actor_ids)
    return summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('logs', nargs='+', type=Path)
    args = parser.parse_args()
    for path in args.logs:
        result = analyze(path.read_text(encoding='utf-8'))
        print(json.dumps({'log': str(path), **result}, ensure_ascii=False))


if __name__ == '__main__':
    main()
