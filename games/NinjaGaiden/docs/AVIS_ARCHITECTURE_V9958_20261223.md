# Ninja Gaiden SMS vers MSX2+ : avis d'architecture (23/12/2026, version 3)

**Ce qui change dans la version 3** : le contrat du portage est posé en §0 et l'interface vérifiée contre lui ; la cadence adaptative de Penguin Land et Ghouls'n Ghosts est intégrée (§6) ; le débit VDP du fond animé est corrigé (§3).

**Ce qui avait changé dans la version 2**

| Sujet | Première version | Version corrigée |
|---|---|---|
| Statistiques de sprites | Mélangées à des images d'autres actes ; actes 3 absents | Images filtrées par acte ; 26 entrées, 6 944 images |
| Scènes qui dépassent les sprites | « le 7-2 » | **Tous les actes 3 et le 7-2** |
| Budget d'une image chargée | 18 à 20 ms, par addition de cas extrêmes | **13,1 ms au p95, 19,0 ms au maximum**, calculé image par image, hors fond animé |
| Dessin de la colonne | « 2,1 ms de CPU » | Ce chiffre supposait un CPU libre de relancer le VDP. Il faut une **pompe par interruption de ligne : environ 3,1 ms** |
| Accroche `$0BF8` | « renvoie A et C » | Seul C est relu ; et la boucle appelante `$1A3C` contient de la **logique à conserver** |

Base : le brief, la branche `work/ninja-gaiden` au commit 9832b70 (ADR et journaux CI du 23/12), et mes propres mesures.

**Origine des chiffres**

- **[SMS]** : ROM européenne exécutée dans un petit émulateur SMS écrit pour l'occasion, 27 entrées (stage, acte), deux scripts d'entrées, vie forcée au maximum, 45 834 images de jeu. Les durées « MSX » ajoutent 1 T par cycle M1.
- **[VDP]** : ROM de test sous openMSX 19.1, C-BIOS MSX2+, V9958, 50 Hz, 192 lignes, sprites actifs.
- **[calcul]** : compté ou déduit, non exécuté.
- Rien n'a été mesuré sur une machine réelle.

---

## 0. Contrat du portage

1. **Logique et comportement : repris du code d'origine**, sans déduction ni invention.
2. **Affichage : libre**, mais le résultat doit être le plus fidèle possible à l'original.
3. **Cadence adaptative autorisée** : on peut sauter des présentations, jamais des ticks.

Ce que cela impose au moteur :

- Pas d'interpolation ni de position prédite entre deux ticks : on n'affiche que des états calculés par le code d'origine.
- Aucune décision d'affichage (objet réduit, en rotation, non dessiné) ne doit être écrite dans la RAM du jeu.
- Toute accroche doit laisser la RAM et les registres relus par le jeu comme l'original les laisse.

### La frontière est propre [SMS]

| Élément | Qui le relit | Conclusion |
|---|---|---|
| Table de sprites `$C300` | `SAT_Upload` seulement (4 parcours) | Libre : la logique ne la consulte pas |
| Région `$DFF1` | `$0B3D` seulement (recherche dans toute la ROM) | N'agit que sur une attente d'affichage |
| Parité `$DFF9` | `SAT_Upload` et `$0B3D` seulement (toute la ROM) | Libre |
| Table de noms en VRAM | 9 sites de lecture (voir REPONSE_CONTOURNER_LE_SHIM_20261223.md) | **Contractuelle** : copie RAM exacte |
| Boucle `$1A3C` | – | **Contractuelle** : supprime les objets hors écran |
| Gestionnaire VBlank | Envois vidéo, puis son en banque 7 | Aucune logique vue dans les parties lues ; à confirmer dans les sources |

La recherche dans la ROM ne trouve que les accès directs à l'adresse. Un accès par pointeur calculé reste possible : à confirmer dans vos sources.

---

## 1. Verdict

**L'architecture tient, et 50 images/s est réaliste pour les actes ordinaires.** Les combats demandent un second mode de rendu, et la cadence adaptative donne la marge pour l'absorber. Quatre points du plan sont à corriger avant d'écrire le moteur.

| # | Point | Mesure | Conséquence |
|---|---|---|---|
| 1 | « Seule la colonne entrante est dessinée » est faux | Des tuiles de fond sont animées toutes les 4 images : 112 à 119 cellules au 3-1, 160 au 5-2, 260 au 3-2, 440 au 3-0 [SMS] | Ce sera le premier poste VDP. Au 3-0, la cadence d'origine saturerait le VDP |
| 2 | La limite de 8 plans par ligne est sous-estimée | Avec les vrais objets et la fusion 16×16, au moins une ligne dépasse 8 plans dans 23 % des images des actes ordinaires, et dans 70 % des actes 3 et du 7-2 [SMS] | Il faut une version réduite des poses et un rendu séparé pour les combats |
| 3 | La priorité du fond sur les sprites n'est pas traitée | Bit 12 de la table de noms : 64 cellules (le HUD) partout, et en moyenne jusqu'à 245 cellules de plus au 5-3 [SMS] | Le V9958 n'a pas cette fonction : découpe des motifs, ou écart accepté |
| 4 | « Seule la table d'attributs est visible » est faux | **Une seule routine, `$0BF8`, place les sprites pendant le jeu** ; `$1A62` ne fait que vider la fin de la table [SMS, 11 parcours] | Le groupement en objets est donné par le jeu : rien à deviner |

**Une dépense inutile à supprimer tout de suite** : `$0B3D`–`$0B5C` est une boucle d'attente pure (`push ix / pop ix / djnz`), appelée par le VBlank quand `$C6D9` = 3. Elle coûte jusqu'à 2,15 ms par image, dans 31 % des images [SMS]. Elle est encore présente dans le listing « patched » de `extrait-0B35.txt`.

### Le budget CPU est meilleur que prévu

Coût par tick, converti en temps MSX [SMS] :

| Poste | Moyenne | p95 | p99 |
|---|---|---|---|
| Jeu sans les routines VDP `$0312`–`$07FA` | 8,8 ms | 12,1 | 13,9 |
| dont attente `$0B3D` | 0,6 | 2,15 | 2,15 |
| dont compositeur de sprites `$0BF8` | 1,5 | 3,7 | 4,7 |
| **Logique restante, son compris** | **6,6 ms** | **9,1** | **10,6** |

Votre estimation de 7,3 ms (1-2) et 10,5 ms (3-1) est donc plausible, mais elle inclut du travail que le nouveau moteur remplace.

### Budget d'une image à 50 Hz (20 ms)

J'ai estimé le total pour chacune des 6 944 images : la logique mesurée sur cette image, plus le coût du nouveau moteur pour ses propres sprites et sa propre colonne.

| Poste ajouté à la logique | Coût |
|---|---|
| Table d'attributs en RAM | 0,10 ms par plan, 32 plans au plus |
| Envoi des 128 octets d'attributs | 0,7 ms |
| Motifs rechargés | 0,14 ms par tuile SMS modifiée |
| Colonne de 22 cellules, quand le jeu en écrit une | 3,1 ms |
| Coupure HUD | 0,2 ms |

| Total estimé [SMS + calcul] | Médiane | p95 | p99 | Maximum |
|---|---|---|---|---|
| Toutes les images | 9,8 ms | 13,1 | 15,7 | 19,0 |
| Images avec colonne (162) | 15,0 ms | 17,5 | – | 19,0 |

**Aucune image de l'échantillon ne dépasse 20 ms.** Ce total ne compte ni le fond animé, ni la découpe aux bords, ni la gestion de cache, ni le rendu bitmap des combats. Le fond animé doit donc être différable : jamais lancé dans la même image qu'une colonne.

---

## 2. Défilement

### Ce qui est vérifié

- **Formule** [VDP] : pour un décalage `s` vers la droite du décor, `R#26 = ((s+7)>>3) & 31` et `R#27 = (-s) & 7`. Vérifiée au pixel près pour s = 0, 37, 74 et 111. Ici `s = -R8 & 255`, soit directement `$C6C0`, que le jeu inverse avant de l'écrire.
- **SP2 = 0, MSK = 1** (`R#25 = $02`) : la page se referme sur elle-même en 256 pixels et les 8 pixels de gauche sont masqués, comme sur SMS.
- **Vitesse** [SMS] : 2 pixels par image au maximum. Une colonne entre donc au plus toutes les 4 images.
- **Moment d'écriture** [SMS] : dans 482 cas sur 485, le jeu écrit la colonne pendant l'image où le décalage fin vaut 0, juste avant qu'elle commence à apparaître.

### La fenêtre pour dessiner est d'une image, pas de quatre

Quand le décalage fin vaut 0, la colonne recyclée est entièrement sous le masque. À l'image suivante, elle montre déjà 1 ou 2 pixels à droite. Il faut donc finir ses 22 cellules (704 octets) en 20 ms. Mesure : 6,4 ms si le CPU ne fait rien d'autre. Cela passe, à condition que la colonne soit prioritaire sur le fond animé et que quelqu'un relance le VDP 22 fois (voir §3).

Un anneau de 512 pixels (SP2 = 1) permettrait de dessiner en avance, mais il coûte une page de VRAM et exige de décoder la carte avant le jeu. Je ne le recommande pas au départ.

### Les deux rangées fixes

Le jeu utilise le bit 6 de R0, donc le verrouillage matériel des 16 premières lignes. `$76` active aussi l'interruption de ligne, mais **R10 vaut 255 en permanence** : elle ne se déclenche jamais. Aucun registre n'est modifié en cours d'image [SMS]. Une seule coupure suffit.

1. **VBlank** : `R#26 = R#27 = 0`, `R#23` = défilement vertical, `R#19 = (14 + R#23) & 255`. Sous openMSX, la ligne d'interruption est comparée après R#23.
2. **Interruption à la ligne 14** : lire S#1 pour l'acquitter, poser `R#17 = 26`, charger HL et C.
3. **Attendre le HBlank de fin de ligne 15** : scruter le bit HR de S#2, puis exécuter deux `OUTI` vers `$9B`.

Le HBlank laisse environ 57 T ; deux `OUTI` en prennent 36. Avec la scrutation simple, **0 à 23 pixels restent faux au début de la ligne 16** selon l'image [VDP]. Remèdes : une attente calibrée depuis l'interruption, ou une ligne 16 unie.

**Danger principal** : une section `DI` du jeu qui dure plus d'une ligne (228 T) autour de la ligne 14 fait trembler la coupure. Les routines VRAM d'origine contiennent des `DI` ; il faut les remplacer, pas les envelopper.

L'interruption à la ligne 14 sert ensuite de tête à la pompe de commandes du §3 : après la coupure, elle programme `R#19` à la ligne 24, puis de 8 en 8.

### Vertical

- Dans mes parcours, R9 ne sert **qu'à une secousse d'écran** (0-3 et 5-3) : +16, −16, +8, −8, +15… HUD compris. Je n'ai pas vu de défilement vertical suivi, mais je n'ai pas parcouru tout le jeu.
- L'anneau SMS fait 224 lignes, celui du V9958 en fait 256. Pour R9 de 0 à 31 : `R#23 = R9`. Pour R9 de 193 à 223 : `R#23 = R9 + 32`.
- Il faut donc dessiner aussi les rangées 24-25 en lignes 192–207 et les rangées 26-27 en lignes 240–255. **La page de l'anneau ne peut pas héberger les tables de sprites**, dont l'emplacement par défaut est justement en bas de la page 0.
- Régler 192 lignes (`R#9` bit 7 = 0). Avec 212 lignes, 20 lignes d'anneau périmées seraient visibles et le VBlank perdrait 1,3 ms.
- R#23 décale aussi les sprites : écrire `Y + R#23`. Si le résultat vaut **216**, le VDP arrête la table à cet endroit : écrire 217.

---

## 3. Coût du dessin

### Colonne de 8×176 pixels, écran allumé et sprites actifs [VDP]

| Méthode | Durée totale | CPU occupé | Avis |
|---|---|---|---|
| **22 HMMM 8×8** | 6,4 ms | 6,4 ms en attente active ; environ 3,1 ms par interruption de ligne [calcul] | **Retenu** : simple, gère toutes les tuiles |
| 11 HMMM 8×16 | 5,5 ms | environ 1,5 ms par interruption [calcul] | Bonne optimisation si le stock est rangé par paires |
| 1 HMMM 8×176 préassemblé | 4,6 ms | 0,13 ms | Idéal, mais demande un stock de colonnes et des sources hors du code SMS |
| Écriture directe par le CPU | 8,3 ms | 8,3 ms | À écarter |
| 1 LMMM 8×176 | environ 10,5 ms | 0,13 ms | À écarter pour le fond opaque |

**Qui relance le VDP ?** Une cellule dure 0,21 ms et le V9958 ne prévient pas quand il a fini. Le code du jeu, qui occupe 7 à 9 ms d'affilée, ne va pas scruter CE. Sans mécanisme dédié, la colonne s'arrête après la première cellule, ou le CPU attend 6,4 ms.

Solution : **une interruption toutes les 8 lignes** (0,51 ms), qui lance une cellule. 22 interruptions couvrent les lignes 16 à 191. Coût : environ 500 T chacune, soit 3,1 ms au total. La marge est de 0,3 ms par commande. La même pompe sert au fond animé les autres images ; sans rien à dessiner, elle ne se réarme pas.

Le HMMM coûte environ **6,5 µs par octet**, soit 0,21 ms par cellule 8×8. Regrouper des cellules réduit le CPU, presque pas le temps VDP.

Le stock est petit : 137 combinaisons (tuile, retournement, palette, priorité) au plus par stage dans mes échantillons. Une page en contient 1 024. Il y a la place d'y mettre les retournements et toutes les phases d'animation.

### Fond animé

Le débit moyen sur des images entières est meilleur que pendant l'affichage seul, car le VDP est plus rapide dans les bordures : **5,4 µs par octet, soit 3 700 octets par image** [VDP, un HMMM de 128×176].

| Stage | Cellules par mise à jour | Octets | Part de 4 images |
|---|---|---|---|
| 3-1 | 112 | 3 584 | 24 % |
| 5-2 | 160 | 5 120 | 35 % |
| 3-2 | 260 | 8 320 | 56 % |
| 3-0 | 440 | 14 080 | **95 % : impraticable avec les colonnes** |

Ces parts supposent de grands rectangles. Par cellules 8×8, la pompe est limitante : 22 lancements par image, soit 66 sur les 3 images sans colonne.

Les textures du stage 3 ont 4 phases. **Garder la cadence d'origine partout, sauf au 3-0** : une phase toutes les 8 images quand plus de 300 cellules sont visibles. J'ai vérifié si une rotation de palette pouvait remplacer ces copies : non, l'animation demande 146 suites de couleurs distinctes.

### Palette

Dans mes parcours avec boutons, le jeu fait clignoter l'écran en **complémentant toute la palette** (32 couleurs, 10 images) [SMS]. C'est très probablement ce qui déclenche votre recolorage à 11–17 % du CPU. Solution : précalculer deux palettes MSX par stage, normale et complémentée, plus les étapes de fondu, et envoyer 32 octets au VBlank (0,2 ms). Aucun pixel n'est à refaire.

---

## 4. Sprites

### Les règles

| Règle | État |
|---|---|
| Des plans de couleurs 1, 2, 4, 8, le premier avec CC=0 et les suivants avec CC=1, redonnent la bonne valeur par OR | Vérifié au pixel pour les valeurs 1 à 14 [VDP] |
| Un pixel du plan 2 s'affiche même si le plan CC=0 est vide à cet endroit | Vérifié [VDP] |
| Un sprite CC=1 exige un sprite CC=0 de numéro inférieur **sur la même ligne** | Lu dans openMSX. Tous les plans d'un bloc doivent donc partager le même Y |
| Les sprites CC=1 comptent dans les 8 par ligne, et le comptage suit seulement Y : un plan transparent ou hors écran en X compte aussi | Lu dans openMSX |
| Un plan CC=1 qui perd son CC=0 au-delà du 8e sprite disparaît ou se combine au mauvais objet | Déduit : ne jamais couper un groupe |
| Collision : le drapeau n'est pas fiable avec CC=1 | Sans effet : votre audit montre que le jeu ne le relit jamais |
| EC décale de 32 pixels et se trouve dans la table de **couleurs**, ligne par ligne | Avec MSK, utile seulement pour X = −7 à −1. Coût : 16 octets par plan |

### Corrections à la décomposition

1. **Compter les bits utilisés, pas la longueur en bits.** Un bloc qui n'utilise que l'indice 4 demande 1 plan, pas 3.
2. **Ne pas attribuer les indices par fréquence.** Il faut minimiser le nombre de plans par bloc et par ligne. Une recherche locale hors ligne suffit : en fusion libre, elle fait passer les images à plus de 32 plans de 6,2 à 4,0 %.
3. **Les couleurs ne sont pas constantes par emplacement.** Un objet à 2 plans suivi d'un objet à 3 plans décale tout. Garder la couleur courante de chaque emplacement en RAM et ne réécrire que les 16 octets modifiés.
4. **Vos relevés sont trop optimistes**, car limités à deux images par stage. Sur les parcours : jusqu'à 48 sprites SMS et jusqu'à 15 couleurs de sprites par stage, contre 16 et 6 dans le brief.

### Résultat avec les vrais objets [SMS]

Échantillon : 6 944 images, 26 couples (stage, acte), indices de couleurs optimisés par stage.

| Scène | Plans p95 / max | Plans par ligne p95 / max | Images > 8 par ligne | Même chose, 2 plans max par bloc |
|---|---|---|---|---|
| 1-1 | 30 / 43 | 14 / 20 | 26 % | 12 % |
| 2-0 | 34 / 47 | 14 / 22 | 29 % | 16 % |
| 3-1 | 29 / 37 | 14 / 16 | 21 % | 11 % |
| 4-1 | 20 / 25 | 14 / 18 | 31 % | 9 % |
| 6-1 | 26 / 28 | 14 / 18 | 12 % | 9 % |
| **Actes ordinaires, ensemble** | – | – | **23 %** | **12 %** |
| 0-3 | 68 / 74 | 25 / 32 | 64 % | 39 % |
| 3-3 | 52 / 56 | 20 / 34 | 69 % | 39 % |
| 4-3 | 48 / 54 | 26 / 36 | 80 % | 36 % |
| 6-3 | 57 / 64 | 28 / 31 | 66 % | 39 % |
| 7-2 | 62 / 83 | 38 / 60 | 78 % | 55 % |
| **Actes 3 et 7-2, ensemble** | – | – | **70 %** | **42 %** |

Le héros occupe en général 4 blocs, soit 7 plans par ligne environ. **Deux personnages à la même hauteur dépassent donc déjà la limite.** Sur SMS, plus de 8 sprites par ligne n'apparaissent que dans 2,2 % des images : le scintillement sera plus fréquent que sur l'original.

### Politique proposée

1. **Hors ligne** : convertir chaque pose en blocs 16×16, en deux versions, complète et réduite à 2 plans (3 couleurs).
2. **Ordre** : héros, projectiles ennemis, ennemis proches, puis le reste. Le héros reste complet et ne scintille jamais.
3. **Compteur par bande** : tenir le nombre de plans par tranche de 8 lignes. Si un objet fait dépasser 8, prendre sa version réduite. S'il dépasse encore, il entre dans la rotation.
4. **Rotation par objet entier**, une image sur deux. Le jeu inverse déjà sa table une image sur deux ; il faut remplacer ce mécanisme, pas l'ajouter.
5. **Cache de motifs** : 64 emplacements de 32 octets par banque, clé = (pose, version), remplacement du plus ancien non affiché. Deux banques avec bascule par R#6 évitent de modifier un motif visible.
6. **Envoi par `OUTI` déroulés** : 32 motifs en 5,2 ms, contre 9,7 ms par 32 HMMM de 64×1 [VDP].

Sur 328 couples (stage, pose) observés, 279 ont toujours le même contenu graphique ; 49 en ont plusieurs, car les tuiles sont rechargées en VRAM. La clé doit donc inclure la source des tuiles. Au total : 198 contenus uniques vus, soit 80 à 110 Ko en ROM avec les deux versions [calcul].

### L'alternative pour les combats

Le défilement est **nul** dans tous mes relevés d'actes 3 et au 7-2. Ces scènes n'ont pas besoin de l'anneau. On peut y utiliser deux pages en double tampon, dessiner le boss en LMMM et garder le héros en sprites matériels. Pour un boss de 32×48 : environ 11,5 ms de LMMM et 5 ms de restauration [calcul]. Cela donne un boss à 25 images/s, le reste à 50. C'est, à mon avis, la seule voie fidèle pour **les huit scènes de combat** (0-3 à 6-3 et 7-2). Le 7-3 reste à examiner.

Le budget CPU de ce mode n'est pas chiffré : la préparation des commandes et les deux jeux de restauration s'ajoutent au total du §1.

### Autres architectures

- **SCREEN 4** : 50 images/s faciles et fond animé presque gratuit, mais 14 à 90 % des segments de 8 pixels ont plus de 2 couleurs selon le stage [SMS]. À écarter au vu de l'objectif de fidélité.
- **Tout en bitmap avec double page** : perd l'intérêt de R#26/R#27. À réserver aux scènes fixes.

---

## 5. Interface avec le code SMS

Ne remplacez pas les 455 instructions d'E/S. Remplacez **les sorties de haut niveau**.

| Point d'accroche | Rôle d'origine | Nouveau rôle |
|---|---|---|
| `$0BF8` compositeur | IX = objet ; Y en +2/+3, X en +4/+5, pose en +6/+7 ; pose = nombre puis triplets (dy, dx, tuile) | Ajouter (pose, X, Y) à une liste. **Doit renvoyer dans C l'indice suivant** |
| `SAT_Upload` `$0347` | 192 octets vers la VRAM | Envoi des 128 octets préparés |
| Fin du VBlank `$0AB1` | 44 octets de colonne depuis `$C600` | Copie en RAM, puis 22 commandes en file |
| `$0AD6` | Écrit R8 | Mémorise `$C6C0` pour R#26/R#27 |
| `$0B3D` | Attente active | `RET` |
| `sub_0648`, `$0731`, `VRAM_Copy` | Tuiles et noms | Table « emplacement SMS → cellule du stock », puis marquage |
| `Palette_Upload` | CRAM | Choix d'une palette précalculée |
| 9 sites de lecture de VRAM | Collisions, jusqu'à 45 octets par image | Lecture d'une copie RAM de 1 792 octets |
| `Gfx_DecodeOp` | Décompression | Hors affichage : identifiant de lot → données déjà converties en ROM |

### Pièges

- **Ne pas remplacer la boucle `$1A3C`, seulement `$0BF8`.** Cette boucle parcourt les objets et **supprime ceux qui sortent de l'écran** (`$1A69` : octet 0 de l'objet mis à 0 si Y ≥ `$D0` ou si une coordonnée dépasse 8 bits). C'est de la logique.
- **C doit avancer comme sur SMS**, donc du nombre de sprites 8×8 visibles : `$1A62` s'en sert pour vider la table. Si la table `$C300` n'est plus utilisée, neutraliser aussi ce vidage.
- **La copie RAM de la table de noms doit être mise à jour immédiatement**, même si le dessin est différé : les collisions la lisent.
- **Les copies différées gardent un pointeur et un numéro de banque.** Copier les données, pas le pointeur.
- **Attentes sur le statut** : le bit VBlank SMS (`$BF`) n'existe plus. Seules l'attente de VBlank et la détection PAL/NTSC le lisent. La détection de région n'agit que sur l'attente `$0B3D` ; écrire dans `$DFF1` la valeur obtenue par une SMS PAL suffit.
- **Séquence `$99` coupée par une interruption** : toute paire d'écritures doit être sous `DI`. Laisser `R#15 = 2` par défaut ; l'interruption le restaure.
- **R#17 est partagé** entre la pompe, la coupure HUD et les envois de registres. Lancer toutes les commandes VDP depuis l'interruption supprime le conflit ; tout autre usage de R#17 doit être sous `DI`.
- **Dépassement** : à l'origine, si la logique n'a pas armé `ram_FrameWait` à temps, le VBlank n'envoie rien et le tick suivant attend une image de plus. Le rattrapage du §6 remplace cette attente. La coupure HUD, le son et les registres restent toujours servis.

---

## 6. Cadence adaptative

### Ce qui existe

| | Penguin Land | Ghouls'n Ghosts |
|---|---|---|
| Horloge | `JIFFY`, échéance par tick | Compteur d'interruptions, estampille par tick |
| Décision | Après la logique : si le tick suivant est déjà dû, ne pas dessiner | Même principe |
| Rendus sautés de suite, au plus | 3 | 3, 5 ou 6 selon le lot |
| Dette au-delà du plafond | 4 ticks, puis **abandonnée** | 6 à 12, puis resynchronisée |
| Résultat publié | Marche de 64 pixels : 1,085 s contre 1,068 s sur SMS | 53 à 56 ticks/s et 12 à 16 présentations/s (GNG12A) |

Le principe est bon et respecte le contrat. Deux limites :

- **C'est du tout ou rien.** Une image trop chère supprime aussi le défilement et les sprites, qui sont bon marché.
- **La dette abandonnée ralentit le jeu.** C'est un écart de cadence, donc de comportement.

### Où le brancher ici

L'attente d'image d'origine est minuscule : `$00BC` écrit `$C6E0`, puis `$00BD` boucle jusqu'à ce que le VBlank l'efface. C'est le seul point à modifier.

1. L'interruption compte les ticks dus, joue le son et **mémorise une lecture de manette par tick dû**.
2. À `$00BC` : si un tick est déjà dû, continuer tout de suite ; sinon attendre.
3. **Consommer d'abord les données que le VBlank aurait envoyées** (colonne `$C600`, tuiles, palette, copie des noms). Le numéro écrit dans `$C6E0` choisit le type d'envoi : l'ignorer perdrait des données.
4. Le tick lit sa propre manette dans la file, avec le `Pad_Read` d'origine pour les fronts.
5. Pendant un chargement, écran éteint, remettre l'horloge à zéro : ce temps n'est pas une dette.

Avec l'anneau, **sauter une présentation ne dispense jamais de dessiner une colonne**. Sinon le décor est faux jusqu'à son prochain passage.

### L'amélioration : des couches au lieu du tout ou rien

| Priorité | Contenu | Règle |
|---|---|---|
| 0 | Logique, son, copie des noms | Jamais sautés |
| 1 | Colonne entrante | Jamais sautée ; au plus tard avant d'être visible |
| 2 | Défilement et sprites matériels | À chaque tick ; sautés en dernier recours, 3 fois de suite au plus |
| 3 | Boss ou acteurs en bitmap | Dans le temps restant, interruptibles ; page montrée seulement complète |
| 4 | Fond animé | Dans le temps restant ; une phase peut être retardée, jamais dessinée à moitié |

### Ce que cela donne [SMS + simulation]

Simulation sur les coûts de logique mesurés tick par tick. « Couche lourde » = temps CPU d'une mise à jour bitmap. Les ticks restent à 50 par seconde dans tous les cas, sauf 49,9 en combat à 20 ms avec le tout ou rien.

| Couche lourde | Système actuel : tout | En couches : défilement et sprites | En couches : partie lourde |
|---|---|---|---|
| 8 ms | 46 images/s | 50 | 50 |
| 12 ms | 43 | 50 | 42 |
| 16 ms | 35 | 50 | 31 |
| 20 ms | 29 | 50 | 25 |

**Même sans amélioration, le système actuel tient 25 images/s avec 20 ms de rendu lourd par image.** Les couches ajoutent un défilement et un héros toujours à 50. Avec une logique 15 % plus lente que mesuré, on garde 27 et 23 images/s sur la dernière ligne.

### Limites à accepter

- **Décalage entre couches** : un boss en bitmap peut montrer l'état d'un ou deux ticks plus tôt que le héros. Le dessiner depuis une copie figée de son état et refuser plus de 2 ticks de retard. Au-delà, revenir au tout ou rien.
- **Effets indexés par présentation** : un clignotement piloté par la parité des ticks peut disparaître si l'on saute une présentation sur deux. GnG l'a rencontré sur ses sorts. Indexer la rotation des sprites sur les présentations.
- **Régularité** : mieux vaut 25 images/s fixes que 25 à 35 variables pour la couche lourde. À juger à l'œil.
- La simulation suppose une couche lourde découpable et ignore les attentes du VDP.

### 50 ou 60 Hz, et le son

- Référence : V9958 forcé à 50 Hz (`R#9` bit 1), 1 tick par image. La ROM européenne vise 50 ticks/s.
- Option 60 Hz pour les écrans qui refusent le 50 Hz : la même horloge, avec 5 ticks pour 6 images. Ne pas faire 60 ticks/s : le jeu irait 20 % trop vite.
- **Son** : `Sound_Update` depuis l'interruption, à 50 Hz, comme à l'origine. Il est appelé à chaque VBlank, même quand la logique déborde.
- Les périodes de tons du SN76489 et du PSG MSX sont identiques à horloge égale (3,58 MHz). Le bruit et les pas de volume diffèrent (2 dB contre environ 3 dB).

---

## 7. Risques openMSX / machine réelle

| Risque | Test | Seuil |
|---|---|---|
| **Drapeau perdu** : lire S#0 ou S#1 à l'instant où le VDP lève F ou FH efface l'événement. openMSX le documente d'après des mesures sur V9958 réel | 10 000 images, compter les interruptions de ligne | 0 perdue. Ne jamais scruter S#1 |
| Prise en compte de R#26/R#27 en milieu de ligne | Damier, écriture à 8 positions du HBlank, photo | Ligne 16 identique dans une fenêtre d'au moins 20 T |
| Masque MSK appliqué aussi aux sprites | Sprite à X = 0 à 8 | Rien de visible avant x = 8 |
| CC et 9e sprite. openMSX porte la note « TODO: Verify CC implementation » | 3 groupes de 3 plans sur une ligne | Même image que l'émulateur |
| Débit HMMM avec sprites | 1 000 colonnes, durée totale | 6,4 ms ± 5 % |
| Accès CPU pendant une commande | Motif écrit puis relu, 1 million d'octets | 0 erreur |
| Attentes ajoutées par la machine ou la cartouche | Boucle de 100 000 `OUTI` | Écart < 1 % |
| Synchronisation 50 Hz | Essai sur l'écran visé | Image stable 10 min |

---

## 8. Plan

| Étape | Travail | Critère de réussite |
|---|---|---|
| **0. Référence** | Trace par tick de la SMS : `$C6C0`, objets, table de noms, position du héros | Deux exécutions identiques sur 3 000 ticks |
| **1. Preuve matérielle** | ROM de test fournie, sur un vrai MSX2+ | Tableau du §7 rempli. **Décide de la suite** |
| **2. Logique sans vidéo** | Accroches du §5 vers des routines vides, `$0B3D` supprimé, copie RAM des noms, horloge adaptative à `$00BC` | 0 divergence sur 3 000 ticks ; p95 ≤ 9,5 ms, p99 ≤ 11 ms |
| **3. Fond** | Stock, anneau, coupure HUD, pompe par interruption, colonne (1-1 puis 3-1) | 50 images/s ; colonne finie avant la ligne 192 ; pompe ≤ 3,5 ms ; 0 pixel faux hors ligne 16 et écart de palette |
| **4. Fond animé et palettes** | File à deux priorités, phases, flash | 3-1 : VDP ≤ 35 % ; cadence d'origine partout sauf 3-0 ; flash ≤ 0,3 ms |
| **5. Sprites** | Convertisseur, cache, constructeur, rotation | Héros exact à 100 % ; constructeur ≤ 3 ms pour 28 plans ; aucun groupe coupé |
| **6. Combats** | Double page et boss en LMMM, 0-3 à 6-3 puis 7-2 | Boss ≥ 25 images/s, héros à 50 |
| **7. Ensemble** | 27 entrées, trois scénarios | 50 ticks/s ± 0,1 %, aucun tick abandonné ; défilement et sprites ≥ 99 % à 50 images/s ; couche lourde ≥ 25 ; 0 divergence de logique, **y compris avec des retards provoqués** ; son à 50 Hz ± 0,1 % |

Si l'étape 2 dépasse 12 ms au p95, 50 images/s ne tiendra pas partout. Le portage reste viable : la cadence adaptative garde 50 ticks/s et réduit seulement les présentations.

**Carte de la VRAM** : page 0 = anneau ; page 1 = stock de 1 024 cellules ; page 2 = seconde page des combats, ou phases supplémentaires ; page 3 = deux banques de motifs, couleurs et attributs.

---

## 9. Pseudo-code Z80

### Colonne entrante

Assemblé, mais non exécuté sous cette forme : c'est la routine mesurée à 6,4 ms, sans son attente bloquante. **À appeler depuis l'interruption de ligne**, toutes les 8 lignes, tant que `COLN` n'est pas nul. Dans ce cas, retirer `di` et `ei` : l'interruption est déjà masquée. `R#15 = 2` en permanence.

```asm
; COLN  : cellules restantes (22 au depart)
; COLP  : pointeur sur la liste de 22 couples (SX, SY) du stock
; COLY  : ligne de destination (16, 24, ... 184)
; Interruption de ligne : apres l'appel, si COLN <> 0, R#19 = R#19 + 8
; A l'ouverture de la colonne, une fois (stock en page 1, anneau en page 0) :
;   R#36 = colonne*8 ; R#37 = 0 ; R#39 = 0 ; R#40 = 8 ; R#41 = 0
;   R#43 = 0 ; R#45 = 0

POMPE_COL:
        ld   a,(COLN)
        or   a
        ret  z
        in   a,($99)            ; S#2
        rrca
        ret  c                  ; CE = 1 : VDP occupe, on repassera
        di                      ; R#17 est partage avec la coupure HUD
        ld   a,32
        out  ($99),a
        ld   a,128+17
        out  ($99),a            ; R#17 = 32, auto-increment
        ld   hl,(COLP)
        ld   c,$9B
        outi                    ; R#32 SX
        xor  a
        out  ($9B),a            ; R#33
        outi                    ; R#34 SY
        inc  a
        out  ($9B),a            ; R#35 = 1 : page 1
        ld   (COLP),hl
        ld   a,38
        out  ($99),a
        ld   a,128+17
        out  ($99),a
        ld   a,(COLY)
        out  ($9B),a            ; R#38 DY
        add  a,8
        ld   (COLY),a
        ld   a,42
        out  ($99),a
        ld   a,128+17
        out  ($99),a
        ld   a,8
        out  ($9B),a            ; R#42 NY : modifie par la commande, a reecrire
        ld   a,$D0
        out  ($99),a
        ld   a,128+46
        out  ($99),a            ; HMMM
        ei
        ld   hl,COLN
        dec  (hl)
        ret
```

Les autres commandes (fond animé) passent par la même file et ne partent que si `COLN` = 0. Comme elles changent R#36 et R#40, l'ouverture d'une colonne réécrit ces registres.

### Constructeur de table d'attributs

Assemblé et exécuté : **28 plans en 2,8 ms**, cycles M1 compris. Chemin rapide seulement : l'objet est entièrement à l'écran.

```asm
; Liste OBJL (6 octets) : pointeur de pose, Y, X, base des motifs, libre ; fin = octet haut nul
; Pose : nombre de plans, puis (dy, dx, motif relatif, couleur + CC) par plan
; SATSH et COLSH sont alignes sur 256 octets

BUILD:  ld   ix,OBJL
        ld   de,SATSH
        ld   b,32               ; emplacements libres
.obj:   ld   l,(ix+0)
        ld   h,(ix+1)
        ld   a,h
        or   a
        jr   z,.fin
        ld   a,(hl)             ; plans de l'objet
        inc  hl
        cp   b
        jr   z,.ok
        jr   nc,.suiv           ; pas la place : refuser l'objet entier
.ok:    ld   c,a
        ld   a,b
        sub  c
        ld   b,a
.plan:  ld   a,(VSCROLL)
        add  a,(ix+2)
        add  a,(hl)             ; Y + dy + R#23
        cp   216
        jr   nz,.y
        inc  a                  ; 216 couperait la table
.y:     ld   (de),a
        inc  hl
        inc  e
        ld   a,(ix+3)
        add  a,(hl)             ; X + dx
        ld   (de),a
        inc  hl
        inc  e
        ld   a,(ix+4)
        add  a,(hl)             ; motif
        ld   (de),a
        inc  hl
        inc  e
        push bc
        ld   b,(hl)             ; couleur + CC voulus
        inc  hl
        push hl
        ld   a,e
        rrca
        rrca
        and  31                 ; numero d'emplacement
        ld   l,a
        ld   h,COLSH>>8
        ld   a,(hl)
        cp   b
        jr   z,.idem
        ld   (hl),b
        set  5,l                ; COLSH+32 = drapeau
        ld   (hl),1             ; 16 octets de couleur a envoyer
.idem:  pop  hl
        pop  bc
        inc  e
        dec  c
        jp   nz,.plan
.suiv:  push de
        ld   de,6
        add  ix,de
        pop  de
        jr   .obj
.fin:   ld   a,b
        or   a
        ret  z                  ; 32 emplacements remplis
        ld   a,216
        ld   (de),a
        ret
```

Restent à écrire : la découpe aux bords (dont EC), le compteur par bande de 8 lignes et le choix de la version réduite. Prévoir 0,5 à 1 ms de plus. Gain facile : additionner R#23 à Y une seule fois par objet.

---

## 10. Ce que je n'ai pas pu vérifier

1. **Aucune machine réelle.** Le comportement de R#26/R#27 en milieu de ligne et du CC au 9e sprite vient d'openMSX.
2. **Couverture partielle du jeu.** Mes scripts avancent tout droit : ils ne finissent pas tous les actes et ne battent aucun boss. Mode 7-3 non atteint. Les maximums peuvent donc être plus élevés, et un défilement vertical peut exister ailleurs.
3. **Fidélité de mon émulateur SMS.** Les images sont cohérentes à l'œil, mais je ne l'ai pas comparé à Gearsystem. Les durées sont à confirmer dans la ROM MSX.
4. **Le découpage du CPU repose sur des plages d'adresses.** La part « logique » peut contenir de petites écritures VDP isolées.
5. **Les 2 plans par bloc sont un comptage**, pas une image jugée acceptable. À valider à l'œil.
6. **Écart de palette de 0 à 0,83 %** : repris de votre rapport, non recalculé.
7. **Budget de la section 1** : une estimation image par image à partir de coûts mesurés séparément, pas un moteur en marche.
8. **Simulation de cadence** : les coûts de rendu y sont estimés, pas mesurés dans un moteur.
9. **Lecture de la ROM désassemblée** : les rôles donnés au §0 et au §5 viennent du code et de traces, pas de vos sources commentées. Elles font foi en cas de désaccord.
10. **Pompe par interruption, boss en LMMM, fond animé, découpe des bords, option 60 Hz** : calculs seulement.
