#!/usr/bin/env python3
"""Convertit la syntaxe pasmo des sources MSX (etage 2, shim, boot) en syntaxe z88dk-z80asm.
 - etiquettes locales .nom -> <etiquette_globale>__nom (portee par routine)
 - org supplementaires -> ds adresse-$ (z80asm n'accepte qu'un ORG par module)
 - high X / low X -> (X)>>8 / (X)&255
Usage : pasmo2z80asm.py entree.asm sortie.asm [inc]   (inc : fichier inclus, tous les org deviennent ds)"""
import re, sys
from pathlib import Path
src = Path(sys.argv[1]).read_text(encoding='utf8').splitlines()
out = []; glob = 'g'; seen_org = len(sys.argv) > 3 and sys.argv[3] == 'inc'
for line in src:
    code, sep, com = line.partition(';')
    m = re.match(r'^([A-Za-z_]\w*):', code)
    if m: glob = m.group(1)
    code = re.sub(r'(?<![\w$])\.([A-Za-z_]\w*)', lambda k: f'{glob}__{k.group(1)}', code)
    m = re.match(r'^(\s*)org\s+(.+?)\s*$', code, re.I)
    if m:
        if seen_org:
            v = int(m.group(2).replace('$', '0x'), 0)
            assert v % 256 == 0, 'org non aligne : ' + code
            code = f'{m.group(1)}align 256               ; org {m.group(2)} (verifie par le build)'
        seen_org = True
    code = re.sub(r'\bhigh\s+(\w+)', r'((\1)>>8)', code)
    code = re.sub(r'\blow\s+(\w+)', r'((\1)&255)', code)
    code = code.replace('../build/src/', '../src/')
    code = re.sub(r'^(\s*)ds\s+\$([0-9A-Fa-f]+)-\$\s*$', lambda k: f'{k.group(1)}align 256' if int(k.group(2),16)%256==0 else k.group(0), code)
    out.append(code + sep + com)
Path(sys.argv[2]).write_text('\n'.join(out) + '\n', encoding='utf8')
