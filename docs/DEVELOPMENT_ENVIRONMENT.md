# SMS2MSX – environnement de développement

## Toolchain

- z88dk source archive 2.5
- Racine active : `/mnt/data/z88dk-install/z88dk`
- Configuration MSX : `lib/config/msx.cfg`
- Cible MSX2 ROM : `+msx -subtype=rom2`
- Assembleur : `z88dk-z80asm`
- Compilateur C : `zcc` avec `sccz80`
- Outils auxiliaires : `z88dk-appmake`, `z88dk-ticks`, `z88dk-dis`, `z88dk-gdb`

## Activation

```sh
. /mnt/data/SMS2MSX/tools/env.sh
```

## Validation reproductible

```sh
/mnt/data/SMS2MSX/tools/validate-toolchain.sh
```

Le script vérifie l'assemblage Z80 octet par octet, compile un programme C MSX2 et vérifie que l'image ROM2 fait exactement 16 KiB.

## openMSX

openMSX 21.0 est disponible sous `/mnt/data/openmsx21/bin`. Le BIOS Sony HB-F1 fourni dans le checkpoint SMS2MSX v15 a été extrait dans `/mnt/data/openmsx-user/systemroms`.

Le test d'intégration lance `Sony_HB-F1`, insère la ROM2 et laisse l'émulateur fonctionner deux secondes avant fermeture Tcl. Cela valide le chargement de la machine et de la cartouche, pas encore le comportement fonctionnel du programme.

## Limites connues

- Les exécutables hôtes ont été compilés avec `-O0` pendant le dépannage.
- Flex est exposé via `/mnt/data/z88dk-deps/usr/bin`, sans installation globale du paquet.
- L'environnement est conservé dans le conteneur de travail ; il ne constitue pas une installation native sur le PC de l'utilisateur.
- Le test openMSX est headless via Xvfb ; l'absence de périphérique audio ALSA produit des avertissements sans empêcher le test.

## Provenance

Archive : `z88dk-src-2.5.tgz`  
SHA-256 : `2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9`

Dépendances ajoutées à partir des paquets fournis : Modern::Perl, Bison 3.8.2, Flex 2.6.4.

## Premier backend V9938

Le module expérimental est dans `src/backend/msx2/vdp.c` et son API dans `vdp.h`.
Le test `tests/vdp/v9938_vram_probe.c` produit `build/vdp-probe.rom`.

Construction :

```sh
make vdp-probe
```

Le test sonde quatre adresses VRAM réparties sur les 128 KiB. À ce stade, le binaire est compilé et chargé dans openMSX Sony HB-F1 ; l'observation automatisée du résultat de lecture VRAM reste à faire.
