# Ghouls ’n Ghosts v1.2 sur MSX2

À partir de la réassemblée SMS v1.2 sans en-tête, validée par SHA-256. Le code Z80 du jeu reste aux adresses d’origine. La recette « même processeur » de Portage_Opti f5599fc guide la substitution des accès matériels. Le bootstrap sélectionne la RAM en page 0, la banque fixe en page 1 et une fenêtre commutable de 16 Kio en page 2. La RAM C000–DFEF et le pilote audio d’origine sont conservés. Le BIOS devient inaccessible en jeu.

## Utilisation

MSX2 avec 64 Kio de RAM et 128 Kio de VRAM. Spécifier le mapper correspondant au nom du fichier. Flèches pour se déplacer, Espace pour démarrer ou attaquer, N pour sauter, P pour la pause. La fréquence demandée au V9938 est 60 Hz.

## Version ASCII8 SCREEN 5

La construction par défaut et la campagne active ciblent uniquement `gng-ascii8-s5.rom` en ASCII8, 1 Mio (1 048 576 octets). Le profil de test est le MSX2 C-BIOS de 64 Kio avec 128 Kio de VRAM. Les variantes historiques restent accessibles via --all.

    openmsx -cart build/gng/gng-ascii8-s5.rom -romtype ASCII8

Le candidat GNG13K active `GNG_BITMAP_PAIR=1` avec le profil de cadence GNG13H (`GNG_SCROLL_STRIPE=48`, `GNG_SCROLL_OVERLAP=1`, `GNG_SCROLL_ADAPT=6,16,48`, `GNG_PRESENT_CAP=6`, `GNG_FRAME_DEBT=12`, `GNG_BITMAP_RESIDENCY=1`). Il regroupe les sauvegardes et blits de deux cellules bitmap contiguës lorsque leur source et leur destination respectent le même ordre. Utiliser aussi `GNG_BITMAP_PAIR=1` avec `verify.py` et l'oracle des plantes pour décoder les sauvegardes groupées. L'option reste explicite pour les builds de qualification; voir [GNG13K](../GNG-13K-BITMAP-PAIR.md).

### Extension à 22 zones

Les banques 0 à 31 conservent le moteur des deux premiers couloirs. La banque 32 contient le rendu SCREEN 5 des autres zones et la construction de la SAT. La banque 33 fournit deux atlas d’ennemis et le HUD. Les banques 34 à 53 contiennent les motifs des zones 2 à 21. Les poses commencent en banque 54.

En jeu, R#1 vaut 0x62 et R#6 vaut 8. Les motifs 16×16 commencent en VRAM à 0x4000. Arthur occupe deux bandes verticales de 16 pixels pour une pose de 32 pixels de haut. Chaque bande utilise jusqu’à deux couches par tranche de 16 pixels de large. Les poses larges ou décalées nécessitent des entrées supplémentaires. Les menus et les séquences de magie à palette animée conservent le chemin 8×8. Les cellules SMS isolées sont étendues en 16×16 avec une moitié droite vide.

Avec les relevés SMS et les fichiers de commandes dans build/gng, lancer depuis la racine du dépôt les deux contrôles suivants.

    python games/GhoulsNGhosts/msx2/actors.py --route --sat16
    python games/GhoulsNGhosts/msx2/actors.py --ladder --sat16

Le contrôle compare les motifs et les couleurs d’Arthur en VRAM aux poses précalculées. Il rapproche les cellules d’ennemis et de projectiles des positions de copie bitmap ou de la SAT, en isolant les cellules entièrement hors champ. Il ne détecte pas toutes les occultations liées à la limite de huit sprites par ligne. Le test zones.py contrôle les données de départ et les registres vidéo. Dans les zones 2 à 21, il reconstruit les 32 × 25 tuiles depuis la table de noms en RAM et les motifs de la cartouche. Il compare les 25 600 octets à la page sélectionnée par R#2 au moment de sa publication. Cette vérification couvre les retournements et la seconde palette. Elle ne compare pas les graphismes à une capture SMS indépendante.

Les pages 2 et 3 nécessitent R#8.VR à 1 avant le premier transfert. Les tables de conversion de palette identiques sont mutualisées dans la fenêtre fixe 8000–9FFF de la banque 32. Le changement de motifs dans la fenêtre A000–BFFF laisse ainsi les couleurs intactes.

### Préparation du titre et du premier niveau

Le constructeur reconstruit les deux jeux de motifs, les retournements et les textes de B9AC en banque 30. Le V9938 reçoit le titre complet en SCREEN 5 écran éteint. La palette du logo suit C2D0, les encres 13 et 14 reprennent le rouge et le blanc de C2CF et C2CE. Le score supérieur est celui du premier démarrage. La routine BAB3 pilote le clignotement par le bit 5 de C049. Une copie de la ligne du message est conservée à Y=712. Le code de titre en FC00 est remplacé au chargement du niveau.

Le second jeu de caractères est partagé avec la pause et les boutiques. Le passage à l’affichage détecte la table de noms du message ROUND, puis charge en banque 30 la routine A300. Elle dessine la page à partir des 120 motifs SMS, avec quatre retournements issus de 753E. Un appel sur chaque chargement de police détruisait la routine du niveau en FC00 au retour des boutiques.

Sur cinq secondes, la marche donne 300 appels joueur contre 299 SMS. Les 300 premiers états correspondent à la référence. Le compteur de présentations sautées indique 166. La routine 0684 peut donner priorité à une pose sur la file C800. Traiter le reliquat via 06A0 aussi après l’attente normale évite de décaler d’un appel l’animation en 5583.

### Rendu des deux premières zones

- **Palette.** Le flash reste sur 15. Le gris du décor passe en 2 et le rouge des cœurs en 13. Les encres SMS 6 et 7, auparavant fusionnées, utilisent 11 et 3. La capture de jeu montre 36h et 3Ah, soit deux bleus de luminosités différentes, avec du blanc en 2 côté SMS. Les cœurs à X=248 sont rentrés de huit pixels.
- **Cache VRAM.** À l’entrée de la zone, HMMM conserve les 160 premières lignes de la vue initiale sur la page 1. Les pages 2 et 3 restent réservées au double tampon. Lors du défilement, le V9938 réutilise les portions identiques et le processeur envoie les blocs restants.
- **Sprites.** Le constructeur lit les 82 descripteurs de 3D6D à 3EB4. Les deux orientations, couleurs et détails tiennent dans la taille des données initiales. L’adresse de chaque pose et sa longueur restent inchangées. Les motifs 20 et 21 affichent un second masque sur les tuiles 2 et 3. Une pose de plus de 20 tuiles utilise directement ces emplacements et désactive la couche supplémentaire.
- **Objets.** En banque 17, la routine 8500 utilise les tables 8800 et 8900 puis les masques et les encres à partir de 8A00. Trois paires supplémentaires au maximum occupent les motifs 22 à 27, dans l’ordre des objets SMS. Chaque paire précède sa base et garde sa propre couleur. Le compteur dynamique 4580 est exclu. À saturation de la table ou des huit sprites par ligne, le moteur conserve la base. Les pixels de contour d’indice 1 sont transparents et peuvent laisser voir le décor.

Les autres zones utilisent SCREEN 4. Le changement de mode en milieu d’image reste expérimental. Les mesures proviennent d’openMSX. La validation sur machine physique et une partie complète restent à faire.

### Synchronisation et collisions

Le rejeu injecté `actors.py --route` traverse la première transition sur 1 800 mises à jour. Dans le lot 305099d, C553 prenait du retard au 874e appel. Une commande de décor en C800 restait en attente pendant une présentation omise. En banque 03, le test 99CC empêchait alors la progression de l’acteur. Le chemin de saut adaptatif appelle désormais la routine 06A0 sous interruption masquée avant de poursuivre la simulation.

Sur les quatre variantes, les 1 800 relevés de C049 et C300–C77F concordent avec SMS Plus GX. Les 4 341 retours de 2F46 entre le premier et le dernier relevé concordent aussi pour le numéro de mise à jour, le point de retour, IX et la retenue. Cela inclut 23 contacts positifs. Ces contrôles mesurent les états logiques sur ce trajet. Ils ne couvrent pas toutes les collisions du jeu ni les temps réels entre deux appels.

### Musique et bruitages

audio_check.py exécute le pilote de chaque ROM ASCII8 sous SkoolKit et compare les octets reçus par la routine PSG avec les sorties du pilote SMS, trame par trame. Les 20 commandes musicales sont testées pendant 900 trames chacune et les 43 commandes d’effets pendant 180 trames chacune. Les 63 flux concordent. Les 20 musiques et 37 effets activent un volume AY. Les six entrées BA à BF commencent par F2 dans la SMS et restent silencieuses. Le bruit et la troisième voix partagent le canal C sur MSX2. Les tests ne mesurent ni la fidélité acoustique ni le déclenchement de chaque son en jeu.

Depuis la racine du dépôt avec le DevLab et les dépendances Python de GhoulsNGhosts installés, remplacer les chemins par ceux de la [reproduction SMS](../README.md).

    . tools/env.sh
    python3 games/GhoulsNGhosts/msx2/build.py /chemin/GNG-v1.2.sms
    python3 games/GhoulsNGhosts/msx2/verify.py
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII8 -s5
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII8 -s5 --scroll
    openmsx -cart build/gng/gng-ascii8-s5.rom -romtype ASCII8

Les ROM, maps et captures sont locales sous build/gng. Pour le jeu et les ressources privées, ne distribuer que les scripts.

## Ancien moteur SCREEN 4 et zones de repli

Le répertoire des blocs compressés est en banque 17. Les tuiles sont converties hors ligne en motifs, couleurs, masques et encres par ligne. Le titre possède sa propre table de 768 adresses. La banque 31 fournit jusqu’à 64 variantes retournées par jeu de motifs compatible. Les cartes et collisions utilisent toujours les données originales. La routine 3EC6 actualise les deux copies des colonnes du tampon circulaire E000. Le V9938 affiche le défilement fin via R18 et R23. Le cache des couleurs évite de retransmettre les lignes des sprites statiques inchangés.

Le test naturel sous openMSX avec C-BIOS MSX2 64K mesure les entrées, le saut, la pause, les déplacements, les registres PSG et le premier sprite. E73B compte les présentations appelées, E748 les ressources manquantes et E749 les interruptions où le prochain retour vertical est déjà arrivé. Ce dernier compteur ne mesure pas la durée de la zone de suppression verticale. Le témoin sans suffixe conserve le rendu SCREEN 4 sans saut adaptatif.

Le test de zones écrit une seule fois C06B à 4414, puis compare à 448D les 2 336 octets de métatuiles, propriétés et palettes à la reconstruction de chaque zone. Le test vérifie la zone, le mode vidéo et le compteur de ressources manquantes à 13 s. Le test verify.py produit uniquement des mesures par défaut. Définir GNG_CAPTURE=1 pour ses captures. Vérifier les apparitions naturelles, boutiques, transitions et fins de jeu séparément.

Limites connues du prototype : deux couleurs par huit pixels de décor, réduction des palettes, motifs retournés partiels, 16 cellules SMS de 8×16 au maximum, sprites simplifiés, certaines priorités et animations non reproduites. La voie C de l’AY est partagée avec le bruit, dont les périodes sont approchées. Le son a été contrôlé par registres. Aucune validation physique ni partie complète.

## Essai du 13 décembre 2026

Utiliser ASCII8 et appuyer sur Espace pour commencer.

    python3 games/GhoulsNGhosts/msx2/verify.py -s5
    python3 games/GhoulsNGhosts/msx2/cadence.py
    openmsx -cart build/gng/gng-ascii8-s5.rom -romtype ASCII8

Pour reproduire les deux phases de départ, utiliser un dépôt local SMS Plus GX contenant le commit ebb3fe1. Après construction des ROM, lancer depuis la racine avec GCC, make et patch disponibles

    bash games/GhoulsNGhosts/msx2/reference.sh /chemin/smsplus-gx /chemin/GNG-v1.2.sms
    python3 games/GhoulsNGhosts/msx2/actors.py
    python3 games/GhoulsNGhosts/msx2/cadence.py build/gng/ref-130.log

Le script exporte le commit dans un répertoire temporaire sous build/gng. Sur la SMS, il maintient Droite et envoie le bouton de départ dès la trame 0 ou 130. Sous openMSX, il appuie sur les touches au passage en B7A9 quand C049 vaut 0 ou 90. Les deux tests utilisent les entrées de la machine sans écrire dans la RAM du jeu. Le test de cadence utilise le second départ. Le comptage démarre au premier passage en 1984, sur 300 trames SMS ou cinq secondes de temps émulé MSX2.

La cadence mesure les appels en 1984, indépendamment du nombre de présentations.

### Écart au 125e appel résolu

Le premier protocole comparait deux moments de départ différents. En BAB6, le jeu incrémente C049 à chaque tour du titre, puis en 0B15 pendant le jeu. Au premier passage en 1984, la SMS avait 35 et le MSX2 avait 125. En banque 03, le test de signe en 9457 choisit une vitesse de 0100 ou 0080, orientée ensuite en 9461. Avec 112 contre 202, l’ennemi en C4C0 prend une vitesse de FF00 contre FF80. La différence devient visible en C4CB à l’appel 78, puis sur la position du joueur à l’appel 125. Conserver cette variation selon le départ fait partie du comportement original.

Une fois les phases alignées, C303, C304 et C317 pouvaient encore diverger. La requête de motifs de la pose précédente restait en C135 après une présentation omise. Le détour de 29A1 remplace uniquement une requête à destination de 4000 par la pose la plus récente. Les autres transferts restent prioritaires.

Le contrôle compare C049 et les 1 152 octets C300–C77F au début de chacun des 300 appels en 1984. Les deux départs, les deux mappers et les deux modes adaptatifs concordent octet par octet. Ce résultat porte sur le parcours Droite maintenue dans le premier niveau. Les autres commandes, la VRAM et le son font l’objet de contrôles distincts.

La routine de jeu en 0B7A/0BB2 compare C141 au calendrier attendu. Si un retour vertical est déjà passé, elle consomme l’entrée échantillonnée et omet la publication de la table des sprites ainsi que l’attente supplémentaire. Après trois omissions consécutives elle impose une présentation. Elle recale le calendrier après une longue interruption. Les menus gardent leur synchronisation. E772 et E773 sont des compteurs modulo 256 des présentations omises et demandées. En SCREEN 5, 160 et 179 publications sont omises respectivement en ASCII16 et ASCII8 sur ce parcours. L’audio reste piloté par interruption.

### Périmètre du mode bitmap

La variante hybride de 512 Kio reconstitue deux couloirs à hauteur fixe, sur 2 304 et 1 536 pixels. La caméra reste bornée au décor de la zone. Le bitmap ne restitue pas toutes les modifications dynamiques de la carte. La transition naturelle et le retour depuis la pause utilisent les mêmes pages que dans la version de 576 Kio.

Les banques 32 à 35 de la version précédente disparaissent. La banque 17 contient à A000–BDFF une table de 240 colonnes de 32 octets chacune. Les 24 premiers octets de chaque enregistrement décrivent douze tuiles de 16 × 16 pixels. Chaque paire indique la banque de 16 Kio et la position en unités de 128 octets. Les octets 24 et 25 donnent X dans le cache et le nombre de blocs de 32 lignes à copier. Les six octets restants préservent un adressage simple par décalage. Le moteur traite toujours 32 lignes par étape, en enchaînant deux tuiles.

Les 2 880 positions référencent 335 tuiles distinctes, soit 42 880 octets de motifs et 7 680 octets de table. Il reste 31 emplacements de 128 octets répartis dans les intervalles disponibles de la ROM. Le constructeur vérifie chaque tuile et les deux vues initiales. À l’entrée de zone, le Z80 dessine les seize premières colonnes sur la page 2 avec le cache désactivé. Il remplit ensuite le cache en page 1 avant de l’activer. Les deux vues complètes ne sont plus stockées en double dans la cartouche.

Sur les 208 colonnes situées au-delà des vues initiales, 271 transferts sur 1 248 peuvent être remplacés par des copies VRAM, soit 69 376 octets sur un parcours théorique des deux décors. Le remplissage initial demande une copie de 20 Kio par zone en VRAM. Ces volumes ne mesurent pas le temps CPU économisé.

Le bit VR de R8 est indispensable pour séparer les deux moitiés des 128 Kio de VRAM. En pause, arrêter la copie en cours avant de repasser en SCREEN 4, puis reconstruire la page masquée à la reprise. Sur chaque mapper, les dix contrôles de 24 576 octets de la page visible concordent avec les bandes attendues, y compris après la pause. Ce contrôle porte sur le bitmap avant composition des sprites. Il ne compare pas une capture MSX2 à une capture SMS.

Le code de layers.asm occupe les espaces libres F740–F7FF et F840–F8FF après les tables de conversion de couleur. Le programme de défilement est copié en FC00–FFDF, sous le registre de sélection des slots. Les motifs 20 et 21 sont réservés aux deux masques. La compilation vérifie que les données des poses se terminent avant ces motifs.

### Rejeu visuel

Lancer `python3 games/GhoulsNGhosts/msx2/visual_replay.py`. Avec un chemin supplémentaire vers une capture VRAM SMS brute du titre au score initial, le test compare aussi les indices de 47 104 pixels hors message clignotant. Vingt pixels du logo passent de 13 à 2. La mesure porte sur les indices après conversion des deux palettes, sans comparaison colorimétrique. Un second fichier facultatif contenant la VRAM puis la CRAM SMS à ROUND permet de comparer les 49 152 pixels au contenu de la page et de la palette V9938 à dix secondes.

La routine en FBA0 suit la caméra C05E avec un curseur d’affichage indépendant en E786. Elle recale aussi les abscisses des sprites lors du changement de page, y compris si une nouvelle table est en attente. R18 est publié avant le transfert de 256 octets. Sur 482 images sous openMSX, la variation maximale de l’origine visible passe de quatre à deux pixels. Ce calcul additionne l’origine de page et le décalage signé. Il ne mesure ni les déchirures en cours de balayage ni la fluidité subjective. Les cœurs oscillent entre X=235 et X=243 sur ce trajet.

Les sprites statiques répartissent les couleurs absentes d’une ligne sur les lignes suivantes quand elles y existent aussi. La conversion se fait à la construction. Le masque dynamique privilégie les reflets d’armure. Les limites de couleur par ligne et de capacité de la table de sprites subsistent.

## Mesures V9938

La commande HMMM principale copie le chevauchement de 240 × 192 pixels. Le CPU alimente le bord non couvert par le cache pendant cette copie. La seconde commande HMMM commence après libération du moteur de commandes. La page visible ne change pas tant que CE reste actif. Le délai maximal observé avant correction fine par R18 est de 9 pixels sur ASCII8 sur la marche de cinq secondes. Le choix du sens du masque est fait une fois par transfert dans le code en RAM pour éviter un test à chaque ligne.

Lancer `python3 games/GhoulsNGhosts/msx2/video_features.py /chemin/GNG-v1.2.sms`. Le simulateur vérifie les masques des 82 poses dans les deux orientations, les limites de la table et 106 puis 86 paires d’objets en zones 0 et 1. Le rejeu openMSX relève des détails sur les motifs 54, 56, 58 et 140 à 150 par pas de deux. Le test de pose retrouve l’encre de destination attendue pour 14 445 des 21 192 pixels colorés avant saturation. Cette mesure exclut transparence et contours et ne mesure pas directement la distance RVB.

Le banc de diagnostic indépendant est documenté dans [VDP_PROBE.md](../../../docs/VDP_PROBE.md). Seul ce banc essaie le changement de mode en milieu d’image.

## Préversion de test — campagne de validation

La campagne complète se lance depuis la racine après chargement du DevLab.

    bash games/GhoulsNGhosts/msx2/preflight.sh /chemin/GNG-v1.2.sms /chemin/smsplus-gx /chemin/zones

Les contrôles suivants ciblent la cartouche ASCII8 hybride.

- **Clavier sous openMSX.** Deux réapparitions, fin de partie à la troisième perte, retour au titre puis redémarrage. Le test vérifie la suite des états en 0238 et le mode vidéo de la nouvelle partie après 50 passages en 1984. Les essais de pause et de reprise sont séparés.
- **Commandes injectées.** actions.py produit les mêmes 600 masques pour les deux machines. Le simulateur écrit C12F et C130 avant 1984 pour tester les actions indépendamment des instants d’échantillonnage du clavier. Les quatre séries concordent avec SMS Plus GX sur C049 et C300–C77F, y compris les sauts, attaques et changements de sens. En SCREEN 5, 20 pages par mapper sont contrôlées dans ce parcours, jusqu’à X=280. La comparaison de la VRAM utilise les motifs convertis de la cartouche, pas une référence pixel à pixel de la SMS.
- **Départs de zone injectés.** Les 22 chargements de zone chargent les 2 336 octets attendus. La variante hybride active SCREEN 5 dans les zones 0 et 1 et SCREEN 4 dans les 20 autres. La validation de chargement ne garantit pas la jouabilité complète.
- **Passage au clavier de la zone 0 à la zone 1.** transition.py maintient Droite et programme les sauts et tirs sur les appels de la routine 1984, sans écrire dans la RAM ni changer le compteur ordinal. Les quatre variantes passent à l’état 4 au même appel 1 678. Au bout de 1 800 appels, X vaut 2 510 et la caméra est à Y = 2 880. Chaque variante hybride passe 117 comparaisons de page VRAM avec les bandes de la cartouche.
- **Boutiques.** shops.py force successivement les entrées 6541 et 678A, puis valide au clavier. C042 passe de 0 à 1 et reste à 1. Avant correction, la sortie commune en 66B7 laissait le jeu en SCREEN 4. Elle réactive désormais la page du décor comme après la pause. Ce test ne couvre ni l’accès naturel aux portes ni tous les choix.
- **Boss.** bosses.py injecte les huit zones documentées dans MOTEUR.md. Le test relève les types des fiches en 091A dans la banque 0E et vérifie leur présence sur chaque variante. Il couvre le démarrage des combats, sans vérifier leur issue.
- **Fin.** ending.py substitue l’état 8 à l’état 2 au départ. Les phases 0 à 8, dont douze cycles 4–5, se déroulent sans intervention. Le jeu revient au titre via l’état 6 vers 245,5 secondes de temps émulé depuis la mise sous tension. Ce test vérifie la progression du programme et le mode vidéo. La fidélité visuelle du générique reste à contrôler.

Il reste à parcourir le jeu de bout en bout, à contrôler les décors mobiles, les changements d’équipement et les combats en situation réelle, puis à vérifier les cartouches sur MSX2 physique.

## Essai de la planche argentée après 860257f

    python3 games/GhoulsNGhosts/msx2/build.py GNG-v1.2.sms --arthur arthur_sprites_msx2.zip
    python3 games/GhoulsNGhosts/msx2/export_arthur.py build/gng/gng-ascii8-s5.rom jeu-msx2.pal Arthur

L’import cible spécifiquement les 82 BIN de cette archive. Les silhouettes ont été appariées par dimensions et recouvrement maximal puis remises dans l’ordre des descripteurs du jeu. Les coordonnées, le détourage et les trous des contours restent ceux de la SMS. Les teintes du ZIP sont projetées sur les encres MSX2. Le fichier SC5 et la palette séparée ne participent pas à la construction. Le mode sans archive conserve la conversion SMS. L’export attend la palette active de 32 octets et représente chaque pose avec ses couches disponibles hors saturation.

Le décor des deux couloirs n’utilise jamais l’indice 3 après conversion. L’armure argentée libère donc cette entrée pour le bleu SMS 8. Les objets sélectionnent la couleur dominante locale sans reporter de dette sur la ligne suivante. Les détails sont soumis à la capacité de la table. Le partage temporel des entrées au-delà de seize cellules réserve les premières places au joueur. Il peut produire un scintillement. La limite de huit sprites par ligne subsiste.

Les coffres AA–AD utilisent la file de noms C800 issue de 5E7C. Après la copie horizontale, chest.asm reproduit ces écritures sur la page courante et la page voisine. Le test actors.py --route exige les deux coffres complets à X=608 et X=1648 et compare intégralement les pages aux phases intermédiaires autorisées. Cette correction est limitée à ces motifs. Les autres transformations dynamiques de décor restent à examiner.

## Sorts et cadence des deux premiers couloirs

Le tir chargé se déclenche au relâchement après 64 mises à jour de charge. Le Z80 choisit la pose selon C045 et anime les couleurs en RAM dans C2D0–C2DF. La pose 75 conserve les flammes validées. Les poses 76, 77, 79 et 80 conservent leurs indices SMS dans la banque 17. La pose 78 garde la palette de l’armure. Les nuances sont limitées par les deux couches, la palette commune et les huit sprites matériels par ligne.

Le convertisseur garde un octet par ligne de motif, avec l’encre principale dans les quatre bits bas et le détail dans les quatre bits hauts. Les 128 premières lignes peuvent recevoir une seconde couche. Dans les autres zones, le transfert supprime les bits hauts pour éviter de les interpréter comme des attributs V9938.

Les deux tables d’objets utilisent chacune 128 entrées. Le numéro de motif pair divisé par deux donne un indice. Chaque entrée non nulle désigne un bloc de 32 octets à partir de 8A00, numéroté à partir de 1. Les emplacements 44 à 59 sont réservés aux détails d’Arthur. Les coordonnées et collisions restent gérées par la logique SMS.

Le compteur de présentations pilote uniquement les sélecteurs de palette cycliques des poses 75, 76 et 79. Cela évite de toujours échantillonner la même couleur lors d’un saut d’image sur deux. Les sorts 77 et 80 utilisent temporairement le cyan sur l’entrée 3, absente du décor des deux couloirs. Un autre sprite employant cette entrée peut virer au cyan pendant le sort.

Le test spells.py sélectionne chaque magie en RAM et maintient puis relâche le bouton de tir dans openMSX. Il vérifie la charge, la pose, les variations réellement écrites dans les tables du V9938, la durée et le retour au bleu. Le test visual_replay.py échantillonne la jauge et les cœurs sur la page affichée. Les tests de terrain reconstituent le fond sous les rectangles sauvegardés par le moteur avant de comparer les pages.
