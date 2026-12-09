# Budget de trame Z80 pour le portage MSX2

Calculer la cadence du jeu à partir de son compteur de services, relevé une
fois par trame vidéo. Les relevés ci-dessous couvrent 240 trames NTSC. Le VDP
MSX2 reste à 59,92 Hz dans openMSX.

| Exécutable | Services sur 240 trames | Services par seconde |
| --- | ---: | ---: |
| SMS, Gearsystem | 240 | ≈ 60 |
| MSX2, ROM avant la conversion intégrale | 73 | 18,23 |
| MSX2, Z80 intégral ASCII8 | 114 | 28,46 |
| MSX2, Z80 intégral ASCII16 | 116 | 28,96 |

| Profil MSX2 ASCII8, 32 services | Avant | Z80 intégral |
| --- | ---: | ---: |
| Préparation CPU, médiane | 44,52 ms | 23,29 ms |
| Construction SAT, couleurs et cache, médiane | 21,69 ms | 11,41 ms |
| Transferts VDP mesurés en VBlank, médiane | 2,10 ms | 1,79 ms |
| Préparation CPU, maximum | 62,41 ms | 34,74 ms |

Une trame NTSC offre environ 16,69 ms. Les transferts en VBlank sont
déjà effectués par blocs de huit OUTI avec le reste traité séparément.
La préparation CPU médiane occupe encore plus d'une trame.

## Correctifs TIME et réapparition

Après les correctifs, les deux mappers donnent 116 services sur 240 trames,
soit 28,96 services/s. Sur 32 services ASCII8, la préparation CPU passe de
23,29 à 22,67 ms en médiane. Le bloc SAT, couleurs et cache passe de 11,41 à
10,42 ms. Les transferts mesurés en VBlank prennent 1,88 ms. La sonde de sol
du joueur reçoit ses coordonnées dans les registres et le HUD construit ses
sept entrées en une passe.

Le HUD TIME utilise les traits des glyphes SMS sur un fond sombre. Les
entrées passent après le pingouin, l'œuf et son repère dans le SAT pour
préserver leur priorité matérielle. Les mesures de ce lot sont dans
`validation-locale/vdp-framerate/native-hit-clock-priority`.

## Chemins courants et conversion des sprites

La seconde mesure place les points d'arrêt autour des appels dans la partie
fixe de la ROM. Des points d'arrêt posés directement dans la fenêtre du
mapper avaient attribué des exécutions d'une autre banque à Gangow et
Cameel. Les comparaisons ci-dessous couvrent les mêmes 32 services ASCII8.

| Poste | Avant | Après |
| --- | ---: | ---: |
| Préparation CPU médiane | 22,67 ms | 20,17 ms |
| Préparation CPU maximale | 35,67 ms | 33,09 ms |
| Service Gangow | 3,47 ms | 2,35 ms |
| Service de l'œuf | 2,92 ms | 2,52 ms |
| Caméra et PNT | 0,82 ms | 0,41 ms |
| Sprites, motifs et couleurs | 10,50 ms | 9,93 ms |
| Validation PNT et télémétrie | 0,92 ms | 0,51 ms |
| Transferts VDP en VBlank | 1,88 ms | 1,88 ms |

Les appels aux Gangow dormants et aux emplacements inactifs ont été
supprimés. L'œuf évite le changement de banque si aucun bloc mobile ne
peut le porter. La boucle saute la transaction PNT quand la ligne demandée
est déjà présente et que la file est vide. Le cache des motifs utilise un
numéro de génération. Le rebouclage conserve les protections du SAT affiché
et élimine la rotation des 64 marqueurs à chaque service. Les identifiants
des palettes restent connus au-delà du terminateur du SAT, puisque les
couleurs correspondantes restent en VRAM.

`Object_AddSprites` dans le source SMS ajoute les décalages X/Y aux
métasprites et copie les numéros de tuiles dans deux tampons.
`Gfx_FrameUpdates` charge les motifs animés dans des emplacements VRAM fixes
lorsque l'image change. Sur MSX, la conversion des pixels et des couleurs a
lieu à l'assemblage. Le coût en cours de jeu vient de l'émission des couches
du SAT, des couleurs par ligne et de la gestion des motifs résidents.

L'ancien convertisseur fusionnait les couleurs restantes dans la couche
dominante. Le convertisseur choisit maintenant les deux couleurs V9938 qui
minimisent l'écart parmi les couleurs candidates de la ligne. Chaque
pixel conserve ses coordonnées. Le convertisseur vérifie que l'union des
deux masques correspond exactement aux pixels opaques SMS et qu'ils ne
se recouvrent pas. Une vérification indépendante couvre 65 792 positions
dans 257 blocs de 16×16, dont 18 387 pixels opaques. L'écart colorimétrique
passe de 39 897 à 21 010 dans ce modèle RGB. La sélection des couleurs
utilise leur proximité sans pondération spéciale.

La ROM ASCII8 produit 119 services sur 240 trames, soit 29,71 services/s.
La ROM ASCII16 en produit 118, soit 29,46 services/s. La médiane de la
préparation occupe encore plus que les 16,69 ms d'une trame NTSC. Les
mesures, les replays et le comparatif de pixels sont dans
`validation-locale/vdp-framerate/native-sprite-pixels`.

## Cadence de la source SMS, image par image

En marche vers la gauche sur la version NTSC dans Gearsystem, sur 60
intervalles consécutifs le compteur de services et la position X en 8.8
changent 60 fois. La position entière change 53 fois, la capture vidéo
60 fois et le numéro de pose 13 fois. Les poses sont tenues plusieurs
trames, ce qui coexiste avec le mouvement actualisé chaque trame.
Le CSV image par image est dans
`validation-locale/cadence-sms-detail/sms-walk.csv`.

## Points réutilisables

- Relever séparément la préparation CPU, les transferts VDP et l'attente de
  trame. Compter aussi les mises à jour effectivement présentées.
- Émettre les tables immuables sous forme de données assembleur. Développer
  hors cible les cartes lorsque la place en ROM le permet. Mesurer la taille
  des banques et le plafond RAM à chaque assemblage.
- Conserver les données de collision en RAM et préparer les mutations terrain
  dans les coordonnées absolues. Écrire en VRAM après validation de la
  transaction de défilement et traiter le bouclage de la table des noms.
- Stocker ensemble les identifiants de motifs et de palettes. Vérifier la
  visibilité d'une bande une fois pour toutes ses couches. Conserver l'ordre
  des couches et le traitement de la valeur Y réservée.
- Protéger les motifs du SAT affiché jusqu'au changement de page. Comparer les
  palettes par page et ne transférer que les plages modifiées. Dans le cache
  de motifs, poursuivre la recherche d'un emplacement libre après le dernier
  emplacement alloué pour exploiter les 64 emplacements.
- Contrôler les conventions d'appel aux frontières avec les anciens tests C.
  Avec sccz80 Small-C, les arguments octet occupent deux octets sur la pile et
  le dernier argument est le plus proche de l'adresse de retour.
- Vérifier le fichier map de la ROM. La variante jouable normale lie les
  sources Z80 et les données de jeu générées en assembleur.
- Rejouer les actions avec de vraies transitions clavier. Le registre de
  rafraîchissement du Z80 peut donner des trajectoires Gangow différentes
  selon l'émulation et le mapper. Vérifier le score BCD, les vies, la fin de
  manche et le CRC de la carte chargée sur chaque combinaison.

Les fichiers de mesure sont dans
`validation-locale/vdp-framerate/native-level01-z80` sur Armada.
