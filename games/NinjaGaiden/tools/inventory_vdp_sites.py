#!/usr/bin/env python3
"""Inventaire des sites d'E/S machine (VDP, manettes, autres ports, instructions de bloc) dans les sources SMS.
Usage : inventory_vdp_sites.py <repertoire des sources> <resume.txt> <liste_complete.txt> [<dossier des corps de routines>]
Pour chaque site : fichier, ligne, etiquette precedente, instruction, categorie. Aucun fichier source n'est modifie.
Avec le 4e argument : recopie le corps (etiquette jusqu'a ~32 lignes) des routines qui ont des sites, sauf les 4 routines de copie deroulee,
et le corps de routines nommees (vdp-routines-nommees.txt)."""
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
text = {}
for f in files:
    label = '(debut)'
    text[f.name] = f.read_text(encoding='utf8', errors='replace').splitlines()
    for n, line in enumerate(text[f.name], 1):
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

if len(sys.argv) > 4:
    out_dir = Path(sys.argv[4])
    out_dir.mkdir(parents=True, exist_ok=True)
    SKIP = {'SAT_Upload', 'loc_0588', 'sub_0608', 'sub_0648'}
    lab = {}
    for f in files:
        for n, line in enumerate(text[f.name], 1):
            m = LABEL.match(line)
            if m:
                lab[(f.name, m.group(1))] = n
    routines = {}
    for fn, n, label, code, kind in sites:
        if label in SKIP:
            continue
        routines.setdefault((fn, label), []).append(n)
    parts = {'banque00.asm': [], 'autres': []}
    for (fn, label), ns in sorted(routines.items(), key=lambda kv: (kv[0][0], kv[1][0])):
        start = lab.get((fn, label), ns[0])
        end = min(max(ns[-1] + 8, start + 20), start + 32)
        body = text[fn][start - 1:end]
        head = '=== %s:%d %s (sites : %s)' % (fn, start, label, ','.join(str(x) for x in ns[:12]))
        parts['banque00.asm' if fn == 'banque00.asm' else 'autres'].extend([head] + body + [''])
    (out_dir / 'vdp-routines-banque00.txt').write_text('\n'.join(parts['banque00.asm']) + '\n', encoding='utf8')
    (out_dir / 'vdp-routines-autres.txt').write_text('\n'.join(parts['autres']) + '\n', encoding='utf8')
    NAMED = [('VBlank_Full', 90), ('VBlank_Normal', 60), ('VRAM_NameTable_Update', 80), ('Gfx_LoadStream', 60),
             ('Gfx_DecodeLoop', 70), ('Gfx_DecodeOp', 70), ('Wait_VBlank', 30), ('Wait_Frames', 25), ('VRAM_Copy', 40),
             ('Dispatch_Table', 25), ('VBlank_ModeTable', 20), ('sub_0278', 30), ('Api_VRAM_Copy', 20), ('Api_FadeOrLoad', 40)]
    named_out = []
    for name, count in NAMED:
        hit = [(fn, n) for (fn, lb), n in lab.items() if lb == name]
        if not hit:
            named_out.extend(['=== %s : etiquette introuvable' % name, ''])
            continue
        fn, start = hit[0]
        named_out.extend(['=== %s:%d %s (%d lignes)' % (fn, start, name, count)] + text[fn][start - 1:start - 1 + count] + [''])
    (out_dir / 'vdp-routines-nommees.txt').write_text('\n'.join(named_out) + '\n', encoding='utf8')
print('\n'.join(lines[:40]))
