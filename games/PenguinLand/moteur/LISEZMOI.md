# Penguin Land sur MSX2 et MSX2+, avec le moteur commun

Deuxième jeu du moteur décrit dans [MOTEUR_SMS_VERS_MSX.md](../../../docs/MOTEUR_SMS_VERS_MSX.md). Le code Z80 de la Master System tourne tel quel ; l'affichage vient de `src/backend/msx2plus`. Des autres essais de `games/PenguinLand`, seuls les logos du titre sont repris (`assets/title_logos.json`).

La même ROM sert aux deux machines : 512 Ko, mapper Konami SCC, toutes les banques occupées, 12 Ko libres dans la dernière. Il faut 64 Ko de RAM libres en memory mapper, et 128 Ko de VRAM.

## Ce qui marche

Titre, menu, présentation, scène d'attente, manche, défilement vertical, carte en pause, œuf perdu, reprise de la manche, manche gagnée, fin du jeu.

Touches : flèches, Espace et N pour les boutons, P pour Pause, Échap pour redémarrer. Joystick du port 1.

## Ajouts à la version SMS

Repris de la version native du 18 décembre 2026 (`msx/ajouts.inc`) :

- **Titre** : les deux logos. Aucun pixel différent de la version native.
- **Fin** : le texte de la release sur la première image, jusqu'à un appui sur un bouton, puis « THE END ».
- **Deux codes**, à l'écran titre, avant ou après avoir choisi GAME START : haut, haut, bas, bas, gauche, droite, gauche, droite, puis les deux boutons l'un après l'autre. Code accepté : l'écran blanchit un instant et un bruitage du jeu sonne, différent pour chaque code. Il reste actif jusqu'à Échap ou l'extinction.

| Fin du code | Au clavier | Effet |
|---|---|---|
| bouton 2, puis bouton 1 | N, puis Espace | l'œuf ne se perd plus : chute, écrasement, ennemis |
| bouton 1, puis bouton 2 | Espace, puis N | les 50 manches au choix |

L'abandon (les deux boutons tenus) reste possible avec l'œuf protégé. Le code du jeu SMS pour essayer les sons (gauche, gauche, droite, droite, bas, haut, gauche, droite) n'est pas touché. Sans code, la RAM du jeu reste identique à celle de la SMS.

## Mesures, sous openMSX (C-BIOS_MSX2_EU et C-BIOS_MSX2+_EU, 50 Hz)

| | Résultat |
|---|---|
| RAM du jeu contre la SMS, à chaque pas | identique : 8 parcours de 1 400 à 1 500 pas, manches 1, 7 et 20 |
| Vitesse dans une manche | 100 % de la SMS ; 98 % en ouvrant et fermant la carte |
| Images par seconde dans une manche | 26 à 32 ; 41 à 46 quand la carte défile ; 37 en 5,37 MHz (une manche) |
| Les mêmes, ROM 5,37 MHz sur MSX2+ Panasonic | 32 à 34 ; 47 quand la carte défile |
| Vitesse des écrans fixes, chargements compris | 77 à 79 % de la SMS |
| Image contre celle de la SMS | titre, présentation, attente : aucun pixel différent. Manche : décor et personnages exacts, avec 2 à 6 pas de retard |

Écarts d'image restants : la SMS perd des sprites que le MSX montre (second chiffre de TIME), et le MSX perd parfois un bloc qui tombe quand trop de sprites bougent sur la même ligne.

Non comparés à la SMS : la pile, la table des sprites que le jeu ne relit jamais, et la mémoire du pilote de son, qui avance à chaque image et non à chaque pas. Le son sort sur la SCC ; il a son propre contrôle, ci-dessous.

## Deux ROM

- **Normale** : MSX2 et MSX2+, à 3,58 MHz. Elle n'écrit jamais sur les ports `$40` et `$41` (vérifié).
- **5,37 MHz** (`PL_DEFS=-DCPU_RAPIDE sh build.sh`) : pour les MSX2+ Panasonic FS-A1FX, WX et WSX. Sur une autre machine, elle marche comme la normale. Essayée seulement sous openMSX, sur une machine C-BIOS à laquelle ce mode a été ajouté.

Un jeu qui défile de haut en bas n'a rien à gagner au V9958 lui-même : ses registres en plus servent au défilement horizontal.

## Le son

Le pilote de son du jeu tourne tel quel, une fois par image ; seule la sortie change (`son_sms.inc`). Refaire le contrôle : `tools/son/banc_son.sh`. Mesuré sous openMSX, en demandant les sons $81 à $96 aux mêmes instants sur SMS et sur MSX :

- 11 125 tours de musique sur 11 125 : mêmes notes, volumes et bruits demandés, et registres de la SCC et du PSG conformes, sur MSX2 et MSX2+. 50,16 tours par seconde, comme les images.
- Trois parties : mêmes sons, au même pas à un près. Aucun tour perdu pendant une manche.
- Au chargement d'une manche, silence comme sur la SMS, mais 0,76 s au lieu de 0,23 s.
- Coût en manche : 1,3 ms sur 20 pour le pilote, 0,4 ms pour l'envoi aux puces.

Écarts : le bruit blanc est environ 3 dB plus fort par rapport aux notes, avec les réglages de volume d'openMSX ; sans SCC, il partage la voie C avec la troisième note.

**Timbres ronds de la SCC** (`SCC_RONDE`, `scc_ronde.inc`). Choix du 26/12/2026 : avec l'onde carrée de la SMS, la SCC sonnait comme le PSG. Trois ondes plus douces, basse renforcée, et les voies 4 et 5 doublent la mélodie et la basse une octave dessous. Le jeu ne se sert jamais du bruit périodique, qui aurait pris la voie 4. Mêmes notes que la SMS ; seuls le timbre et l'équilibre changent. Mesuré : 11 125 tours conformes, envoi 0,37 ms par image ; graves 24 à 50 % du son, aigus 27 à 10 %. Pour changer les timbres : `tools/son/timbres_scc.py`. Pour revenir au carré : enlever `SCC_RONDE` de `penguin.asm`.

**Puce FM.** Le jeu contient une seconde version de ses sons pour l'unité FM de la Master System (YM2413), la puce du MSX-MUSIC. Si le MSX a un MSX-MUSIC interne ou une FM-PAC, elle est jouée à la place de la SCC, comme le jeu le fait sur SMS. Mesuré sur les mêmes 22 sons :

- Plus de 30 000 écritures dans la puce : mêmes valeurs, même ordre, même tour que sur SMS ; avec MSX-MUSIC interne (C-BIOS_MSX2+_EU) et avec FM-PAC (MSX2, signature sans la vraie ROM).
- Les deux présentes : seule l'interne joue. Aucune : SCC, sans changement. SCC et PSG muets pendant la FM ; silence au retour au menu.
- Pilote : 1,6 ms par image en manche ; même vitesse de jeu.

Non essayés : machine réelle, éditeur, démonstration. Manche gagnée et fin du jeu : vues en déclarant la manche 50 gagnée (`POKE`), RAM identique à la SMS jusqu'aux crédits ; pas en jouant une manche jusqu'en bas.

Trois boucles du code SMS sont réécrites, avec la même RAM à la sortie (`msx/boucles.inc`) : lecture des cases du décor, mise à jour des objets, liste des objets. Relevé du temps et gains : [TECHNIQUES_MESUREES.md](../../../docs/TECHNIQUES_MESUREES.md).

## Comparaison avec la version native du 18 décembre 2026

L'autre version (commit `5ad8fbce`, ROM ASCII8 de 256 Ko) réécrit le jeu au lieu d'exécuter son code SMS. Même parcours sous C-BIOS_MSX2_EU, à 50 Hz :

| | Version native | Moteur commun |
|---|---|---|
| Pas du jeu par seconde, dans une manche | 50 | 50 |
| Images par seconde, dans une manche | 12 à 13 | 14 à 18, avant l'accélération du décor |
| Titre visible après l'allumage | moins de 5 s | environ 6,8 s, dont 1 s d'attente du jeu SMS |

- **Repris dans le moteur** : les écrans fixes convertis d'avance et compressés (`M4EC_IMAGES`), l'écran éteint pendant les chargements.
- **Déjà présent** : le cache des motifs et des couleurs de sprites, le saut d'images quand le jeu est en retard.
- **Écarté** : deux pages d'écran avec le pingouin en bitmap. Il faut trois pages de VRAM, or les dessins des objets immobiles occupent les pages 2 et 3.
- **Essayé puis retiré** : garder les objets à la même place dans la table des sprites. Envois de couleurs par image : de 16,2 à 15,1, sans gain visible.

## Limites

- Pas de sauvegarde : la RAM de la cartouche SMS manque. Le jeu démarre comme avec une cartouche neuve, 30 manches au choix, et l'éditeur ne garde rien.
- Chargements : 0,55 s pour le titre, 0,6 s pour la présentation et la scène d'attente, 0,8 s pour une manche. La première image de la fin demande 3,4 s : ses dessins sont dépliés par le code SMS.

## Construire

Les sources SMS et la ROM sont privées, et les relevés contiennent des dessins du jeu : rien de tout cela ne va dans le dépôt.

```sh
# 1. Relevés de la SMS (Linux, gcc, environ 20 s). Coeur Z80 : https://github.com/superzazu/z80
bash tools/releves.sh JEU.sms DOSSIER_Z80 RELEVES
# 2. Dessins et couleurs (Python avec numpy et Pillow)
python tools/penguin.py convertir JEU.sms RELEVES DONNEES
# 3. Cartouche (z88dk-z80asm)
PL_SRC=SOURCES PL_DATA=DONNEES PL_OUT=build sh build.sh
# 4. Vérifier : référence, puis même parcours sur la cartouche
python3 tools/touches.py g2.pad 2 1500 && ref_sms JEU.sms g2.pad g2 1500
bash tools/banc.sh build C-BIOS_MSX2_EU g2.pad g2 sortie/g2 1500 0 "100 700"
```

`tools/vue_sms.py` calcule l'image de la SMS à comparer aux captures ; il lui faut un relevé fait avec `PAS_VRAM=1`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `msx/penguin.asm` | adresses, accroches du jeu, pas d'affichage et chargement d'une manche |
| `msx/scenes.asm` | écrans fixes |
| `msx/boucles.inc` | boucles du code SMS réécrites pour la vitesse |
| `msx/ajouts.inc` | codes du titre, écran de crédits |
| `tools/penguin.py` | modifications des sources SMS, conversion, rangement de la cartouche |
| `tools/ref_sms.c`, `releves.sh`, `touches.py` | référence SMS |
| `tools/banc.tcl`, `banc.sh`, `comparer.py`, `vue_sms.py` | vérification |
| `tools/ecrans.conf`, `ecrans.tcl` | réglages du chronomètre commun des écrans fixes, `tools/mode4/banc_ecrans.sh` |
