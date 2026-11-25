# A001 — Audit indépendant du candidat de transition marche → saut

Source testée 3b97c596f6a0b72f317917c7d8ffb4bc12739b17. Archive 1cbe5d5a96bd83960a1d4aa19029037082c56ec7, SHA-256 e96cddbbeb6b6f164feeb2e9b376ee0bf254406042a1eaf042ac7f3e24803ca1, CRC, chemins, doublons, liens et 25 empreintes validés. SOURCE_COMMIT.txt correspond.

20 replays sur les ROM archivées, openMSX 22.0 du DevLab, C-BIOS_MSX2_64K et Sony_HB-F1 × ASCII8 et ASCII16. Scripts tests/openmsx/penguinland_{jump_impulse,egg_push,natural_descent}_replay.tcl récupérés au SHA source. PROBE_OUT par test, PLAYER_VY_ADDR=0xDEE1 et EGG_X_ADDR=0xDEE5 lus sur maps. Standard pour saut et poussée droite, PUSH_LEFT=1 pour gauche, DIG_AFTER_PUSH=1 pour chute, SECOND_DIG=1 pour descente.

20/20 sorties zéro et 20/20 traces bit-identiques à l’archive. Saut bref et long : impulsion FC80h observée à Y64 avant ascension, sommet long Y13, retour Y64 au sol. Poussée droite et gauche avec roulage résiduel, chute après creusement et double descente passent. Double descente : X225/Y144, caméra32, deux mutations, douze phases et compteur VBlank zéro dans les quatre cas au point de contrôle.

SHA ROM ASCII8 17a656e9f5572defc7f2eecc28db7610d030a9260bcfd262baf23e1e833be261 et ASCII16 5f5e9c29469dcdf1e0993d3f39ab25b257b71d6a04b4b448ca2014f252052af5.

PASS ciblé sur archive. Recompilation des six variantes, H28 sémantique avec son placement dédié et parité SMS restent ouverts. La branche suivante de l’audit porte sur la reproduction du build et l’identification de la première divergence H28. Gangow reste un lot autonome distinct, sans nouvelle allocation de banque dans cette passe. Cinq workflows manuels vérifiés sur main et la branche A, aucune Action.
