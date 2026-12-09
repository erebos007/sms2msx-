# Sorties vidéo du prototype natif

Le profil jouable Z80 sélectionne le moteur à la construction via
`SMS2MSX_VIDEO_OUTPUT`. Les valeurs sont `screen4` (par défaut),
`screen4-interpolate`, `screen5` et `screen5-blit`. Comme pour la ROM jouable, il faut
la ROM SMS originale et les options `SMS2MSX_B2_LIVE=1`,
`SMS2MSX_EGG_PLAYABLE=1` et `SMS2MSX_ONEGG_EXPERIMENT=1`.

La sortie commune s'intercale entre les services des acteurs et la
validation du transfert. Le jeu reste propriétaire de l'état, de la
collision et de la caméra demandée. La sortie reçoit les octets de
mutation et la position demandée. Le moteur confirme le transfert avant
que la boucle valide le déplacement. Le découpage réutilise encore les
transactions de la table des noms SCREEN 4. En SCREEN 5, chaque entrée
est traduite en 8 lignes bitmap de la même tuile compilée, dans un anneau
de 256 lignes. Le prototype conserve les sprites matériels et utilise
leurs motifs et leurs couleurs existants. La phase d'animation des
tuiles du décor est encore spécifique au SCREEN 4.

Le mode interpolé garde les motifs et les couleurs établis. La trame
intermédiaire envoie uniquement les premières entrées du SAT qui
appartiennent au pingouin avec des coordonnées médianes. Elle peut aussi
avancer la caméra d'un pixel quand la ligne visible est déjà résidente.
Les déplacements hors de la plage de l'interpolation et la terminaison
SAT D8h sont exclus. L'actualisation des entrées utilisateur et des
collisions conserve la cadence des ticks.

## Mesure et vérification

Sur 240 trames, avec la même séquence de commandes MSX dans openMSX et
la ROM ASCII8, les compteurs relevés sont les suivants. PAL est activé
dans le registre de mode de l'émulateur pour ce test. Une présentation
complète peut contenir des poses répétées. La dernière colonne observe
les coordonnées de la première entrée du SAT.

| Sortie | Fréquence | Ticks | Présentations complètes | Intermédiaires | Changements X/Y du SAT |
| --- | --- | ---: | ---: | ---: | ---: |
| SCREEN 4 | NTSC | 116 | 116 | 0 | 82 |
| SCREEN 4 interpolé | NTSC | 115 | 115 | 26 | 106 |
| SCREEN 5 | NTSC | 118 | 118 | 0 | 85 |
| SCREEN 4 | PAL | 120 | 120 | 0 | 86 |
| SCREEN 4 interpolé | PAL | 119 | 119 | 26 | 111 |
| SCREEN 5 | PAL | 120 | 120 | 0 | 86 |

La variante `SMS2MSX_VIDEO_SOUND_RESERVE=1` ajoute environ 1 ms de travail
CPU à chaque tick pour tester de la marge. Elle ne contient pas le
pilote son. Sur la même mesure NTSC, le SCREEN 4 interpolé présente
115 images complètes et 26 intermédiaires. Le SCREEN 5 présente 117
images complètes. Cela ne reproduit pas le test bitmap d'Armada, qui
masquait la préparation CPU sous des commandes VDP asynchrones.

Le parcours court valide le creusement, la chute de l'œuf et les
80 premiers pixels de défilement pour les trois sorties, sur les deux
mappers et les deux profils MSX2. En SCREEN 5, il compare aussi la
dernière ligne visible aux tuiles sources pour vérifier qu'elle a déjà
été produite dans l'anneau. Les captures et compteurs se trouvent dans
`validation-locale/video-outputs` et dans le dossier `video-outputs-reserve`.

## Pingouin bitmap intégré au niveau

`screen5-blit` utilise les 36 poses du pingouin tirées de la ROM SMS.
Le générateur décode les mêmes motifs et placements que le générateur
de sprites SCREEN 4. Il garde la géométrie des pixels et réserve
l'index 0 à la transparence. Chaque couleur opaque prend l'entrée
opaque la plus proche dans la palette de jeu. Le V9938 copie ensuite
le rectangle opaque utile de chaque pose avec LMMM transparent.
Le chemin SAT reste disponible aux bords de l'anneau et pour les
autres acteurs.

| Page SCREEN 5 | Contenu |
| --- | --- |
| 0 et 2 | Pages affichées en alternance, avec fond et pingouin |
| 1 | SAT, couleurs et motifs des sprites existants, puis atlas des poses à B000h |
| 3 | Copie propre du fond |

Le moteur lance la restauration HMMM du rectangle de la page cachée
avant de préparer les sprites matériels. Lors d'une modification du
terrain, le Z80 écrit les tuiles dans la page propre une seule fois.
Le V9938 les réplique dans les deux pages d'affichage, puis compose
le pingouin. Le Z80 peut préparer la page SAT pendant ce dernier
transfert. Le moteur attend la fin de la commande avant de basculer
le fond au VBlank. Les deux pages sont mises à jour dès la transaction
de terrain, y compris la page visible.

Pour réutiliser cette organisation, le jeu fournit des transactions de
terrain, la caméra et une pose avec ses coordonnées. Le rendu peut
alors choisir une sortie SAT ou bitmap sans déplacer la simulation.
Le générateur d'atlas et le choix de pose restent spécifiques à
Penguin Land. L'ordre entre acteurs bitmap et acteurs matériels est
fixé par la superposition du V9938, qui place les sprites matériels
devant le bitmap.

### Mesure avec 1 ms de travail CPU simulé

Même séquence de commandes, 240 trames de sortie openMSX, ROM ASCII8.

| Sortie | NTSC ticks / présentations / intermédiaires | PAL ticks / présentations / intermédiaires |
| --- | ---: | ---: |
| SCREEN 4 | 115 / 115 / 0 | 120 / 120 / 0 |
| SCREEN 4 interpolé | 114 / 115 / 26 | 119 / 119 / 26 |
| SCREEN 5 avec sprites matériels | 118 / 117 / 0 | 119 / 119 / 0 |
| SCREEN 5 avec pingouin bitmap | 118 / 118 / 0 | 120 / 120 / 0 |

La bascule du SCREEN 5 bitmap reste à environ 29,5 images de jeu/s en
NTSC et 25,1 en PAL. Le SCREEN 4 interpolé présente environ 35,2 images/s
en NTSC et 30,3 en PAL sur ce parcours. L'écart d'une unité entre ticks
et présentations provient de la phase de la boucle au début ou à la fin
de l'échantillon. Le coût réservé au son est une charge artificielle.

Le parcours court valide les entrées, le creusement, la chute de l'œuf
et une ligne de fond nouvellement visible dans les quatre sorties.
Le test bitmap vérifie 80 compositions consécutives par mapper,
sur les deux pages affichables. Il compare chaque octet de la page
en VRAM au fond propre et à la pose source, y compris hors du rectangle
du pingouin. Les captures, journaux et scripts sont dans
`validation-locale/video-outputs-hybrid`.

Les points d'arrêt openMSX, relevés sur 100 ticks du mode bitmap, donnent
une médiane de 23,85 ms avant l'attente VBlank. Les médianes par étape
sont de 10,63 ms pour la simulation, 10,59 ms pour la préparation des
acteurs et la réserve de 1 ms, puis 3,14 ms pour les transferts et la
synchronisation VDP. Ces mesures expliquent le rythme d'une présentation
complète toutes les deux trames sur ce parcours. Les durées pré-VBlank
sont à comparer à 16,69 ms en NTSC et 19,94 ms en PAL.
Le relevé brut et son script sont dans le même dossier de validation.

Les parcours complets SCREEN 4 interpolé et SCREEN 5 bitmap passent
jusqu'au chargement du deuxième niveau sur C-BIOS MSX2 et Sony HB-F1,
en ASCII8 et ASCII16, sans dépassement VBlank enregistré sur ces
replays. Le mode bitmap passe aussi les scénarios de creusement, de
collision et reprise du contrôle, de blocs mobiles, d'attaque Cameel et
de score de fin de manche sur les quatre combinaisons. Les ROM sans
charge CPU artificielle passent le parcours court sur les mêmes cibles
et sont disponibles dans `validation-locale/video-outputs-hybrid-release`.
