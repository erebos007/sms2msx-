# GNG14G — cache des motifs et encres par génération source

Base GNG14F (`6ed50f09457c599584e877620db4be00cb10d7265a7d58afb9c1483d0712fa15`). Le cache exploite le quatrième octet inutilisé de la SAT en mode sprite 2 (MSX2 Technical Handbook, §5.3). Une cellule simple porte son ID source pair; une lance regroupée porte 1; le joueur porte FF. Seuls les slots de la précédente publication et d'une génération encore valide peuvent être réutilisés. Les hooks EA01 (loadspr), ED0E (dynamic), entrée SCREEN5 et passage legacy invalident la génération. Le probe incluait aussi details, appelé sur le chemin legacy qui invalide déjà le cache. Les deux instructions sources remplacées sont reproduites dans les stubs résidents, AF préservé. Le renderer expérimental est situé en banque physique 65.

Le probe de génération compare les 2048 octets de masques 3800..3FFF et les 2048 encres EF00..F6FF avant chaque construction. Aucun changement non suivi sur les routes mesurées. Version cellules simples seule: 177 réutilisations mais débit Z1 12,439 SAT/s, écartée. La seconde version réutilise également les paires par génération après vérification géométrique de la nouvelle liste. Première paire de la génération vérifiée par lance_compat; les masques et les encres ne sont plus retransférés sur une entrée valide.

| Indicateur zone1 | GNG14B | GNG14G |
|---|---:|---:|
| SAT/s | 14,151 | 17,016 |
| Coût moyen SAT ms | 5,527 | 4,188 |
| Ticks/s | 55,154 | 55,268 |

Zone0 14,777→14,975 SAT/s, 56,764→56,706 ticks/s. Zone1 max gap SAT 174,618→179,566 ms. Cache: 68/212 simples Z0, 197/399 simples et 191/363 paires Z1. Oracle 974 cellules exactes sur deux routes 800 ticks (traces, 79 pages et rebases identiques aux témoins). Route 2400 ticks zone1: 2135 cellules exactes, 33 mutations plantes 0/13056 pixels incorrects, trace identique à GNG14F. Aucun avertissement des oracles. Rejeu naturel mouvement, pause, PSG PASS (115 IRQ/2s, 16 VBlanks extra/18s). Six sorts PASS 31/31/61/55/94/181 mises à jour. Sous-test feu aftermath: 2 publications exactes comme GNG14B, seuil de 3 non atteint. Pas de validation physique ni de tous les niveaux.

Sondage des états visibles normalisé (Y/X, masques et encres effectives, sans métadonnées ni index de motif): changements sprites Z1 19,074→20,642/s, changements combinés 46,648→46,894/s; gap combiné 100,143→116,824 ms. Z0 changement combiné 50,453→50,962/s et gap inchangé. Le gain de publications et de coût CPU est établi, le gain visuel combiné demeure modeste.

Rebuild `build_source_cache.py GNG14F GNG14G` SHA-256 `c3d9439d84a2654c12e6994516206889dbeda662bba32596f08036d9543eafac`. Rejeu `source_cache_route.tcl` avec GNG_SOURCE_CACHE=1, CELL_ENTRY=0x81ba, PAIR_ENTRY=0x8452 (pair_uploaded), ADJUST_OK=0xff09 ZONE=0/1; audit `audit_sprite_profiles.py DOSSIER sourcecache2`. Route longue: GNG_LONG_ROUTE=1 GNG_PLANT_AUDIT=1 TICKS=2400 JUMP_PERIOD=35 ZONE=1; `audit_plant_corridors.py`. ROM locale GNG14G-test.rom, GNG14F témoin plantes. Rebuild byte-identique, profil original renderer et lance byte-identique. Suite: réduire les invalidations par plages source, et mesurer la préparation CPU en parallèle aux commandes bitmap avec ce cache.
