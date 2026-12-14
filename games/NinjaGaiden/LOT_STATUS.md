# Ninja Gaiden SMS vers MSX2 - etat du lot "Stage 1 jouable"

Cible : SCREEN 5, mapper ASCII8, PAL 50 Hz, stage 1 (acte 2 foret, acte 3 boss).
Reference : Ninja Gaiden (EU) 1992, SHA-256 0ada9ff26e9c89e5d1cc1b24e6a6872ca90b3a508fa01ddb6a4a2de10f7ab80a.

Legende : prevu / ecrit (non assemble) / assemble / teste openMSX / valide par parcours joue.

| Element | Etat |
|---|---|
| Extracteur assets depuis l'ASM (tuiles, metatuiles, ecrans, palette, HUD, tuiles Ryu) | execute en CI sur les vraies sources (13 ecrans uniques, 75 metatuiles, 4096 octets de tuiles) |
| Compilation z88dk + liaison | OK en CI (run 7) mais la ROM n'etait que de 16 Kio : les sections PAGE_1/PAGE_2 n'existent pas dans la carte memoire z88dk, les gros assets etaient absents |
| Placement des assets et du rendu en banque logique 1 (RODATA_1/CODE_1, appel par banked_call) | ecrit, a valider en CI (taille attendue 32 Kio) |
| Fond defilant (cache de tuiles page 2 + HMMM) | reecrit, non teste |
| HUD (nametable 32x2) | reecrit, non teste |
| Ryu (LMMM transparent) | tuiles PROVISOIRES, non teste ; palette sprites non chargee |
| Saut / gravite | ecrit, sol fixe |
| Collisions terrain (table 120 octets extraite) | prevu |
| Ennemis, degats, vies | prevu |
| Boss acte 3 | prevu |
| Son SN76489 vers AY | prevu |
| Palette fusionnee fond + sprites (16 couleurs V9938) | prevu : seule la palette de fond est chargee |
| Test openMSX | non fait |
| Parcours complet sans injection | non fait |
| Materiel reel | non fait |

Limites connues : defilement par pas de 8 pixels ; rendu complet du decor a chaque image (cout a mesurer) ; physique de Ryu non reprise de l'ASM SMS ; mapping des tuiles de Ryu a refaire depuis les metasprites SMS.
