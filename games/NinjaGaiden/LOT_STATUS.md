# Ninja Gaiden SMS vers MSX2 - etat du lot "Stage 1 jouable"

Cible : SCREEN 5, mapper ASCII8, PAL 50 Hz, stage 1 (acte 2 foret, acte 3 boss).
Reference : Ninja Gaiden (EU) 1992, SHA-256 0ada9ff26e9c89e5d1cc1b24e6a6872ca90b3a508fa01ddb6a4a2de10f7ab80a.

Legende : prevu / ecrit (non assemble) / assemble / teste openMSX / valide par parcours joue.

| Element | Etat |
|---|---|
| Extracteur assets depuis l'ASM (tuiles, metatuiles, ecrans, palette, HUD, tuiles Ryu) | execute en local sur les sources, sortie coherente (13 ecrans uniques, 75 metatuiles) ; apercu visuel des 3 premiers ecrans verifie |
| Fond defilant (cache de tuiles page 2 + HMMM) | ecrit |
| HUD (nametable 32x2) | ecrit |
| Ryu (LMMM transparent, marche, attaque) | ecrit, animation provisoire |
| Saut / gravite | ecrit, sol fixe |
| Collisions terrain (table 120 octets extraite) | prevu |
| Ennemis, degats, vies | prevu |
| Boss acte 3 | prevu |
| Son SN76489 vers AY | prevu |
| Palette fusionnee fond + sprites (16 couleurs V9938) | prevu : seule la palette de fond est chargee |
| Compilation z88dk | en cours via GitHub Actions |
| Test openMSX | non fait |
| Parcours complet sans injection | non fait |
| Materiel reel | non fait |

Limites connues : sections PAGE_1 / PAGE_2 des assets a confirmer avec le mapper ASCII8 ; defilement par pas de 8 pixels ; physique de Ryu non reprise de l'ASM SMS.
