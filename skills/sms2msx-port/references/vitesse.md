# Accélérer, et faire une version MSX2+

## Mesurer d'abord

Relever le temps passé par routine sur 500 pas d'une manche chargée (`tools/mode4/profil.sh`, `profil.py`), puis **compter** les appels : le coût réel est souvent ailleurs que prévu. Pour les écrans fixes de Ninja Gaiden, la conversion des dessins semblait coupable ; elle ne faisait qu'un tiers du temps, le reste allait aux copies case par case et au travail d'avant le dessin. Autre exemple : dans Penguin Land, la mise à jour du décor prenait 4 ms, surtout à parcourir 25 rangées où rien n'avait changé.

Le jeu garde sa vitesse grâce à `frameskip` : tout le temps gagné devient des images en plus.

## Ce qui a rapporté

| Idée | Où | Gain mesuré sur Penguin Land |
|---|---|---|
| Ne rien parcourir si rien n'a changé | `m4ver_maj` de `mode4_vert` | manche chargée : de 16 à 18-19 images par seconde, sur toutes les machines |
| Écrans fixes : copies regroupées, conversion par table, effacement par la pile, dépliage par blocs | `mode4_ecran`, `vide_rapide` ; `sc_flux` de Ninja Gaiden ; mesurer avec `tools/mode4/banc_ecrans.sh` | scènes de Ninja Gaiden : 1,2 à 0,8 s, sans place perdue ou presque |
| Écrans fixes convertis d'avance | `M4EC_IMAGES` | scène d'attente : 1,67 à 0,61 s |
| Ne pas remplir une table de sprites que personne ne relit | dans le jeu | 10 à 16 images par seconde |
| Objets immobiles dessinés dans le décor | `mode4_immo`, `mode4_fix` | moins de sprites perdus |
| Boucles les plus chaudes du code SMS réécrites, même RAM à la sortie ; rien de préparé pour une image qui sautera | `tools/mode4/boucles.py`, `frameskip_sur.inc` ; exemple : `boucles.inc` et `msx_objets` de Penguin Land | manches : de 20-26 à 27-32 images par seconde |
| Mode 5,37 MHz des Panasonic | `CPU_RAPIDE` | de 18-25 à 32-34 images par seconde |

Essayé sans gain : garder les objets à la même place dans la table des sprites.

## Version MSX2+

1. **Défilement horizontal** : le V9958 le fait seul, `mode4_bg` s'en sert déjà ; sur MSX2, `mode4_pag` le remplace. C'est là que le MSX2+ apporte le plus.
2. **Défilement vertical** : le V9958 n'apporte rien, la même ROM va aux deux machines. Le dire au lieu d'annoncer une version MSX2+ vide.
3. **Processeur** : seuls les Panasonic FS-A1FX, WX et WSX ont le mode 5,37 MHz. Construire **deux ROM** : la normale, à 3,58 MHz, qui ne touche pas aux ports `$40` et `$41`, et la rapide avec `-DCPU_RAPIDE`. La normale reste la ROM par défaut : le mode rapide n'est pas sûr sur les clones et les cartes FPGA.
4. **Son** : beaucoup de MSX2+ ont le MSX-MUSIC, voir [son.md](son.md).

## Règles du mode 5,37 MHz

- Port `$40` = 8, relu `$F7` ; bit 2 du port `$41` à 0 si le mode existe ; bit 0 : 0 = rapide, 1 = normal.
- La machine espace alors les écritures au VDP de 8 µs. Calculer en rapide, envoyer les blocs de 16 octets et plus en lent (`cpu_lent`, `cpu_vite`, ou les deux instructions en place).
- Musique en lent : la puce FM demande ses délais. `sms_irq.inc` le fait.
- Essai : une machine openMSX faite de `C-BIOS_MSX2+_EU.xml` et d'un bloc `<Matsushita>` avec `<device idref="VDP"/>` et `<hasturbo>true</hasturbo>`. Ce n'est pas une vraie machine : le dire.

## Avant de garder une optimisation

RAM identique, images comparées à la SMS **et** à la version d'avant, autres jeux inchangés. Le raccourci de `m4ver_maj` donnait une RAM parfaite et une traînée à l'écran : le premier gain annoncé était en partie dû à ce défaut.
