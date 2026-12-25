# Tutoriel SMS2MSX — porter un jeu complet

Pour garder le code Z80 du jeu et ne refaire que l’affichage, en SCREEN 5 sur MSX2 et MSX2+, voir [MOTEUR_SMS_VERS_MSX.md](MOTEUR_SMS_VERS_MSX.md).

Ce guide décrit le portage d’un jeu SMS vers un MSX2 avec V9938 et 128 Kio de VRAM. Le socle Z80 fournit la boucle de simulation, les entrées, la cadence adaptative, les accès PSG et les transactions VDP. Le module du jeu prend en charge les règles, les actifs et leur présentation. Le porteur choisit le degré de fidélité et les changements propres à son édition.

## 1. Réunir les entrées

| Entrée | Attendu | Si elle manque |
|---|---|---|
| Sources SMS | Arborescence complète, ASM Z80, includes, macros, scripts de build, assembleur et version. Inclure les binaires pointés par les sources. | Identifier le flux de build et les dépendances avant de porter les routines concernées. |
| Référence exécutable | ROM SMS obtenue depuis ces sources si possible, région, cadence PAL/NTSC, SHA-256. | Construire la ROM depuis le projet SMS. Si l’exécution reste impossible, noter ce que seule la lecture de l’ASM permet de vérifier. |
| Sprites et tuiles | Actifs dans leur format natif, ou exports indexés avec taille, indices, palette, transparence, points d’ancrage, ordre des plans, flips et frames. | Les sprites peuvent rester dans les banques SMS. Fournir offsets ou labels, format des plans et compression connus. L’extracteur appartient au module jeu. |
| Niveaux | Plans, tables de métatuiles, objets, déclencheurs, collisions et transitions. | Retrouver les tables dans l’ASM et capter un relevé de terrain sous émulateur pour vérifier leur décodage. |
| Graphismes fixes | Écrans titre, menus, HUD, transitions et fin, y compris palettes et mode d’affichage. | Les reconstruire depuis les données et le code d’affichage quand les sources les contiennent. |
| Son | Pilote SN76489, partitions, bruitages, priorités et cadence. Une trace PSG horodatée complète la référence. | Capturer le flux depuis le pilote source et identifier les événements qui l’émettent. |
| Parcours de référence | Quelques entrées reproductibles, état de départ et résultat attendu pour le premier niveau et les cas limites. | Enregistrer un parcours court, puis étendre la couverture jusqu’à la fin du jeu. |

Le build accepte les fichiers aux chemins indiqués dans la commande ou dans l’adaptateur. Le dossier `games/<jeu>/` peut contenir le code d’adaptation, les scripts d’extraction, les manifests et les tests. Dans ce dépôt, les fichiers de travail privés restent locaux et les sorties générées vont dans `build/`.

## 2. Installer le pipeline

Utiliser un environnement Linux x86-64 compatible Debian ou Ubuntu. Sous Windows, ouvrir WSL2 et cloner le dépôt depuis le shell Linux. Un dossier de travail sur le système de fichiers Linux accélère les petits accès de l’assembleur. Utiliser des fins de ligne LF pour les scripts. Si un ancien checkout produit `Illegal option -\r`, reprendre les scripts depuis un checkout Linux propre.

| Outil | Version du DevLab | Rôle |
|---|---|---|
| z88dk et z88dk-z80asm | 2.5 | Assemblage, édition de liens, cartes de symboles et empaquetage des cartouches MSX. |
| openMSX | 22.0 | Vérification MSX2, replays de clavier, lectures VRAM et PSG. Le profil de test C-BIOS possède 64 Kio de RAM et 128 Kio de VRAM. |
| Gearsystem | 3.9.25 | Référence SMS pour les traces d’entrée et les comparaisons. Le binaire Linux nécessite SDL3. |
| Python 3, Git, make, Xvfb et xauth | Versions de la distribution choisie | Génération d’actifs, contrôles et exécution d’openMSX sans affichage. |
| Assembleur du jeu SMS | Selon le jeu | Reconstruction de la référence. Pasmo ou WLA-DX peuvent être nécessaires selon les sources. |
| Outils graphiques ou audio | Selon les extracteurs du jeu | Installer uniquement les dépendances déclarées par les recettes du port. Les vérifications du cœur n’exigent aucun paquet Python supplémentaire. |

Depuis la racine du dépôt, sur un DevLab neuf avec accès réseau :

```sh
sudo sh environment/install-dependencies.sh
sh devlab/bootstrap.sh
. ./tools/env.sh
sh devlab/doctor.sh
make framework-check
```

Le bootstrap installe les versions du DevLab et exécute son diagnostic. Le paquet hors ligne est une autre voie d’installation, documentée dans [DevLab PACKAGE](../devlab/PACKAGE.md). Un DevLab déjà fonctionnel est à réutiliser via son script d’activation. Les variables `SMS2MSX_TOOLS_ROOT`, `Z88DK_HOME`, `OPENMSX_HOME` et `GEARSYSTEM_HOME` peuvent pointer vers cet environnement.

`doctor.sh` teste les exécutables et les dépendances dynamiques de Gearsystem. Si SDL3 reste introuvable, utiliser le préfixe de bibliothèques du DevLab ou les paquets compatibles avec la distribution et recommencer le diagnostic. Les BIOS Sony et Philips sont requis seulement pour émuler ces modèles avec leurs BIOS spécifiques. Les tests génériques utilisent C-BIOS. Si openMSX signale un C-BIOS absent, placer les trois fichiers C-BIOS qui correspondent aux empreintes dans `$OPENMSX_USER_DATA/machines/` ou `$OPENMSX_USER_DATA/systemroms/`. Les noms et les SHA-1 figurent dans le profil [C-BIOS_MSX2_64K.xml](../tests/openmsx/machines/C-BIOS_MSX2_64K.xml).

`make framework-check` teste les appuis brefs en ROM2 et les quatre combinaisons ASCII8 SCREEN 4 et SCREEN 5 en 50 et 60 Hz. Il affiche les validations d’entrées, PSG, VRAM et cadence. Il s’exécute sans fichiers de jeu. `sh devlab/validate-local.sh` vérifie séparément les outils et scénarios du dépôt sans lancer les émulateurs.

## 3. Construire et comparer une première scène

1. **Figer la référence.** Relever la version du jeu et de l’assembleur, lancer le build SMS et enregistrer son empreinte. Choisir une scène qui exerce les entrées, un mouvement, une collision, une animation, la caméra s’il y en a une et un son. Capturer les états et les entrées à des ticks repérables.
2. **Tracer la frontière matérielle.** Identifier démarrage, interruptions, mapper, VDP, pad, PSG et sauvegarde. Séparer ces accès des routines de logique. Pour reloger du code SMS, examiner les vecteurs, les pointeurs absolus, les tables d’appels, les banques et les zones RAM occupées par le BIOS MSX. Préserver les effets de bord, les signed compares et les calculs à virgule fixe.
3. **Brancher l’adaptateur Z80.** Exporter `sms2msx_game_init`, `sms2msx_game_tick` et `sms2msx_game_present`. Le premier fournit les fréquences physique et logique. Le deuxième reçoit les boutons maintenus et les nouveaux appuis. Le dernier présente l’état. Le [contrat des entrées](FRAMEWORK_INPUTS.md) donne les registres, les bits et le comportement de rattrapage.
4. **Démarrer sur MSX2.** Pour un premier démarrage, le mapper ROM2 est adapté à une ROM courte. Passer à ASCII8 quand le plan de banques ou la taille des données l’exige. Placer les ressources en banque et vérifier le retour à la banque appelante. Choisir la taille finale d’après le jeu. Comparer les cartes de liaison et le contenu réel avant de modifier les options.
5. **Comparer le même scénario.** Jouer depuis un démarrage normal, sans écrire en RAM ni en VRAM. Comparer actions, mouvements, animation, sons, collisions, compteurs et progression. Une sonde au débogueur peut isoler une branche et reste une preuve distincte du replay.

### Exemple reproductible de build

Ces commandes utilisent l’adaptateur de démonstration. Dans le module du jeu, remplacer les fichiers ASM de l’exemple par l’adaptateur et les tables issues des générateurs.

```sh
mkdir -p build
SMS2MSX_CARTRIDGE=ASCII8 sh tools/build-framework-rom.sh build/scene \
    -Ca-DSMS2MSX_DEMO_VIDEO=5 tests/framework/demo.asm \
    tests/framework/demo_video.asm tests/framework/demo_assets.asm
python3 tests/framework/verify_runtime.py build/scene.rom 60 5 ASCII8
```

Le build produit `scene.rom` et sa carte `scene.map` ainsi que des fichiers intermédiaires. Le vérificateur de cet exemple attend les symboles et le scénario de la démo. Pour le jeu, écrire un replay correspondant aux entrées réelles et aux invariants du port.

## 4. Porter les actifs, le rendu et le son

**Pipeline des actifs.** Extraire les motifs, plans et tables via les routines de chargement SMS. Utiliser un format intermédiaire déterministe, avec coordonnées, noms, dimensions, palettes et transparence. Prévisualiser à la résolution native et comparer au rendu SMS. Le build cible charge des tables ASM ou du binaire inclus. Les générateurs se rejouent depuis les mêmes sources et conservent les ancrages, les dimensions et les proportions. Pour un bitmap SCREEN 5 déjà empaqueté, utiliser la commande ci-dessous et le chargeur RLE du backend.

```sh
python3 tools/mapper/pack_frontend_bitmap.py pixels.bin build/pixels.rle
```

**Vidéo.** Garder les coordonnées logiques dans WORLD, puis projeter en SCREEN avec la caméra. En SCREEN 4, la PNT représente l’affichage. Charger les tuiles et la SAT selon les règles par ligne du V9938. En SCREEN 5, traiter les zones modifiées, les copies VDP et la synchronisation des pages avant publication. Pour le défilement, tester le recyclage des bords et les mutations du décor au même tick que la simulation. Les renderers complets restent des adaptateurs du jeu. Les primitives disponibles sont référencées dans [l’architecture](FRAMEWORK_ARCHITECTURE.md) et les [recettes](../skills/sms2msx-port/references/recettes.md).

**Audio.** Relever d’abord les écritures SN76489 et leur cadence source. Convertir périodes, bruit et volumes vers AY. Fixer la politique de conflit musique/bruitage et le rétablissement du canal après un effet. Programmer le service audio à la cadence temporelle voulue, indépendamment des présentations sautées et des ticks de rattrapage. Vérifier le son aux transitions, écrans d’attente, pertes de vie et pauses. Le framework donne un accès PSG et une recette. Le player musical est fourni par l’adaptateur.

**Performance.** Compter ticks, images distinctes et VBlanks sur un même parcours, en PAL et NTSC. Séparer préparation CPU, transferts VRAM et attente HMMM. Tester avec le son et les collisions actifs. Mesurer les cas chargés en plus de la médiane. Comparer les binaires et la taille utile des banques lorsque les options du compilateur changent. Réexécuter le parcours pour contrôler la fidélité après une optimisation. Une mesure openMSX reste une mesure d’émulateur.

## 5. Étendre au jeu entier et livrer

| Lot | À intégrer | Preuve de sortie |
|---|---|---|
| Jouabilité | Tous les acteurs, collisions, déplacements, commandes et animations | Replays des actions et des cas limites depuis les entrées normales. |
| Campagne | Toutes les cartes, objectifs, transitions et fins de niveau | Parcours complets au clavier ou à la manette pour chaque niveau livré. |
| Présentation et audio | Titre, options, HUD, transitions, fin, musiques et bruitages | Captures de référence, comparaison de la cadence, essais en charge. |
| Persistance | Progression, options et éditeur si le jeu en dispose | Sauvegarde puis redémarrage, effacement si prévu, compatibilité avec les données existantes. |
| Distribution | ROM, mapper, contrôles, build reproductible et dossier de validation | Taille et empreinte de la ROM, marge des banques, profil et statut des essais PAL/NTSC et matériels. |

Tenir la [liste des lots](FRAMEWORK_LOTS.md). Grouper les corrections liées avant une compilation de validation et une seule release. Une correction isolée peut justifier un build si elle bloque la suite. Consigner ce qui a été traversé, comparé, vérifié matériellement ou reste à tester. Répartir les conclusions par niveau et profil.

## Utilisation par un agent IA

Le [guide opérationnel pour agent](PORTAGE_AGENT.md) indique les pièces à lire dans l’ordre, une demande type et le format des preuves. Le dépôt inclut aussi le [skill SMS2MSX](../skills/sms2msx-port/SKILL.md).
