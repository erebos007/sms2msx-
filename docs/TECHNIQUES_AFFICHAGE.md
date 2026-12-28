# Optimiser l'affichage sur MSX2 et MSX2+ : les techniques de nos jeux

Tout ce qui a servi, ou échoué, dans trois portages en SCREEN 5. État au 28/12/2026.

| Jeu | Origine | Défilement | Où est le code |
|---|---|---|---|
| **Ninja Gaiden** (NG) | Master System | surtout horizontal | moteur commun, `src/backend/msx2plus` |
| **Penguin Land** (PL) | Master System | vertical | moteur commun |
| **Ghouls'n Ghosts** (GnG) | Master System | horizontal, vertical, diagonal | moteur à part, `games/GhoulsNGhosts/msx2` |

**Niveau de preuve.** Les chiffres sont mesurés sous openMSX, sauf mention « calculé » ou « lu ». **Rien n'a été essayé sur une vraie machine.** Un gain relevé dans un jeu ne se transpose pas tel quel à un autre.

**Vocabulaire.** *Pas* : une mise à jour de la logique du jeu, 50 ou 60 par seconde. *Image* : ce qui est réellement montré. *VBlank* : le moment où l'écran revient en haut. *Page* : une image de 256 × 256 en mémoire vidéo ; il y en a 4 dans 128 Ko. *HMMM* : copie rapide faite par le VDP, sans transparence. *LMMM* : la même, plus lente, avec transparence possible.

## 1. L'essentiel

1. **Le Z80 est presque toujours la limite, pas le VDP.** Couper les sprites en permanence, le cas idéal pour le VDP, ne rapporte que 0,2 à 0,9 image/s (NG).
2. **Sauter des images, jamais du temps.** Tout temps gagné devient alors des images.
3. **Le meilleur travail est celui qu'on ne fait pas** : ne rien parcourir si rien n'a changé, ne rien préparer pour une image qui sautera.
4. **Peu de grandes copies plutôt que beaucoup de petites.** Lancer une petite copie coûte environ 0,14 ms de Z80.
5. **Un objet immobile n'a rien à faire dans les sprites.** Le peindre dans le décor.
6. **Mesurer avant d'écrire**, et regarder les passages lents à part : les moyennes trompent.

## 2. Que faire selon le problème

| Problème | Techniques |
|---|---|
| Le jeu ralentit quand l'écran est chargé | [3.1](#31-saut-dimages-adaptatif), [3.2](#32-ne-rien-préparer-pour-une-image-qui-sautera), puis [8](#8-le-z80) |
| Le défilement saccade | [4.1](#41-msx2--anneau-de-256-pixels) à [4.5](#45-défilement-vertical), [7.1](#71-relancer-le-vdp-dès-quil-est-libre) |
| Des sprites clignotent ou manquent | [5.4](#54-deux-ou-trois-plans-superposés) à [5.8](#58-gros-ennemis-en-bitmap) |
| Placer les personnages coûte trop | [5.1](#51-une-table-de-motifs-commune-aux-deux-images) à [5.3](#53-couleurs-envoyées-en-un-seul-passage) |
| Eau, lave ou feuilles trop lentes | [4.7](#47-tuiles-animées) |
| Titre ou scène longs à apparaître | [6](#6-écrans-fixes) |
| Pas assez de couleurs | [9](#9-couleurs) |
| L'image est coupée ou abîmée | [10](#10-règles-de-sécurité) |

## 3. Garder la vitesse du jeu

### 3.1 Saut d'images adaptatif

**NG, PL, GnG.** L'interruption compte les VBlank dus, la boucle du jeu les rattrape un par un. En retard de deux pas, on ne construit pas l'image. Trois images sautées de suite au plus par défaut. Une image prête n'est jamais remplacée : sinon un jeu en retard la remplace sans cesse et l'écran se fige.

- Code : `frameskip.inc`, réglages `M4SKIP_LATE` et `M4SKIP_MAX`.
- GnG, plafond de 0 à 5 images sautées : premier couloir de 33,5 à 55,6 pas/s, second de 25,9 à 53,2. En échange, les mises à jour de sprites baissent (33,5 à 15,7 par seconde dans le premier).

### 3.2 Ne rien préparer pour une image qui sautera

**PL.** Le jeu fait une liste d'objets à chaque pas, inutile si l'image saute. `m4skip_sur` le dit d'avance.

- Avec les cases redessinées une à une sous un objet effacé : de 24,3 à 27,2 images/s sur le parcours le plus lent.
- **Piège :** il faut un pas de retard de plus que pour le saut lui-même. Avec un de moins, on tombe de 24 à 14 images/s.

### 3.3 Couche légère, couche lourde

Défilement et sprites à chaque image, le reste quand il y a le temps. Module `adaptive_layers.inc`, essayé sur une charge artificielle : avec une couche lourde de 12 ms, 50 images/s pour la base et 24 pour la couche lourde, contre 34 pour l'ensemble en tout ou rien. **Pas encore utilisé dans un jeu.**

## 4. Décor et défilement

### 4.1 MSX2+ : anneau de 256 pixels

**NG.** La page reboucle sur elle-même, comme la table de noms de la SMS. `R#26` et `R#27` la font défiler sans rien redessiner. Seule la colonne de 8 pixels qui entre est dessinée, sous le bord gauche masqué. La position n'est montrée qu'une fois la colonne prête : en retard, on répète une image, on ne montre pas un décor faux.

- Code : `mode4_bg.inc`. Une colonne prend 7,1 ms quand le Z80 est libre (22 copies de 8 × 8).

### 4.2 MSX2 : deux pages décalées

**NG, GnG.** Le V9938 n'a pas de défilement horizontal. `R#18` décale l'écran de 16 positions. Une page glisse pendant que l'autre est préparée 16 pixels plus loin, puis on échange.

- Prix : 240 pixels de large au lieu de 256 (NG), VDP très occupé.
- Code : `mode4_pag.inc`. La même ROM reconnaît la puce et choisit 4.1 ou 4.2.

### 4.3 Recopier seulement ce qui diffère

- **NG :** pour préparer la page suivante, seules les bandes différentes de la page d'avant sont copiées. Une colonne entrante est prise en 4 à 9 morceaux déjà dessinés à côté, au lieu de 22 cellules.
- **GnG :** table, préparée à l'avance, des bornes utiles de chaque bande. Jusqu'à 24 % d'octets copiés en moins, mais presque aucun gain de fluidité : le VDP n'était pas la limite.

### 4.4 Taille des tranches

Une longue copie bloque le VDP ; trop de petites occupent le Z80.

- **GnG :** 16 lignes quand l'écart avec la caméra est inférieur à 6 pixels, 48 au-delà. Sauts de plus de 2 pixels : de 53 à 20 sur le parcours, contre un retard maximal de 11 pixels au lieu de 9.
- **GnG, curseur :** repartir toujours de la position **réellement montrée**, pas de celle demandée. Les sauts de plus de 2 pixels disparaissent (20 à 0).

### 4.5 Défilement vertical

**PL.** `R#23` fait défiler la page, sur MSX2 comme sur MSX2+. On dessine la rangée qui entre, hors de l'écran.

- **PL :** la table de noms est comparée à l'écran, et seules les cases changées sont redessinées. Code : `mode4_vert.inc`.
- **Ne rien parcourir si rien n'a changé :** l'écriture dans la table lève un drapeau par groupe de 4 rangées. Manche chargée : de 16 à 18-19 images/s.
- Le V9958 n'apporte rien ici : la même ROM va aux deux machines.

### 4.6 Défiler pendant que le jeu continue

**GnG, zones générales.** Le VDP recopie la grande partie commune pendant que le Z80 dessine les bords, sans se gêner. Les tuiles modifiées entre-temps attendent dans une liste rejouée après la copie, 32 au plus par passage.

- Zone 5 : de 14,0 à 42,2 pas de jeu par seconde. Zone 7 : de 20,8 à 48,3. Zone 15 : inchangée.

### 4.7 Tuiles animées

**NG.** Code : `mode4_anim.inc`.

- Dessinées seulement dans le temps perdu, pendant l'attente du pas suivant.
- Des cases identiques l'une sous l'autre forment une bande. La première est copiée, puis une seule copie **qui se recopie elle-même** remplit la bande vers le bas, ou vers la droite pour des colonnes semblables.
- Trop lent ? Ralentir l'animation, mais ne jamais sauter de dessin : l'eau semblerait remonter. Un rythme lent et régulier se voit moins que des à-coups.
- Sur MSX2, les feuilles de la forêt sont fixes ; eau et lave avancent d'un dessin par page neuve.

### 4.8 Score et barres de vie fixes

**NG.** Une interruption de ligne sépare le bandeau du décor. Seules les cases qui changent sont redessinées, après tout le reste. Code : `mode4_hud.inc`.

## 5. Sprites et personnages

Limites du matériel : 32 sprites, 8 par ligne, une couleur par ligne et par sprite.

### 5.1 Une table de motifs commune aux deux images

**NG, PL.** Positions et couleurs sont en double (image montrée, image en préparation), mais les motifs sont dans une seule table de 64 places. Deux images de 32 sprites y tiennent toujours : on peut remplacer sans risque une place dont aucune des deux ne se sert.

- Un motif déjà présent n'est pas renvoyé.
- Code : `m4spr_slot` dans `mode4_spr.inc`.

### 5.2 Mémoriser ce qui est déjà en place

**GnG.** Chaque place retient quel motif et quelles couleurs elle contient, et tout est oublié quand la source change.

- Second couloir : mise à jour des sprites de 5,5 à 4,2 ms, et de 14,2 à 17,0 mises à jour par seconde. Avec un oubli limité aux zones vraiment modifiées : 3,6 ms.
- Une première version, limitée aux cellules simples, faisait baisser les mises à jour de 14,2 à 12,4 par seconde : une mémoire de ce type peut coûter plus qu'elle ne rapporte.
- **Motifs du héros préparés d'avance** pendant qu'on attend le VDP, dans une seconde réserve : de 16,1 à 18,3 mises à jour par seconde, pour un peu moins de pas de jeu.

### 5.3 Couleurs envoyées en un seul passage

**NG, PL.** Les couleurs sont notées pendant la pose, puis envoyées d'un trait en fin d'image. L'adresse n'est refaite que si deux sprites ne se suivent pas. S'y ajoutent la lecture par `HL` au lieu de `IX`, et un décor appelé seulement s'il a du travail.

- L'ensemble : +0,8 à 1,8 image/s dans cinq stages de NG, +1,1 à 1,5 dans PL.

### 5.4 Deux ou trois plans superposés

**NG, PL, GnG.** Deux sprites superposés combinent leurs couleurs : a, b et « a OU b ». L'ordre de la palette est choisi pour que ces trios existent, donc pour demander le moins de plans possible.

- **Fusion (GnG) :** la lance passe de 3 à 2 sprites sans perdre un pixel ; lignes trop chargées de 336 à 228.

### 5.5 Version allégée quand l'écran est plein

**NG :** un objet qui dépasse 8 par ligne passe en version à 2 plans au lieu de 3, puis perd les seuls blocs qui débordent encore. Le héros passe toujours en premier. S'il manque un bloc, toute l'image peut être refaite en version allégée, gardée ensuite 25 images pour ne pas alterner.

### 5.6 Partager le clignotement

**Option du moteur commun.** Inverser l'ordre des objets secondaires d'une image à l'autre quand des blocs manquent (`m4spr_lost` change), pour qu'aucun ne disparaisse toujours. À faible cadence, réduire le nombre de sprites vaut mieux (5.5, 5.7, 5.8).

### 5.7 Objets immobiles peints dans le décor

| Module | Jeu | Principe |
|---|---|---|
| `mode4_fix.inc` | NG | bonus et coffres connus d'avance ; décor sauvegardé, puis remis quand l'objet est ramassé. Il défile sans coût |
| `mode4_immo.inc` | PL | sans liste : tout objet resté en place deux images quitte les sprites, et y revient dès qu'il bouge |

- Effacer l'objet du décor seulement une fois ses sprites montrés : il ne disparaît jamais.
- `mode4_immo` peut coûter 6 ms par image, et demande 128 Ko de mémoire vidéo.

### 5.8 Gros ennemis en bitmap

**NG**, salles de boss. Une page garde le décor propre. Chaque rectangle qui change est refait à part (décor, puis objets), et recopié au VBlank en même temps que les sprites : jamais d'objet à moitié dessiné. Un objet qui ne change pas ne coûte rien.

- 8-1 : 287 images avec des morceaux absents avant, 0 après ; de 36 à 31 images/s.
- 5 BOSS : de 41 à 43 images/s. 4 BOSS : le boss entier ferait tomber à 21, seuls les tirs sont en bitmap.
- Décider **salle par salle, en mesurant**. Code : `mode4_mob.inc`, choix par `mobiles.py`.

**GnG**, technique différente : sauver le décor, dessiner avec transparence, puis restaurer. Deux cellules voisines regroupées demandent 3 commandes au lieu de 6 ; +3,8 % de mises à jour dans le second couloir.

### 5.9 Moitié sprites, moitié bitmap : le secours

**NG**, 1 BOSS et 8-2 (v20). Dessiner tous les personnages en bitmap y coûterait trop. Tout va donc aux sprites ; celui qui n'y tient pas, même en version allégée, est dessiné en bitmap **dans cette image-là**, et redevient sprite dès qu'il tient.

- La décision vient de la pose elle-même : le personnage refusé est retiré en entier des sprites, puis confié à `mode4_mob.inc`. Pas de seuil à régler, pas d'image de retard.
- Il passe derrière les sprites : c'est sa place, les refusés sont les derniers dans l'ordre de priorité.
- 1 BOSS, 1 200 pas : images avec un morceau absent, de 88 à 0 sur MSX2, de 90 à 3 sur MSX2+ (les 3 au début, les poses n'étaient pas encore converties). Bitmap dans 1 image sur 12, 2 personnages au plus. De 38,6 à 37,0 images/s.
- 8-2, 2 600 pas : de 31 à 0.
- `mobiles.py` le choisit seul pour une salle sans défilement en largeur quand le bitmap permanent n'y gagne pas et que des images débordent encore en version allégée.
- Pas dans un stage qui défile en largeur : `mode4_mob` demande un décor propre et immobile. Il y manque encore un morceau dans 0 à 3 % des images.

### 5.10 Supprimer la table de sprites d'origine

**PL.** Le code SMS remplissait une table que plus personne ne lisait. Supprimée : de 10 à 16 images/s. Vérifier d'abord que la logique ne la relit pas.

## 6. Écrans fixes

Titre, scènes, textes. Code : `mode4_ecran.inc`.

| Technique | Gain mesuré |
|---|---|
| Copies regroupées : cases voisines en une copie, rangée déjà vue recopiée ; conversion par table de 1 Ko | dessin de 0,69 à 0,46 s, moyenne de 17 écrans (NG) |
| Effacement par la pile (`vide_rapide.inc`) | 14 Ko : de 92 à 28 ms |
| Images converties d'avance et compressées, écran éteint pendant l'envoi (`M4EC_IMAGES`) | scène d'attente de 1,67 à 0,61 s (PL) ; 3 à 8 Ko de ROM par écran |
| Gros personnages composés par le VDP (`M4EC_COPIES`) | 36 sprites : de 620 à 100 ms par dessin (PL) |
| Dépliage par `LDIR` au lieu d'octet par octet, avec l'effacement rapide | travail d'avant le dessin : de 0,64 à 0,37 s (NG, scène du premier stage) |
| Ordre des sprites rendu constant | évite de tout redessiner quand rien ne bouge (PL) |

## 7. Faire travailler le VDP et le Z80 ensemble

### 7.1 Relancer le VDP dès qu'il est libre

**NG.** Entre deux étapes de la logique ou deux personnages, demander si le VDP est libre, et lancer la cellule suivante. Code : `m4bg_pump`, à semer dans les longs calculs, et à appeler seulement s'il reste du travail : la question elle-même coûte du temps.

### 7.2 File de copies lancée par l'interruption

**NG, MSX2.** Les copies attendent dans une file avec leur durée prévue. L'interruption de ligne lance la suivante quand la précédente doit être finie : le Z80 n'interroge pas le VDP.

### 7.3 Écrire pendant une copie

**NG, GnG.** Le Z80 peut écrire en mémoire vidéo pendant que le VDP copie, si les zones sont différentes.

### 7.4 Débits de référence

Rectangle de 240 × 192, écran allumé, 60 Hz (GnG) :

| Méthode | Sans sprites | Avec sprites | Z80 occupé |
|---|---:|---:|---|
| HMMM (VDP seul) | 104 ms | 130 ms | non |
| `OUTI` déroulés | 128 ms | 128 ms | oui |
| `OTIR` | 161 ms | 161 ms | oui |
| HMMC avec attente | 459 ms | 459 ms | oui |

Copier tout l'écran à chaque image est donc exclu.

## 8. Le Z80

| Technique | Jeu | Effet |
|---|---|---|
| Réécrire les boucles les plus lentes du code d'origine, même RAM à la sortie | PL, NG | PL : de 20,2 à 24,3 images/s sur le parcours le plus lent. NG 6-2 : pas de jeu de 6,7 à 5,5 ms |
| Lire ou écrire par la pile | NG | 11 cycles pour 2 octets ; seulement interruptions coupées |
| `OUTI` déroulés | tous | 18 cycles par octet, contre 23 pour `OTIR` |
| Parcours déroulé d'une table presque vide | NG, PL | compris dans les gains de la première ligne |
| Mode 5,37 MHz des Panasonic, dans une ROM à part | PL | PL : manches chargées de 18-25 à 32-34 images/s, avant la réécriture des boucles |

En mode 5,37 MHz, repasser en lent pour les envois de 16 octets et plus : la machine espace les écritures vidéo de 8 µs. Code : `cpu_rapide.inc`.

## 9. Couleurs

- **16 couleurs communes au décor et aux sprites**, choisies ensemble. `convert.py` garde celles qui réduisent l'écart visible ; `--exactes` protège celles du héros.
- **Deux palettes sur un écran fixe** (NG) : changement en cours d'image, sur 8 lignes sans couleur propre. Jusqu'à 31 couleurs.
- **Fondus et éclairs par la palette** : aucun pixel redessiné.
- **SCREEN 4 écarté** pour GnG : deux couleurs par groupe de 8 pixels, donc 4,8 à 7,8 % de pixels faux dans les deux premiers couloirs. **SCREEN 8 écarté** pour les scènes de NG : deux fois plus d'octets, et pas de fondu par palette.

## 10. Règles de sécurité

- **`R#18` ne change jamais pendant une copie du VDP** : la mémoire vidéo peut être abîmée (lu). openMSX ne permet pas de le vérifier.
- **Ne pas réécrire une page avant que l'autre soit vraiment montrée.**
- **Une image prête attend le VBlank** : ne lancer aucune copie qui durerait jusque-là si `R#18` doit changer.
- **Relire l'état du VDP juste avant de lancer** si l'interruption peut aussi lancer une copie.
- **Espacer les écritures vidéo d'au moins 16 cycles**, sprites affichés (lu). `OUTI` convient, deux `OUT ($98),A` collés non.
- **Sprites et défilement vertical :** éviter Y = 216, qui arrête la liste.
- **Liste de 32 sprites** en fin de page de 256 octets : un pointeur 8 bits reboucle.
- **Interruption de ligne :** l'éteindre avant tout autre registre en quittant un écran.

## 11. Essayé sans gain

| Idée | Jeu | Résultat |
|---|---|---|
| Troisième table de sprites, deux images d'avance | NG | +0,7 image/s au mieux, pour 40 ms de retard en plus |
| Motifs de sprites copiés par le VDP | NG | lancer la copie coûte presque autant que 32 `OUTI` |
| Couper les sprites pour accélérer le VDP | NG | +0,2 à 0,9 image/s dans le cas idéal |
| Alléger le test des 8 sprites par ligne | NG | il ne prend que 0,15 à 0,28 ms par pas |
| Garder les objets à la même place dans la table | PL | envois de couleurs de 16,2 à 15,1, rien de visible |
| Recopier tout le décor à chaque image | GnG | environ 160 ms |
| Troisième page en libérant le cache de décor | GnG | cache perdu : −1,2 à −1,4 pas/s |
| File de commandes seule dans le dessin des ennemis | GnG | aucun gain stable, il faut quand même attendre la fin |
| Double table complète de sprites | GnG | mises à jour de 14,2 à 12,5 par seconde |
| `YMMM` au lieu de `HMMM` | NG v20 | il faut la même colonne au départ et à l'arrivée, et aller jusqu'au bord : au plus 2 % des pixels copiés en jeu |
| `HMMC` pour les blocs étroits | NG v20 | sans objet : en jeu, aucun dessin ne va du Z80 à la mémoire vidéo, le décor y est déjà converti |
| Émuler la mémoire vidéo de la SMS | NG, premières versions | environ 34 pas de jeu et 6 images par seconde ; remplacé par le moteur actuel |

## 12. Méthode

1. **Trouver le côté lent.** Mesurer à part la logique, l'affichage, la musique et les attentes : `tools/mode4/profil.sh`, puis `profil.py`.
2. **Regarder les passages lents séparément.** Pour la troisième table, la moyenne promettait +9 images/s ; en réalité, le Z80 n'attendait que là où cela ne servait à rien.
3. **Chiffrer le gain maximal avant d'écrire.** Simuler une mémoire de motifs sur des images enregistrées, en Python.
4. **Plusieurs parties, mêmes touches, hasard figé.** Une seule partie ne suffit pas.
5. **Contrôler la RAM et l'image.** Une RAM parfaite a déjà caché une traînée à l'écran (PL).
6. **Comparer deux versions par ce que reçoit le dessin**, pas par numéro d'image : elles ne tombent pas au même moment.
7. **Arrêter si l'assemblage échoue** : sinon on mesure l'ancienne ROM.

## 13. Où en sont les jeux

| Jeu | MSX2 | MSX2+ | MSX2+ à 5,37 MHz |
|---|---|---|---|
| Ninja Gaiden v20, cinq stages | 23 à 35 images/s | 31 à 39 | non construit |
| Penguin Land, dans une manche | 26 à 32 ; 41 à 46 quand la carte défile | même ROM | 37 (une manche) |

Ghouls'n Ghosts compte des mises à jour de sprites et non des images : dernières mesures à 15,9 et 18,3 par seconde dans les deux premiers couloirs, le jeu tournant à environ 56 pas sur 60.

## 14. Pour aller plus loin

- [MOTEUR_SMS_VERS_MSX.md](MOTEUR_SMS_VERS_MSX.md) : utiliser le moteur commun.
- [FRAMEWORK_MODE4_BG.md](FRAMEWORK_MODE4_BG.md) : détail du décor et des sprites.
- [TECHNIQUES_MESUREES.md](TECHNIQUES_MESUREES.md) : mesures complètes de Ninja Gaiden et Penguin Land.
- [FRAMEWORK_ADAPTIVE_LAYERS.md](FRAMEWORK_ADAPTIVE_LAYERS.md) : couche légère et couche lourde.
- Ghouls'n Ghosts : `games/GhoulsNGhosts/GNG-10*` à `GNG-14*` ; les lots 14C à 14L sont sur la branche `development/gng05-spell16-cram`.
- MSX Compendium, `I-09-techniques.md`, §10.
