# A003 — Gangow, états temporisés

Base main 1a55bab86c2b7d435762612ab6fd2f3c0ce8ee56. Source MSX2 testée c7a73f2d723d29832ad869f9ffd8af3a156cd8a8. Référence B015 a63ed49d765158c0ee3425dd14dc7d8e40f32699, vérificateur 8274c553c24d5a31315af89fd47303ae333b2857.

Les routines SMS 2929h et 294Eh pilotent 4→5→2. La transition vers 2 reprend l’initialisation de 283Bh. Le compteur d’animation reprend 1B1Bh, y compris le bouclage des octets. Les descripteurs 2C8Bh et 2C83h servent d’identifiants de référence pour le futur raccordement graphique MSX2.

Tests exécutés localement. B015 sur la ROM privée : 10 signatures, 50 entrées de rondes, 777 placements, 8 cas conditionnels PASS. Test C avec GCC C99 et UBSan, -Wall -Wextra -Werror et -fno-sanitize-recover=all : PASS sur le compteur nul tournant à FFh, l’entrée en 5, les 96 services et le retour en 2 avec remise à zéro de l’animation. Pour reproduire depuis le dépôt : gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all games/PenguinLand/runtime/gangow_timed.c tests/test_gangow_timed.c -o /tmp/test-gangow && /tmp/test-gangow.

Périmètre composant isolé. Les autres états, la création d’acteur, les gardes joueur et le rendu restent à raccorder. ROM et openMSX non exécutés pour cette tranche. Définir le raccordement à l’ordonnanceur et décider la banque avec Codex avant insertion dans le build. H32 et les branches des autres agents n’ont reçu aucune modification. Cinq workflows vérifiés manuels sur la base, aucun fichier de workflow modifié et aucune Action déclenchée.
