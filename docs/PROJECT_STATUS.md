# SMS2MSX — état du projet

Date : 2026-11-13

## Environnement

- z88dk 2.5 installé sous `/mnt/data/z88dk-install/z88dk`.
- openMSX 21.0 installé sous `/mnt/data/openmsx21`.
- Machine d'émulation de référence : Sony HB-F1.
- Activation de l'environnement : `. tools/env.sh` (chemins locaux à adapter si l'environnement change).
- Validation outillage : assemblage Z80, compilation C MSX2, édition de liens ROM2 et démarrage/chargement de la ROM dans openMSX.

## Backend V9938 — prototype

Sources initiales :
- `src/backend/msx2/vdp.h`
- `src/backend/msx2/vdp.c`
- `tests/vdp/v9938_vram_probe.c`

API prototype : écriture de registres, lecture de status, adressage VRAM, lecture/écriture octet, initialisation SCREEN 5, blank/unblank.

**Statut : compilé, non encore validé fonctionnellement sur la VRAM.** Le lancement openMSX a confirmé l'initialisation de la machine et le chargement de la ROM2, mais le résultat PASS/FAIL de la sonde n'a pas encore été récupéré.

Points à vérifier avant de considérer le backend fiable :
1. R#14 et séquence d'adressage VRAM 17 bits.
2. Lecture VRAM et comportement du read-ahead.
3. Écritures et lectures aux adresses 00000h, 04000h, 08000h et 1FFFFh.
4. Sélection du status register via R#15 et discipline d'accès en présence d'IRQ.
5. Configuration SCREEN 5 complète, recoupée avec le Yamaha V9938 Technical Data Book.

## Prochaine séquence de travail

1. Mettre en place un canal de résultat observable pour les tests openMSX (mémoire RAM, debugger ou sortie contrôlée).
2. Valider lecture/écriture VRAM sur plusieurs banques.
3. Tester les coordonnées HMMM et les frontières de page indépendamment.
4. Reprendre l'analyse des routines Penguin Land encore non classifiées.
5. Ajouter des tests de non-régression avant toute optimisation.
