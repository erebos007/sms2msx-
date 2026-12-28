# Le moteur SMS vers MSX2 et MSX2+ : par où commencer

Pour porter un jeu Master System sans récrire sa logique : le code Z80 d'origine tourne tel quel, seul l'affichage est refait pour le VDP du MSX. Ce guide dit quoi prendre, dans quel ordre, et quand. Le détail de chaque module est en tête de son fichier ; celui du décor et des sprites est dans [FRAMEWORK_MODE4_BG.md](FRAMEWORK_MODE4_BG.md).

État : deux jeux l'utilisent, vérifiés sous openMSX et non sur machine réelle. Il faut des sources qui se réassemblent à l'identique.

- **Ninja Gaiden**, complet, défilement surtout horizontal : `games/NinjaGaiden`.
- **Penguin Land**, titre et manches, défilement vertical : [games/PenguinLand/moteur](../games/PenguinLand/moteur/LISEZMOI.md). Plus petit : le meilleur exemple pour commencer.

## Le principe

1. Chaque accès du jeu au VDP devient un appel de même longueur. Aucune adresse ne bouge.
2. Ces appels écrivent dans la RAM (table de noms, palette). Aucune VRAM de SMS n'est émulée.
3. Là où le jeu attendait l'image suivante, le moteur compare cette RAM à l'écran et ne redessine que ce qui a changé.
4. En retard ? Des images sautent, jamais du temps : le jeu et la musique gardent leur vitesse.

## Porter un jeu, étape par étape

| Étape | Prendre | Fini quand |
|---|---|---|
| 0. Une référence SMS | un petit émulateur qui note la RAM et la VRAM à chaque pas ; exemple : `ref_sms.c` de Penguin Land | titre et stage calculés, bons à l'œil |
| 1. Compter les accès au matériel | `acces_vdp.py bilan SOURCES` | rien « à traiter à la main », ou chaque cas compris |
| 2. Les remplacer | `acces_vdp.py remplace` | le jeu réassemblé a la même longueur |
| 3. Installer la liaison | `cartouche_msx`, `sms_demarre`, `sms_sauts`, `sms_ports`, `sms_banques` ; `sms_copies` si le jeu copie par une routine unique | le jeu démarre |
| 4. Brancher l'attente et l'interruption | `sms_attente`, `sms_irq`, `sms_pause`, `sms_fin`, `sms_vdp_defaut`, `frameskip` | 50 pas de jeu par seconde, RAM identique à la SMS |
| 5. Afficher les écrans fixes : titre, scènes, textes | `mode4_ecran`, `ecrans.py` | le titre s'affiche |
| 6. Afficher un stage | `convert.py`, `mode4_bg`, `mode4_hud`, `sms_palette`, et `mode4_pag` pour le MSX2 | le décor défile. S'il défile de haut en bas : `mode4_vert` et `M4BG_FIXE`, sans `mode4_hud` ni `mode4_pag` |
| 7. Afficher les personnages | `mode4_spr`, `mode4_objets`, `sprites.py` | aucun objet manquant |
| 8. Le son | `sn76489`, `scc_cherche`, `son_sms` ; `fm_cherche` si le jeu a une version FM | `tools/son/banc_son.sh` rend IDENTIQUE |
| 9. Tous les écrans, taille normale | `commun.py`, `mode4_tiles`, `cartouche.py` | la ROM tient dans la taille visée |

Les modules sont dans `src/backend/msx2plus`, les outils dans `tools/mode4`. Exemples complets : `build.sh`, `msx/penguin.asm` et `tools/penguin.py` de Penguin Land ; `build-foret.sh`, `msx/foret/foret.asm` et `tools/foret.py` de Ninja Gaiden.

## Quels modules pour quel jeu

Les modules s'activent par des définitions, listées en tête de chaque fichier. Ce qui n'est pas défini n'est pas assemblé.

| Le jeu | Définir |
|---|---|
| défile de gauche à droite | rien de plus ; `mode4_pag` pour le MSX2 |
| défile de haut en bas | `M4BG_FIXE`, `M4VER_RAM`, `M4VER_VU`, `M4VER_SALE` ; la même ROM va alors au MSX2 et au MSX2+ |
| écrit au son par `OUT (C)` ou `OTIR` | `SMS_PORT_C` |
| efface lui-même son drapeau de pause | `PAUSE_UN` |
| éteint et rallume un écran fixe entre deux attentes | `SCENE_VUE` et `M4EC_NEUF` |
| a des cases en miroir dans ses écrans fixes | `M4EC_MIROIR` |
| passe plus de 4 ms sur 20 dans son propre code (`tools/mode4/profil.sh`) | un `boucles.inc` posé par `tools/mode4/boucles.py`, et `m4skip_sur` |
| met trop de temps à charger ses écrans fixes | `M4EC_IMAGES`, et `ecrans.py --images` |
| doit montrer un logo ou un texte en plus sur un écran fixe | `ecrans.py --calques` : cuit dans l'image, ou rangé à part. Voir Penguin Land |
| montre de gros personnages sur ses écrans fixes | `M4EC_COPIES`, et `ecrans.py --copies` |
| a des objets souvent immobiles | `M4IMM_RAM`, `mode4_immo`, et `commun.py poses --immobiles` |

`M4EC_COPIES` et `mode4_immo` demandent 128 Ko de VRAM.

## Quel remède pour quel problème

| Problème | Remède | Prix |
|---|---|---|
| Le jeu ralentit quand l'écran est chargé | `frameskip` : sauter des images | moins d'images |
| Des sprites disparaissent, plus de 8 par ligne | objets immobiles dans le décor : `mode4_fix` avec un défilement horizontal, `mode4_immo` avec un vertical | presque rien avec `mode4_fix` ; 6 ms par image avec `mode4_immo`, qui n'a pas besoin de liste |
| Un écran fixe rame dès qu'un gros personnage bouge | `M4EC_COPIES` : le VDP mélange à la place du Z80. Mesuré sur 36 sprites : de 620 à 100 ms par dessin | 128 Ko de VRAM |
| Un écran fixe met longtemps à s'afficher | rien à activer : `mode4_ecran` regroupe les copies et convertit par table. Mesuré sur 17 écrans de Ninja Gaiden : dessin de 0,69 à 0,46 s en moyenne. Regarder aussi ce que fait le jeu avant : effacer et déplier les dessins y prenait presque autant de temps : `vide_rapide`, et « Accélérer les écrans fixes » plus bas | 1 Ko de table dans la banque |
| Un écran fixe met plus d'une seconde à s'afficher, ou change de couleurs avant son dessin | `M4EC_IMAGES`, et `ecrans.py --images` : écrans déjà convertis et compressés, écran éteint pendant l'envoi. Mesuré : scène d'attente de Penguin Land, de 1,67 à 0,61 s | environ 8 Ko de ROM par image (14 images, 7 banques pour Penguin Land) |
| Tout l'écran fixe est redessiné alors que rien ne bouge | le jeu inverse l'ordre de ses sprites à chaque image : le rendre constant avant `mode4_ecran` ; exemple : `sc_sprites` de Penguin Land | presque rien |
| Le jeu passe du temps à remplir une table de sprites qui ne sert plus | la supprimer dans les stages, après avoir vérifié que la logique ne la relit pas. Penguin Land : de 10 à 16 images par seconde | à vérifier pour chaque jeu |
| Un gros ennemi clignote ou apparaît découpé | le dessiner en bitmap : `mode4_mob` | des images en moins ; mesurer, un très gros boss peut coûter trop |
| Des morceaux manquent par moments dans une salle fixe, mais tout dessiner en bitmap ralentit | rien à régler : `mobiles.py` choisit le secours, bitmap seulement pour ce qui déborde | 1,5 image par seconde au 1 BOSS de Ninja Gaiden |
| Le défilement du MSX2 (V9938), sans registre horizontal | pages décalées : `mode4_pag` | 240 pixels de large, VDP très occupé |
| Eau, lave, feuilles animées | `mode4_anim` | ralentir ou couper l'animation sur MSX2 si la surface est grande |
| Plus de 16 couleurs dans un stage | `convert.py` choisit les 16 meilleures ; `--exactes` protège celles du héros | décor approché |
| Plus de 16 couleurs dans un écran fixe | `ecrans.py` change de palette en cours d'image | 8 lignes sans couleur propre au haut ou au bas |
| La ROM est trop grosse | tuiles et poses rangées une seule fois, données logées dans les motifs de sprites que le moteur ne lit plus : `commun.py`, `cartouche.py` | chargement un peu plus long |
| La logique du jeu prend trop de temps | dérouler ses boucles les plus lentes, sans changer un résultat ; exemple : `games/NinjaGaiden/msx/boucles*.asm` | à refaire pour chaque jeu, RAM comparée à la SMS |
| Un MSX2+ Panasonic pourrait calculer plus vite | `CPU_RAPIDE` : mode 5,37 MHz (`cpu_rapide`). Penguin Land, manches chargées : de 18-25 à 32-34 images par seconde | une seconde ROM ; la ROM normale ne touche jamais à ce mode |
| Le son manque de fidélité sur le PSG | SCC si une cartouche est trouvée | PSG sinon |
| Le jeu a une version FM de ses musiques (ports `$F0` à `$F2`) | MSX-MUSIC ou FM-PAC : `fm_cherche`, `fm_muet`, et `fm_directe` de `acces_vdp.py`. Le pilote du jeu écrit lui-même sur la puce, la même que sur SMS | mettre `FM_LA` à la place de la détection du jeu ; ne plus rien envoyer au PSG ni à la SCC |

Pour la vitesse en jeu, lire d'abord [TECHNIQUES_MESUREES.md](TECHNIQUES_MESUREES.md) : où passe le temps, et les idées déjà essayées sans gain.

## Accélérer les écrans fixes

Un écran fixe apparaît après trois travaux : le jeu charge ses dessins, le moteur les convertit, le VDP les copie. À faire dans cet ordre.

**1. Mesurer.** `tools/mode4/banc_ecrans.sh` chronomètre chaque écran sous openMSX et note une somme de chaque image montrée, sans enregistrer d'image du jeu :

```
bash tools/mode4/banc_ecrans.sh games/NinjaGaiden/tools/ecrans.conf avant.rom avant.map sortie/avant C-BIOS_MSX2_EU 6_0:500
bash tools/mode4/banc_ecrans.sh games/NinjaGaiden/tools/ecrans.conf apres.rom apres.map sortie/apres C-BIOS_MSX2_EU 6_0:500
python3 tools/mode4/compare_ecrans.py sortie/avant sortie/apres
```

La comparaison donne les deux temps, le nombre d'images différentes et le retard des changements de palette. Elle rend 1 si une image diffère, ou si rien n'est comparable. « Dessin » est le temps du moteur ; le reste, depuis la demande de l'écran, est celui du jeu.

Pour un nouveau jeu, écrire deux petits fichiers, sur le modèle de `games/PenguinLand/moteur/tools` : `ecrans.conf` (banque du module, écrans à essayer) et `ecrans.tcl` (comment arriver à ces écrans, hasard figé).

**2. Choisir.**

| Quoi | Comment l'activer | ROM | RAM | Gain mesuré |
|---|---|---|---|---|
| Copies regroupées, conversion par table | toujours actif dans `mode4_ecran` | 1 Ko de table | rien de plus | Ninja Gaiden, 17 écrans : dessin de 0,69 à 0,46 s. Penguin Land, déjà en images préparées : 0,43 à 0,41 s |
| Effacer un gros bloc de RAM | `include "vide_rapide.inc"`, `VIDE_SP` (2 octets), puis `vide_rapide` à la place d'un `LDIR` de zéros | 125 octets environ | 2 octets | 14 Ko : de 92 à 28 ms |
| Écrans préparés d'avance | `M4EC_IMAGES`, et `ecrans.py --images` | 3 à 8 Ko par écran | rien de plus | Penguin Land : de 1,67 à 0,61 s |

**3. Regarder le code du jeu.** Une boucle qui recopie octet par octet, comme un dépliage, se remplace souvent par un `LDIR` dans le cas courant. Garder l'ancienne boucle pour les cas rares. Exemple : `fx_11` dans `games/NinjaGaiden/msx/foret/scenes.asm`. Avec l'effacement rapide, le travail d'avant le dessin y est passé de 0,64 à 0,37 s pour la scène du premier stage.

**Limites.**

- `vide_rapide` coupe les interruptions 4 lignes de suite. Écran à deux palettes : définir `VIDE_COUPE = m4ec_coupe`, il passe alors seul par `LDIR`. Dans un stage qui a ses propres coupures : appeler `vide_lent`.
- `mode4_ecran` se sert des registres secondaires : l'interruption doit les garder, ce que fait `sms_irq`.
- Le banc compare deux ROM du portage entre elles, pas à la SMS.

## Ce que chaque jeu doit fournir

- Les adresses de sa RAM : position du décor, table des objets, palette, drapeau d'attente, musique.
- Les accroches : la boucle d'attente, la pose des sprites, le chargement de la palette.
- La routine `pas` : que faire à chaque attente. Celle de Ninja Gaiden est dans `foret.asm`.
- La routine `charger` : préparer un écran.
- Le passage d'un écran fixe à un stage, et retour : le plus simple est de l'accrocher là où le jeu éteint l'écran.
- Le travail que le jeu fait dans son interruption (manette, copies) : l'appeler dans l'attente, une fois par pas, et ne laisser que la musique sous interruption.

## Pièges déjà payés

- **Longueurs.** Une routine raccourcie déplace tout ce qui suit. Compléter par des NOP.
- **Écran éteint, plus d'interruption.** Sur SMS, le registre 1 à $80 arrête aussi la musique. Si elle continue sur MSX, elle rouvre les voies que le jeu vient de couper, et la dernière note dure tout le chargement : `son_coupe` à l'extinction, `son_reprend` à l'allumage (`son_sms`).
- **`RST $00`.** Le jeu ne doit plus utiliser l'adresse 0 pour son propre démarrage.
- **Interruption de ligne.** L'éteindre (R#0) avant tout autre registre en quittant un écran, et lire S#1 : sinon la suivante part au mauvais moment, ou tourne sans fin.
- **D'un acte à l'autre.** Tester les enchaînements, pas seulement chaque écran lancé du menu : sur MSX2, un décor fixe chargé après un décor défilant gardait l'ancienne page.
- **Écran éteint.** `R#1` bit 6 à zéro ne veut pas dire « nouvel écran » : la pause peut éteindre puis rallumer le même. Ne recharger que si les motifs ou les couleurs ont changé.
- **Lecture du mapper.** Certains jeux relisent `$FFFF` : sur MSX, c'est le registre des sous-slots. Remplacer aussi la lecture.
- **RAM de sauvegarde.** Les écritures en `$8000-$BFFF` tombent sur les registres du mapper MSX, ou sur la SCC. Les neutraliser.
- **Couleurs.** Un relevé d'un seul niveau n'a pas toutes les couleurs du jeu : ajouter au relevé une image avec toutes les cases. Donner une valeur unique aux couleurs qui changent d'un niveau à l'autre, sinon l'outil les confond avec une autre.
- **Bord.** Il lui faut sa propre entrée de palette si sa couleur change, et aucun personnage ne doit s'en servir.
- **Position des sprites.** La SMS montre un sprite une ligne plus bas que son y ; `mode4_objets` attend y + 16, donc ajouter 17 si le jeu donne le y du matériel.
- **Tuiles jamais écrites.** La copie des tuiles en RAM contient n'importe quoi là où le jeu n'a rien écrit : ne comparer que les tuiles montrées.
- **Raccourci « rien n'a changé ».** Tout module qui demande un dessin doit aussi l'annuler. `m4ver_maj` rend la main si `m4ver_fini` est à jour : qui écrit dans `m4ver_rang` met `m4ver_fini` à 255. Oublié une fois, il restait une traînée derrière les blocs, RAM pourtant identique : contrôler aussi les images.
- **Interruption coupée.** Un écran à deux palettes change de couleurs en cours d'image. Un effacement rapide par la pile, qui coupe l'interruption 4 lignes, l'a retardé une fois sur 3 595 images : l'éviter quand une coupure est active, et compter les retards au lieu de regarder des captures.
- **Mode 5,37 MHz.** La machine espace alors les écritures au VDP de 8 µs, contre 5 pour un `OUTI` à 3,58 MHz : passer en lent pour les envois de 16 octets et plus, et pour la musique, dont la puce FM a ses délais.
- **Banque des poses.** `traduire` lit la banque `B_POSES` : la mettre en place avant.
- **Hasard.** Beaucoup de jeux lisent le registre R. Le figer pour comparer, garder l'original dans la ROM livrée.
- **Région.** Un jeu qui mesure la vitesse du processeur se trompe sur MSX : écrire directement la valeur attendue.

## Vérifier

- Logique : comparer la RAM du jeu à celle de la SMS à chaque pas, mêmes touches, hasard figé.
- Image : comparer à l'image calculée depuis la VRAM de la SMS.
- Une capture d'écran montre l'image d'avant : attendre que le numéro d'image soit stable, puis chercher le pas SMS le plus proche.
- Vitesse : comparer la durée de chaque pas à celle de la SMS, chargements compris. Compter les images distinctes à part.
- Son : `tools/son/banc_son.sh`, avec un fichier de réglages par jeu (exemple : `games/PenguinLand/moteur/tools/son.conf`). Il demande chaque son aux mêmes instants sur SMS et sur MSX, et compare les registres des puces.
- Écrans fixes, avant et après un changement : `tools/mode4/banc_ecrans.sh`, puis `compare_ecrans.py`.
- Rangement du code : après une réorganisation, la ROM doit rester identique octet pour octet.

## Ce que le deuxième jeu a confirmé, et ce qui reste propre à chaque jeu

- Repris sans changement : démarrage, table de sauts, banques, attente, interruption, son, manette, sprites, conversion.
- Complété pour Penguin Land : défilement vertical, copies en bloc, miroirs et gros personnages des écrans fixes, objets immobiles. La ROM de Ninja Gaiden est restée identique octet pour octet.

- `charger`, `pas` et la liste des modifications du code restent à écrire pour chaque jeu. Penguin Land : environ 720 lignes d'assembleur et 260 de Python.
- Le format des fiches d'écran reste celui de Ninja Gaiden : Penguin Land n'a qu'un jeu de tuiles pour ses 50 manches et n'en a pas eu besoin.
- Le suivi des colonnes de décor, le rythme des animations et le menu des stages restent propres à Ninja Gaiden.
- La puce FM de la SMS est jouée si son pilote est redirigé (« Le jeu a une version FM de ses musiques », plus haut) ; Ninja Gaiden ne le fait pas.
