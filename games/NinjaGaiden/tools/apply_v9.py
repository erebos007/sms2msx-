#!/usr/bin/env python3
"""v9 : trois optimisations de CPU appliquees a une ROM v8 (apply_nt_blit.py deja applique).
Usage : apply_v9.py <rom> [z88dk-z80asm]
1. msx_sat_upload ($EB87) : ne recopie la table de sprites que si le moteur est au repos (ESTATE = 0).
   Seul l'etat 0 du moteur lit SATIMG, et l'IRQ qui ramene ESTATE a 0 recopie juste apres ; le compteur de ticks reste incremente a chaque IRQ.
   Le nouveau point d'entree tient en 12 octets dans la zone libre $E2EE.
2. sub_3896 : la boucle de lecture des noms ($38BB) appelle msx/v9/nm20.asm, place dans le remplissage du ROM SMS en $38C1.
3. sh_try ($E013) : saute vers le code genere par msx/v9/gen_sh_try.py, place dans le remplissage de SAT_Upload en $034A.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

STAGE2 = 0x40
SAT_OFF, SAT_ORIG = STAGE2 + 0xB87, bytes.fromhex('21f9df34cb46')
SAT_FREE, SAT_NEW = STAGE2 + 0x2EE, bytes.fromhex('21f9df343a0ef0b7c0c38beb')
SAT_JP = bytes.fromhex('c3eee2')
NM_CALL, NM_CALL_ORIG, NM_CALL_NEW, NM_CODE = 0x58BB, bytes.fromhex('cdb5e3'), bytes.fromhex('cdc138'), 0x58C1
SH_ENTRY, SH_ORIG, SH_JP, SH_CODE = STAGE2 + 0x13, bytes.fromhex('2af0f0'), bytes.fromhex('c34a03'), 0x2000 + 0x34A

def assemble(z80asm, name):
    d = Path(__file__).resolve().parent.parent / 'msx' / 'v9'
    with tempfile.TemporaryDirectory() as t:
        if name == 'sh_try.asm':
            sys.path.insert(0, str(d))
            import gen_sh_try
            (Path(t) / name).write_text(gen_sh_try.gen())
        else:
            shutil.copy(d / name, t)
        r = subprocess.run([z80asm, '-b', name], cwd=t, capture_output=True, text=True)
        out = Path(t) / (Path(name).stem + '.bin')
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        return out.read_bytes()

def main(rom_path, z80asm='z88dk-z80asm'):
    rom = bytearray(Path(rom_path).read_bytes())
    nm, sh = assemble(z80asm, 'nm20.asm'), assemble(z80asm, 'sh_try.asm')
    if bytes(rom[SAT_OFF:SAT_OFF + 6]) != SAT_ORIG or set(rom[SAT_FREE:SAT_FREE + 18]) != {0}: sys.exit('msx_sat_upload ou zone $E2EE differente de la reference')
    if bytes(rom[NM_CALL:NM_CALL + 3]) != NM_CALL_ORIG or set(rom[NM_CODE:NM_CODE + len(nm)]) != {0}: sys.exit('appel msx_names20 ou remplissage $38C1 differents de la reference')
    if bytes(rom[SH_ENTRY:SH_ENTRY + 3]) != SH_ORIG or set(rom[SH_CODE:SH_CODE + len(sh)]) != {0}: sys.exit('sh_try ou remplissage $034A differents de la reference')
    if 0x34A + len(sh) > 0x57E: sys.exit('sh_try trop grand pour le remplissage de SAT_Upload')
    rom[SAT_FREE:SAT_FREE + len(SAT_NEW)] = SAT_NEW
    rom[SAT_OFF:SAT_OFF + 3] = SAT_JP
    rom[NM_CODE:NM_CODE + len(nm)] = nm
    rom[NM_CALL:NM_CALL + 3] = NM_CALL_NEW
    rom[SH_CODE:SH_CODE + len(sh)] = sh
    rom[SH_ENTRY:SH_ENTRY + 3] = SH_JP
    Path(rom_path).write_bytes(bytes(rom))
    print('v9 : table de sprites conditionnelle ($E2EE), lecture native des noms (%d octets en $38C1), sh_try (%d octets en $034A)' % (len(nm), len(sh)))

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'z88dk-z80asm')
