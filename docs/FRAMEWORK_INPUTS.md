# Contrat d’entrée du runtime SMS2MSX

Pour installer ou valider la chaîne de portage, suivre le [tutoriel](TUTORIEL_PORTAGE.md). Les agents disposent aussi d’une [fiche de validation par lot](PORTAGE_AGENT.md).

Le runtime Z80 dans `src/core/` relie entrées, simulation et présentation. Un adaptateur fournit les actifs et les règles de son jeu. Le build autonome ne lit ni ROM SMS, ni assets de Penguin Land. La démonstration tient dans une ROM2 de 16 Kio en mode texte. Elle peut aussi présenter la même scène en SCREEN 4 et SCREEN 5 depuis une MegaROM ASCII8.

## Ce qu’on fournit

| Entrée | Format | Qui la prépare |
|---|---|---|
| Référence SMS | ASM Z80, includes, tables et version d’assembleur. ROM SMS locale et SHA-256 si disponibles. | Le porteur identifie la version et les routines. Les sources SMS servent de référence pour le portage. |
| Adaptateur compilable | Un ou plusieurs fichiers Z80 pour z88dk-z80asm. Ils exportent les trois points d’entrée ci-dessous. | Le porteur adapte le code et choisit le renderer. |
| Sprites, tuiles et décors déjà extraits | PNG indexés ou pixels bruts accompagnés des dimensions, palette, transparence, ancres, frames et ordre des plans. Le build attend les données converties en ASM ou en binaire inclus depuis l’ASM. | Un générateur produit les données du renderer. SCREEN 4 impose un plan et des couleurs par ligne compatibles avec le V9938. SCREEN 5 blit consomme des pixels 4 bits, pixel gauche dans le nibble haut. |
| Actifs encore dans la ROM SMS | ROM SMS de référence, offsets ou labels, banques, encodage, tables de palettes et règles de compression. | Un extracteur par jeu produit le même jeu de données intermédiaires. |
| Terrain et animations | Tables source, avec tailles, classes, coordonnées, attaches et cadence des frames. | L’adaptateur définit la sémantique du terrain. Le renderer reçoit des états ou des commandes préparés par l’adaptateur. |
| Son | Routines et tables ASM SMS, ou trace PSG horodatée à titre de référence. Données de lecture AY ou routines de restitution dans l’adaptateur. | Le porteur convertit le flux SN76489 et documente les arbitrages indiqués dans la recette ci-dessous. |
| Profil du build | Rafraîchissement physique et fréquence logique. `SMS2MSX_CARTRIDGE=ROM2` ou `ASCII8`. | En ASCII8, placer les ressources dans les sections de banque z88dk et utiliser des appels bancarisés depuis le backend fixe. Le contrat SRAM reste propre à l’adaptateur. Penguin Land garde sa chaîne dédiée. |

Pour des actifs déjà extraits, conserver les pixels et les ancres à leur résolution native lorsque le port vise la fidélité visuelle. Pour une nouvelle extraction, consigner le hash de la ROM, les tables et le générateur.

Pour un bitmap déjà empaqueté en 4 bits, `python3 tools/mapper/pack_frontend_bitmap.py pixels.bin pixels.rle` produit le flux attendu par le backend. L’adaptateur inclut le flux en banque. `sms2msx_vdp_unpack_rle` prend HL = source mappée et DE = adresse VRAM basse. La variante `_high` prend aussi A = bit 16. L’appelant vérifie la taille décodée et protège la transaction VDP.

## Points d’entrée Z80

- `sms2msx_game_init` configure le VDP, charge les actifs, initialise le jeu et peut installer le service audio. Retourne **B = 50 ou 60** selon le rafraîchissement physique configuré, **C = 1 à 120** pour les ticks logiques par seconde. L’adaptateur configure effectivement le VDP ou choisit les valeurs d’après le profil machine.
- `sms2msx_game_tick` reçoit **A = boutons maintenus**, **B = nouveaux appuis**. Bits 0–5 dans l’ordre haut, bas, gauche, droite, bouton 1 et bouton 2. Le clavier utilise **↑ ↓ ← → Espace N**. Les deux ports manette partagent ce masque avec le clavier. L’adaptateur arbitre les directions opposées. Un appui détecté durant un VBlank sans tick est mémorisé jusqu’au premier tick du lot, même après relâchement. Les ticks de rattrapage reçoivent le même état maintenu et B=0. Pendant un blocage de plusieurs VBlanks, des transitions entre deux lectures peuvent échapper au jeu.
- `sms2msx_game_present` affiche l’état atteint après le dernier tick du lot. Le cœur ne prescrit ni SCREEN 4 ni SCREEN 5. Les trois appels peuvent utiliser les registres de travail usuels. Ils doivent rendre la main avec les interruptions disponibles. Les transactions VDP critiques restent bornées et sous la responsabilité du renderer.

L’horloge lit JIFFY et accumule la fraction PAL/NTSC. Après un retard, elle autorise jusqu’à quatre ticks par image présentée et abandonne la dette entière au-delà, en gardant la phase. Les écarts JIFFY sont calculés sur l’octet bas. Les blocages dépassant 255 vblanks nécessitent une réinitialisation de l’horloge. Les tests comparent séparément les ticks et les présentations. Cette synchronisation règle le temps logique dans le budget disponible. Elle ne promet pas 60 images rendues.

Pour garder défilement et sprites fluides quand une partie du rendu est lourde, voir la [cadence en couches](FRAMEWORK_ADAPTIVE_LAYERS.md), facultative.

```sh
mkdir -p build
sh tools/build-framework-rom.sh build/framework-demo tests/framework/demo.asm
python3 tests/framework/verify_runtime.py build/framework-demo.rom 60
SMS2MSX_DISPLAY_HZ=50 sh tools/build-framework-rom.sh build/framework-pal tests/framework/demo.asm
python3 tests/framework/verify_runtime.py build/framework-pal.rom 50
```

Utiliser le DevLab avec z88dk et openMSX accessibles. La variable de build règle B dans l’adaptateur de démonstration. La sonde met le VDP dans le mode correspondant. Un jeu livré configure lui-même son mode ou reprend le mode machine adéquat.

## Présentation et banque ASCII8

```sh
SMS2MSX_CARTRIDGE=ASCII8 sh tools/build-framework-rom.sh build/framework-s4 \
    -Ca-DSMS2MSX_DEMO_VIDEO=4 tests/framework/demo.asm \
    tests/framework/demo_video.asm tests/framework/demo_assets.asm
python3 tests/framework/verify_runtime.py build/framework-s4.rom 60 4 ASCII8
```

Remplacer 4 par 5 pour la variante bitmap. Le test compare la même case logique dans la VRAM du V9938. SCREEN 4 écrit la table de noms, le motif et les octets de couleur. SCREEN 5 écrit les pixels empaquetés de la case. Ces adaptateurs de démonstration n’implémentent ni streaming de décor ni composition de sprites.

La démo exécute la lecture de couleur via `banked_call` avec une routine en `CODE_1`. Elle passe l’état en RAM et récupère la valeur dans L. Ne pas dépendre de A au retour du trampoline. Vérifier la marge du code fixe, le contenu des banques et le mapper du build avant d’ajouter des données volumineuses.

Les deux présentations et Penguin Land utilisent les primitives du backend V9938. En SCREEN 4, `sms2msx_vdp_upload_page_regs` prend A = taille, DE = adresse dans la page R14 déjà sélectionnée et HL = source. En SCREEN 5, `sms2msx_vdp_submit_command` prend HL = bloc de 15 octets R32–R46. Il attend la commande précédente avant la soumission. Appeler `sms2msx_vdp_wait_command` pour garantir que la dernière commande est terminée. Ces opérations supposent une transaction protégée contre les interruptions. L’attente rétablit S0 pour le BIOS.

Pour les mises à jour PNT différées, ajouter `src/backend/msx2/pnt_chunk_upload.asm` au build. Les symboles `_sms2msx_pnt_chunk_*` utilisent la convention de pile décrite par les prototypes dans `games/PenguinLand/runtime/pnt_chunk_upload.h`. Le tampon occupe 39 octets. L’appelant prépare le contenu, lit la tranche, effectue le transfert VRAM et l’acquitte. Il décide quand valider le changement dans WORLD. Par défaut le module est en code fixe. `SMS2MSX_PNT_BANKED` le place dans la banque logique 4 pour le profil Penguin Land.

## Recette son SN76489 vers AY

1. Relever les événements source, leurs appels et leur horodatage. Identifier les trois voix, le bruit, les enveloppes exprimées par le pilote, les priorités SFX et les restaurations de voix. Rejouer les fondus, les transitions et le rendu avec musique et SFX simultanés.
2. Adapter périodes et volumes d’après les horloges et courbes des deux PSG. Choisir une allocation AY du bruit et des canaux en fonction des conflits du jeu. Documenter les situations où deux voix source demandent des paramètres que l’AY partage.
3. Servir la musique à une cadence indépendante du rendu et des ticks de rattrapage. Pour du PSG continu, reprendre le schéma H.TIMI et chaîne de l’ancien hook dans `games/PenguinLand/runtime/level01_psg.asm`, en gardant le compteur et le player propres à l’adaptateur. Préférer une boîte d’événements entre logique et interruption et un seul propriétaire des écritures PSG.
4. Appeler éventuellement `sms2msx_psg_write` avec A = registre AY 0–13 et E = valeur, depuis le propriétaire des écritures. Le service protège les bits d’E/S de R7 et ignore R14 et R15. Le porteur conserve l’arbitrage des canaux et le décodage de la partition.
5. Mesurer le tempo sur du temps émulé PAL et NTSC, en provoquant des retards de présentation. Vérifier le retour de la voix musicale après un SFX. La ROM de démonstration vérifie des notes déclenchées par Espace et N. Elle ne constitue pas un player musical complet.

## Préparer le premier lot d’un nouveau jeu

- Fournir l’arborescence SMS, les includes, les données binaires référencées et la commande de build d’origine. La ROM correspondante, si elle est disponible localement, sert à établir la référence.
- Choisir une scène qui exerce les entrées, une interaction, une animation, la caméra s’il y en a une et un événement sonore. Conserver un parcours SMS reproductible et annoncer le critère de passage du lot.
- Brancher l’adaptateur Z80 sur les trois points d’entrée, puis vérifier le scénario équivalent sous openMSX. Les actifs originaux embarqués dans les sources suffisent si leur format est identifiable. Les ressources déjà extraites accélèrent cette étape.
- Choisir le mapper, le mode vidéo et la cadence d’après les besoins du jeu. Documenter les budgets réservés à l’audio et à la simulation ainsi que les limites restantes avant d’extraire une nouvelle brique commune.
