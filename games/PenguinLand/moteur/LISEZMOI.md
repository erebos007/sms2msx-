# Penguin Land sur MSX2 et MSX2+, avec le moteur commun

Deuxième jeu du moteur décrit dans [MOTEUR_SMS_VERS_MSX.md](../../../docs/MOTEUR_SMS_VERS_MSX.md). Le code Z80 de la Master System tourne tel quel ; l'affichage vient de `src/backend/msx2plus`. Rien ne dépend des autres essais de `games/PenguinLand`.

La même ROM sert aux deux machines : 512 Ko, mapper Konami SCC, 352 Ko occupés. Il faut 64 Ko de RAM libres en memory mapper, et 128 Ko de VRAM.

## Ce qui marche

Titre, menu, présentation, scène d'attente, manche, défilement vertical, carte en pause, œuf perdu, reprise de la manche.

Touches : flèches, Espace et N pour les boutons, P pour Pause, Échap pour redémarrer. Joystick du port 1.

## Mesures, sous openMSX (C-BIOS_MSX2_EU et C-BIOS_MSX2+_EU, 50 Hz)

| | Résultat |
|---|---|
| RAM du jeu contre la SMS, à chaque pas | identique : 8 parcours de 1 400 à 1 500 pas, manches 1, 7 et 20 |
| Vitesse dans une manche | 100 % de la SMS ; 98 % en ouvrant et fermant la carte |
| Images par seconde dans une manche | 16 à 24 ; 38 à 42 quand la carte défile |
| Vitesse des écrans fixes, chargements compris | 68 à 71 % de la SMS |
| Image contre celle de la SMS | titre, présentation, attente : aucun pixel différent. Manche : décor et personnages exacts, avec 2 à 6 pas de retard |

Écarts d'image restants : la SMS perd des sprites que le MSX montre (second chiffre de TIME), et le MSX perd parfois un bloc qui tombe quand trop de sprites bougent sur la même ligne.

Non comparés à la SMS : la pile, la table des sprites que le jeu ne relit jamais, et la mémoire du pilote de son, qui avance à chaque image et non à chaque pas. Le son sort sur la SCC ; il n'a pas été comparé à l'oreille.

Non essayés : machine réelle, manche terminée, fin du jeu, éditeur, démonstration.

Temps moyens d'une image de manche : cases du décor 6 ms, sprites 10 ms, objets immobiles 6 ms. Le jeu lui-même prend environ 9 ms sur 20, musique comprise.

## Limites

- Pas de sauvegarde : la RAM de la cartouche SMS manque. Le jeu démarre comme avec une cartouche neuve, 30 manches au choix, et l'éditeur ne garde rien.
- Chargement de la scène d'attente : 1,6 s, le temps de convertir ses tuiles.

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
| `tools/penguin.py` | modifications des sources SMS, conversion, rangement de la cartouche |
| `tools/ref_sms.c`, `releves.sh`, `touches.py` | référence SMS |
| `tools/banc.tcl`, `banc.sh`, `comparer.py`, `vue_sms.py` | vérification |
