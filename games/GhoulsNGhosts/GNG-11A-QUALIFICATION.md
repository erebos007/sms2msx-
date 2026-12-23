# GNG11A — qualification du masquage des bords (2026-12-17)

Parent e9f2185feb55e277f78c32756551fa6fbdbf9b33. ROM GNG10C inchangée SHA256 8f27dae6113ef1366b03e086a419891165186e04a937a808ab111dcbbc8e38f1. DevEnv openMSX22.0 / z88dk. Aucun code runtime modifié, aucune Action.

## Contrat et preuve indépendante

Grauw : https://map.grauw.nl/articles/scrolling.php (V9938 et Combined scrolling). R18 signé c dans [-8,+7] déplace la zone active horizontalement de -c. Pour une ouverture fixe symétrique de 240 pixels dans les coordonnées nominales 256, masquer 8+c pixels à gauche et 8-c à droite; l'ouverture est [8,248). En SCREEN5 192 lignes, sprites mode2 16x16 non agrandis, 12 slots par bord non vide; 24 slots et 2 slots par ligne sauf c=-8 (12 et 1). Deux masques 212 lignes exigeraient 28 slots (non testé).

Fixture indépendante sans données de jeu : tests/framework/border_geometry.asm et .tcl, test_border_geometry.py. Fond vert, trois sprites rouges dont deux aux extrémités, fond de bord noir et masques opaques index12. Comparaison exacte sur 320x240 de 16 phases x 2 fréquences R9 x 3 modes (sans masque, sprites prioritaires, bitmap seul), 96 captures / 7372800 pixels RGB. Masque sprites : ouverture fixe 240x192, y compris au niveau des sprites. Bitmap : décor fixe mais 256 pixels rouges débordent par image. Deux exécutions conformes : C-BIOS_MSX2, puis helper partagé C-BIOS_MSX2_64K. Fixture binaire SHA256 7aec4e9212f0f971f2fc2e897fc4844752cd7912ffaea5058882ffaefbe28802. Les premières captures accélérées (throttle off) étaient obsolètes/noires; écartées. Throttle on, maxframeskip=0, capture après 0,10 s de temps émulé. Registres R18/R9 lus, CE=0 aux captures. Debug writes, donc aucune preuve de coût CPU/VDP, de synchronisation réelle des mises à jour ou de matériel physique. Le cas synthétique n'est pas saturé.

## Captures de jeu et admission

border_budget_route.tcl capture E736 (longueur publiée), SAT/SCT/patterns et registres au retour EC28 du renderer actif E760/E78E, injection de zone et des entrées au hook 1984, phase initiale C049=90. Trois routes : 0-walk (800 ticks, deux inversions, sauts), 1-shoot (800 ticks, tir périodique), 0-charge (180 ticks, sélection feu C045=0, charge et relâchement; 31 publications pose75). Les traces restent privées. La simulation 0-walk est identique à la qualification GNG10C (922400 octets SHA256 c13b9e55fd0008bac6c7cb930f2e58a2de5550beb26ee3f24d571d67bc27c1d4).

test_border_budget.py vérifie mode/192 lignes/R23=0/longueur SAT/terminateur/flags SCT, réutilise admitted de sprite_scanline.py (intégré main). Compare au témoin avec même ouverture centrale, seulement les lignes de sprites comportant au moins un pixel non vide et encre non nulle à l'intérieur de cette ouverture. Masques prioritaires optimistes toujours à jour, première limite 32 slots et seconde 8 par ligne. Pas de simulation de l'occlusion pixel entre acteurs, ni des lignes entre deux publications. Ce sont des pertes supplémentaires potentielles de lignes par slot, non des pixels distincts ou des images vidéo perdues. Aucune SAT modifiée dans la ROM.

| Route | Publications | Dépassement 32 | Dépassement 8/ligne | Affectées | Lignes supplémentaires | Un bord seul, affectées |
|---|---:|---:|---:|---:|---:|---:|
| 0-walk | 225 | 182 | 56 | 182 | 6684 | 42 |
| 1-shoot | 180 | 173 | 147 | 175 | 3823 | 118 |
| 0-charge | 114 | 77 | 7 | 77 | 2377 | 6 |
| Total | 519 | 432 | 210 | 434 | 12884 | 166 |

Dépassements 32 et 8 non disjoints. 5872 entrées actives vérifiées, 84 publications géométriquement compatibles avec les deux masques; pic 10 entrées/ligne en zone1, 190 lignes non vides centrales déjà potentiellement rejetées par le témoin. Un bord seul réserverait 12 slots et un par ligne, 851 lignes supplémentaires potentiellement perdues dans la même ouverture centrale; ne stabilise pas les deux bords. Toute estimation suppose une priorité masques suffisante et une mise à jour synchrone avec R18 (pas démontrée en jeu).

SHA256 captures SAT : 0-walk 1a9bac86a9f35313cedc5e4df22828b194375c4bfb8bcffcdea49a2e30fc07c2, 1-shoot 3722953e12911f260482cfd8b05bb67ce16c21f83d1423eff9837f0c9db1cf26, 0-charge ea68e8d21563c0a61f571111a91aef6107326ed4f44d3ecab8b2e660c3f32a55.

## Décision

Rejeter les masques matériels permanents dans GNG sous la stratégie actuelle : ils consomment trop de SAT, même en supprimant le bord de largeur nulle. Rejeter le bitmap seul comme solution complète (ne masque pas les sprites). Un masquage bitmap réversible avec clipping des sprites nécessiterait de préserver les bandes source et de ne pas contaminer HMMM/cache/overlays; une écriture complète des deux bandes à chaque publication touche 1536 à 1728 octets (nibbles adjacents à protéger), sans compter sauvegarde/restauration. Ce chiffre est une estimation de taille, pas un débit mesuré; une mise à jour différentielle peut être moins coûteuse. Une activation opportuniste des masques selon la SAT ne garantit pas une ouverture stable. Ne pas dégrader les sprites ou le HUD pour un effet de présentation. Aucun gain de fluidité perceptuel du jeu démontré.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, depuis racine :
```sh
python3 tests/framework/test_border_geometry.py
D=games/GhoulsNGhosts/msx2/tests
for run in 0-walk 1-shoot 0-charge; do
  ZONE=${run%-*} ROUTE=${run#*-} LOG="$EVIDENCE/$run" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$GNG10C" -romtype ASCII8 -script "$D/border_budget_route.tcl"
done
python3 "$D/test_border_budget.py" "$EVIDENCE/0-walk.sat" "$EVIDENCE/1-shoot.sat" "$EVIDENCE/0-charge.sat"
```
Le test de géométrie est indépendant et candidat à main; les adresses de capture et les mesures de charge GNG restent dans l'adaptateur. Prochaine priorité : investiguer une vraie baisse des sauts (fenêtres CE et synchro publication SAT) et la persistance des mutations lors des inversions/sorties de champ, plutôt que consommer le budget sprite. Les essais de bordures ne sont pas un prérequis à la suite du port.
