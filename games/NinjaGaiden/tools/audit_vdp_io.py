#!/usr/bin/env python3
"""Inventaire des acces VDP du code SMS (sans reproduire le code) : par routine (derniere etiquette qui n'est pas loc_), nombre d'instructions d'E/S VDP par type,
appelants. Usage : audit_vdp_io.py <dossier des sources SMS> -> rapport texte."""
import re, sys
from pathlib import Path
from collections import defaultdict, Counter

PAT = [
    ('out_ctrl', r'out\s*\(PORT_VDP_CTRL\),a'), ('out_data', r'out\s*\(PORT_VDP_DATA\),a'),
    ('out_c', r'out\s*\(c\),[abdehl]'), ('outi', r'outi\b'), ('outd', r'outd\b'), ('otir', r'otir\b'),
    ('in_stat', r'in\s+a,\(PORT_VDP_CTRL\)'), ('in_data', r'in\s+a,\(PORT_VDP_DATA\)'), ('in_c', r'in\s+[acl],\(c\)'),
]
LABEL = re.compile(r'^([A-Za-z_]\w*):')
CALL = re.compile(r'^\s*(?:call|jp)\s+(?:[a-z]{1,2},\s*)?([A-Za-z_]\w*)')


def main(folder):
    files = sorted(Path(folder).glob('banque*.asm')) + sorted(Path(folder).glob('fixe.asm'))
    cnt = defaultdict(Counter)
    where = {}
    lines_in = Counter()
    calls = defaultdict(set)
    sites = Counter()
    for f in files:
        cur = None
        for line in f.read_text(encoding='utf8', errors='replace').splitlines():
            code = line.split(';')[0]
            m = LABEL.match(code)
            if m and not m.group(1).startswith('loc_'):
                cur = (f.name, m.group(1))
                where[cur] = f.name
            if cur is None:
                continue
            lines_in[cur] += 1
            for k, p in PAT:
                if re.search(p, code):
                    cnt[cur][k] += 1
            c = CALL.match(code)
            if c:
                calls[c.group(1)].add(cur[1])
                sites[c.group(1)] += 1
    print('routines avec E/S VDP : %d ; instructions E/S VDP au total : %d' % (len(cnt), sum(sum(v.values()) for v in cnt.values())))
    rows = sorted(cnt.items(), key=lambda kv: -sum(kv[1].values()))
    print('fichier ; routine ; lignes ; E/S par type ; appels directs ; appelants (5 premiers)')
    for (fn, name), c in rows[:90]:
        cs = sorted(calls.get(name, []))
        print('%s ; %s ; %d ; %s ; %d ; %s' % (fn, name, lines_in[(fn, name)], ' '.join('%s=%d' % kv for kv in sorted(c.items())), sites.get(name, 0), ','.join(cs[:5])))
    per = Counter()
    for (fn, name), c in cnt.items():
        per[fn] += sum(c.values())
    print('E/S VDP par fichier : ' + ' '.join('%s=%d' % kv for kv in sorted(per.items())))


if __name__ == '__main__':
    main(sys.argv[1])
