# Techniques Z80 et VDP : ce qui rapporte, ce qui ne rapporte pas

Idées tirées des documents du MSX Compendium (Z80, V9938, V9958, MSX-Datapack), confrontées au moteur. Mesures du 25/12/2026 sous openMSX, C-BIOS 50 Hz, Ninja Gaiden v18, 550 pas de jeu par stage. Rien n'a été essayé sur une vraie machine. **[M]** mesuré, **[C]** calculé, **[L]** lu.

## Où passe le temps

En ms par pas de jeu de 20 ms **[M]** :

| Stage | Machine | Jeu | Musique et VBlank | Interruptions de ligne | Attente de l'image d'avant | Attente du pas suivant | Affichage | Images/s |
|---|---|---|---|---|---|---|---|---|
| 1-1 | MSX2+ | 5,0 | 3,2 | 0,5 | 2,3 | 2,4 | 6,6 | 40,7 |
| 3-1 | MSX2+ | 6,0 | 3,1 | 0,5 | 2,1 | 0,9 | 7,5 | 32,1 |
| 4-1 | MSX2+ | 5,5 | 3,2 | 0,5 | 1,2 | 1,7 | 7,9 | 38,9 |
| 6-2 | MSX2+ | 5,6 | 3,2 | 0,5 | 1,0 | 2,2 | 7,5 | 36,4 |
| 1-1 | MSX2 | 5,1 | 3,8 | 1,7 | 1,0 | 1,4 | 7,0 | 36,7 |
| 3-1 | MSX2 | 6,0 | 3,8 | 2,0 | 0,7 | 0,7 | 6,8 | 26,3 |
| 4-1 | MSX2 | 5,6 | 3,9 | 1,7 | 0,9 | 0,9 | 7,0 | 33,2 |
| 6-2 | MSX2 | 5,7 | 4,0 | 2,1 | 0,5 | 1,6 | 6,2 | 28,6 |

L'affichage est la différence, elle comprend le travail de décor.

## Essayée, puis retirée : une troisième table de sprites

**L'idée.** Le moteur a deux tables de sprites, une montrée et une en préparation. Si la seconde est prête avant le VBlank, le Z80 attend. Les moyennes ci-dessus montrent 1 à 2,3 ms d'attente par pas sur MSX2+ : avec une troisième table, il construirait l'image suivante, et le calcul promettait jusqu'à +9 images/s.

**L'essai.** Une file de deux images prêtes, chacune avec son défilement et sa table (V9958, décor en anneau seulement). Images par seconde, MSX2+, 900 pas **[M]** :

| Stage | v18 | v18, un pas de retard admis en plus | File | File, un pas de plus | File, deux pas de plus |
|---|---|---|---|---|---|
| 1-1 | 39,1 | 38,6 | 39,6 | 39,7 | 39,7 |
| 3-1 | 32,9 | 33,2 | 32,6 | 33,1 | 33,5 |
| 4-1 | 37,6 | 37,9 | 37,7 | 38,1 | 38,3 |
| 6-2 | 37,7 | 37,7 | 37,5 | 37,5 | 37,6 |

Au mieux +0,7 image/s, en acceptant jusqu'à deux pas de retard de plus (40 ms) entre le jeu et l'image. Code retiré.

**Pourquoi le calcul était faux.** Il partait d'une moyenne. Découpée par tranches de 50 pas, l'attente est surtout là où elle ne sert à rien : passages déjà à 50 images/s, et arrêts voulus par le jeu, qui ne demande alors pas d'image. Dans les passages lents (14 à 31 images/s), le Z80 n'attend presque pas : 0,5 à 1,3 ms par pas, hors arrêts du jeu.

**À retenir.** Avant de chasser un temps d'attente, le mesurer par tranches, à côté des images demandées et montrées.

## Ce qui reste à gagner

Dans les passages lents, seul compte le prix d'une image. Le plus gros morceau est la pose des personnages : 3,7 à 5,6 ms par pas **[M]**, travail de décor intercalé compris. Dedans : couleurs des sprites 0,6 à 1,0 ms, motifs 0,4 à 0,55, test des 8 par ligne 0,15 à 0,3 (MSX2+), le reste en calcul et en lancements de copies.

### Fait : pose des personnages allégée

Dans `mode4_spr` : couleurs des sprites notées pendant la pose et envoyées d'un trait en fin d'image, adresse et banque refaites seulement si deux plans ne se suivent pas ; tampon des blocs lu par HL au lieu de IX ; décor appelé seulement s'il a du travail. Dans `mode4_fix` : objets déjà dessinés survolés. Aucune RAM hors de celle déjà réservée au module.

Images par seconde, avant puis après, 1 200 pas **[M]** :

| Stage | MSX2 | MSX2+ |
|---|---|---|
| 1-1 | 32,1 -> 33,3 | 37,1 -> 38,4 |
| 2-1 | 34,5 -> 35,3 | 36,1 -> 37,0 |
| 3-1 | 22,0 -> 23,2 | 28,9 -> 30,6 |
| 4-1 | 30,9 -> 32,4 | 37,6 -> 39,4 |
| 6-2 | 29,5 -> 30,4 | 37,6 -> 39,1 |
| Penguin Land, 3 manches | 17,5 à 22,1 -> 18,6 à 23,6 | 18,0 à 22,9 -> 19,3 à 24,2 |

Vérifié : RAM comme la SMS sur 26 parties de Ninja Gaiden (hors octets déjà connus) et 3 manches de Penguin Land ; sprites en VRAM identiques à position de page égale sur Ninja Gaiden, et à demandes égales sur 3 manches de Penguin Land, versions normale (MSX2) et 5,37 MHz (MSX2+). En 5,37 MHz : +0,6 à 0,8 image par seconde.

Pour comparer deux versions de vitesse différente, prendre comme clé ce que le module reçoit (ligne du haut, puis chaque pose demandée), et non le numéro du pas ou l'écran : les images ne tombent pas au même moment. En 5,37 MHz, relire la VRAM 0,2 ms après la dernière écriture ; lue tout de suite, la marque de fin de liste paraît manquer.

### Fait : Penguin Land, les boucles du jeu et le travail perdu (26/12/2026)

Le Z80 n'attendait presque jamais : tout temps gagné devient des images. Relevé par échantillonnage du compteur de programme, 400 pas, 4 manches **[M]** : code SMS 4,8 à 5,9 ms par pas de 20 ms, affichage 8,8 à 9,5, liaison 3,6 à 5,3, musique 1,1.

| Quoi | Où | Images par seconde, cumulées, 4 parcours |
|---|---|---|
| Départ | | 20,2 ; 26,4 ; 26,4 ; 39,3 |
| Trois boucles SMS réécrites : cases du décor lues sans passer par l'accès VRAM simulé, objets absents survolés, liste des objets faite d'un trait | `boucles.inc`, `msx_objets` | 24,3 ; 29,5 ; 29,7 ; 40,6 |
| Liste des objets non refaite si l'image va sauter ; recherche déroulée et cases seules redessinées sous un objet effacé, au lieu de comparer toute la rangée | `msx_objets`, `mode4_immo` | 27,2 ; 31,6 ; 31,4 ; 41,6 |

Vérifié : RAM comme la SMS sur 8 parcours ; liste d'objets identique à celle d'avant sur 502 images de même pas ; 153 000 cases du décor relues en VRAM, aucune trace qui dure.

Pièges : la liste ne peut être sautée que si `m4skip_ask` sautera sûrement l'image (`M4SKIP_LATE` + 1 pas dus) ; avec un pas de moins, on perdait des images au lieu d'en gagner (24 à 14). Et la refaire si le jeu ne le fait pas au pas suivant.

**Pour un autre jeu**, dans cet ordre :

1. `tools/mode4/profil.sh`, puis `profil.py` : temps par routine, code SMS et moteur, sur plusieurs parcours. Au-dessus de 4 ms pour le code SMS, y chercher d'abord ; les coupables habituels sont le parcours d'une table d'objets presque vide et la lecture du décor case par case.
2. Réécrire ces routines dans un `boucles.inc`, posé par `tools/mode4/boucles.py` sans déplacer la suite. Garder la RAM et les registres que les appelants relisent.
3. `m4skip_sur` (`frameskip_sur.inc`) : ne rien préparer pour une image qui sautera.
4. Refaire le profil, la comparaison de RAM et celle des images.

**Ninja Gaiden, même relevé (26/12/2026)**, MSX2, 500 pas, ROM d'avant l'allègement de la pose **[M]** :

| Stage (numéro interne) | Code du jeu | Moteur, en $4000 | Liaison | Images/s |
|---|---|---|---|---|
| 2-0 | 4,4 ms | 11,7 ms | 2,2 ms | 33,6 |
| 3-0 | 3,3 ms | 13,1 ms | 2,2 ms | 31,4 |
| 5-1 | 2,2 ms | 14,5 ms | 2,2 ms | 26,7 |

Ses boucles d'objets sont déjà réécrites (`games/NinjaGaiden/msx/boucles.asm`), il n'emploie pas `mode4_immo` : la recette de Penguin Land n'y apporterait presque rien. Son temps est dans le décor qui défile, réparti sur des dizaines de routines ; la première, `m4bg_work`, prend 0,9 à 1,4 ms.

## Essayé ou chiffré, sans intérêt ici

| Idée | Résultat |
|---|---|
| Couper les sprites (R#8 bit 1) pour accélérer le VDP **[L]** | Coupés tout le temps, donc cas idéal : +0,2 à +0,9 image/s **[M]**. Le VDP n'est pas la limite |
| Faire copier les motifs de sprites par le VDP (32 octets = 64 x 1 pixels) | Lancer une petite copie coûte 0,14 ms **[M]**, envoyer 32 octets par `OUTI` environ 0,16 ms **[C]**. Et les motifs du jeu, environ 106 Ko, ne tiennent pas en VRAM à côté des pages. Peut servir à un jeu qui a peu de motifs |
| Alléger le test des 8 sprites par ligne | 0,15 à 0,28 ms par pas en tout **[M]** |
| Regrouper les cellules des colonnes du MSX2+ | Leur lancement coûte 0,24 à 0,54 ms par pas **[M]** : gain au-dessous de 0,5 ms |
| Lire les données par la pile | `POP` : 11 cycles pour deux octets, 42 par IX **[L]**. Impossible interruptions permises : l'interruption écrit à l'endroit que la pile désigne. Déjà employé là où on peut les couper (`vide_rapide`) |

## Déjà dans le moteur

- Le Z80 écrit en VRAM pendant que le VDP copie.
- Demi-registres `IXL`, `IXH`, `IYL`, `IYH`, non documentés par Zilog.
- `OUTI` déroulés, vidage par la pile, mode 5,37 MHz des Panasonic.

## Règles à respecter

- Deux écritures en VRAM à moins de 16 cycles d'écart, sprites affichés, peuvent en perdre une **[L]**, relevé sous openMSX par le Compendium. `OUTI` (18) est sûr ; deux `OUT ($98),A` collés (12) ne le sont pas.
- Une petite copie du VDP coûte au Z80 environ 0,14 ms quelle que soit sa taille : en faire peu et de grandes.
- Mesurer avant d'optimiser : le test des 8 sprites et le débit du VDP semblaient coupables, ils ne l'étaient pas.

## Non vérifié

Dans le Datapack, lus : les sommaires traduits et la page 554 (accélération des commandes), qui ne conseille que de couper les sprites ou l'écran.
