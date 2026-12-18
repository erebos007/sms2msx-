#!/usr/bin/env python3
"""v12 : ROM de test avec menu de choix du stage (32 lignes = 8 stages x 4 actes), appliquee a une ROM v10 a demarrage direct.
Usage : apply_v12.py <rom> [z88dk-z80asm]
- msx/v12/stage_menu.asm (org $4C40) est ecrit dans la banque 0 du fichier (zone libre apres l'etage 2) ;
- le boot ($4000) saute au menu au lieu de $E000 (3 octets en $403D) ; le menu s'execute avec le BIOS encore present, puis rend la main a $E000 ;
- le choix est depose en $FF40 (stage) / $FF41 (acte) ; une routine du ROM SMS ($0569, remplissage laisse par SAT_Upload apres sh_try) les recopie en $DFD0 / $DFD1
  puis saute a Mode_Stage ($1507) ; l'entree du mode 1 de GameMode_Table (demarrage direct) pointe maintenant sur cette routine.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

MENU_OFF = 0xC40
BOOT_JP, BOOT_ORIG, BOOT_NEW = 0x3D, bytes.fromhex('c300e0'), bytes.fromhex('c3404c')
SMS_OFF = 0x2000 + 0x569
SMS_CODE = bytes.fromhex('3a40ff32d0df3a41ff32d1dfc30715')
TABLE = bytes.fromhex('0fc0ba020715')

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    asm = Path(__file__).resolve().parent.parent / 'msx' / 'v12' / 'stage_menu.asm'
    with tempfile.TemporaryDirectory() as t:
        shutil.copy(asm, t)
        r = subprocess.run([z80asm, '-b', 'stage_menu.asm'], cwd=t, capture_output=True, text=True)
        out = Path(t) / 'stage_menu.bin'
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        menu = out.read_bytes()
    if MENU_OFF + len(menu) > 0x2000: sys.exit('menu trop grand pour la banque 0')
    if len(set(rom[MENU_OFF:MENU_OFF + len(menu)])) != 1: sys.exit('zone $4C40 non libre')
    if bytes(rom[BOOT_JP:BOOT_JP + 3]) != BOOT_ORIG: sys.exit('fin du boot differente de la reference (jp $E000)')
    if set(rom[SMS_OFF:SMS_OFF + len(SMS_CODE)]) != {0}: sys.exit('remplissage $0569 non libre (v9 appliquee ?)')
    if bytes(rom).count(TABLE) != 1: sys.exit('entree du mode 1 de GameMode_Table introuvable (ROM a demarrage direct requise)')
    rom[MENU_OFF:MENU_OFF + len(menu)] = menu
    rom[BOOT_JP:BOOT_JP + 3] = BOOT_NEW
    rom[SMS_OFF:SMS_OFF + len(SMS_CODE)] = SMS_CODE
    i = bytes(rom).index(TABLE)
    rom[i + 4:i + 6] = bytes.fromhex('6905')
    Path(rom_path).write_bytes(bytes(rom))
    print('v12 : menu de stages (%d octets en $4C40), routine SMS en $0569, boot detourne' % len(menu))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
