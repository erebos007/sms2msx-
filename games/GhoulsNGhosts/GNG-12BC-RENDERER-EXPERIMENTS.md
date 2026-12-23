# GNG12B/C — profilage et exploration du renderer (2026-12-17)

Parent 551dac85677ba9a9caddf94580328fdd38ba97ab. Témoin GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Aucun changement de ROM ni de runtime retenu. DevEnv-v1.1, openMSX22.0, z88dk-z80asm. Aucune Action. Priorité propriétaire : temps de jeu original, ne pas sacrifier la simulation pour le renderer.

## GNG12B — profil de référence

Route GNG12A, 800 ticks par zone, zone1 avec tirs. Temps émulé, pas wall clock. Profil EC48->EC4B paint; 8400 bank32->EC28 SAT, A406->A41A bank33 attentes CE. Mesures inclusives, les attentes CE paint constituent une partie de paint, pas un coût additionnel. Moyennes par publication :

| Zone | Paint moyen / max (ms) | SAT moyen (ms) | CE paint moyen / max (ms) |
|---|---:|---:|---:|
| 0 | 2.747 / 41.478 | 3.050 | 1.003 / 32.128 |
| 1 | 8.886 / 41.452 | 6.161 | 5.139 / 32.178 |

202 et 900 appels wait_ce pendant paint, respectivement 226.753 et 909.660 ms cumulées. En zone1, environ 58% de paint est en attente du VDP. L'essai latewait (attente CE différée jusqu'à la commande nécessaire) donne 55.66/53.03 ticks/s, 16.65/11.95 SAT/s, pics paint 21.82/38.06 ms : non retenu. Huit autres profils HMMM mesurés : seuil/court/long 10/16/48, 6/16/24, 6/16/32, 6/8/32, 8/16/24, 8/16/32, 8/16/48, 8/24/32. Tous inférieurs au témoin en cadence zone1 (52.48..53.09 ticks/s); ne pas les promouvoir sur le seul pic paint.

## GNG12C — cinq prototypes réellement assemblés et rejoués

Modifications temporaires de copies vérifiées de la ROM, dans la banque 16K 33 (physiques ASCII8 66/67), sans intégration runtime. Deux routes 800 ticks par variante. Analyse test_renderer_experiments.py exécutée PASS : états échantillonnés C049/C306/C05E/C300/C031 identiques pour chaque tick, timestamps croissants et compteur monotone modulo 256. Ce n'est pas une égalité RAM exhaustive ni une qualification de VRAM.

- selective : worker A800 115->166 octets; choisir NY avant erase, sauter l'effacement si aucun overlay de la page front n'intersecte verticalement la bande HMMM. En cas d'intersection, effacement total en ordre inverse conservé. Appel hud_scroll après erase à A6A5, valide pour le peintre témoin uniquement. Ne pas combiner directement avec busyadmit (labels déplacés). Retard caméra max zone0 11->16 px.
- busyadmit : paint 986->1005 octets; si CE=1, atlas/HUD déjà résidents et admission entière conservatrice réussie, éviter l'attente CE anticipée. Les commandes HUD modifiées restent soumises après attente. Régression SAT/s en zone1.
- nogate : supprimer la condition E769!=0 à l'entrée de l'admission. Critères SAT restants inchangés. Plus de possibilités matérielles lorsque caméra immobile, mais coût CPU et SAT supérieur dans certaines scènes.
- rows : remplacer la réserve du pic Arthur appliquée à toutes les paires de lignes par un profil dédupliqué de ses véritables offsets Y. 164 poses clés x 2 parités, 85 profils distincts, données 1695 octets à A920, 1024 octets de pointeurs BA00, helper BE00. Max par paire pour toutes les variantes normales/flash prévues, translation avec C200+(C03B&7). Décodage comparé exhaustivement pour chaque pose et les 256 bases Y; une paire >8 rejette l'admission. Coût CPU supplémentaire. Tables calculées à partir du candidat privé, non committées.
- rows-nogate : combinaison des deux précédents.

| Variante | Zone0 ticks/s min1s SAT/s | Zone0 paint moy/max ms | Zone1 ticks/s min1s SAT/s | Zone1 paint moy/max ms |
|---|---|---|---|---|
| base | 55.598 / 46 / 15.726 | 2.747 / 41.478 | 53.236 / 40 / 11.793 | 8.886 / 41.452 |
| selective | 55.639 / 47 / 14.554 | 3.660 / 20.887 | 52.663 / 40 / 11.798 | 8.816 / 42.553 |
| busyadmit | 55.729 / 46 / 15.484 | 2.776 / 41.475 | 53.262 / 40 / 11.132 | 9.418 / 41.456 |
| nogate | 55.534 / 48 / 15.777 | 2.649 / 19.009 | 52.420 / 40 / 12.072 | 9.490 / 41.573 |
| rows | 55.668 / 47 / 16.303 | 2.707 / 42.020 | 52.723 / 39 / 12.142 | 9.163 / 44.267 |
| rows-nogate | 55.521 / 48 / 16.399 | 2.527 / 25.761 | 52.333 / 39 / 11.724 | 9.499 / 40.776 |

Tous les prototypes ont zéro saut caméra >2 px dans les échantillons. Aucun ne satisfait une amélioration robuste des deux cadences logique/graphique. Ne pas poursuivre leur qualification visuelle ni distribuer ces ROM. SHA256 des variantes locales selective d874a993a907725ba826f196c92a5de6c867fb7b93550792994e31ee4abca69b, busyadmit fb8a28ea2110e7ffe6662eafc5659d2943c49737cacd6e84afc655aa2139cc44, nogate be4ba5346ccfabae425ea0363a7c4fd70d0e496bee1f6fbcd4d491f7ca00ae8d, rows f38efeef84a50b34d97db15b55772a152b4b77fbd9f4dc9c8fd254c2b2221a09, rows-nogate e2fddff2b8cf381760346220c5c3c4d0ac3ae7b75cfb94163444a1d503e76f37.

## Admission partielle — modèle préalable, pas de patch

403 listes pré-filtrage capturées (226/177), 36/164 fallback=0. Modèle conservateur (condition part active, préfixe joueur valide, <=16 cellules bitmap, exclusion HUD et garde de bord), groupes d'intervalles Y ou rectangles connexes. 12/39 publications qualifiées; 48/200 cellules éligibles. Avec réserve globale Arthur, aucun groupe ajouté. Avec réserve par paire et hypothèse C03B=0 côté modèle hôte, quatre publications zone0 (16 cellules) et deux zone1 (8 cellules) permettraient une admission supplémentaire. Ne pas extrapoler aux autres publications exclues. Règle de regroupement et cohérence d'occlusion non qualifiées en rendu réel. Les variantes runtime ci-dessus gardent l'admission entière.

## Nouveau signal : répétition des écritures de cellules

capture_uploads.tcl instrumente 85AB en banque32 : source VRAM 3800+8*(A&FE) 16 octets, encre EF00+8*(A&FE) 16 octets, destination VRAM 4000+32*(E/4) 32 octets et SCT 1C00+16*(E/4) 16 octets. Compare, avant tout transfert, le motif étendu (16 bytes source + 16 zéros) et les encres masquées 0F aux données déjà présentes. Comprend les appels préparatoires du lance-pair (la moitié droite peut ensuite être remplacée). Ne compte ni les transferts player_record, ni la SAT elle-même, ni les écritures VDP d'adresses, ni les lectures.

| Zone | Appels | Motif identique | Couleur identique | Les deux | Octets redondants / transférés |
|---|---:|---:|---:|---:|---:|
| 0 | 250 | 133 | 133 | 133 | 6384 / 12000 |
| 1 | 543 | 207 | 409 | 207 | 13168 / 26064 |
| Total | 793 | 340 | 542 | 340 | 19552 / 38064 (51.366%) |

Ce potentiel est démontré pour les écritures de cette routine sur deux routes, pas un gain de cycles mesuré. Comparer les bytes déjà présents par debugger est gratuit pour le temps émulé; une lecture/comparaison VRAM runtime pourrait coûter autant que la copie. Ne pas introduire de cache par seul ID de motif : source mutable (loadblock/loadspr, dynamic, poses et transformations), motif de destination peut être réutilisé par joueur, lance fusionnée, autre cellule, changement de mode ou reset. Identifier les propriétaires de tous les chemins d'écriture. Prévoir tags de résidence et génération/invalidations exactes, avec budget RAM/ROM vérifié; pas d'hypothèse de RAM libre. Rejouer avec oracle pixel/motif/encre, charge/6 sorts, autres armes, pause/reprise, changements de zone, extinction et wrap génération. Mesurer ticks/s, min1s et SAT/s avant promotion. Uniquement les tests et le rapport sont ajoutés ici; archive locale contient scripts de construction, sources expérimentales, hashes et traces privées. Aucun actif ou binaire de jeu dans Git.

Reproduction de la mesure redondance :
```sh
D=games/GhoulsNGhosts/msx2/tests
for z in 0 1; do
 ZONE=$z LOG="$EVIDENCE/uploads-$z" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$GNG11B" -romtype ASCII8 -script "$D/capture_uploads.tcl"
done
python3 "$D/test_renderer_experiments.py" "$BASE_CAPTURE_DIR" "$EVIDENCE"
```
Le dernier audit attend aussi les captures des cinq prototypes (archive privée). Les points de trace sont liés à la map GNG11B. L'objectif de cadence originale reste non atteint en zone chargée. Prochain lot : protocole de cache de motifs/couleurs et mesure réelle de son bénéfice.
