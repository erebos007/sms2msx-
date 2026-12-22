# Ninja Gaiden MSX2 - analyse de la cadence (22/12/2026)

Objectif du chantier : au moins 25 presentations par seconde en mouvement, idealement 50, sans frameskip adaptatif (dernier recours). Logique SMS, collisions et timings d'action preserves ; la couche machine (VDP, E/S, synchronisation, rendu) peut etre remplacee.

Sources de mesure : `ci-logs/v18-last.txt` et `ci-logs/v18/ligne-<n>.txt` (stage_menu_test.tcl + probe_engine.tcl, lignes 13, 20, 24, 8, 6, 2, 31, images 800 a 1200). Emulation deterministe : deux runs sur la meme ROM donnent les memes chiffres.

## Lots et commits

| Lot | Commit | Contenu | ROM (SHA-256) | Etat |
|---|---|---|---|---|
| Extraction des blocs d'animation | 92df3b5 | `anim_extract.py` : banques 7, 13, 14 (282 tuiles, 9024 octets) | - | execute en CI |
| Sonde : ticks par classe de duree | 8a6105c | `ticks_par_classe` (CPU moyen par tick : moteur en ligne, moteur, sh_try, jeu) | b2313f43...f6d4e (inchangee) | execute en CI |
| Sonde : conversions par tick | 041c5f6 | point d'arret en $034A, `conversions_par_tick` | b2313f43...f6d4e (inchangee) | execute en CI |
| md_room : file pleine = une seule conversion | 4115de4 + 98936f6 (relance) | `v14_ram.asm`, `v15_ram.asm`, `apply_v15.py` | 9fb0e411071eeccd555e8c30ac08fd2e53efad8623a2380f7a8846963c1ecec7 (524 288 octets), run 5 | assemble, teste openMSX (7 lignes, RESULTAT=OK) ; rendu non verifie ; parcours joue non fait |
| Sonde : tranches de 32 octets du code RAM | voir l'historique de la branche | `cpu_ram_ed00_par_tranche_de_32_octets` | ROM inchangee (9fb0e411...) | en attente du run |

Commande de build : `sh games/NinjaGaiden/build-shim-v18.sh` (workflow `ninja-gaiden-v18.yml`). Profil : SCREEN 5, ASCII8 524 288 octets.

## Resultats

Ticks par image (rapport ticks/images video sur 400 images), ROM avant (run 2-3) puis apres md_room (run 5) :

| Ligne | Avant | Apres |
|---|---|---|
| 13 (3-1) | 0,630 | 0,632 |
| 20 (5-0) | 0,684 | 0,685 |
| 24 (6-0) | 0,709 | 0,662 |
| 8 (2-0) | 0,797 | 0,760 |
| 6 (1-2) | 0,855 | 0,873 |
| 2 (0-2) | 0,747 | 0,757 |
| 31 (7-3) | 0,752 | 0,772 |

Intervalle median entre presentations (images video) au 3-1 : 16 avant et apres (environ 3,75 presentations par seconde a 60 Hz). Au 1-2 et au 7-3 : 4.

## Constats etablis

- Le tick de 24 a 26 images present dans chaque ligne est un recolorage de palette unique (routine `$EAC5`, `sk_go` : 128 blocs de 128 octets relus et reecrits en VRAM). Estimation : environ 1,3 million de cycles. Appel moteur mesure : 339 echantillons de 1,37 ms. Sur le long run v6 cette zone ne pese que 1,5 % du CPU.
- La boucle `L_EBCA` (moteur appele en ligne par `mark_tdirty` quand `$EBC9` est a 1) ne tourne presque jamais : CPU `inl` = 0,0 a 0,3 par tick. L'hypothese d'un blocage `mark_tdirty` -> moteur est refutee.
- Correction : la ligne `engine_glue` de `cpu_etage2_par_routine` (505 echantillons au run 3, 461 au run 5, 3-1) n'est pas la boucle `L_EBCA`. Le tableau de la sonde (`pe_rt_starts`) s'arrete a `$EBC9` : tout PC au-dessus y est compte, donc le code RAM v15 (`$ED20`), le code RAM v14 (`$EE40`) et la file (`$EF60`). Par page (run 5, 3-1) : `$ED` 220, `$EE` 124, `$EF` 102 echantillons, soit environ 446 sur 5 814 (7,7 %). C'est la machinerie de la file differee et des alias, y compris `al_find`, appele pour chaque envoi de tuile du chemin rapide. Repartition par routine non encore mesuree (sonde en tranches de 32 octets ajoutee).
- Avant md_room, les ticks de 4 images ou plus portaient 33 a 38 entrees dans `sh_try2` : un vidage complet de la file differee (`tf_all`, 32 entrees) quand la file est pleine et qu'une tuile avec alias arrive (`mt_defer2` saute vers le `mt_defer` de la v14, qui juge la source decalee non eligible). Apres md_room : plus aucun tick de 4 images (hors recolorage), mais ticks/image inchange : le travail total (716 conversions, `sh_try` 733 echantillons) est conserve.
- La file differee est maintenant presque toujours pleine (`$ED10` : moyenne 25 a 29, max 32) : la conversion n'a plus lieu dans un temps d'attente mais a l'envoi. Les tuiles animees sont donc en retard d'environ 32 envois (estimation : une quinzaine d'images). Impact visuel non verifie. Le cout de la file (enfiler, bank switching, conversion en tf1) est paye sans le benefice du temps d'attente.
- Les ticks de 4 images n'etaient donc pas le facteur limitant de la cadence moyenne.

## Moteur de presentation (engine.asm v5, adresses inchangees en v17/v18)

Cycle : 0 instantane -> 5 motifs de sprites -> 1 balayage des cellules sales -> (2 liste de copies de defilement | 6 restauration sous les anciens sprites) -> 3 dessin des sprites -> 4 presentation (uniquement dans l'IRQ via `$A003` -> `$A67B`, VDP libre ; palette + bascule `EPAGE`) -> 0. Le moteur ne progresse que lorsqu'il est appele : boucle `msx_wfc` (`L_EA0C`), `L_EBCA`, IRQ.

Cout au 3-1 (hors recolorage) : environ 1 566 echantillons sur 5 814 (27 % du CPU), soit environ 78 echantillons (107 ms, 5 images) par presentation, pour environ 28 ms de VDP. Repartition : interface VDP (emission, attente, statut) 495 (32 %) ; etats 1, 2, 6 (cellules, defilement, restauration) 621 (40 %) ; etats 3, 5 et debut de cycle 355 (23 %) ; reste environ 95.

A 25 presentations par seconde, une presentation dispose de 40 ms, jeu compris, pour 107 ms de CPU moteur au 3-1.

## Limites et a faire

- Rendu visuel de la ROM `9fb0e411` non verifie : les captures du workflow ne sont que des artefacts GitHub de 7 jours, pas des fichiers du depot ; parcours joue sans injection non fait ; materiel reel non fait.
- Verifier l'impact de la file toujours pleine sur l'animation des tuiles.
- Mesurer le cout par routine du code RAM v14/v15 (sonde en tranches de 32 octets), puis comparer file differee et conversion immediate avec alias.
- Explorer la reduction du cout du moteur : interface VDP (32 %), balayage des cellules (etats 1, 2, 6), nombre de commandes par presentation (environ 83 au 3-1).
- Lignes 24 et 8 : -4 a -5 % de ticks/image depuis md_room ; cause non verifiee.
- Non exploites : tuiles identiques au precedent envoi (15,6 % des conversions au 3-1) ; sonde `sonde_file_v14` aveugle pour la v15+ (symboles `wfc_step`/`tf1` absents).
