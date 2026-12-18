#!/usr/bin/env python3
"""v8 : chemin natif pour la recopie de la table de noms SMS (sub_14E2 : 704 entrees de $C400 vers le VRAM $3880).
Usage : apply_nt_blit.py <rom> [z88dk-z80asm]
Applique a une ROM v7 (apply_ryu_stage_table.py deja applique) :
- assemble msx/v8/nt_blit.asm (org $A840) et l'ecrit en banque 51 ;
- ecrit en $E3E7 (etage 2, zone de remplissage) une passerelle qui selectionne la banque 51 en $A000, appelle $A840, puis restaure la banque du jeu ;
- remplace la boucle SMS $14F3-$1504 (18 octets, a l'offset de fichier $34F3) par CALL $E3E7 + JR $1505.
La routine native ne redessine que les entrees dont la table de noms emulee (NAMES) differe ; les entrees modifiees passent par vdata, comme avant."""
import shutil, subprocess, sys, tempfile
from pathlib import Path

ORIG = bytes.fromhex('1a13c704b97838' + '02f6102bc7047db4c2f314')
THUNK = bytes.fromhex('3e33320078cd40a83a14e187c602320078afc9')
SMS_OFF, THUNK_OFF, BANK_OFF = 0x34F3, 0x40 + (0xE3E7 - 0xE000), 51 * 0x2000 + 0x840

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v8' / 'nt_blit.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'nt_blit.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'nt_blit.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        code = out.read_bytes()
    if BANK_OFF + len(code) > 52 * 0x2000: sys.exit('routine trop grande pour la banque 51')
    if bytes(rom[SMS_OFF:SMS_OFF + 18]) != ORIG: sys.exit('boucle SMS $14F3 differente de la reference')
    if set(rom[THUNK_OFF:THUNK_OFF + 25]) != {0}: sys.exit('zone $E3E7 non libre')
    if set(rom[BANK_OFF:BANK_OFF + len(code)]) != {0xFF}: sys.exit('zone de la banque 51 non libre')
    rom[BANK_OFF:BANK_OFF + len(code)] = code
    rom[THUNK_OFF:THUNK_OFF + len(THUNK)] = THUNK
    rom[SMS_OFF:SMS_OFF + 18] = bytes.fromhex('cde7e3180d') + b'\x00' * 13
    Path(rom_path).write_bytes(bytes(rom))
    print('recopie native de la table de noms : routine de', len(code), 'octets en banque 51 ($A840), passerelle en $E3E7')

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
