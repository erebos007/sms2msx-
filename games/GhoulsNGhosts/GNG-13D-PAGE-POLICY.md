# GNG13D — coût de libération de la page 1 et politique de résidence (2026-12-17)

Parent aac6300a3378367e8b6adc93e3bccebd0ea291cf. ROM jouable GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff inchangée. Aucun runtime retenu ni Action. DevEnv-v1.1, openMSX22.0.

## 1. Libérer le cache de terrain actuel

Prototype binaire reproductible make_nocache.py : supprimer le CALL issue du seed page1 (3 NOP à offset 7E09E), forcer A=0 après lecture du résultat cache (XOR A à 7E25C au lieu de OR A). Conserver le chemin de transfert CPU et l'attente de fin de seed. SHA256 12d00140c635d83d1b6d71f5dd4ea15ef00fa27549049ddef6f8d0c15ecf0366. Premier essai erroné : JR inconditionnel laissait le nombre de hits en A au lieu de l'indice de bande zéro; 75/79 pages incorrectes. Corrigé avant les mesures qualifiées, ne pas réutiliser cette première ROM.

cache_route.tcl : deux parcours de 800 ticks par ROM, zone0 avec inversions/sauts, zone1 avec tirs/inversions. En variante nocache, écrire une sentinelle A5 sur 24576 octets de page1 (8000..DFFF) après entrée en SCREEN5, vérifier chaque tick. 1600 contrôles conformes; E780 et pending FF88 restent zéro. Ceci démontre une disponibilité échantillonnée dans ces deux parcours, pas un audit exhaustif de tous accès temporaires, modes, transitions ou autres zones. La page1 n'est pas encore utilisée pour afficher le jeu.

| Zone | ROM | Ticks/s | SAT/s | Intervalle SAT max ms | Hits cache | Erreur caméra moy/max px |
|---|---|---:|---:|---:|---:|---:|
| 0 | base | 55.598 | 15.726 | 148.069 | 40 | 3.274/11 |
| 0 | nocache | 54.155 | 15.250 | 137.411 | 0 | 2.777/10 |
| 1 | base | 53.236 | 11.793 | 157.249 | 19 | 1.051/6 |
| 1 | nocache | 52.021 | 11.524 | 164.089 | 0 | 1.008/6 |

Audit exécuté PASS : 158 captures de page conformes (54+25 par ROM, retrait overlays/HUD et contrôle terrain), 77 flips par ROM, aucun saut caméra >2px, aucun changement R18 CE=1; 2 x 922400 octets de simulation identiques témoin/candidat, SHA256 zone0 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4, zone1 243835985502df813135d7b449371ebe4cdf1ff30fffc9604c34a5c6534a2cf7. Cadence mesurée en temps émulé, non en temps hôte. Supprimer le cache coûte 1.44/1.21 ticks/s; ne pas adopter sans bénéfice compensatoire. Pas de test physique, autres modes/armes/sorts ni qualification exhaustive de la page1.

## 2. Comparaison réelle deux/trois pages

Réutiliser les 169 compositions complètes CE=0 du second couloir GNG13C (atlas constant, terrain statique, six descripteurs HUD et ordre des acteurs). Étendre le planner hôte et le rejeu Z80/VDP à 2 ou 3 pages (NPAGE), autoriser la réutilisation de la page visible uniquement si elle ne reçoit aucune commande/écriture (FRONT_REUSE=1 : identité de l'origine, HUD et liste des acteurs avec leurs descripteurs complets). Le planner vérifie l'égalité bitmap indépendante; aucune comparaison bitmap n'est nécessaire dans le critère de sélection causal. En cas d'échec, choisir la page cachée dont l'origine est la plus proche, préférer HUD/acteurs identiques, départager par numéro. Pour mesurer la marge du seul choix de page, test_page_policy.py calcule aussi un optimum hors ligne par programmation dynamique, connaît les demandes futures et minimise lexicographiquement le nombre de changements d'origine puis les octets d'arête; autorise la réutilisation du front si bitmap identique. Ce n'est pas une politique utilisable telle quelle dans le runtime ni un optimum de temps total.

Exécution en série des 169 jobs pour chaque configuration, temps de génération/chargement des plans et du seed initial par debugger exclu. R5 reste fixe et la SAT dynamique n'est pas testée; pas de simulation SMS pendant le rejeu. Les pages sont initialisées propres à l'origine initiale. À chaque commit vérifier le bitmap attendu, ancienne page inchangée et CE=0; pas de transfert sur front réutilisé. Cinq configurations effectivement rejouées, plus répétition finale de 3 pages causal après paramétrage du script.

| Politique | Pages | Déplacements HMMM | Jobs sans écriture bitmap | Blits | Upload terrain octets | Temps cumulé ms |
|---|---:|---:|---:|---:|---:|---:|
| alternance GNG13C | 2 | 48 | 76 | 663 | 116480 | 12308.729 |
| origine la plus proche, sans réutiliser le front | 3 | 48 | 76 | 663 | 116480 | 12308.729 |
| causale, avec réutilisation du front | 2 | 37 | 89 | 591 | 104192 | 10272.770 |
| causale, avec réutilisation du front | 3 | 37 | 89 | 591 | 104192 | 10272.770 |
| optimum hors ligne | 2 | 37 | 87 | 597 | 104576 | 10289.432 |
| optimum hors ligne | 3 | 34 | 88 | 579 | 119936 | 9738.755 |

3 pages causales : seules pages1/2 utilisées (page3 non choisie après init), ce qui explique l'identité des résultats. L'optimum hors ligne utilise bien les trois pages et réduit les déplacements de 37 à 34 mais augmente le volume CPU; réduction mesurée de seulement 5.35% du temps de rejeu par rapport à l'optimum 2 pages. L'optimum minimise les déplacements, non les coûts de composition. Avec deux pages, la réutilisation stricte de l'image visible évite 11/48 déplacements (22.9%) et réduit le temps cumulé de 16.54%; 87/169 images égales à la précédente, 89 jobs sans écriture (inclut 2 basculements vers un bitmap déjà résident). Cela ne vaut pas un gain FPS en jeu. Avec changements d'origine, moyenne toujours ~212ms, maximum ~217ms. Le troisième tampon seul ne résout pas la latence. Sur les cinq nouveaux replays, 845 commits, 20766720 octets visibles exacts; répétition finale 169 commits supplémentaires. Atlas statique et absence de mutation : le corpus est volontairement limité; les mutations réelles nécessitent un journal/révision et une invalidation avant réutilisation.

## 3. Échéance de préparation

D'après les origines publiées par GNG11B au hook EB4F : zone0, 53 intervalles entre origines, minimum 200.259ms, médiane 250.321ms, 10/53 <217ms et 50/53 <434ms. Zone1, 24 intervalles, minimum 283.696ms, médiane 517.334ms, 0/24 <217ms et 11/24 <434ms. 217ms est un ordre de grandeur du temps de transaction série GNG13C/D incluant restauration, blits, upload et attente de VBlank; 434ms représente deux transactions de ce type, pas un débit HMMM physique ni un temps incompressible. Ce calcul est un diagnostic d'échéance, pas une simulation d'anticipation concurrente. La vraie préparation en avance n'a pas été intégrée. Ne pas déduire qu'un troisième tampon ne pourra jamais servir : il n'apporte pas de bénéfice suffisant avec les politiques testées, en échange de la perte du cache de terrain.

## Décision

Conserver le cache page1 et les deux pages de scrolling actuelles; GNG11B reste le témoin jouable. Priorité : intégrer un service asynchrone par étapes au peintre réel, avec une clé de résidence bitmap composée de l'origine, révision du décor, génération atlas et liste ordonnée de descripteurs HUD/acteurs. Si clé inchangée, ne pas effacer/recomposer; publier SAT/correction séparément seulement si cohérentes. Si changée, produire une transaction bornée, en préservant la prédiction du terrain et la cadence logique. La qualification de la clé dans le runtime et l'anticipation réelle restent à faire; ne pas annoncer un nouveau renderer jouable. Aucun prototype de suppression du cache ni code spécifique GNG promu dans main.

## Reproduction

DevEnv activé, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy. D=games/GhoulsNGhosts/msx2/tests; BASE=GNG11B; W répertoire privé d'expérimentation.
```sh
python3 "$D/make_nocache.py" "$BASE" "$W/nocache.rom"
for z in 0 1; do
 ZONE=$z LOG="$W/base-$z" AUDIT=0 ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$BASE" -romtype ASCII8 -script "$D/cache_route.tcl"
 ZONE=$z LOG="$W/nocache-$z" AUDIT=1 ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/nocache.rom" -romtype ASCII8 -script "$D/cache_route.tcl"
done
python3 "$D/audit_page1.py" "$BASE" "$W/nocache.rom" "$W"
python3 "$D/test_page_policy.py" "$BASE" "$CAPTURE/full1" "$W"
NPAGE=3 python3 "$D/test_dirty_residency.py" "$BASE" "$CAPTURE/full1" "$W/three"
for n in 2 3; do
 NPAGE=$n FRONT_REUSE=1 python3 "$D/test_dirty_residency.py" "$BASE" "$CAPTURE/full1" "$W/causal-run$n"
 NPAGE=$n PAGE_POLICY="$W/ideal$n.txt" python3 "$D/test_dirty_residency.py" "$BASE" "$CAPTURE/full1" "$W/ideal-run$n"
done
```
CAPTURE est le répertoire des captures privées GNG13C (full1.log/vram/trace). Sans NPAGE, conserver les deux variantes de GNG13C. Les scripts sont des outils de qualification, pas du code de jeu. Aucun dump ni actif ni ROM de jeu dans Git.
