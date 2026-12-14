#!/usr/bin/env python3
"""Rapport de ROM : occupation des banques de 16 Ko et symboles utiles du fichier .map z88dk.

Usage : python3 rom_report.py [rom] [motif_regex_des_symboles]
Le motif est applique au debut de chaque ligne du .map (nom du symbole).
"""
import glob
import re
import sys

rom = sys.argv[1] if len(sys.argv) > 1 else 'ci-artifacts/ninja_gaiden_stage1.rom'
pattern = sys.argv[2] if len(sys.argv) > 2 else (
    r'^(ng_|sms2msx_game|banked_call|__CODE_1_|__RODATA_1_|__CODE_compiler_|__RODATA_compiler_|__BANK_)'
)

data = open(rom, 'rb').read()
banks = len(data) // 16384
print('banques de 16 Ko :', banks)
for i in range(banks):
    b = data[i * 16384:(i + 1) * 16384]
    print('banque', i, ': octets non FF =', len(b) - b.count(0xFF), ', octets non 00 =', len(b) - b.count(0))

rx = re.compile(pattern)
for path in glob.glob('build/ninja-gaiden/*.map'):
    print('map', path)
    lines = []
    for line in open(path, errors='replace'):
        if rx.match(line):
            # nom = $adresse ; type, portee, def, module, section, fichier:ligne
            lines.append(line.split(';')[0].rstrip() + ' ;' + ';'.join(line.split(';')[1:2]).rstrip())
    for line in lines[:150]:
        print(line)
    if len(lines) > 150:
        print('... %d lignes supplementaires' % (len(lines) - 150))
