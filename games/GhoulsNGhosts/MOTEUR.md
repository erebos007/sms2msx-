# Guide du moteur de la v1.2

## 1. Lire la mémoire

L’index RAM couvre C000–DFFF, soit 8 192 octets. Les accès par les adresses miroirs sont rabattus sur ce domaine pour les compteurs. FFFC–FFFF sont exclus des statistiques à cause du mapper. Les accès directs de la forme (adresse) dans les instructions décodées pointent sur des symboles centralisés dans src/ram.inc. Les pointeurs immédiats et les accès indirects peuvent aussi atteindre des adresses sans référence directe. L’index donne les compteurs mesurés dans les fonctions rm et wm du cœur, y compris les effacements et la pile. Les colonnes « test » isolent les essais de zones. Un octet lu n’est pas nécessairement une variable indépendante.

| Emplacement | Interprétation et point de contrôle |
|---|---|
| C010–C019 | Temporaires réutilisés par les copies vidéo et les collisions. Leur sens dépend de la routine en cours. |
| C055/C056 | Commandes maintenues et nouveaux appuis copiés en 1984 |
| C06B/C06C | Indice de zone et banque de carte. À distinguer de C13D, banque actuellement mémorisée |
| C110/C113 | Coordonnées de référence pour le calcul de caméra en 4916 |
| C200–C2BF | 64 triplets pour la table de sprites |
| C2C0–C2DF | Deux palettes de 16 entrées |
| C300 | Base de la fiche du personnage |
| C380, C3C0, C400, C440 | Quatre fiches désignées par 2F2C |
| C4C0–C77F | Emplacements d’entités observés avec un pas de 40h. Le type modifie le sens des champs. |
| CC00 et CC60 | Activation et substitution des métatuiles. Certains octets servent également à la décompression. |
| D500–DCFF, DD00–DDFF | 256 métatuiles et 256 propriétés de terrain |
| DE03–DF8F | Commandes et état du pilote PSG, dont sept voix logiques |
| DFEF | Valeur de SP programmée au démarrage et lors des changements d’état |

Les symboles numériques R_XXXX restent neutres quand le rôle exact est inconnu. Le nommage des registres RAM est une reconstruction. Le format EQU est lu par build.py.

## 2. Personnage, mouvement et équipement

Dans bank00.asm, suivre L_ENTREES_JOUEUR, L_ETAT_PERSONNAGE puis les dix pointeurs en 19E9. Les états 0 et 1 correspondent au traitement au sol et en l’air. L’état 2 se subdivise via 22E3. Les états 5, 6 et 7 interviennent dans une séquence de perte de réserve et de transition. L’état 7 attend jusqu’à 180 mises à jour avant la demande de l’état global 5. Les états de la fiche joueur et les états globaux en 024E sont deux systèmes distincts.

X et Y ont chacun une fraction de huit bits suivie d’un mot de position. Les vitesses signées s’expriment par pas de 1/256. 11B7 et 11DA additionnent la fraction puis propagent la retenue. Un nouvel appui sur le bouton 2 hors saut déclenche 1B6D. Le profil de 1C62 donne −4 unités par mise à jour et un incrément de 56/256. La routine 1D2F applique cet incrément avant le déplacement et limite la vitesse entre −4 et +4. Le test du sol passe par les propriétés du décor. Le bouton bas modifie le bit 2 de +01 sous les conditions de 207D.

La routine 2967 dérive le profil de collision et l’image à partir des champs +12 et +13. Le bit 6 de +02 est reporté dans le bit 7 de l’image. Une image différente de +17 déclenche un appel à 29A1. La réserve initiale provient de la table 15A3. En 15DB les contacts peuvent décrémenter C04C. C043 indexe quatre valeurs de 2 à 5. L’association aux noms d’équipement affichés n’est pas établie.

Le bouton 1 lance l’action de 2B01 lorsque la forme et le délai le permettent. Le premier seuil appelle 2BA7. Les six entrées ci-dessous proviennent des tables 0CE7, 2BB5, 2CA4 et de la recherche 2E97. Les valeurs sont décimales hors adresses.

| C041 | Motifs en banque 07 | Entrée | Fiches examinées | Valeur au champ +11 |
|---|---|---|---:|---:|
| 0 | A6AC | 2BC1 | 2 | 2 |
| 1 | A747 | 2BD9 | 3 | 3 |
| 2 | A7FC | 2BCD | 2 | 4 |
| 3 | A96F | 2BC1 | 2 | 6 |
| 4 | AAB5 | 2BE5 | 4 | 8 |
| 5 | AC24 | 2BC1 | 2 | 12 |

En cas d’emplacement libre, 2BE9 demande le son 97 et lit le type suivant C041 et C040. Si toutes les fiches sont occupées, la retenue provoque un retour sans allocation.

## 3. Entités, contacts et boss

La table des contacts 2F2C contient quatre pointeurs. 2EFD examine les indices 0/2 ou 1/3 selon le bit bas de +1F. 2F7B calcule les quatre bornes à partir du profil +18 et des décalages de 2FC9. Le profil FF évite plusieurs tests. Avec IX=C300 au point (100,100) et le profil zéro, le test 2F46 accepte uniquement 92 < X < 108 et 84 < Y < 108. Ces comparaisons sont non signées. En 0042 la limite Y haute peut être réduite de quatre. La soustraction de 2F34 sature à zéro.

En banque 03, le type 0D place sa fiche par rapport à la caméra en 93AB. Le type 0E teste en 96CE si le personnage a dépassé son X de 32 unités puis vérifie le contact joueur et le terrain en 96F0. A7A0 crée huit fiches 40 à partir de A951. A822 leur applique une valeur de contact. Les types 41 et 42 utilisent respectivement les tables A9BF et AC1B. La phase initiale du type 42 donne une vitesse verticale de 3.

La table 0BEC est consultée après sélection de la banque 0E. Les numéros suivants désignent des entrées internes, pas une numérotation commerciale des niveaux.

| Zone | Entrée | Types observés via 091A en banque 0E | Lecture |
|---|---|---|---|
| 2 | 8000 | 14, 16 | Initialisation de C680 et C640, changement de phase sur réserve nulle en 8187 |
| 5 | 8686 | 15, 17 | En 8734, test du joueur puis des fiches de contact |
| 7 | B71C | 32, 33 | Deux tables observées en B790 et B8D5 |
| 8 | 8E20 | 24, 25 | Tables 8EFB et 9157 |
| 10 | BA1D | 34 | Table BA3A |
| 11 | 929E | 27, 28, 29, 2A | 935D attend que trois fiches deviennent inactives |
| 14 | 9909 | 2B à 31 | Groupe initialisé en 9938, passage en phase 4 en 9D25 |
| 15 | A89E | 3A, 3B | Type 3A en C680, profil 2A. A90F efface 32 drapeaux si la réserve est épuisée. Les auxiliaires 3B lisent ABD5. |

Les types sont identifiés par leurs octets et leurs tables. Les essais ne prouvent ni le nom de chaque ennemi ni la succession intégrale des phases. Dans mesures/dispatch.csv, le champ type_IX est le premier octet de la fiche au moment du saut. Selon la table, il s’agit d’un état ou d’un type. Le numéro de parcours désigne la zone injectée une fois au départ. Un changement ultérieur de zone reste possible.

## 4. Cartes et niveaux

Le mot en 4593 + 2 × zone pointe vers une fiche de 14 octets. Les mots sont en petit-boutiste. Les offsets 0 et 2 donnent X et Y. L’octet 4 sélectionne la banque des pointeurs +5, +7 et +9, respectivement les métatuiles, les propriétés de terrain et les couleurs. L’octet +11 et le mot +12 désignent les motifs initiaux. Les deux autres listes de chargement proviennent de 0D70 et 0DC8.

Le sondage 4841 additionne d’abord les décalages de 48D0 au point de la fiche. Pour des coordonnées en pixels, lire le pointeur en 40ED + 2 × (Y >> 6), puis en banque 07 le pointeur de colonne à 2 × (X >> 8). Ajouter l’octet de 4153 + (Y >> 4) et les quatre bits de colonne locale. Lire le résultat dans la banque C06C. Les identifiants au moins égaux à A0 peuvent être remplacés via CC00 et CC60 avant conversion en propriété de terrain. Le test automatisé garde ces substitutions désactivées.

Chaque dossier de zones contient une fenêtre initiale de 16 × 12 métatuiles alignée sur la grille. Les quatre mots d’une métatuile donnent les motifs en ordre ligne par ligne. Les bits 9 et 10 retournent les pixels et le bit 11 choisit la palette. Le rendu statique ignore les sprites, la priorité dynamique et les substitutions en jeu. Les 22 fenêtres sont couvertes par les ressources chargées. Ce sont les points de départ, pas des captures intégrales des niveaux.

## 5. Compression et réinsertion

Les 114 blocs repérés commencent par le mot 1. Les mots suivants indiquent le nombre d’unités de 32 octets et l’offset du flux de contrôle. La routine 07DF ignore le premier mot. Chaque octet de contrôle code quatre unités, poids faibles d’abord.

| Code | Charge |
|---|---|
| 0 | 32 zéros |
| 1 | 32 octets bruts |
| 2 | Masque de présence sur 32 bits puis octets présents |
| 3 | Même masque puis XOR cumulatif avec l’octet deux positions avant, séparément dans chaque moitié de 16 octets |

Les fichiers tiles/*.png présentent les quatre plans en indices gris. Ils servent de représentation sans perte, y compris pour les données non graphiques. Les couleurs de jeu sont dans zones. L’import lit les pixels indexés, inverse le XOR et reconstruit les charges de chaque bloc. Il conserve les masques, la table de modes et les positions de la référence. Une modification qui nécessite un octet absent du masque est refusée. Les octets hors blocs sont repris de la référence pour cette opération. La reconstruction principale avec build.py reste indépendante de la ROM.

## 6. Musique et effets

La banque 02 est montée pendant l’interruption verticale. Les demandes DE04 à DE06 passent par la priorité en 8AA1. Les commandes 81–94 utilisent les vingt pointeurs de 8B09 et la cadence de 8AF5. Les commandes 95–BF utilisent les 43 entrées de 8B31. Chaque en-tête commence par le nombre de fiches de neuf octets. Les 141 fiches figurent dans sons/voix.csv. Le canal, le multiplicateur de durée et le pointeur de lecture occupent respectivement les offsets 1, 2 et 3 de la fiche.

Les sept fiches logiques de 48 octets partagent les canaux matériels. 84E9 décrémente le compteur, 8379 lit le flux et 86FF distribue les commandes à partir de E0. F6 change le curseur, F8 utilise une pile propre à la fiche et F9 restaure le curseur. Le fondu utilise DE09–DE0B.

Les fichiers bin sont les intervalles entre pointeurs successifs de 8B87 à B641 inclus. Les références internes restent absolues. Les VGM sont des extraits de 15 secondes par musique et 3 secondes par effet. Ils sont obtenus en appelant le pilote original après initialisation et en capturant le port 7F. Les VGM de mesures proviennent des parcours complets de 100 secondes. La cadence est arrondie à 60 Hz, sans restituer le moment précis des écritures dans une trame. Les extraits ne constituent pas une transcription musicale ni une mesure audio analogique.

## 7. Niveau de preuve

L’identité des octets est établie par comparaison directe. Le décodage de chaque bloc est contrôlé avec les instructions d’origine, les propriétés de terrain par le sondage d’origine et les routines numériques par des cas limites. Les noms fonctionnels sont reconstruits. Les passages marqués ~ ne font pas partie des parcours ordinaires. L’absence de marque ne tranche pas entre code non atteint et erreur de classification.
