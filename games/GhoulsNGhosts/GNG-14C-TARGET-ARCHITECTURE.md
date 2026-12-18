# GNG14C — sélection de l'architecture V9938 sur mesures

Témoin GNG14B inchangé. Le code SMS définit les résultats logiques; les choix matériels sont évalués indépendamment.

## SCREEN4

`audit_screen4_terrain.py` analyse les deux couloirs SCREEN5 existants, sans générer d'actifs. Pour SCREEN4, une rangée de huit pixels peut avoir au plus deux indices couleur avec la palette actuelle. Zone0: 13479/54912 rangées dépassent cette limite; une approximation optimale par rangée modifierait au minimum 21135 pixels (4,811%). Zone1: 14837/36480, 22816 pixels (7,818%). Tous les groupes de 16 lignes présentent des pertes; les motifs distincts par banc 64 lignes restent bien en dessous de 256. La limite est colorimétrique. Conserver SCREEN5 pour la fidélité actuelle.

## Banc VDP autonome, rectangle 240x192

`tests/framework/test_vdp_transfer_bench.py` exécute sur openMSX22.0 des commandes avec écran actif et 32 sprites répartis en quatre bandes de huit. Lecture finale des 32768 octets, tous exacts. Source CPU prépackée, coût de décodage et banking exclu. Temps machine en ms:

| Hz | Sprites | HMMM | OTIR | OUTI déroulé | HMMC |
|---|---:|---:|---:|---:|---:|
| 50 | inactifs | 102,876 | 160,933 | 128,428 | 459,427 |
| 50 | actifs | 125,296 | 160,933 | 128,428 | 459,427 |
| 60 | inactifs | 103,567 | 160,933 | 128,428 | 459,427 |
| 60 | actifs | 130,081 | 160,933 | 128,428 | 459,427 |

HMMM avec sprites actifs coûte environ 25,6 % de plus à 60 Hz. OUTI approche son temps total, mais monopolise le CPU. HMMC avec sondage TR coûte nettement plus. Le benchmark ne mesure pas une cadence de jeu ni une validation physique.

Décision: privilégier la concurrence CPU/VDP et des tables de sprites indépendantes, en conservant le mode vidéo et les couleurs. Prochain prototype: préparer motifs/couleurs/SAT dans un espace VRAM caché pendant une commande HMMM, puis publier R5/R6/R11 ensemble au VBlank après validation des propriétaires des zones VRAM. Tester d'abord sans actifs du jeu.

## Double tampon de sprites, banc autonome

`tests/framework/test_vdp_sprite_stage.py`: PASS à 50 et 60 Hz. Pendant CE=1, transfert des 2048 octets de motifs, 512 octets de couleurs et 128 octets SAT en 17,505 ms. Tables visibles inchangées; après CE=0, publication R5/R6/R11 au VBlank, lecture VRAM exacte et comparaison des captures avant/après. La place en VRAM et le coût complet restent à vérifier dans le moteur.
