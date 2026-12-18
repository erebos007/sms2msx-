# Essais V9938 sur MSX2

Lancer `python3 tests/framework/verify_vdp_probe.py` dans le DevLab avec openMSX 22, z88dk-z80asm et Pillow. Le script assemble une cartouche de diagnostic indépendante, exécute deux états de la même scène sous C-BIOS 64 Kio avec 128 Kio de VRAM et analyse deux captures temporaires. La ROM du jeu ne dépend pas de cet essai.

| Technique | Observation | Usage envisageable |
|---|---|---|
| Rotation de palette | Échanger les entrées 1 et 2 transforme le rouge en vert et réciproquement. Les 131 072 octets de VRAM restent identiques. | Effets cycliques sur des couleurs réservées. Les sprites utilisant ces indices changent aussi. |
| Cache en VRAM | Une tuile opaque de 16 × 16 pixels déjà en page 3 est copiée en page 2 par HMMM en 711 µs, attente CE comprise. Le transfert CPU de 128 octets en 16 lignes prend 1 203 µs. Les deux rectangles sont identiques. | Réutilisation de motifs fréquents. Les mesures excluent le remplissage initial du cache et sont faites écran éteint. La page 3 du jeu sert déjà au double tampon. |
| Sprites OR | Deux sprites 8 × 8 décalés de quatre pixels donnent les indices 4, 6, 2. Le bit CC de la seconde couche combine les indices par OU bit à bit. | Détails du héros si la palette fournit la teinte voulue et si les deux couches tiennent dans les huit sprites par ligne. |
| SCREEN 5 puis SCREEN 4 | R19 à 95, attente de S#1, changement de R0 et R2. Les modes sont visibles. La ligne de raccord varie entre deux images. | Réserver une bande neutre avant toute expérimentation avec le HUD. La boucle de scrutation monopolise le CPU et ne convient pas au jeu. |

La sonde vide le drapeau vertical après initialisation pour éviter de traiter un ancien VBlank. R8 vaut 28h pour adresser les pages hautes. Les chiffres sont des temps émulés de ce microtest. Une mesure sur MSX2 physique, écran actif et interruptions du jeu en service, reste nécessaire avant toute généralisation.
