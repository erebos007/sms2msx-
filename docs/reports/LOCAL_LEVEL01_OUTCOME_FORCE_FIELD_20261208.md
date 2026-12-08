# Niveau 1 — Issue de manche, Force Field, temps et score

## Règles portées

- La routine Egg_Broken de la banque 00 à 16EDh sélectionne une perte avant MapRow 3Dh et EndingFlag à partir de 3Dh. Round_Setup part de 0Ch et le défilement avance d’une rangée toutes les 16 lignes. Le seuil de la caméra MSX est donc 784 pixels. À ce seuil l’œuf s’aligne sur la rangée écran par le masque F0h et le moteur maintient la scène finale. Le plafond provisoire à WORLD Y871 a été retiré pour laisser le rebord écran B8h jouer son rôle dans le décor post-carte.
- La barre Force Field reprend les deux descripteurs à 1858h et les tuiles 10h/11h de la ROM source. Elle suit l’abscisse de l’œuf, avec ordonnée d’ancrage écran 80h et deux images à huit services par image. Le port conserve la couleur par ligne dans une seule entrée SAT.
- Time_Update de la banque 00 à 2B96h initialise C11Ch à 6400h puis retire deux par service de jeu, avec arrêt à zéro. Score_Add à 1E94h utilise trois octets BCD et la table à 1EB2h. La victoire attribue l’entrée 2 de 50 points pour chaque unité entière restante, comme Ending_Run. Une perte redémarre le temps sans effacer le score. Le nouveau départ après épuisement des vies remet le score à zéro.
- La table de manche 1 à A896h en banque 2 contient 16 entrées d’état 3Ah. Le bonus qui produit C2A9h est initialisé par l’état 39h, absent de cette table. Les entrées 3Ah appellent Bonus_InitE puis Bonus_FlyAway, avec attribution de l’entrée de score 3. La production naturelle et les conditions d’activation restent à raccorder.

## Validation

Source des ROM e14c231. Toolchain z88dk 2.5. ROM jouables avec SMS2MSX_B2_LIVE, SMS2MSX_EGG_PLAYABLE et SMS2MSX_ONEGG_EXPERIMENT. La variante de comparaison ajoute SMS2MSX_GAMEPLAY_TRACE. Les maps contiennent les symboles et adresses utilisés par les replays.

- 79 tests hôtes DevLab et test GCC/UBSan du compteur, de la retenue BCD et du bonus de fin réussis.
- Builds ASCII8 et ASCII16 des variantes par défaut, C003 tracée, B017 jouable et B017 tracée réussis. Les deux ROM par défaut reproduisent le socle octet pour octet.
- 12 replays H28/OnEgg réussis sous C-BIOS MSX2 64K et Sony HB-F1, sur les deux mappers. Le H28 actif est une configuration de test avec placement de l’œuf à X103,25.
- Huit essais injectés sur ces mêmes machines et mappers. Le défilement R23 avance par le moteur après placement injecté du joueur. Puis l’œuf est placé en chute un pixel avant la limite écran B8h. À 783 pixels de défilement, l’issue vaut 1, avec deux vies et zéro point. À 784, l’issue vaut 2, avec trois vies, alignement WORLD Y960 et 4 800 points BCD pour 96 unités entières de temps. La valeur du temps correspond à la cadence prévue dans les huit essais.
- Quatre replays au clavier sur les ROM B017 jouables. Vérification VRAM des masques du Force Field, des couleurs 1 et 2, et de son X relatif à l’œuf en mouvement. Aucun dépassement VBlank ni échec de transfert dans ces replays.
- SHA-256 ROM jouable ASCII8 b95d34aa6a33a6617e25b79925cfa00c0bc77dbdf41b855d41e008ab49f306c3. ASCII16 9ef4a54f4f260e25e5d5d0d3fe3b37c7793db212bd550f201b207755540893a7.

## Conditions restant à remplir

Valider un parcours depuis le départ jusqu’à l’arrivée par les commandes seules. Porter la séquence Ending_Run, son affichage et sa transition. Intégrer le cycle des bonus et les ennemis du niveau, les transitions restantes de la FSM et l’audio. Le temps et le score existent dans le moteur. Leur affichage reste à raccorder et l’atlas sprites courant occupe les 2048 octets disponibles. Aucun résultat de validation sur Panasonic A1-WSX à ce jalon.
