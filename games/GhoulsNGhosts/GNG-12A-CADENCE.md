# GNG12A — référence de cadence et exploration du frame skip (2026-12-17)

Parent a0a921485b289ee866ddf23532d9abbe5a8382e5. ROM GNG11B inchangée SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. SMS original SHA256 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb. Exigence propriétaire : temps de déplacement, physique, timers et audio proches de l'original; sacrifier la présentation plutôt que le temps de simulation. Ne pas supposer que la branche main contient la dernière optimisation Penguin Land. Ce lot mesure le code adaptatif GNG existant, sans reprendre une version Penguin Land non identifiée. Aucune Action ni modification runtime.

## Mesure et protocole

Source Gearsystem 3.9.25, 120 trames avec droite maintenue, titre et entrée au jeu par contrôleur. C049 avance de 119 (97->216); cadence approximative 59.5 ticks/s pour 60 trames/s nominales. C049 est incrémenté à 0B12/0B15. X entier C306 passe de 128 à 200 à la trame 66 (1.10 s nominales). À X210 obstacle. openMSX22.0 C-BIOS_MSX2, parcours court walk_time.tcl avec démarrage contrôlé, injection zone0 et droite à chaque 1984, pas de saut; X=128 initial, C049=125 (phase différente de la source). X=200 au 65e intervalle logique : cap0 1.7270 s, cap5 1.0883 s, cap6 1.0883 s, cap6/debt12 1.0883 s. Source sondée après trames, cible au hook; précision limitée par la phase d'échantillonnage et entrées différentes, ne pas annoncer un écart exact sous 2%. Cette mesure courte n'est pas une preuve de cadence dans tous les couloirs. Premier essai clavier openMSX sans injection n'a produit aucune capture; écarté et remplacé par le protocole contrôlé.

cadence.tcl reproduit deux routes GNG11B de 800 hooks 1984, zone0 (sauts, inversions) et zone1 (idem + tirs), compte C049, C141, E772/E773, X/caméra et état joueur. Temps machine_info time, non temps hôte; renderer none et throttle off, pas une capture vidéo. Les timestamps EC28 qualifiés par E760/E78E comptent les publications SAT matérielles, non les pixels modifiés ni toute présentation bitmap/scrolling. Minimum ticks dans les fenêtres [timestamp, timestamp+1s) débutant sur un hook, uniquement fenêtres complètes. Intervalle SAT max entre deux publications consécutives capturées. Audit vérifie 800 hooks, C049 +1 modulo 256, timestamps croissants et égalité des champs échantillonnés C049/C306/C05E/C300/C031 entre chaque variante et cap5. Pas de comparaison exhaustive RAM ni de test des sons dans ce lot.

Variantes expérimentales uniquement : une copie de GNG11B, cap modifié à l'offset ROM 131E (immédiat du CP dans frame_late), debt à 133E (immédiat du CP 6 dans begin_tick), après vérification de la correspondance du helper de 157 octets assemblé à 1300 et du SHA256 de base. Cap=5/debt=6 d'origine. Cap indique maximum de présentations consécutives sautées par ce mécanisme, debt seuil de resynchronisation du compteur. Pas de ROM expérimentale distribuée ou intégrée.

## Résultats réellement mesurés

| Cap/debt | Zone0 ticks/s | Min1s | SAT/s | Max gap ms | Zone1 ticks/s | Min1s | SAT/s | Max gap ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 0/6 | 33.50 | 24 | 33.50 | 69 | 25.89 | 19 | 25.89 | 78 |
| 2/6 | 49.71 | 39 | 19.54 | 96 | 43.51 | 30 | 15.74 | 108 |
| 3/6 | 52.60 | 42 | 17.51 | 115 | 47.83 | 35 | 13.05 | 126 |
| 4/6 | 54.00 | 44 | 16.89 | 124 | 51.16 | 37 | 12.10 | 142 |
| 5/6 (actuel) | 55.60 | 46 | 15.73 | 148 | 53.24 | 40 | 11.79 | 157 |
| 6/6 | 56.68 | 48 | 15.11 | 154 | 53.98 | 42 | 11.76 | 189 |
| 5/8 | 55.54 | 48 | 16.13 | 148 | 52.54 | 39 | 12.10 | 164 |
| 5/12 | 56.12 | 46 | 13.98 | 148 | 53.38 | 42 | 11.09 | 160 |
| 5/16 | 55.65 | 46 | 15.05 | 144 | 53.06 | 42 | 11.42 | 164 |
| 6/8 | 56.50 | 47 | 15.49 | 165 | 53.86 | 39 | 11.66 | 178 |
| 6/12 | 56.64 | 48 | 15.31 | 154 | 54.78 | 44 | 10.56 | 178 |
| 6/16 | 57.29 | 49 | 14.48 | 167 | 54.53 | 43 | 10.85 | 184 |

24 routes complètes / 19200 hooks, plus quatre parcours courts / 480 hooks. Audit test_cadence.py réellement exécuté PASS. Cap5/debt6 : 799 intervalles en 14.371 et 15.009 s; à 60 Hz nominal, mêmes 799 intervalles prendraient 13.317 s (projection théorique, non mesure SMS des mêmes parcours). Augmenter cap et dette n'apporte qu'un faible gain supplémentaire, au prix d'intervalles de présentation plus longs. Conserver cap5/debt6 comme référence, ne pas annoncer une cadence originale rétablie. L'objectif 60 Hz doit être confronté à la cadence réelle de la région SMS (59.5 dans la courte mesure); ne pas accélérer arbitrairement la physique. Une version PAL exige une qualification distincte.

## Reproduction

DevEnv activé; OPENMSX_USER_DATA et SDL_AUDIODRIVER=dummy; D=games/GhoulsNGhosts/msx2/tests, W répertoire privé de traces et variantes, BASE ROM GNG11B vérifiée. Créer cap{0,2,3,4,5,6}.rom et cap{5,6}d{8,12,16}.rom par copie de BASE avec les deux immédiats ci-dessus (cap5 byte-identique). Exemple :

```sh
python3 "$D/sms_cadence.py" "$SMS" > "$W/sms-cadence-detail.txt"
for c in 0 2 3 4 5 6; do
 for z in 0 1; do
  ZONE=$z LOG="$W/c${c}z${z}" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/cap${c}.rom" -romtype ASCII8 -script "$D/cadence.tcl"
 done
done
for c in 5 6; do
 for d in 8 12 16; do
  for z in 0 1; do
   ZONE=$z LOG="$W/c${c}d${d}z${z}" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/cap${c}d${d}.rom" -romtype ASCII8 -script "$D/cadence.tcl"
  done
 done
done
for n in cap0 cap5 cap6 cap6d12; do
 ZONE=0 LOG="$W/walk-$n" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/$n.rom" -romtype ASCII8 -script "$D/walk_time.tcl"
done
python3 "$D/test_cadence.py" "$W"
```

## Décision et prochain lot

Priorité à une mesure du coût CPU/VDP de paint, sprites16, uploads des poses, restauration des overlays et attentes CE, en distinguant logique, IRQ, préparation et publication. Identifier le coût amortissable, le trafic inchangé et les transferts qui bloquent les ticks. Conserver musique, mutations terrain, entrées et logique originales indépendantes du frame skip. Ajouter des routes SMS/MSX2 de temps réel alignées sur plusieurs distances et scènes chargées, mesurer audio et 50/60 Hz, sans déduire une preuve de temps réel à partir d'une simple égalité de traces par tick. La documentation générique main/docs/architecture/MSX_TIMING_AND_RENDERING.md formule déjà la séparation logique/rendu; cette méthode de mesure devra être adaptée à une fixture indépendante avant promotion de nouveaux outils communs. Aucun profil expérimental promu.
