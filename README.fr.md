# SMS2MSX

[Read this page in English](README.md)

**Démarrer un portage** · [Tutoriel](docs/TUTORIEL_PORTAGE.md) · [Guide pour agents IA](docs/PORTAGE_AGENT.md) · [Contrat du moteur](docs/FRAMEWORK_INPUTS.md)

**SMS2MSX** est un framework réutilisable destiné au portage de jeux Sega Master System vers MSX2. Penguin Land est le portage pilote qui sert à découvrir, concevoir, implémenter et valider le framework SMS2MSX réutilisable. Le framework est extrait progressivement des besoins démontrés par ce jeu réel, plutôt que construit autour d'abstractions prématurées.

## Architecture du projet

- **Socle commun (racine du dépôt) :** toolchain Z80, environnement openMSX et profils machines, ROM système MSX de référence, dépendances de compilation, outils/tests génériques, cœur SMS2MSX réutilisable et backend MSX2/V9938.
- **Modules par jeu (`games/<GameName>/`) :** rétro-ingénierie propre au jeu, adaptateurs, extraction/conversion des données, ressources, tests par niveau, recherches et checkpoints.

La racine est le point d'entrée général de SMS2MSX. Penguin Land est à la fois un module de jeu et le projet pilote d'ingénierie du framework : ses besoins concrets de portage guident la conception des composants réutilisables. Les infrastructures communes ne doivent pas être dupliquées dans les répertoires des jeux.

## Cible matérielle

- Cible prioritaire : MSX2 équipé d'un Yamaha V9938 et de 128 Kio de VRAM, notamment le Sony HB-F1.
- La compatibilité 64 Kio de VRAM est secondaire et ne doit pas contraindre l'architecture, les performances ou la fidélité.
- Préserver les routines Z80 originales comme référence de comparaison lorsque c'est utile, mais optimiser ou spécialiser lorsque les mesures le justifient.

## Architecture du cœur partagé

1. **Adaptateur du jeu** — données et comportements propres au jeu, isolés dans chaque portage.
2. **Cœur SMS2MSX** — mémoire/banking, VDP abstrait, tiles, sprites, palette, PSG, entrées, interruptions et timing.
3. **Backend MSX2** — registres, ports et moteur de commandes du V9938.

## Projet pilote de développement du framework : Penguin Land

Le dépôt contient un premier backend V9938 et un scaffold de développement. La compilation avec z88dk 2.5, le démarrage d'une cartouche ROM2 dans openMSX 21.0, le test de coordonnées SCREEN 5/HMMM, l'accès indépendant aux banques R#14 0 et 2 depuis le backend C et la comparaison octet par octet des 64 commandes HMMM de band0 sont validés avec le profil émulé Sony_HB-F1. Ces résultats concernent l'émulateur et ne constituent pas une validation sur matériel physique.

Voir les [principes d'architecture et d'extraction du framework](docs/FRAMEWORK_ARCHITECTURE.md), [portages de jeux](games/README.md), [Penguin Land](games/PenguinLand/README.md), [l'état du projet](docs/PROJECT_STATUS.md), [le point de reprise](docs/SESSION_STATE.md), [l'environnement de développement](docs/DEVELOPMENT_ENVIRONMENT.md) et [les consignes de reprise](NEXT_SESSION.md).

## Conventions de travail

- Les noms du code et les messages de commit sont en anglais. Le tutoriel et le contrat du moteur sont disponibles en français.
- Les README anglais et français sont maintenus en parallèle.
- Les règles de branche, de publication et de fusion sont dans [AGENTS.md](AGENTS.md).
- Les résultats obtenus sur émulateur ou matériel distinguent observations, hypothèses et interprétations.
- Un test n'est déclaré réussi qu'à partir d'un résultat mesuré et reproductible.
- Les journaux de recherche et les manifestes d'environnement sont versionnés.
