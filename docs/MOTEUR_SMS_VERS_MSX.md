# Le moteur SMS vers MSX2 et MSX2+ : par où commencer

Pour porter un jeu Master System sans récrire sa logique : le code Z80 d'origine tourne tel quel, seul l'affichage est refait pour le VDP du MSX. Ce guide dit quoi prendre, dans quel ordre, et quand. Le détail de chaque module est en tête de son fichier ; celui du décor et des sprites est dans [FRAMEWORK_MODE4_BG.md](FRAMEWORK_MODE4_BG.md).

État : un seul jeu complet l'utilise, Ninja Gaiden, vérifié sous openMSX et non sur machine réelle. Il faut des sources qui se réassemblent à l'identique.

## Le principe

1. Chaque accès du jeu au VDP devient un appel de même longueur. Aucune adresse ne bouge.
2. Ces appels écrivent dans la RAM (table de noms, palette). Aucune VRAM de SMS n'est émulée.
3. Là où le jeu attendait l'image suivante, le moteur compare cette RAM à l'écran et ne redessine que ce qui a changé.
4. En retard ? Des images sautent, jamais du temps : le jeu et la musique gardent leur vitesse.

## Porter un jeu, étape par étape

| Étape | Prendre | Fini quand |
|---|---|---|
| 1. Compter les accès au matériel | `acces_vdp.py bilan SOURCES` | rien « à traiter à la main », ou chaque cas compris |
| 2. Les remplacer | `acces_vdp.py remplace` | le jeu réassemblé a la même longueur |
| 3. Installer la liaison | `cartouche_msx`, `sms_demarre`, `sms_sauts`, `sms_ports`, `sms_banques` | le jeu démarre |
| 4. Brancher l'attente et l'interruption | `sms_attente`, `sms_irq`, `sms_pause`, `sms_fin`, `sms_vdp_defaut`, `frameskip` | 50 pas de jeu par seconde, RAM identique à la SMS |
| 5. Afficher les écrans fixes : titre, scènes, textes | `mode4_ecran`, `ecrans.py` | le titre s'affiche |
| 6. Afficher un stage | `convert.py`, `mode4_bg`, `mode4_hud`, `sms_palette`, et `mode4_pag` pour le MSX2 | le décor défile |
| 7. Afficher les personnages | `mode4_spr`, `mode4_objets`, `sprites.py` | aucun objet manquant |
| 8. Le son | `sn76489`, `sn76489_ay`, `sn76489_scc`, `scc_cherche` | musique et bruitages |
| 9. Tous les écrans, taille normale | `commun.py`, `mode4_tiles`, `cartouche.py` | la ROM tient dans la taille visée |

Les modules sont dans `src/backend/msx2plus`, les outils dans `tools/mode4`. Exemple complet : `games/NinjaGaiden/build-foret.sh`, puis `msx/foret/foret.asm` et `tools/foret.py`.

## Quel remède pour quel problème

| Problème | Remède | Prix |
|---|---|---|
| Le jeu ralentit quand l'écran est chargé | `frameskip` : sauter des images | moins d'images |
| Des sprites disparaissent, plus de 8 par ligne | objets immobiles dans le décor : `mode4_fix` | presque rien |
| Un gros ennemi clignote ou apparaît découpé | le dessiner en bitmap : `mode4_mob` | des images en moins ; mesurer, un très gros boss peut coûter trop |
| Le défilement du MSX2 (V9938), sans registre horizontal | pages décalées : `mode4_pag` | 240 pixels de large, VDP très occupé |
| Eau, lave, feuilles animées | `mode4_anim` | ralentir ou couper l'animation sur MSX2 si la surface est grande |
| Plus de 16 couleurs dans un stage | `convert.py` choisit les 16 meilleures ; `--exactes` protège celles du héros | décor approché |
| Plus de 16 couleurs dans un écran fixe | `ecrans.py` change de palette en cours d'image | 8 lignes sans couleur propre au haut ou au bas |
| La ROM est trop grosse | tuiles et poses rangées une seule fois, données logées dans les motifs de sprites que le moteur ne lit plus : `commun.py`, `cartouche.py` | chargement un peu plus long |
| La logique du jeu prend trop de temps | dérouler ses boucles les plus lentes, sans changer un résultat ; exemple : `games/NinjaGaiden/msx/boucles*.asm` | à refaire pour chaque jeu, RAM comparée à la SMS |
| Le son manque de fidélité sur le PSG | SCC si une cartouche est trouvée | PSG sinon |

## Ce que chaque jeu doit fournir

- Les adresses de sa RAM : position du décor, table des objets, palette, drapeau d'attente, musique.
- Les accroches : la boucle d'attente, la pose des sprites, le chargement de la palette.
- La routine `pas` : que faire à chaque attente. Celle de Ninja Gaiden est dans `foret.asm`.
- La routine `charger` : préparer un écran.

## Pièges déjà payés

- **Longueurs.** Une routine raccourcie déplace tout ce qui suit. Compléter par des NOP.
- **`RST $00`.** Le jeu ne doit plus utiliser l'adresse 0 pour son propre démarrage.
- **Interruption de ligne.** L'éteindre (R#0) avant tout autre registre en quittant un écran, et lire S#1 : sinon la suivante part au mauvais moment, ou tourne sans fin.
- **D'un acte à l'autre.** Tester les enchaînements, pas seulement chaque écran lancé du menu : sur MSX2, un décor fixe chargé après un décor défilant gardait l'ancienne page.
- **Hasard.** Beaucoup de jeux lisent le registre R. Le figer pour comparer, garder l'original dans la ROM livrée.
- **Région.** Un jeu qui mesure la vitesse du processeur se trompe sur MSX : écrire directement la valeur attendue.

## Vérifier

- Logique : comparer la RAM du jeu à celle de la SMS à chaque pas, mêmes touches, hasard figé.
- Image : comparer à l'image calculée depuis la VRAM de la SMS.
- Vitesse : compter les pas de jeu et les images distinctes, séparément.
- Rangement du code : après une réorganisation, la ROM doit rester identique octet pour octet.

## Ce qui reste propre à Ninja Gaiden

- `charger` et le format des fiches d'écran : bons candidats, à rendre communs avec un deuxième jeu.
- Le suivi des colonnes de décor, le rythme des animations, le menu des stages.
- `acces_vdp.py bilan` a aussi été essayé sur Penguin Land : il ne prouve que la reconnaissance des accès, ce jeu n'a pas été porté sur ce moteur.
- La puce FM de la SMS n'est pas jouée.
