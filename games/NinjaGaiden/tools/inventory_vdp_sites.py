#!/usr/bin/env python3
"""Inventaire des sites d'E/S machine (VDP, manettes, autres ports, instructions de bloc) dans les sources SMS.
Usage : inventory_vdp_sites.py <repertoire des sources> <resume.txt> <liste_complete.txt>
Pour chaque site : fichier, ligne, etiquette precedente, instruction, categorie. Aucun fichier source n'est modifie."""
import re, sys
from collections import Counter
from pathlib import Path

src, out_sum, out_full = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
LABEL = re.compile(r'^([A-Za-z_.][\w.]*):')
INSN = re.compile(r'^\s*(?:[A-Za-z_.][\w.]*:)?\s*([A-Za-z]+)\b\s*([^;]*)')
BLOCK = {'outi', 'outd', 'otir', 'otdr', 'ini', 'ind', 'inir', 'indr'}

def classify(code):
    m = INSN.match(code)
    if not m:
        return None
    op, args = m.group(1).lower(), m.group(2)
    if op in BLOCK:
        return 'bloc_' + op
    if op in ('out', 'in'):
        p = re.search(r'PORT_\w+', args)
        if p:
            return op + ':' + p.group(0)
        if re.search(r'\(\s*c\s*\)', args, re.I):
            return op + ':(c)'
        return op + ':autre'
    return None

sites = []
files = sorted(src.glob('*.asm'))
for f in files:
    label = '(debut)'
    for n, line in enumerate(f.read_text(encoding='utf8', errors='replace').splitlines(), 1):
        m = LABEL.match(line)
        if m:
            label = m.group(1)
        code = line.split(';')[0]
        kind = classify(code)
        if kind:
            sites.append((f.name, n, label, code.strip(), kind))

by_kind = Counter(s[4] for s in sites)
by_file = Counter(s[0] for s in sites)
by_routine = Counter((s[0], s[2]) for s in sites)

lines = []
lines.append('fichiers analyses : %d ; sites d\'E/S : %d' % (len(files), len(sites)))
lines.append('')
lines.append('par categorie :')
for k, v in by_kind.most_common():
    lines.append('  %-28s %d' % (k, v))
lines.append('')
lines.append('par fichier :')
for k, v in sorted(by_file.items()):
    lines.append('  %-20s %d' % (k, v))
lines.append('')
lines.append('par routine (60 premieres) :')
for (fn, lb), v in by_routine.most_common(60):
    kinds = Counter(s[4] for s in sites if s[0] == fn and s[2] == lb)
    lines.append('  %-14s %-28s %3d  %s' % (fn, lb, v, ' '.join('%s=%d' % kv for kv in kinds.most_common())))
out_sum.write_text('\n'.join(lines) + '\n', encoding='utf8')

full = ['%s:%d\t%s\t%s\t%s' % (s[0], s[1], s[2], s[4], s[3]) for s in sites]
out_full.write_text('\n'.join(full) + '\n', encoding='utf8')
print('\n'.join(lines[:40]))
