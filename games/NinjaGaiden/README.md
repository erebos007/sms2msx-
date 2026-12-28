# Ninja Gaiden SMS -> MSX2 (ASCII8)

**Version actuelle** (v20, MSX2 et MSX2+) : [mode d'emploi](docs/MODE_D_EMPLOI.md) et [description technique](docs/FORET_NATIVE.md), construite par `build-foret.sh`. La suite de cette page decrit l'ancienne v4c.

Branche unique de developpement : `work/ninja-gaiden`.

## Base v4c reproductible
`NG_SRC=<sources SMS privees> sh build.sh` reconstruit la ROM a partir des sources et verifie le SHA-256 de la v4c :
`2baf51dd615928d5ba1647bc9f8483190a46794b00ed196ac442d65979ac9609` (524288 octets).

## Contenu
- `tools/patch_sources.py` : adapte les sources SMS (E/S -> `rst $00`, banques ASCII8, SAT, noms, effacement VRAM, demarrage direct stage 1).
- `msx/stage2.asm` : etage 2 en RAM $E000 (boot, thunk de banque ASCII8, init VDP). Inclut `shadow.asm` et `shim.asm`.
- `msx/shim.asm` : emulation VDP/manettes/IRQ sur V9938 (SCREEN 5), moteur de presentation. `ld a,i` y passe par `ld_iff`.
- `msx/shadow.asm` : tuiles pre-converties (banques miroir), `msx_vclear`.
- `msx/engine2.asm` : moteur de copie des tuiles de sprites + `ld_iff`, copie en $FF10 par le boot.
- `msx/boot.asm` : en-tete cartouche, copie de l'etage 2 ($E000, 4096 octets) et du moteur ($FF10).
- `tools/build_stage2.py` : assemble l'etage 2 et le moteur (resolution croisee des adresses), produit les symboles `msx_*` des banques SMS.
- `tools/pack_rom.py`, `tools/preconv.py` : assemblage de la ROM et banques miroir.

## Reconstruction
Les sources ont ete reconstruites a partir des archives de travail (shim v18, stage2 v14, shadow v8, engine2 v6) et du
binaire de la v4c : etage 2 (4096 octets) et moteur (175 octets) sont identiques octet pour octet.

## Limites
Les v6/v6b/v6c sont inutilisables. La v5 reste a reconstruire (differences v4c -> v5 : banque 0, 2 octets de la banque 1, banque 51).
