# GNG14I — motifs du joueur anticipés pendant CE

Base GNG14H. Les 256 entrées du répertoire des poses du couloir contiennent au plus 14 emplacements 16x16. Les motifs joueur sont donc réservés dans deux banques de 16 slots (4400..45FF et 4600..47FF); les objets restent dans 4000..43FF. Chaque banque porte une clé de pose immuable dans son dernier octet inutilisé. Bits de validité réinitialisés à chaque entrée SCREEN5 et chemin legacy. La préparation n'écrit que la banque inactive et la SAT/SCT est publiée par le chemin normal. L'appel asynchrone est effectué uniquement lors d'une vraie attente CE dans le painter, avec restauration des banques et des registres du peintre. Les couleurs de chaque nouvelle pose sont générées au moment de la publication.

Trois variantes initiales: préparation à l'entrée du painter (76 préparations CE actives), sélection persistante puis préparation dans la vraie attente CE. Les données visibles sont intactes avant publication. Le cache des deux banques évite ensuite les rechargements quand deux poses alternent. Profil retenu pour essai: `--wait --double --debt=8 --zone-cap` (cap5 couloir initial, cap6 second). Ce réglage conserve le passage clavier historique que le cap6 seul n'atteint pas dans les essais. Aucun comportement/collision SMS changé.

| Indicateur | GNG14H Z0/Z1 | GNG14I Z0/Z1 |
|---|---:|---:|
| SAT/s | 14,996 / 16,075 | 15,922 / 18,290 |
| Ticks/s | 56,786 / 56,331 | 55,552 / 55,993 |
| SAT moyenne ms | 2,821 / 3,605 | 2,919 / 3,060 |
| Changements sprites/s | 19,854 / 20,396 | 19,416 / 22,030 |
| Changements combinés/s | 51,236 / 48,272 | 50,801 / 47,920 |
| Gap combiné max ms | 116,827 / 116,829 | 100,134 / 100,138 |

Zone1: 63/72 clés réutilisées, 10 chargements effectifs, 3 pendant CE. Sur 2400 ticks: 269/287 clés réutilisées, 21 chargements dont 4 pendant CE; 60 préparations/sélections observées, 44 encore CE actif au retour. Zone0: 4/64 clés réutilisées, 11 chargements anticipés. Le gain de SAT et de continuité existe, les changements combinés/s sont légèrement inférieurs et la cadence logique Z0 plus basse. Garder GNG14H comme témoin.

Qualification: 475 poses visibles exactes et 1064 cellules objets exactes sur deux routes 800 ticks; 79 pages et rebases, traces logiques identiques. Route 2400 ticks Z1: 871 poses vérifiées, 33 mutations plantes 0/13056 pixels incorrects; zone0 0/2304. Aucun avertissement des oracles. Rejeu naturel mouvement/pause/PSG PASS (114 IRQ/2s, 15 VBlanks extra/18s), six sorts 31/31/61/55/94/181 mises à jour PASS (oracle SAT adapté aux indices 128/192). Transition naturelle S1678 4 1 et X2510 atteints; l'ancien oracle des pages statiques refuse la plante correcte à origine1016, byte5739, également sur GNG14H. Sous-test fire aftermath avant qualification finale: deux publications exactes comme GNG14H, seuil3 non atteint. Validation physique et tous niveaux toujours ouvertes.

Rebuild `build_prewarm_player.py GNG14H GNG14I --wait --double --debt=8 --zone-cap`, SHA-256 `0695e9c54ff18aa4cfb20ebeb2f92731dd99c969b7b1c67d50029bfc0ecf34cf`. Rebuild byte-identique, profil original renderer et lance byte-identique. Routes `prewarm_double_route.tcl` avec GNG_PREWARM_WAIT=1 GNG_RANGE_CACHE=1 GNG_SOURCE_CACHE=1 PREWARM_ENTRY=0x82f3 CHOOSE_ENTRY=0x82a2 CELL_ENTRY=0x81ff PAIR_ENTRY=0x8453 PAIR_RETURN=0x8453 MISS_ENTRY=0x8237 ADJUST_OK=0xff09 ZONE=0/1; audit `audit_sprite_profiles.py DOSSIER prewarm-zonecap`. Route longue précédée de GNG_LONG_ROUTE=1 GNG_PLANT_AUDIT=1 TICKS=2400 JUMP_PERIOD=35, source audit plants existant. ROM locale GNG14I-test.rom.

Suite: exploiter la marque de pose immutable en évitant les lectures VDP du marqueur si une représentation RAM sûre est disponible; préparer également les descripteurs du painter pendant les attentes CE; mesurer le gain de publication sans réduire davantage la cadence logique.
