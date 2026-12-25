#!/usr/bin/env python3
"""Acces au materiel dans les sources SMS reassemblees : bilan, et remplacement par RST $00 + numero.

  acces_vdp.py bilan SRC              compte les entrees-sorties, et montre celles que l'outil ne sait pas remplacer
  acces_vdp.py remplace SRC SORTIE    copie les sources et remplace

Chaque instruction garde sa longueur (deux octets) : aucune adresse du jeu ne bouge. Les routines sont dans
src/backend/msx2plus/sms_ports.inc, leur table dans sms_sauts.inc : meme ordre que HANDLERS. Le jeu doit laisser
l'adresse $0000 a la routine : remplacer son demarrage par JP msx_rst0.
PSG ou puce FM ecrits par OUT (C),r ou OTIR : definir SMS_PORT_C (sms_ports.inc). Region : la detection se lit dans le
code du jeu, ou ecrire la valeur attendue.
Ports reconnus par leur nom (PORT_VDP_CTRL, PORT_VDP_DATA, PORT_IO_A, PORT_IO_B, PORT_PSG) ou leur valeur usuelle."""
import re
import shutil
import sys
from collections import Counter
from pathlib import Path

HANDLERS = ['ctrl_a', 'data_a', 'outc_a', 'outc_b', 'outc_d', 'outc_e', 'outc_h', 'outc_l', 'outi', 'outd', 'otir',
            'in_stat', 'in_data', 'in_pad1', 'in_pad2', 'inc_a', 'inc_l', 'inc_c', 'irq', 'nop', 'son']
ID = {h: i * 4 for i, h in enumerate(HANDLERS)}
port = lambda nom, *v: r'\((?:' + '|'.join([nom] + [rf'\${x}' for x in v]) + r')\)'

REGLES = [
    (rf'out {port("PORT_VDP_CTRL", "BF", "BD")},a', 'ctrl_a'), (rf'out {port("PORT_VDP_DATA", "BE")},a', 'data_a'),
    (r'out \(c\),a', 'outc_a'), (r'out \(c\),b', 'outc_b'), (r'out \(c\),d', 'outc_d'),
    (r'out \(c\),e', 'outc_e'), (r'out \(c\),h', 'outc_h'), (r'out \(c\),l', 'outc_l'),
    (r'outi', 'outi'), (r'outd', 'outd'), (r'otir', 'otir'),
    (rf'in a,{port("PORT_VDP_CTRL", "BF", "BD")}', 'in_stat'), (rf'in a,{port("PORT_VDP_DATA", "BE")}', 'in_data'),
    (rf'in a,{port("PORT_IO_A", "DC")}', 'in_pad1'), (rf'in a,{port("PORT_IO_B", "DD")}', 'in_pad2'),
    (r'in a,\(c\)', 'inc_a'), (r'in l,\(c\)', 'inc_l'), (r'in c,\(c\)', 'inc_c'),
    (rf'out {port("PORT_IO_CTRL", "3F")},a', 'nop'), (rf'out {port("PORT_MEM_CTRL", "3E")},a', 'nop'),
    (rf'out {port("PORT_FM_CTRL", "F2")},a', 'nop'),        # puce FM : ecritures ignorees, le jeu garde le SN76489
    (rf'out {port("PORT_FM_ADDR", "F0")},a', 'nop'), (rf'out {port("PORT_FM_DATA", "F1")},a', 'nop'),
    (rf'out {port("PORT_KBD_SEL", "DE")},a', 'nop'), (rf'out {port("PORT_KBD_CTRL", "DF")},a', 'nop'),   # clavier SC-3000
    (rf'in a,{port("PORT_FM_CTRL", "F2")}', 'absent'),     # detection de la puce FM : jamais trouvee
]
SON = (rf'out {port("PORT_PSG", "7E", "7F")},a', 'son')
FM = {'PORT_FM_ADDR': '$7C', 'PORT_FM_DATA': '$7D'}      # YM2413 : la meme puce, aux ports du MSX-MUSIC
LIGNE = r'^[ \t]*{}[ \t]*(?:;[^\n]*)?$'
ES = re.compile(r'^[ \t]*(?:in|out|ini|ind|inir|indr|outi|outd|otir|otdr)\b[^\n]*', re.M | re.I)


def rst(h, commentaire):
    if h == 'absent':
        return f'    ld a,$FF                       ; MSX2 : {commentaire}'
    return f'    rst $00                        ; MSX2 : {commentaire}\n    db {ID[h]}'


def remplace(t, regles=REGLES):
    """Texte d'un fichier -> texte, nombre de remplacements."""
    n = 0
    for motif, h in regles:
        t, k = re.subn(LIGNE.format(motif), lambda m: rst(h, m[0].split(';')[0].strip()), t, flags=re.M)
        n += k
    return t, n


def fm_directe(t):
    """Texte d'un fichier dont les OUT (C),r et OUTI ne servent qu'a la puce FM -> texte, nombre de remplacements.

    Le pilote du jeu ecrit alors lui-meme sur les ports du MSX, sans passer par RST $00. A appeler avant remplace(), qui
    ne touche pas aux instructions en majuscules. Puce cherchee par fm_cherche.inc ; sans elle, ces ecritures se perdent."""
    n = 0
    for nom, p in FM.items():
        v = '$F0' if p == '$7C' else '$F1'
        for a, b in ((rf'^([ \t]*)out \((?:{nom}|\{v})\),a', rf'\1OUT ({p}),A'), (rf'^([ \t]*)ld c,\{v}', rf'\1ld c,{p}')):
            t, k = re.subn(a, b, t, flags=re.M)
            n += k
    t, k = re.subn(r'^([ \t]*)(out \(c\),[a-ehl]|outi)\b', lambda m: m[1] + m[2].upper(), t, flags=re.M)
    return t, n + k


def sources(src):
    return sorted(f for f in Path(src).rglob('*') if f.suffix.lower() in ('.asm', '.inc', '.s', '.z80'))


def bilan(src):
    vus, restes = Counter(), []
    for f in sources(src):
        t = f.read_text(encoding='utf8', errors='replace')
        for motif, h in REGLES + [SON]:
            vus[h] += len(re.findall(LIGNE.format(motif), t, flags=re.M))
        r, _ = remplace(t, REGLES + [SON])
        restes += [f'{f.name} : {m[0].strip()}' for m in ES.finditer(r)]
    for h, n in vus.most_common():
        if n:
            print(f'{n:5} {h}')
    print(f'{sum(vus.values())} acces remplacables, {len(restes)} a traiter a la main')
    for x in restes[:40]:
        print('   ', x)


def copie(src, sortie):
    shutil.copytree(src, sortie)
    n = 0
    for f in sources(sortie):
        t, k = remplace(f.read_text(encoding='utf8'), REGLES + [SON])
        n += k
        f.write_text(t, encoding='utf8')
    print(n, 'acces remplaces')


if __name__ == '__main__':
    if len(sys.argv) < 3 or sys.argv[1] not in ('bilan', 'remplace'):
        sys.exit(__doc__)
    bilan(sys.argv[2]) if sys.argv[1] == 'bilan' else copie(*sys.argv[2:4])
