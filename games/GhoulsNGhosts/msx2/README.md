# Ghouls ’n Ghosts v1.2 sur MSX2

À partir de la réassemblée SMS v1.2 sans en-tête, validée par SHA-256. Le code Z80 du jeu reste aux adresses d’origine. La recette « même processeur » de Portage_Opti f5599fc guide la substitution des accès matériels. Le bootstrap sélectionne la RAM en page 0, la banque fixe en page 1 et une fenêtre commutable de 16 Kio en page 2. La RAM C000–DFEF et le pilote audio d’origine sont conservés. Le BIOS devient inaccessible en jeu.

## Utilisation

MSX2 avec 64 Kio de RAM et 128 Kio de VRAM. Spécifier le mapper correspondant au nom du fichier. Flèches pour se déplacer, Espace pour démarrer ou attaquer, N pour sauter, P pour la pause. La fréquence demandée au V9938 est 60 Hz.

## Version compacte ASCII8

La construction par défaut produit uniquement les deux variantes adaptatives ASCII8. Ajouter `--all` pour les témoins et les tests comparatifs ASCII16. Avec openMSX, imposer le mapper ASCII8. Si un programmateur exige une puissance de deux, compléter le fichier hybride en fin de ROM avec FF jusqu’à 1 Mio. SCREEN 4 utilise toujours la banque 31 et tient dans 512 Kio.

Les 1 440 blocs correspondent octet par octet à ceux du lot 305099d. La marche de cinq secondes en SCREEN 5 donne 298 mises à jour sur les deux mappers. ASCII16 omet 119 publications de sprites et ASCII8 en omet 164. Cette différence justifie de conserver le premier pour les comparaisons. Les tests de transition, de boutique, de commandes injectées et de pause ont été rejoués après compactage. Les essais de boss et de finale ont également été rejoués.

### Synchronisation et collisions

Le rejeu injecté `actors.py --route` traverse la première transition sur 1 800 mises à jour. Dans le lot 305099d, C553 prenait du retard au 874e appel. Une commande de décor en C800 restait en attente pendant une présentation omise. En banque 03, le test 99CC empêchait alors la progression de l’acteur. Le chemin de saut adaptatif appelle désormais la routine 06A0 sous interruption masquée avant de poursuivre la simulation.

Sur les quatre variantes, les 1 800 relevés de C049 et C300–C77F concordent avec SMS Plus GX. Les 4 341 retours de 2F46 entre le premier et le dernier relevé concordent aussi pour le numéro de mise à jour, le point de retour, IX et la retenue. Cela inclut 23 contacts positifs. Ces contrôles mesurent les états logiques sur ce trajet. Ils ne couvrent pas toutes les collisions du jeu ni les temps réels entre deux appels.

### Musique et bruitages

audio_check.py exécute le pilote de chaque ROM ASCII8 sous SkoolKit et compare les octets reçus par la routine PSG avec les sorties du pilote SMS, trame par trame. Les 20 commandes musicales sont testées pendant 900 trames chacune et les 43 commandes d’effets pendant 180 trames chacune. Les 63 flux concordent. Les 20 musiques et 37 effets activent un volume AY. Les six entrées BA à BF commencent par F2 dans la SMS et restent silencieuses. Le bruit et la troisième voix partagent le canal C sur MSX2. Les tests ne mesurent ni la fidélité acoustique ni le déclenchement de chaque son en jeu.

Depuis la racine du dépôt avec le DevLab et les dépendances Python de GhoulsNGhosts installés, remplacer les chemins par ceux de la [reproduction SMS](../README.md).

    . tools/env.sh
    python3 games/GhoulsNGhosts/msx2/build.py /chemin/GNG-v1.2.sms --all
    python3 games/GhoulsNGhosts/msx2/verify.py
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII16
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII8
    openmsx -cart build/gng/gng-ascii8-s5.rom -romtype ASCII8

Les ROM, maps et captures sont locales sous build/gng. Pour le jeu et les ressources privées, ne distribuer que les scripts.

## SCREEN 4

Le répertoire des blocs compressés est en banque 17. Les tuiles sont converties hors ligne en motifs, couleurs, masques et encres par ligne. Le titre possède sa propre table, avec 188 motifs de logo. La banque 31 fournit jusqu’à 64 variantes retournées par jeu de motifs compatible. Les cartes et collisions utilisent toujours les données originales. La routine 3EC6 actualise les deux copies des colonnes du tampon circulaire E000. Le V9938 affiche le défilement fin via R18 et R23. Le cache des couleurs évite de retransmettre les lignes des sprites statiques inchangés.

Le test naturel sous openMSX avec C-BIOS MSX2 64K mesure les entrées, le saut, la pause, les déplacements, les registres PSG et le premier sprite. E73B compte les présentations appelées, E748 les ressources manquantes et E749 les interruptions où le prochain retour vertical est déjà arrivé. Ce dernier compteur ne mesure pas la durée de la zone de suppression verticale. Le témoin sans suffixe conserve le rendu SCREEN 4 sans saut adaptatif.

Le test de zones écrit une seule fois C06B à 4414, puis compare à 448D les 2 336 octets de métatuiles, propriétés et palettes à la reconstruction de chaque zone. Le test vérifie la zone, le mode vidéo et le compteur de ressources manquantes à 13 s. Le test verify.py produit uniquement des mesures par défaut. Définir GNG_CAPTURE=1 pour ses captures. Vérifier les apparitions naturelles, boutiques, transitions et fins de jeu séparément.

Limites connues du prototype : deux couleurs par huit pixels de décor, réduction des palettes, motifs retournés partiels, 16 cellules SMS de 8×16 au maximum, sprites simplifiés, certaines priorités et animations non reproduites. La voie C de l’AY est partagée avec le bruit, dont les périodes sont approchées. Le son a été contrôlé par registres. Aucune validation physique ni partie complète.

## Essai du 13 décembre 2026

Choisir le mapper indiqué dans le nom. Le fichier sans suffixe conserve le témoin. Les suffixes -s4 et -s5 activent le saut adaptatif. Le titre reste en SCREEN 4 dans les deux cas. Appuyer sur Espace et attendre le premier niveau pour comparer.

    python3 games/GhoulsNGhosts/msx2/verify.py -s4
    python3 games/GhoulsNGhosts/msx2/verify.py -s5
    python3 games/GhoulsNGhosts/msx2/cadence.py
    openmsx -cart build/gng/gng-ascii16-s5.rom -romtype ASCII16

Pour reproduire les deux phases de départ, utiliser un dépôt local SMS Plus GX contenant le commit ebb3fe1. Après construction des ROM, lancer depuis la racine avec GCC, make et patch disponibles

    bash games/GhoulsNGhosts/msx2/reference.sh /chemin/smsplus-gx /chemin/GNG-v1.2.sms
    python3 games/GhoulsNGhosts/msx2/actors.py
    python3 games/GhoulsNGhosts/msx2/cadence.py build/gng/ref-130.log

Le script exporte le commit dans un répertoire temporaire sous build/gng. Sur la SMS, il maintient Droite et envoie le bouton de départ dès la trame 0 ou 130. Sous openMSX, il appuie sur les touches au passage en B7A9 quand C049 vaut 0 ou 90. Les deux tests utilisent les entrées de la machine sans écrire dans la RAM du jeu. Le test de cadence utilise le second départ. Le comptage démarre au premier passage en 1984, sur 300 trames SMS ou cinq secondes de temps émulé MSX2.

| Appels de la routine joueur 1984 | ASCII16 | ASCII8 |
|---|---:|---:|
| SCREEN 4 témoin | 195 | 177 |
| SCREEN 4 adaptatif | 294 | 298 |
| SCREEN 5 optimisé | 298 | 298 |

La SMS donne 299 appels. Ces mesures comptent les mises à jour du joueur, indépendamment du nombre d’images affichées.

### Écart au 125e appel résolu

Le premier protocole comparait deux moments de départ différents. En BAB6, le jeu incrémente C049 à chaque tour du titre, puis en 0B15 pendant le jeu. Au premier passage en 1984, la SMS avait 35 et le MSX2 avait 125. En banque 03, le test de signe en 9457 choisit une vitesse de 0100 ou 0080, orientée ensuite en 9461. Avec 112 contre 202, l’ennemi en C4C0 prend une vitesse de FF00 contre FF80. La différence devient visible en C4CB à l’appel 78, puis sur la position du joueur à l’appel 125. Conserver cette variation selon le départ fait partie du comportement original.

Une fois les phases alignées, C303, C304 et C317 pouvaient encore diverger. La requête de motifs de la pose précédente restait en C135 après une présentation omise. Le détour de 29A1 remplace uniquement une requête à destination de 4000 par la pose la plus récente. Les autres transferts restent prioritaires.

Le contrôle compare C049 et les 1 152 octets C300–C77F au début de chacun des 300 appels en 1984. Les deux départs, les deux mappers et les deux modes adaptatifs concordent octet par octet. Ce résultat porte sur le parcours Droite maintenue dans le premier niveau. Les autres commandes, la VRAM et le son font l’objet de contrôles distincts.

La routine de jeu en 0B7A/0BB2 compare C141 au calendrier attendu. Si un retour vertical est déjà passé, elle consomme l’entrée échantillonnée et omet la publication de la table des sprites ainsi que l’attente supplémentaire. Après trois omissions consécutives elle impose une présentation. Elle recale le calendrier après une longue interruption. Les menus gardent leur synchronisation. E772 et E773 sont des compteurs modulo 256 des présentations omises et demandées. En SCREEN 5, 119 et 164 publications sont omises respectivement en ASCII16 et ASCII8 sur ce parcours. L’audio reste piloté par interruption.

### Périmètre du mode bitmap

La variante hybride de 576 Kio précompose les décors des zones 0 et 1 à hauteur fixe, sur 2 304 et 1 536 pixels. Les deux vues initiales occupent 24 Kio chacune. La table en banque 33 à B000 indexe 1 440 transferts de 256 octets. Les 302 blocs distincts sont répartis dans les espaces libres déclarés des banques 0, 17 à 31, 33 et 35. Il reste neuf emplacements alignés de 256 octets. Le constructeur protège la sentinelle du répertoire, le code et les tables, puis relit les 1 440 transferts. Le décodeur en jeu reste inchangé. La caméra reste bornée au décor de la zone. Le bitmap ne restitue pas les modifications dynamiques de la carte. Les vingt autres zones utilisent SCREEN 4. Le V9938 copie le chevauchement avec HMMM entre les pages 2 et 3. Le CPU alimente les bords par blocs de 16×32 pixels. Le sens de marche permet de préparer une page à l’avance et de conserver la précédente en cas de demi-tour. La page visible reste en place tant que CE est actif. Le décalage entre l’origine de la page et la caméra atteint 9 pixels avant compensation fine par R18. Les sprites matériels gardent leurs propres contraintes. Les noirs redondants du décor libèrent deux entrées pour l’armure et les cœurs.

Le bit VR de R8 est indispensable pour séparer les deux moitiés des 128 Kio de VRAM. En pause, arrêter la copie en cours avant de repasser en SCREEN 4, puis reconstruire la page masquée à la reprise. Sur chaque mapper, les dix contrôles de 24 576 octets de la page visible concordent avec les bandes attendues, y compris après la pause. Ce contrôle porte sur le bitmap avant composition des sprites. Il ne compare pas une capture MSX2 à une capture SMS.

La variante ASCII8 SCREEN 5 ne laisse que deux octets avant la table des couleurs de sprites à EF00. Le constructeur refuse le dépassement. Déplacer du code en banque avant d’étendre le noyau.

## Optimisations du défilement et pistes V9938

Sur la marche de cinq secondes, le premier essai SCREEN 5 atteignait 293/294 appels en ASCII16/ASCII8, avec un écart maximal de 22 pixels. La nouvelle version atteint 298/298 et 9 pixels. En ASCII16, 9 échantillons sortent de la plage de correction de R18 (−8 à +7), contre 96 auparavant. Ces écarts sont mesurés à l’entrée de 1984, avant compensation fine. Le compteur de mises à jour ne mesure ni les images distinctes ni la latence perçue. Le nombre de publications de sprites omises augmente légèrement.

Une commande HMMM copie 240×192 pixels entre les pages. Pendant ce temps, le CPU écrit les 16 colonnes disjointes en six lots de 256 octets. Les bandes ROM de 2 Kio commencent à X = 8 modulo 16. Le moteur prépare la page voisine, vérifie la fin de commande via CE et attend le seuil de R18 avant de basculer. Il conserve la page précédente près du seuil pour éviter une nouvelle copie en cas de demi-tour. Le décalage signé de la dernière présentation sert aussi aux sprites. Le test compare la page visible entière à la bande attendue sur dix points par mapper, hors pause.

### Essais suivants par ordre de priorité

1. **Palette**. Animer les éclairs, l’eau ou les torches par rotation d’entrées via R16 et le port 9A. Deux octets de données par couleur suffisent. Recenser d’abord tous les utilisateurs de l’index, sprites compris. Une couleur partagée ferait clignoter des objets étrangers à l’effet. Le prototype exploite déjà deux noirs redondants pour les cœurs et l’armure.
2. **Commandes VDP**. Comparer les six transferts CPU à une bande en cache sur la page 1, copiée par HMMM. Le V9938 ne traite qu’une commande à la fois. Une seconde copie pourrait coûter davantage que le travail CPU actuellement masqué. Mesurer CE, sauts de présentation et écart caméra sur un aller-retour. HMMV convient aux aplats rectangulaires. LMMM transparent convient à de petits éléments multicolores si le fond est restauré.
3. **Sprites**. Tester une seconde couche limitée au héros. Réserver les motifs d’armure, compter les dépassements des huit sprites par ligne, puis comparer avec un héros dessiné dans le bitmap. Le bitmap impose une restauration propre avant de réutiliser la page comme source de défilement.
4. **Rupture de ligne**. Tester en premier une palette différente sous une ligne déclenchée par R19. Un passage SCREEN 4/5 requiert de synchroniser le mode, les tables et les interruptions. Le risque de ligne instable est élevé avec les transferts actuels. Réserver ce test à un bandeau horizontal fixe. La jauge verticale du jeu traverse plusieurs bandes et en profiterait peu.
5. **MSX2+**. Évaluer R26/R27 pour un défilement horizontal matériel sur V9958 dans un profil séparé. Ces registres ne sont pas disponibles sur la cible V9938.

## Préversion de test — campagne de validation

La campagne complète se lance depuis la racine après chargement du DevLab.

    bash games/GhoulsNGhosts/msx2/preflight.sh /chemin/GNG-v1.2.sms /chemin/smsplus-gx /chemin/zones

La correction de synchronisation modifie les quatre ROM adaptatives. Les contrôles suivants couvrent les quatre variantes adaptatives.

- **Clavier sous openMSX.** Deux réapparitions, fin de partie à la troisième perte, retour au titre puis redémarrage. Le test vérifie la suite des états en 0238 et le mode vidéo de la nouvelle partie après 50 passages en 1984. Les essais de pause et de reprise sont séparés.
- **Commandes injectées.** actions.py produit les mêmes 600 masques pour les deux machines. Le simulateur écrit C12F et C130 avant 1984 pour tester les actions indépendamment des instants d’échantillonnage du clavier. Les quatre séries concordent avec SMS Plus GX sur C049 et C300–C77F, y compris les sauts, attaques et changements de sens. En SCREEN 5, 20 pages par mapper sont contrôlées dans ce parcours, jusqu’à X=280. La comparaison de la VRAM utilise les motifs convertis de la cartouche, pas une référence pixel à pixel de la SMS.
- **Départs de zone injectés.** Les 88 combinaisons zone, mode et mapper chargent les 2 336 octets attendus. La variante hybride active SCREEN 5 dans les zones 0 et 1 et SCREEN 4 dans les 20 autres. La validation de chargement ne garantit pas la jouabilité complète.
- **Passage au clavier de la zone 0 à la zone 1.** transition.py maintient Droite et programme les sauts et tirs sur les appels de la routine 1984, sans écrire dans la RAM ni changer le compteur ordinal. Les quatre variantes passent à l’état 4 au même appel 1 678. Au bout de 1 800 appels, X vaut 2 510 et la caméra est à Y = 2 880. Chaque variante hybride passe 117 comparaisons de page VRAM avec les bandes de la cartouche.
- **Boutiques.** shops.py force successivement les entrées 6541 et 678A, puis valide au clavier. C042 passe de 0 à 1 et reste à 1. Avant correction, la sortie commune en 66B7 laissait le jeu en SCREEN 4. Elle réactive désormais la page du décor comme après la pause. Ce test ne couvre ni l’accès naturel aux portes ni tous les choix.
- **Boss.** bosses.py injecte les huit zones documentées dans MOTEUR.md. Le test relève les types des fiches en 091A dans la banque 0E et vérifie leur présence sur chaque variante. Il couvre le démarrage des combats, sans vérifier leur issue.
- **Fin.** ending.py substitue l’état 8 à l’état 2 au départ. Les phases 0 à 8, dont douze cycles 4–5, se déroulent sans intervention. Le jeu revient au titre via l’état 6 vers 245,5 secondes de temps émulé depuis la mise sous tension. Ce test vérifie la progression du programme et le mode vidéo. La fidélité visuelle du générique reste à contrôler.

Pour une partie complète, privilégier SCREEN 4. Il reste à parcourir le jeu de bout en bout, à contrôler les décors mobiles, les changements d’équipement et les combats en situation réelle, puis à vérifier les cartouches sur MSX2 physique.
