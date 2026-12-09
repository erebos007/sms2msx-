# Sorties vidéo du prototype natif

Le profil jouable Z80 sélectionne le moteur à la construction via
`SMS2MSX_VIDEO_OUTPUT`. Les valeurs sont `screen4` (par défaut),
`screen4-interpolate` et `screen5`. Comme pour la ROM jouable, il faut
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
