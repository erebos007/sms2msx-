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

### Profil détaillé de la préparation des acteurs

Un second relevé openMSX sur 100 ticks NTSC, avec la ROM ASCII8 et la
réserve CPU simulée, situe la construction et le découpage du SAT à
5,09 ms en médiane. La résolution des motifs et la comparaison des
couleurs prennent 2,68 ms en médiane et atteignent 12,63 ms. Les
transferts et la synchronisation VDP prennent 3,14 ms en médiane.
Les scripts `profile-bitmap-detail.py` et `profile-bitmap-sat.py` et leurs
relevés sont dans `validation-locale/video-outputs-hybrid`.

Une publication à chaque VBlank NTSC doit tenir dans 16,69 ms, y compris
la publication et le travail couru à chaque trame. La priorité est de
réutiliser les descripteurs des acteurs et les références aux motifs
résidents lorsqu'une pose ne change pas. La caméra, le clipping et les
coordonnées restent à actualiser. La validation doit couvrir les pics
de coût en plus de la médiane, notamment les changements de pose et
l'entrée simultanée de plusieurs acteurs à l'écran.

Le MSX2 Technical Handbook décrit le défilement R#23 et les commandes
HMMM et LMMM déjà utilisées par le moteur. Le tableau Z80 Documented
donne 16 T pour OUTI et 21 T pour les répétitions d'OTIR, hors attente
machine. La primitive SAT dispose déjà d'un chemin OUTI déroulé.
Généraliser ce déroulage aux transferts restants ne traite pas la majeure
partie du budget mesuré et doit respecter le débit du port VRAM.

### CPU, cartouche et VRAM

Le chapitre 1 du MSX2 Technical Handbook donne 3,579545 MHz pour
le Z80A, soit environ 59 700 périodes d'horloge par trame NTSC et
71 400 en PAL. Il décrit aussi les slots de 64 Kio découpés en pages
de 16 Kio. Les banques ASCII8 et ASCII16 de la cartouche sont un
mécanisme distinct. Le trampoline z88dk enregistre la pile et la banque
courantes et restaure la banque au retour, avec deux écritures de
mapper par commutation pour ASCII8.

La sonde `profile-bitmap-banks.py` compte 18 appels bancarisés en médiane,
19 au maximum sur 100 ticks NTSC, en ASCII8. Le trampoline ASCII8
représente environ 2,1 ms par tick médian au coût nominal des instructions,
hors attentes machine. Seule une partie est récupérable. Le fichier map
place la fin de la zone fixe à 5077h. Il reste environ 11,9 Kio avant la
limite de la fenêtre fixe à 8000h, sous réserve d'un nouvel assemblage
pour chaque mapper. Ce placement permet de tester un résolveur rapide
des motifs résidents en banque fixe, avec traitement des défauts de
cache en banque paginée. Les motifs et les couleurs actifs et préparés
doivent rester protégés jusqu'à la publication.

R#17 adresse indirectement les registres de commande et s'incrémente
pendant leur écriture. R#23 fait défiler l'anneau sur 256 lignes.
La copie du fond et le dessin LMMM accèdent à la VRAM via le V9938.
Le temps écoulé autour du VDP inclut aussi le lancement, les transferts
SAT et les attentes, et ne constitue pas un temps de blit isolé.

### Résolveur en ROM fixe et lancement anticipé du blit

Le résolveur de motifs résidents s'exécute en ROM fixe. Le premier
défaut de cache passe en banque 5 une seule fois pour terminer le SAT.
La protection des motifs actifs et préparés continue d'utiliser les
époques du cache. Les palettes modifiées sont copiées par blocs de
16 octets avec LDI déroulé. En SCREEN 5, on conserve le compteur
d'animation consulté par les collisions et on évite la copie des
données graphiques réservées au SCREEN 4.

Quand le moteur n'a pas de mutation du décor à publier, la pose lance
le LMMM pendant la préparation des autres acteurs. En cas de
mutation, les copies du fond précèdent toujours le blit. Le moteur
attend la fin de la commande avant la bascule.

Sur 100 ticks NTSC, la médiane avant VBlank passe de 23,85 à 21,44 ms,
le pic de 34,59 à 33,24 ms et le nombre médian d'appels bancarisés de
18 à 17. Dans la variante intermédiaire, avec le résolveur en ROM fixe
et le blit tardif, l'attente de fin de commande mesurait 2,81 ms en
médiane. Elle passe à 0,05 ms avec le lancement anticipé. Les mêmes
commandes clavier, sur 240 trames, donnent 120 présentations complètes
en NTSC et 120 en PAL, avec la réserve CPU simulée. La ROM reste
au-dessus du budget d'une trame NTSC. Les replays, scripts et relevés
sont dans `validation-locale/video-outputs-overlap`.

Le contrôle de la ligne entrante a aussi révélé une écriture VRAM
interrompue dans le SCREEN 5 à sprites matériels. Le transfert anticipé
des rangées protège maintenant le verrou d'adresse VDP avec DI/EI.
Les quatre combinaisons machine et mapper passent ce contrôle.

### Chemins courts des collisions

Dans le cas statique, les deux points d'appui de l'œuf partagent le
calcul de la ligne du terrain. Les acteurs mobiles et les portes
gardent le traitement général. En chute, le lecteur de classe utilise
les registres et l'appel bancarisé de la roche est évité si elle est
inactive. Le joueur appelle la marche en ROM fixe et regroupe les pas
verticaux tant que ses sondes restent dans la même rangée de tuiles.
En présence d'une roche, les appuis de descente sont vérifiés pixel
par pixel.

Sur le parcours complet NTSC C-BIOS ASCII8, les deux versions
comptent 3 945 services joueur et œuf, dont 3 474 en état 12h et 471
en état 13h. Pour l'œuf au sol, la médiane passe de 2,490 à 1,475 ms.
En chute, elle passe de 1,018 à 0,775 ms. Le parcours court de mesure
passe de 21,44 à 21,21 ms avant VBlank en médiane, avec un maximum de
33,01 ms et 120 présentations sur 240 trames en NTSC comme en PAL.
Les 36 replays SCREEN 4 et SCREEN 5 blit passent. Les relevés et la
sonde du parcours sont dans `validation-locale/video-outputs-physics-final`.

### Publication dans le premier VBlank disponible

Le mode `screen5-blit` restaure la page cachée dès le début du tick
et prépare toujours le SAT dans la page inactive. Après la fin des
transferts, la publication ne comporte que les écritures R#2, R#23
et R#5. Le Z80 peut utiliser le VBlank déjà commencé si un nouvel
événement vertical est signalé, si le front de retour horizontal a été
observé et si la dernière lecture S#2 confirme que la fenêtre verticale
est encore ouverte. Sinon, il attend le prochain front vertical.
Un essai basé sur le seul bit VR a débordé sur certaines trames.
Le contrôle du front horizontal et la seconde lecture sont nécessaires
dans cette implémentation.

Sur le parcours complet C-BIOS ASCII8 avec la réserve CPU simulée, on
mesure les 3 942 intervalles entre bascules de page avant la victoire.
Un intervalle d'une période VDP correspond à une publication dès le
premier VBlank suivant. Le PAL est sélectionné via R#9 dans le test.

| Standard | Premier VBlank avant | Premier VBlank après | Images de jeu/s avant | Images de jeu/s après |
| --- | ---: | ---: | ---: | ---: |
| NTSC | 14,5 % | 32,9 % | 31,35 | 34,71 |
| PAL | 52,6 % | 77,1 % | 33,10 | 39,65 |

Sur la séquence courte de cadence, le NTSC reste à 120 présentations
sur 240 trames. Le PAL passe de 120 à 169. Les mesures comparent les
images complètes et utilisent les mêmes entrées. Le gain varie selon
la scène. L'avancement du jeu suit encore les ticks existants et
accélère sur les passages où davantage de ticks sont présentés.

Le script de mesure et les résultats sont dans
`validation-locale/video-outputs-vblank-recheck`. Les timings HR et VR
ont été contrôlés dans openMSX. Une validation sur machine physique
reste à faire.

### Cadence de simulation et frameskip

Avec `SMS2MSX_FAST_GAME=auto`, le profil SCREEN 5 blit vise un tick de
jeu par VBlank BIOS. Quand un tick suivant est déjà dû, le moteur
peut sauter le rendu du tick courant tout en appliquant les mutations
de terrain. Il limite à trois les rendus consécutifs sautés et borne
le retard à rattraper. Les publications attendent le VBlank sans
consommer l'interruption utilisée par JIFFY.

Sur le test NTSC, la marche sur 64 pixels prend 1,085 s contre 1,068 s
sur SMS. Le compteur perd une unité en 2,144 s contre 2,136 s.
Les parcours courts sur les deux mappers et les deux profils MSX2
passent. Le mode vise environ 60 ticks/s en NTSC et 50 ticks/s en PAL.
Le réglage est validé sur le test de cadence NTSC, avec des relevés
dans `validation-locale/video-outputs-fast-game-auto`.

Contrôle NTSC sur Armada avec le cœur Gearsystem de Chimera et le
projet START02 du propriétaire, relu dans une instance indépendante.
Le cœur annonce 59,923 Hz. openMSX Windows 22.0 utilise C-BIOS MSX2+,
le mode NTSC (R#9 bit 1 à zéro), la ROM adaptative et 100 % de vitesse.
La durée murale de la fenêtre stable est 3,151 s pour 3,154 s émulées.
La marche sur 64 pixels prend 1,068 s côté Chimera et 1,085 s côté
openMSX, avec 15 changements de pose relevés de chaque côté.
Time perd une unité en 2,136 s et 2,144 s respectivement.
Au repos, Chimera présente 28 changements de pose sur 3,65 s,
openMSX en présente 26 sur 3,57 s. Les mesures couvrent le début du
niveau. Le débit réel de la fenêtre graphique Chimera, les autres
acteurs et les transitions de fin de manche demandent un relevé
distinct. Les traces se trouvent dans `validation-locale/video-outputs-fast-game-auto`.

La méthode réutilisable est décrite dans
[Timing and rendering for SMS2MSX ports](../architecture/MSX_TIMING_AND_RENDERING.md).
Sur Armada, le relevé en lecture réelle confirme que Chimera passe
d'environ 60 à 30 images/s en arrière-plan, à 100 % de vitesse
configurée. Le compteur SMS met alors 4,28 s par unité, contre
2,16 s quand Chimera retrouve le premier plan.

Le profil retenu pour les nouveaux essais jouables est
`SMS2MSX_VIDEO_OUTPUT=screen5-blit SMS2MSX_FAST_GAME=auto`, avec
les options natives décrites en début de rapport.

Le gel apparent à Time 81 est reproductible après trois pertes
contre le Cameel sans entrée. La télémétrie indique zéro vie et
aucune transaction de terrain en échec. La ROM entre alors dans
l'attente volontaire d'un nouvel appui. Elle présente désormais
un écran GAME OVER en texte BIOS. Le redémarrage réinitialise les
vies et restaure le rendu adaptatif. Le scénario de dernière vie
passe sur C-BIOS MSX2 et Sony HB-F1 en ASCII8 et ASCII16.

### Premier effet sonore natif

L'appel à 0E98h dans la ROM SMS envoie la requête sonore 86h après
avoir fixé la vitesse verticale du saut. La capture SN76489 donne
dix périodes de ton et leurs atténuations, puis une extinction.
Le port utilise le canal C de l'AY-3-8910 et avance l'effet à chaque
tick de jeu, y compris si son affichage est sauté. L'échelle
de volume est une transposition et le timbre reste celui de l'AY.

Quatre essais openMSX avec un vrai appui sur Espace vérifient la
séquence et en enregistrent le son. L'effet dure environ 158 à
179 ms dans ces essais et coûte au plus 0,077 ms CPU par tick
actif. Le parcours C-BIOS ASCII8 atteint le niveau 2 sans dépassement
VBlank enregistré. Relevés dans `validation-locale/video-outputs-adaptive-psg`.

Les actions du bouton 2 sur les classes 20h et 40h reprennent les
requêtes SMS 87h et 89h. Le son part après confirmation de l'action.
Le parcours complet C-BIOS ASCII8 vérifie les actions 20h et atteint
le niveau 2. Une sonde du lecteur PSG vérifie les onze et dix-neuf
ticks des deux effets, avec injection de la classe 40h à l'entrée
du lecteur. Le son du saut passe toujours sur les quatre cibles.
