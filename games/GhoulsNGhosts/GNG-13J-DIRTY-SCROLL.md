# GNG13J — effacement sélectif et réduction du HMMM (18 décembre 2026)

Référence GNG13H `44c405d`, SHA-256 `8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2`. Expériences sur le renderer, DevEnv-v1.1/openMSX22.0, ASCII8 1 Mio. Les modes de production restent inchangés.

## Protéger les rectangles hors bande

`selective_scroll.asm` calcule le premier rectangle sauvegardé 10x16 qui intersecte horizontalement et verticalement la bande. S'il n'en existe pas, aucun effacement. Sinon, le profil selective efface toute la liste et le profil suffix restaure uniquement les rectangles à partir de la première intersection, en ordre inverse. Le préfixe reste valide, sans mise à jour des sauvegardes. Une sauvegarde de pixel peut inclure deux pixels supplémentaires alignés; ce rectangle complet sert de borne conservatrice. Le HUD conserve sa compensation existante. Les deux profils ont validé tous les fronts échantillonnés avant HMMM contre un oracle qui restaure les sauvegardes originales sur une copie hôte; les coordonnées et données VRAM des sauvegardes restent identiques. Zone0/1: selective a préservé 268/352 rectangles sur 96/93 bandes avec acteurs; suffix 328/516 sur 114/126 bandes, dont 10/22 préfixes partiels.

Le probe `residency_probe.tcl` capture le pré- et post-peintre (EC48/EC4B). `audit_residency_probe.py` reconstruit les clés exactes (X,Y,motif,clip, ordre), contrôle les positions des sauvegardes et vérifie l'absence de changement HUD. 798 appels capturés (208/189 GNG13H, 205/196 suffix), 0 préfixe non vide parmi 55 appels avec un ancien préfixe effectivement vivant et les critères de propriété/HUD satisfaits. Décision: ne pas construire un cache de préfixe de générations d'acteurs sur ce corpus. Ce résultat n'exclut pas d'autres scènes.

## Réduction géométrique de la copie

`audit_dirty_overlap.py` a inspecté les véritables demandes HMMM. Quand la page cachée contient encore l'ancienne origine adjacente (détectée par cached), la page à produire peut être comparée à cette origine en utilisant les blocs de terrain extraits indépendamment de la ROM. Par rapport aux octets éligibles, limiter la bande au rectangle englobant toutes les colonnes différentes offre une réduction théorique de 27.3% en zone0 (876288/1205760 octets) et 19.3% en zone1 (427776/529920). Les colonnes individuelles auraient représenté 678016/363392 octets, sans coût des commandes additionnelles. Ce calcul exclut les mutations; on ne l'utilise pas comme preuve runtime.

`dirty_overlap.asm` et `build_dirty_overlap.py` génèrent la table de bornes pour chaque origine, direction et groupe de 16 lignes. Une bande normale de 16/48 lignes fusionne les bornes par groupe. Le worker réduit SX, DX et NX, conserve NY, rétablit le descripteur original après soumission. Une bande vide n'émet aucune commande (NX=0 n'est jamais soumis). Le témoin zone1 utilise deux tables de 960 octets dans la banque 33. La variante banked étend les deux zones (4992 octets), lit la table dans la banque physique ASCII8 65 vérifiée vide, puis restaure 66 avant tout autre appel. Le code haut A000-BFFF reste accessible. En zone0, l'invalidation est conservative: le premier `chest.selected` ou la première entrée du worker de plante interdit toute nouvelle utilisation de la table jusqu'au redémarrage; la prédiction active reprend le worker original à l'interruption suivante. Aucune hypothèse de terrain statique après mutation. La zone1 n'appelle pas ces écrivains dans les parcours observés; la qualification exhaustive des autres événements et des accès à la banque 65 reste nécessaire avant promotion.

La variante area agrandit ou réduit la hauteur en ajoutant des groupes de 16 lignes aussi longtemps que le rectangle englobant garde une aire inférieure ou égale au budget de l'ancienne bande. La variante suffix combinée reprend le préfixe sélectif avec l'intersection de la géométrie HMMM réduite. Les quatre premiers binaires sont reproduits bit pour bit après extraction du helper commun `selective_prefix.inc`.

## Résultats

Deux routes de 800 ticks par variante, comparaison byte à byte C049+C300..C77F avec GNG13H, contrôle des 79 pages affichées/variante, absence de saut caméra >2px, toutes les écritures R18 capturées à CE=0. Audit spécifique de la géométrie pour chaque décision HMMM, y compris les bandes vides. Les HMMM après invalidation restent de largeur240. Mesures en temps machine; SAT/s compte EC28.

| Variante | Zone0 ticks/s / SAT/s / gap SAT ms / lag max px | Zone1 ticks/s / SAT/s / gap SAT ms / lag max px |
|---|---|---|
| GNG13H | 56.636 / 14.744 / 154.153 / 14 | 54.836 / 12.971 / 177.462 / 6 |
| selective | 56.738 / 14.557 / 154.103 / 12 | 54.523 / 13.102 / 177.246 / 6 |
| suffix | 56.738 / 14.557 / 155.211 / 12 | 54.523 / 13.375 / 175.716 / 6 |
| dirty zone1 | 56.636 / 14.815 / 154.136 / 16 | 54.849 / 13.180 / 175.242 / 6 |
| dirty banked | 56.207 / 15.054 / 154.377 / 19 | 54.786 / 13.165 / 175.236 / 6 |
| dirty suffix | 56.686 / 13.905 / 158.884 / 13 | 54.599 / 12.779 / 172.623 / 6 |
| dirty area | 56.486 / 13.644 / 160.787 / 11 | 55.038 / 12.055 / 179.815 / 6 |
| dirty area+suffix | 56.379 / 13.266 / 164.534 / 10 | 54.351 / 12.993 / 174.397 / 6 |

Dirty banked: zone0 427 décisions, 282496 octets HMMM économisés sur 1155840 avant invalidation, 21 bandes vides et 62 bandes pleine largeur après mutation. Zone1 284 décisions, 106752 octets économisés sur 599040, cinq bandes vides. Dirty area économise 325632/105344 octets mais ne restaure pas la cadence graphique. Pas de test nouveau des six sorts, des autres niveaux ou de machine physique dans ce lot.

## Mesure de l'état visible

`frame_probe.tcl` prélève le bitmap visible, R2/R18/R23, palette, SAT active et données motifs/couleurs référencés à intervalle de 16.688 ms émulées. Renderer headless; `after frame` n'était pas déclenché avec renderer none, le premier essai sans donnée est écarté. `audit_frame_probe.py` mesure les transitions entre états échantillonnés, jamais une capture rasterisée ni une preuve sans tearing. Les CRC sont utilisés comme identifiants de ces états.

| Profil | Zone0 transitions sprites / combinées par s | Zone1 transitions sprites / combinées par s |
|---|---|---|
| GNG13H | 19.523 / 50.476 | 18.415 / 46.037 |
| suffix | 19.925 / 51.022 | 19.813 / 47.756 |
| dirty zone1 | 20.091 / 50.546 | 19.468 / 47.259 |
| dirty banked | 18.892 / 50.471 | 18.621 / 46.243 |

Suffix et dirty banked produisent en zone0 des intervalles de données sprites inchangées de 417 ms contre 217 ms sur GNG13H. Dirty zone1 garde 217/167 ms comme témoin, avec lag caméra zone0 de 16 au lieu de 14. Progrès mesuré sur un seul couloir, insuffisant pour généraliser une release.

## Reproduction

Depuis `msx2/tests/experiments/gng13f` (ou copie hors dépôt avec tous les `.asm` et `.inc`, scripts Python exécutés depuis le chemin source original), DevEnv activé. `BASE` = ROM privée GNG13H, `W` = résultats, `D` = chemin absolu `msx2/tests`.

```sh
python3 build_selective.py "$BASE" "$W/selective.rom"
python3 build_selective.py "$BASE" "$W/suffix.rom" --suffix
python3 build_dirty_overlap.py "$BASE" "$W/dirtycandidate.rom"
python3 build_dirty_overlap.py "$BASE" "$W/dirtybanked.rom" --banked
python3 build_dirty_overlap.py "$BASE" "$W/dirtysuffix.rom" --banked --suffix
python3 build_dirty_overlap.py "$BASE" "$W/dirtyarea.rom" --banked --area
python3 build_dirty_overlap.py "$BASE" "$W/dirtyareasuffix.rom" --banked --area --suffix
```

`cache_route.tcl` pour le témoin; `selective_route.tcl` pour selective/suffix, exporter `PREFIX_ENTRY=0x...` de `clean_prefix` et `KEEP_SUFFIX=1` uniquement pour suffix. Pour dirty, `dirty_candidate_route.tcl` avec `COPY_DECISION=0x...` issu de la map. Pour dirty+suffix exporter en plus `DIRTY_SELECTIVE=1`, `KEEP_SUFFIX=1`, `PREFIX_ENTRY=0x...` et lancer `selective_route.tcl`. Paramètres communs des routes: `ZONE=0/1 LOG=$W/$PROFILE-$ZONE AUDIT=0 ADJUST_OK=0xff09`, `xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart ... -romtype ASCII8 -script ...`. Rejouer `audit_selective.py BASE CANDIDATE W PROFILE`, `audit_dirty_candidate.py BASE CANDIDATE W PROFILE`. Pour les probes, lancer `residency_probe.tcl`, `dirty_overlap_probe.tcl`, `frame_probe.tcl` sur les mêmes routes et auditer avec `audit_residency_probe.py`, `audit_dirty_overlap.py`, `audit_frame_probe.py`.

SHA-256 selective `cd0bda922d45b4ab7a06e53e745ef327eaddedd3625b629257c08c49eef4fd00`; suffix `8515e0c595f05a292faaf4aedc51516e637a1864718a88175b188febc31ce961`; dirtycandidate `f5dbab25428314d926cd9860e6fa41409ec6ef20924f6f7708b3aa78cb02ec9d`; dirtybanked `e527b6a2b1181f5c7f862c1983d406186fdaf77b9979d2379e3be3911271d559`; dirtysuffix `91eb15d448f7984dba91c255c02ca4754f75dcd689bf64f01c0c225b00ca4716`; dirtyarea `c6ac95ca026e163c3a5d13c27cd1f3b369036438c7f113c23bebc292711dc021`; dirtyareasuffix `b6ae2f094fda3b87666c0d5194aec815dfd11fc0a717bb276a98ba190a9c309d`.

**Décision.** Garder GNG13H. Réduire les octets HMMM est validé, mais les gains de cadence sont faibles et dépendent du scheduler. Le prochain signal à vérifier sur les descripteurs bitmap capturés est le regroupement des cellules horizontales contiguës, en conservant exactement l'ordre d'occlusion et le résultat des sauvegardes/restaurations. Ne modifier le build normal qu'après un gain robuste.
