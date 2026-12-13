# Ghouls ’n Ghosts v1.2 sur MSX2

À partir de la réassemblée SMS v1.2 sans en-tête, validée par SHA-256. Le code Z80 du jeu reste aux adresses d’origine. La recette « même processeur » de Portage_Opti f5599fc guide la substitution des accès matériels. Le bootstrap sélectionne la RAM en page 0, la banque fixe en page 1 et une fenêtre commutable de 16 Kio en page 2. La RAM C000–DFEF et le pilote audio d’origine sont conservés. Le BIOS devient inaccessible en jeu.

## Utilisation

MSX2 avec 64 Kio de RAM et 128 Kio de VRAM. Spécifier le mapper correspondant au nom du fichier. Flèches pour se déplacer, Espace pour démarrer ou attaquer, N pour sauter, P pour la pause. La fréquence demandée au V9938 est 60 Hz.

Depuis la racine du dépôt avec le DevLab et les dépendances Python de GhoulsNGhosts installés, remplacer les chemins par ceux de la [reproduction SMS](../README.md).

    . tools/env.sh
    python3 games/GhoulsNGhosts/msx2/build.py /chemin/GNG-v1.2.sms
    python3 games/GhoulsNGhosts/msx2/verify.py
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII16
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII8
    openmsx -cart build/gng/gng-ascii16.rom -romtype ASCII16

Les ROM, maps et captures sont locales sous build/gng. Pour le jeu et les ressources privées, ne distribuer que les scripts.

## SCREEN 4

Le répertoire des blocs compressés est en banque 17. Les tuiles sont converties hors ligne en motifs, couleurs, masques et encres par ligne. Le titre possède sa propre table, avec 188 motifs de logo. La banque 31 fournit jusqu’à 64 variantes retournées par jeu de motifs compatible. Les cartes et collisions utilisent toujours les données originales. La routine 3EC6 actualise les deux copies des colonnes du tampon circulaire E000. Le V9938 affiche le défilement fin via R18 et R23. Le cache des couleurs évite de retransmettre les lignes des sprites statiques inchangés.

Le test naturel sous openMSX avec C-BIOS MSX2 64K mesure les entrées, le saut, la pause, les déplacements, les registres PSG et le premier sprite. E73B compte les présentations appelées, E748 les ressources manquantes et E749 les interruptions où le prochain retour vertical est déjà arrivé. Ce dernier compteur ne mesure pas la durée de la zone de suppression verticale. Le témoin sans suffixe conserve le rendu SCREEN 4 sans saut adaptatif.

Le test de zones écrit une seule fois C06B à 4414, puis compare à 448D les 2 336 octets de métatuiles, propriétés et palettes à la reconstruction de chaque zone. Une capture suit à 13 s. Vérifier les apparitions naturelles, boutiques, transitions et fins de jeu séparément.

Limites connues du prototype : deux couleurs par huit pixels de décor, réduction des palettes, motifs retournés partiels, 16 cellules SMS de 8×16 au maximum, sprites simplifiés, certaines priorités et animations non reproduites. La voie C de l’AY est partagée avec le bruit, dont les périodes sont approchées. Le son a été contrôlé par registres. Aucune validation physique ni partie complète.

## Essai du 13 décembre 2026

Choisir le mapper indiqué dans le nom. Le fichier sans suffixe conserve le témoin. Les suffixes -s4 et -s5 activent le saut adaptatif. Le titre reste en SCREEN 4 dans les deux cas. Appuyer sur Espace et attendre le premier niveau pour comparer.

    python3 games/GhoulsNGhosts/msx2/verify.py -s4
    python3 games/GhoulsNGhosts/msx2/verify.py -s5
    python3 games/GhoulsNGhosts/msx2/cadence.py
    openmsx -cart build/gng/gng-ascii16-s5.rom -romtype ASCII16

Pour la référence SMS, reprendre SMS Plus GX instrumenté par tests/replay.sh. Depuis le répertoire emu obtenu, compiler tests/replay.c avec les mêmes arguments et ajouter -DSMS_WALK. Lancer le binaire avec trois arguments quelconques et la v1.2 sur l’entrée standard. Passer le journal stderr comme argument à cadence.py. Les deux machines entrent dans le jeu par une commande de départ puis maintiennent Droite. Le comptage démarre au premier passage en 1984, sur 300 trames SMS ou cinq secondes de temps émulé MSX2.

| Appels de la routine joueur 1984 | ASCII16 | ASCII8 |
|---|---:|---:|
| SCREEN 4 témoin | 195 | 177 |
| SCREEN 4 adaptatif | 294 | 297 |
| SCREEN 5 adaptatif | 293 | 294 |

La SMS donne 299 appels. Les 124 premiers enregistrements concordent sur X, Y, commandes maintenues, fronts, banque de carte et profil du personnage. Au 125e, la SMS passe à (209,3036) et le MSX2 reste à (210,3040). L’origine de cet écart reste à isoler. Ces mesures ne sont pas un nombre d’images par seconde.

La routine de jeu en 0B7A/0BB2 compare C141 au calendrier attendu. Si un retour vertical est déjà passé, elle consomme l’entrée échantillonnée et omet la publication de la table des sprites ainsi que l’attente supplémentaire. Après trois omissions consécutives elle impose une présentation. Elle recale le calendrier après une longue interruption. Les menus gardent leur synchronisation. E772 et E773 sont des compteurs modulo 256 des présentations omises et demandées. En SCREEN 5, 111 et 161 publications sont omises respectivement en ASCII16 et ASCII8 sur ce parcours. L’audio reste piloté par interruption.

### Périmètre du mode bitmap

Le prototype de 1 Mio utilise les motifs et métatuiles de la zone 0 à sa hauteur initiale. Il précompose hors ligne une bande horizontale de 2 560 pixels. Il ne restitue pas les changements dynamiques de cette carte. Les autres zones restent en SCREEN 4. Le V9938 copie le chevauchement avec HMMM entre les pages 2 et 3. Le CPU alimente les bords par blocs de 8×32 pixels. Il peut traiter deux colonnes lorsque la caméra prend de l’avance. La page visible reste en place tant que CE est actif. Le décalage entre l’origine de la page et la caméra atteint 22 pixels avant compensation fine par R18. Les sprites matériels gardent leurs propres contraintes. Les noirs redondants du décor libèrent deux entrées pour l’armure et les cœurs.

Le bit VR de R8 est indispensable pour séparer les deux moitiés des 128 Kio de VRAM. En pause, arrêter la copie en cours avant de repasser en SCREEN 4, puis reconstruire la page masquée à la reprise. Sur chaque mapper, les dix contrôles de 24 576 octets de la page visible concordent avec les bandes attendues, y compris après la pause. Ce contrôle porte sur le bitmap avant composition des sprites. Il ne compare pas une capture MSX2 à une capture SMS.

La variante ASCII8 SCREEN 5 ne laisse que trois octets avant la table des couleurs de sprites à EF00. Le constructeur refuse le dépassement. Déplacer du code en banque avant d’étendre le noyau.
