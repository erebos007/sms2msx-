# SMS2MSX

[Read this page in English](README.md)

Portage de **Penguin Land (Sega Master System)** vers **MSX2**, avec une architecture réutilisable destinée à accueillir d'autres jeux SMS.

## Objectifs

- Cible prioritaire : les systèmes MSX2 équipés d'un V9938 et de 128 Kio de VRAM, notamment le Sony HB-F1.
- Préserver le code Z80 original lorsque cela réduit les risques et le travail ; il s'agit d'une préférence de conception, pas d'une contrainte absolue.
- Séparer l'adaptation propre au jeu, le cœur SMS2MSX et le backend MSX2/V9938.
- Conserver une version de référence non modifiée pour les comparaisons et les tests de régression.
- Mesurer les coûts de rendu et de transfert avant de figer l'architecture graphique.

## Architecture visée

1. **Adaptateur du jeu** — données et comportements spécifiques à Penguin Land.
2. **Cœur SMS2MSX** — mémoire et banking, VDP abstrait, tiles, sprites, palette, PSG, entrées, interruptions et timing.
3. **Backend MSX2** — registres, ports et moteur de commandes du V9938.

## État de référence

Le dépôt contient désormais un scaffold fonctionnel et un premier backend V9938. La compilation avec z88dk 2.5, le démarrage d'une cartouche ROM2 dans openMSX 21.0, le test de coordonnées SCREEN 5/HMMM, l'accès indépendant aux banques R#14 0 et 2 depuis le backend C et la comparaison octet par octet des 64 commandes HMMM de band0 sont validés avec le profil émulé Sony_HB-F1. Ces résultats concernent l'émulateur et ne constituent pas une validation sur matériel physique.

Voir [État du projet](docs/PROJECT_STATUS.md), [Point de reprise](docs/SESSION_STATE.md), [Environnement de développement](docs/DEVELOPMENT_ENVIRONMENT.md) et [Consignes de reprise](NEXT_SESSION.md). Organisation du dépôt et règles de continuité : [Plan du dépôt](docs/REPOSITORY_MAP.md).

## Conventions de travail

- Le code, la documentation technique, les commentaires, les noms de fichiers et les messages de commit du projet sont rédigés en anglais.
- Les deux README sont maintenus en parallèle : [English](README.md) · [Français](README.fr.md).
- Tous les commits d'intégration sont effectués directement sur `main`. Aucune branche de travail ni pull request n'est créée sans demande explicite.
- Les résultats obtenus sur émulateur ou matériel distinguent observations, hypothèses et interprétations.
- Un test n'est déclaré réussi qu'à partir d'un résultat mesuré et reproductible.
- Les journaux de recherche et les manifestes d'environnement sont versionnés.
