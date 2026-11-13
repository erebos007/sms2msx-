# SMS2MSX

Portage de **Penguin Land (Sega Master System)** vers **MSX2**, avec une architecture réutilisable pour d'autres jeux SMS.

## Objectifs

- Cible prioritaire : MSX2 avec V9938 et 128 KiB de VRAM (notamment Sony HB-F1).
- Préserver le code Z80 original lorsque cela réduit le risque et le travail, sans en faire une contrainte absolue.
- Séparer l'adaptation du jeu, le cœur SMS2MSX et le backend MSX2/V9938.
- Conserver une référence non modifiée pour les comparaisons et les tests de régression.
- Mesurer les coûts de rendu et de transfert avant de figer l'architecture graphique.

## Architecture visée

1. **Game adapter** — données et particularités de Penguin Land.
2. **SMS2MSX Core** — mémoire/banking, VDP abstrait, tiles, sprites, palette, PSG, entrées, IRQ et timing.
3. **MSX2 backend** — registres, ports et commandes V9938.

## État initial

Le dépôt contient le scaffold de développement et le prototype initial du backend V9938. Les compilations z88dk et le chargement d'une ROM2 dans openMSX ont été validés. Le test de lecture/écriture VRAM doit encore être observé et qualifié : le simple démarrage de la ROM ne constitue pas une validation VRAM.

Voir [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md) et [docs/DEVELOPMENT_ENVIRONMENT.md](docs/DEVELOPMENT_ENVIRONMENT.md).

## Règles de travail

- `main` conserve les jalons intégrés.
- Les expérimentations se font sur des branches `work/*` ou `test/*`.
- Chaque résultat matériel/émulateur doit distinguer observation, hypothèse et interprétation.
- Aucun test ne doit être déclaré réussi sans résultat mesuré et reproductible.
- Les journaux de recherche et manifestes d'environnement sont versionnés.
