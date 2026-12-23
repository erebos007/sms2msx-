# Ninja Gaiden MSX2+ : contourner le shim VDP (23/12/2026)

Suite de `AVIS_ARCHITECTURE_V9958_20261223.md`. Sources : ROM européenne désassemblée et exécutée dans un petit émulateur SMS, dépôt `sms2msx-`, routines Z80 assemblées et exécutées. Rien n'a été testé sur machine réelle.

**[mesuré]** : exécuté. **[lu]** : lu dans la ROM ou le dépôt. **[calcul]** : estimé.

Deux points du brief à actualiser :

- « Sans saut d'images adaptatif » : le propriétaire l'autorise désormais. On saute des présentations, jamais des ticks. Module prêt : `src/backend/msx2/adaptive_layers.inc` sur `main`.
- « `VRAM_NameTable_Update` » porte un nom trompeur : `$057E` charge `$C000` et `$C3E0`, donc **envoie la palette**. Les noms passent par `$0AB1` (colonne) et par les copies directes.

---

## 1. Recommandation

**Couper au niveau (c), les structures RAM, et utiliser (b) seulement pour ce qui n'a pas de structure RAM.** Abandonner (a).

Le jeu prépare déjà ses envois vidéo en RAM. Le VBlank ne fait que les transmettre. Il suffit de lire ces commandes à la place du VDP.

### La preuve que la logique ne dépend pas du VDP [mesuré]

J'ai exécuté la ROM deux fois avec les mêmes entrées, puis comparé la RAM à chaque tick. Dans la seconde exécution :

- `SAT_Upload` et l'attente `$0B3D` sont sautées ;
- aucun motif n'est écrit en VRAM ;
- le compositeur de sprites `$0BF8` n'est plus exécuté depuis la boucle d'objets ;
- le processeur est deux fois plus rapide.

**Résultat : 51 702 ticks identiques sur 26 entrées (stage, acte).** Seules exclusions : pile, RAM du son, table de sprites `$C300`–`$C3BF` et parité `$DFF9`. Avec un processeur 1,6 fois plus lent, sur 5 entrées, la logique reste identique aussi.

Conditions : hasard rendu déterministe (voir §2), manette indexée par tick, un seul script d'entrées, vie forcée au maximum.

### Comparaison

| | (a) RST sans VDP virtuel | (b) 41 routines natives | (c) Structures RAM |
|---|---|---|---|
| Ce qu'on intercepte | Chaque octet | Chaque routine | Quelques commandes par tick |
| Coût | 100 à 150 T par octet, soit environ 10 ms par tick pour 300 octets [calcul] | Moyen | Faible : colonne 1,7 ms, objet 0,11 ms [mesuré] |
| Le backend sait ce qu'il reçoit | Non, il doit deviner | Oui | Oui |
| Risque principal | Lent, et l'adresse VDP reste à émuler | 41 contrats à tenir | Oublier un envoi direct |
| Verdict | À garder comme **détecteur** pendant la migration | Pour les chargeurs et le HUD | **Base du portage** |

Perte de cadence ou de comportement avec (c) : aucune observée. Le risque est visuel : un envoi oublié laisse une image fausse, pas une logique fausse. Exception : la table de noms, lue par les collisions.

---

## 2. Ce que le jeu lit du matériel

| Lecture | Où [lu / mesuré] | Remplacement |
|---|---|---|
| Statut dans l'IRQ | `$0A3B` ; valeur rangée, jamais relue | Acquittement MSX, rien d'autre |
| Statut hors IRQ | `$029A`, `$0314` ; valeur ignorée | Supprimer |
| Détection de région | Banque 15, `$BB51`–`$BB5F` ; résultat dans `$DFF1` | Écrire la valeur d'une SMS PAL. **Ne pas exécuter la boucle** : elle mesure la vitesse du CPU et donne un autre résultat s'il est plus lent [mesuré] |
| Collisions et dépassement de sprites | Jamais testés | Rien |
| Compteur V ou H | Aucune lecture en exécution | Rien |
| Noms, 20 lectures par tick | `$38CB` à `$3903` | Copie RAM `NAMES` |
| Noms, lectures isolées | `$9F2C` (banque 2), `sub_5395` (banque 1) | Copie RAM. Le nom sert d'indice dans la table `$C7xx` |
| Noms, relecture d'écran | `$81CC`, `$81D5` (banque 3) | Copie RAM |
| Manette 2, bit 4 | `$0A40`, dans l'IRQ | **Rendre 1** : à 0, le jeu redémarre |
| Attente d'image | `$00BC` écrit `$C6E0`, `$00BD` boucle | `alay_tick_wait` |

Il y a donc **neuf sites de lecture de la VRAM**, pas cinq : mon avis précédent était incomplet sur ce point.

### Le piège du hasard

`$0CA5` calcule `$DFFC = $DFFC + R`, où R est le registre de rafraîchissement du Z80. **R dépend du nombre d'instructions exécutées.** Toute modification du code change donc le hasard. J'ai vu la logique diverger à cause de lui dans les deux stages testés, 0-2 et 1-1 [mesuré].

- **En production** : garder `ld a,r`. C'est la routine d'origine, et le hasard reste imprévisible comme sur SMS.
- **En test** : remplacer R par une suite fixe des deux côtés, sinon aucune comparaison n'est possible.

Quatre appels : `$9502`, `$A462`, `$AA14` et `$AB08` en adresses de fichier ROM.

---

## 3. Chargeurs de tuiles

| Solution | Coût par tuile | 12 tuiles, maximum par tick |
|---|---|---|
| Conversion à la volée, avec changement de palette | **1,26 ms** [mesuré, 0 pixel faux] | 15 ms : exclu en jeu |
| Tuile déjà convertie en ROM, 32 `OUTI` | **0,17 ms** [mesuré] | 2 ms |
| Tuile déjà en VRAM, copie HMMM | 0,1 ms de CPU, 0,2 ms de VDP | 1,2 ms de CPU |

**Tout préconvertir hors ligne.** En jeu, toutes les tuiles envoyées par `sub_0648` viennent de la ROM, jamais de la RAM [mesuré]. L'adresse source suffit donc à les identifier : 1 445 sources distinctes vues, soit 46 Ko.

- **`sub_0648` n'est pas un chargeur de tuiles**, c'est une suite de 32 `OUTI`. Elle sert aussi à la palette et aux noms. Il faut accrocher ses appelants, pas elle.
- **`sub_0731`** copie une tuile en miroir : la table `$0100` inverse les bits. À traiter comme une source distincte.
- **Le décompresseur** ne sert qu'aux chargements dans mes parcours. Remplacer l'appel complet (`$0940`–`$0953`) par « charger le lot n° X déjà converti ».
- **Son contrat RAM** : il vide `$D000`–`$D81F` avant et après. Le remplacement doit laisser cette zone à zéro.
- 448 tuiles : environ 75 ms en `OUTI`, contre 560 ms de conversion [calcul].

---

## 4. Traduction des adresses

| Adresse SMS | Signification | Destination MSX |
|---|---|---|
| `$0000`–`$37FF` | Tuile n = adresse / 32 | Emplacement logique n. Table RAM « n → cellule du stock » pour les seules tuiles qui changent en jeu |
| `$3800`–`$3EFF` | Nom : rangée r, colonne c | `NAMES`, puis x = 8c. y = 8r pour r ≤ 25, y = 8r + 32 pour r = 26 et 27 |
| `$3F00`–`$3FFF` | Table de sprites | Supprimée : les objets viennent de `$1A53` |
| `$C000` | Palette | Choix d'une palette précalculée |
| Registre 8 | Défilement horizontal | `$C6C0`, directement en pixels |
| Registre 9 | Secousse | `R#23` ; ajouter 32 si la valeur dépasse 192 |

Placer `NAMES` à une adresse multiple de 2 Ko, par exemple `$E800`. La traduction tient alors en deux instructions : `and 7`, `or $E8`.

**Une table par acte, indexée par le nom sur 12 bits**, donne directement la position (SX, SY) dans le stock, miroirs et palette compris : 8 Ko par acte. Les tuiles animées gardent une cellule fixe, dont on change le contenu.

---

## 5. Synchronisation et banques

### Ordre d'un tick

1. L'IRQ MSX compte le tick, lit la manette, joue le son, bascule page et registres.
2. La logique arrive à `$00BC` avec A = type d'envoi.
3. Exécuter `COMMIT(A)`, puis rendre la main à la logique.

Les envois ont lieu **avant** que la logique reprenne, comme à l'origine.

| Mode dans `$C6E0` | Routine | À faire |
|---|---|---|
| 0 et 4 | Aucune | Rien |
| 1 | `$0A6E` | Sprites, puis palette |
| 2 | `$0A77` | Copie différée décrite en `$C6E2`–`$C6EB` |
| 3 | `$0A9F` | Sprites, puis selon `$C6D9`, puis colonne, puis défilement |

En mode 3, `$C6D9` choisit : **0 et 2**, tuiles de sprites (`$C918`) ; **1**, décor animé (`$C800`) ; **3**, attente puis palette.

### Pièges

- **`$DFFF` est relu par le jeu** (15 lectures) comme numéro de banque. Sur SMS, écrire `$FFFF` écrit aussi `$DFFF`. La macro doit faire les deux.
- **Écrire `$DFFF` avant le registre de banque.** Si une IRQ survient entre les deux, elle restaure alors la bonne banque. Dans l'ordre inverse, elle restaure l'ancienne, et le jeu continue dans la mauvaise.
- **Sur MSX, `$FFFF` est le registre de sous-slot.** Aucune des 34 écritures ne doit rester. `$24BF7` ressemble à une écriture de `$FFFE` : à vérifier dans les sources, ce peut être une donnée.
- **ASCII16 est préférable à ASCII8** : une fenêtre SMS = un registre. En ASCII8, il faut deux écritures, donc un état intermédiaire.
- L'IRQ d'origine réactive les interruptions avant le son. Garder cet ordre, et distinguer l'IRQ de ligne de celle du VBlank.
- `$DFFC` sert au hasard, et son miroir `$FFFC` est un registre du mapper SMS. Ne pas initialiser l'un en croyant initialiser l'autre.

---

## 6. Les deux rangées fixes

Confirmé : bit 6 de R0. L'interruption de ligne est activée mais ne se déclenche jamais, car R10 = 255 [mesuré].

VBlank : `R#26 = R#27 = 0`. Ligne 14 : interruption `R#19`. HBlank de la ligne 15 : écrire R#26 et R#27 par deux `OUTI`. Détails, formule vérifiée et défaut de 0 à 23 pixels sur la ligne 16 : §2 de l'avis.

Le HUD est écrit hors structure RAM, par `sub_507E`, `sub_516B` et `sub_4FE2`. Ce sont des cas (b) : écrire dans `NAMES` et dessiner la cellule.

---

## 7. Contrats des remplacements

Règle commune : conserver banque, `IX`, `IY` et les registres que l'original conserve, et remettre à zéro les mêmes drapeaux.

| Famille | Entrée | Effet natif | Doit rester vrai pour le jeu |
|---|---|---|---|
| **Sprites**, `$1A53` | IX = objet (Y +2, X +4, pose +6) | Ajoute (Y, X, pose, banque) à la liste | B, DE et HL conservés ; C = `$40` |
| **Sprites**, `$024B` → `$0BF8` | Idem, appelé par la banque 3 (`$8346`) | Ajoute à la liste, **puis exécute l'original** | C avance comme l'original |
| **`SAT_Upload`** | – | Supprimée | `$DFF9` n'est lu que par l'affichage |
| **Colonne**, `$0AB1` | `$C6CA`, `$C600`, `$C6CC` | `NAMES`, puis 22 cellules en file | `NAMES` à jour **avant** la reprise de la logique ; `$C6CC` = 0 |
| **Tuiles en jeu** | `$C918` ; `$C800`–`$C805` | Source ROM → tuile convertie | `$C918` et `$C800` à 0, banque restaurée |
| **Lots compressés** | Flux et destination | Lot préconverti | `$D000`–`$D81F` à 0 |
| **Copies de noms**, `VRAM_Copy` et `VRAM_CopyDI` | Source, destination, taille, attribut | `NAMES` et cellules | Registres de sortie à relever dans les sources |
| **Palette** | `$C3E0`, 32 octets | Palette normale, inversée ou de fondu | `$C3E0` inchangé |
| **Attente**, `$00BC` | A = mode | `COMMIT`, puis tick suivant | `$C6E0` = 0 au retour |
| **Banque** | A | `$DFFF`, puis registre | A conservé |

**Piège vérifié** : appliquer « C = `$40` » à tous les appels de `$0BF8` bloque le jeu ou fait diverger sa logique dans 10 des 26 entrées, dont tous les actes 3. Il ne faut modifier que l'appel en `$1A53`.

---

## 8. Pseudo-code des deux remplacements critiques

Les deux ont été assemblés et exécutés. Colonne : **1,67 ms, 32 positions testées, 0 erreur**. Objet : **0,11 ms**, registres conservés.

```asm
NAMES   equ $E800        ; 1 792 octets, aligne sur 2 Ko
COLLST  equ $E700        ; 22 couples (SX,SY)
CELLS   equ $8000        ; ROM : nom sur 12 bits -> SX,SY

COMMIT_COL:
        ld   hl,$C6CC
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0             ; comme l'original
        ld   a,($DFFF)
        push af
        ld   a,B_CELLS
        call SETBANK
        ld   hl,($C6CA)         ; adresse VRAM SMS
        ld   a,l
        and  $3E
        add  a,a
        add  a,a
        ld   (COLX),a           ; x = colonne * 8
        ld   a,l
        or   $80                ; rangee 2
        ld   l,a
        ld   a,h
        and  7
        or   NAMES>>8
        ld   h,a
        ld   de,$C600
        ld   ix,COLLST
        ld   b,22
.l:     ld   a,(de)
        inc  e
        ld   (hl),a
        inc  l
        ld   c,a
        ld   a,(de)
        inc  e
        ld   (hl),a             ; les collisions lisent deja le nouveau nom
        push hl
        and  $0F                ; tuile, miroirs, palette
        ld   h,a
        ld   l,c
        add  hl,hl
        ld   a,h
        add  a,CELLS>>8
        ld   h,a
        ld   a,(hl)
        ld   (ix+0),a           ; SX
        inc  l
        ld   a,(hl)
        ld   (ix+1),a           ; SY
        pop  hl
        inc  ix
        inc  ix
        ld   a,l
        add  a,63               ; rangee suivante
        ld   l,a
        jr   nc,.n
        inc  h
.n:     djnz .l
        ld   a,16
        ld   (COLY),a
        ld   a,22
        ld   (COLN),a           ; en dernier : la pompe peut partir
        pop  af
SETBANK:
        ld   ($DFFF),a          ; miroir d'abord
        ld   ($7000),a          ; ASCII16, fenetre $8000
        ret
```

```asm
; Remplace CALL $0BF8 en $1A53 seulement
OBJ_PUSH:
        push de
        push hl
        ld   a,(OBJN)
        cp   24
        jr   nc,.full           ; a compter : ne doit jamais arriver
        inc  a
        ld   (OBJN),a
        ld   hl,(OBJP)
        push ix
        pop  de
        inc  de
        inc  de
        ex   de,hl              ; HL = objet+2, DE = liste
        push bc
        ld   bc,6
        ldir                    ; Y, X, pose
        pop  bc
        ld   a,($DFFF)
        ld   (de),a             ; banque de la pose
        inc  de
        ld   (OBJP),de
.full:  pop  hl
        pop  de
        ld   c,$40              ; $1A5B croit la table pleine et ne vide rien
        ret
```

Remettre `OBJN` et `OBJP` à zéro au début de la boucle `$1A3C`. La colonne coûte donc 1,7 ms de plus que les 3,1 ms de pompe de l'avis : une image avec colonne passe d'environ 15 à 17 ms en médiane, et la pire de l'échantillon dépasserait 20 ms de peu. La cadence adaptative l'absorbe.

---

## 9. Migration

Le shim reste en place jusqu'à l'étape 7, comme filet : chaque `RST` restant incrémente un compteur par site.

| Étape | Changement | Critère |
|---|---|---|
| **0. Traces** | RAM enregistrée à chaque passage en `$00BD`, R fixé, des deux côtés | Deux exécutions SMS identiques sur 2 000 ticks |
| **1. Banques** | Macro ASCII16, `$DFFF` puis registre | 0 divergence ; 0 écriture en `$FFFF` |
| **2. Noms** | `NAMES` native, 9 sites de lecture | 0 divergence ; `NAMES` = table SMS à chaque tick |
| **3. Attente et IRQ** | `alay_tick_wait`, `COMMIT`, `$0B3D` supprimé | 50 ticks/s ± 0,1 % ; `alay_lost` = 0 |
| **4. Fond** | Colonne et défilement matériel | 0 `RST` depuis `$0AB1` ; image exacte hors ligne 16 et palette |
| **5. Tuiles** | `$C918`, `$C800`, lots préconvertis | 0 source inconnue sur les 26 entrées |
| **6. Sprites** | `OBJ_PUSH`, constructeur en plans | Liste native = `$C300` de la SMS, objet par objet |
| **7. HUD, palette, écrans fixes** | Routines (b) restantes | **0 `RST` exécuté** sur tout le parcours |
| **8. Retrait** | Shim et VRAM virtuelle supprimés | 0 divergence ; budget de l'avis tenu |

Les noms passent avant les sprites, car ce sont les seules données vidéo que la logique relit.

### Double exécution

1. **Point de mesure** : `$00BD`, première fois après chaque `$00BC`. Comparer **par numéro de tick**, jamais par image : les chargements n'ont pas la même durée.
2. **Entrées** : une liste de manettes indexée par tick.
3. **Zones comparées** : `$C100`–`$DFFF`, sauf `$C100`–`$C2FF` (son, asynchrone), `$C300`–`$C3BF` (après l'étape 6), `$DFF1` et `$DFF9`.
4. **En plus** : `NAMES` contre `$3800`–`$3EFF` de la VRAM SMS.
5. **Volume** : 8 Ko par tick, 16 Mo pour 2 000 ticks. Une somme de contrôle par tick suffit ; n'écrire la RAM complète qu'à la première divergence.
6. **openMSX** : point d'arrêt et `debug read_block memory 0xC000 0x2000`.
7. **Diagnostic** : la première adresse divergente au premier tick divergent désigne la routine. Les suivantes sont des conséquences.

Comparer le son à part, sur la suite des écritures PSG par VBlank.

---

## 10. Non vérifié

1. **Mes adresses viennent de la ROM européenne désassemblée.** Vos sources commentées font foi, et vos patches déjà appliqués peuvent avoir déplacé du code.
2. **Couverture** : 26 entrées, environ 2 000 ticks chacune, un seul script pour la preuve. 7-3 non atteint, aucun boss battu. Cinématiques et écrans fixes non comparés.
3. **Structures** `$C800`, `$C918` et `$C6E2`–`$C6EB` : lues dans le code, pas confirmées champ par champ.
4. **Chargement hors jeu** : je n'ai pas inventorié les lots compressés.
5. **Coût de l'option (a)** : calculé, pas mesuré.
6. **Registres de sortie** de `VRAM_Copy`, `VRAM_CopyDI` et du décompresseur : non relevés.
7. **Comportement réel d'ASCII16 et du V9958** : non testé.
