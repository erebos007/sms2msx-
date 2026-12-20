#!/usr/bin/env python3
"""Variante de apply_v14.py sans rendu moteur : mesure du plafond logique + shim.
Usage identique : apply_v14_norender.py <rom> <z88dk-z80asm> <stage2.map>
Dans wfc_step, l'appel du moteur (jp L_EA0C) est remplace par un compteur 16 bits en $ED20 : un tour de la boucle d'attente d'image = +1.
La file de tuiles (tf1) continue d'etre videe et l'IRQ du moteur ($A003) reste appelee ; aucune presentation n'a lieu.
Copie apply_v14.py et un v14_ram.asm modifie dans un dossier temporaire, puis lance la copie : les fichiers du depot ne sont pas modifies."""
import shutil, subprocess, sys, tempfile
from pathlib import Path

here = Path(__file__).resolve().parent
src = (here.parent / 'msx' / 'v14' / 'v14_ram.asm').read_text()
old = 'wfc_step:\n    push hl\n    call tf1\n    pop hl\n    jp L_EA0C\n'
new = 'wfc_step:\n    push hl\n    call tf1\n    ld hl,(IDLEC)\n    inc hl\n    ld (IDLEC),hl\n    pop hl\n    ret\n'
if src.count(old) != 1:
    sys.exit('wfc_step : bloc attendu introuvable dans v14_ram.asm')
with tempfile.TemporaryDirectory() as t:
    tools = Path(t) / 'tools'
    v14 = Path(t) / 'msx' / 'v14'
    tools.mkdir(parents=True)
    v14.mkdir(parents=True)
    shutil.copy(here / 'apply_v14.py', tools / 'apply_v14.py')
    (v14 / 'v14_ram.asm').write_text('IDLEC    equ $ED20\n' + src.replace(old, new))
    r = subprocess.run([sys.executable, str(tools / 'apply_v14.py')] + sys.argv[1:])
    sys.exit(r.returncode)
