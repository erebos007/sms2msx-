# SMS2MSX — Contrat de présentation de sprites et variantes de palette

Statut : recette de réutilisation qualifiée partiellement par Ghouls'n Ghosts GNG07B/08A/08B, non encore promue en API commune. Ne pas importer les adresses RAM, identifiants de pose ni politiques de palette GNG dans le cœur. Le [contrat d'entrée](FRAMEWORK_INPUTS.md) reste l'autorité du runtime général.

## Entrées du pipeline hors ligne

- Source SMS : pixels indexés, ancres signées, coordonnées des cellules, ordre SAT, palette CRAM et événements de changement de palette. Index 0 transparent; toute autre valeur possède une couverture, y compris le noir. L'alpha des PNG et les indices source restent distincts de la quantification RGB.
- Cible : palette réellement programmée dans le V9938, réservations d'encres partagées avec le décor et les autres sprites, format SCREEN5, budgets SAT/SCT et ROM. Ne pas supposer que la palette d'une planche PNG est identique à la palette active. Utiliser une conversion perceptuelle et comparer les sorties après réduction.
- Adapter la sortie bitmap 4bpp du convertisseur fourni par le porteur aux motifs 1 bit et couleurs par ligne de Sprite Mode 2. Les données privées restent hors Git. Les hashes et la version de l'outil doivent permettre de reproduire le build.

## Contrat de composition

1. La couverture source est une donnée indépendante des couleurs converties. Ne jamais utiliser un résultat de quantification pour décider qu'un pixel SMS opaque devient transparent. Utiliser une encre non nulle programmée en noir si nécessaire. Pour le V9938, contrôler aussi EC/CC/IC et R8.TP, priorités et Y wrap.
2. Distinguer identité d'acteur, nombre de cellules d'origine et nombre de couches cibles. Les indices de motifs sont des ressources graphiques, pas une preuve d'appartenance. GNG08A a restauré des cellules d'effet 20/22 supprimées à tort en consommant uniquement le préfixe du descripteur d'origine. Le préfixe et les clips restent spécifiques au jeu; une future abstraction peut accepter une plage de cellules ou des identifiants de propriétaire explicites.
3. Distinguer identité de pose et clé de présentation : (pose, orientation, variante de palette, domaine de ressources). Pour une animation de palette localisée, précalculer des records alternatifs et sélectionner à partir de l'état source observé; ne pas muter la palette globale si cela modifie d'autres objets. Si un record utilise des indices source live, rafraîchir uniquement la SCT lorsque le motif reste identique; voir `src/backend/msx2/sprite_ink_live.inc`. Le cache doit refléter l'état publié, être invalidé lors des changements de mode/domaine ou écrasements VRAM. Pas d'identifiants de variante imposés au framework.
4. Contraintes V9938 : au plus 32 entrées SAT et 8 sprites mode 2 par scanline. Compter les sprites géométriquement même si certaines lignes sont vides; la vérification physique reste nécessaire. Évaluer la saturation avec plusieurs acteurs et effets. Ne pas annoncer une amélioration graphique si elle provoque disparition d'autres acteurs.
5. Le renderer ne change ni physique ni transitions source. Les changements de cadence sont mesurés séparément de la logique et du PSG.

## Implémentation de référence et procédure

GNG, branche de développement, `games/GhoulsNGhosts/msx2/` :
- `arthur_rgb.py` : adaptation du convertisseur privé, couverture et ajustement hors ligne; `wide.py` : packing et répertoire banked; `sprites16.asm` : émission SAT/SCT, récupération des cellules indépendantes; `charge_pose.asm` : sélection de la variante en lisant l'état source sans modifier le gameplay.
- Format GNG (exemple, non ABI framework) : entrée 4 octets banque ASCII8, adresse little-endian, nombre de cellules source; record : premier motif SMS, nombre de slots MSX, 2 octets d'ancre relative par slot, 32 octets de motifs par slot (16 gauche puis 16 droite), 16 octets SCT par slot. L'appelant valide les limites bancaires, la transparence et les références.
- `tests/test_arthur_opacity.py`, `tests/test_arthur_opacity_vdp.py`, `tests/test_spell_renderer.py` : tests synthétiques du vrai worker et pixels affichés; `tests/test_spell_effect_cells.py`, `tests/test_charge_reference.py`, `tests/test_charge_flash.py`, `tests/test_charge_flash_assets.py` : replays avec ROM locale autorisée et contrôles de contenu. Comparer les échecs au témoin, garder les entrées/sources/ROMs/observations privées dans les archives locales.

## Capitalisation scrolling / VDP

Voir [GNG-10-SCROLL-R18-RESEARCH](../games/GhoulsNGhosts/GNG-10-SCROLL-R18-RESEARCH.md). Le scheduler partagé doit distinguer état demandé, état publié, CE, propriétaires CPU/VDP, page affichée et page préparée. R18/CE doit être qualifié sur V9938 physique avant validation générale. La technique de stabilisation des bordures doit être A/B et mesurer le coût SAT. Ne pas sacrifier la logique, la cadence audio ou les sprites. Ces travaux sont des candidats framework, pas des fonctionnalités déjà intégrées.

## Critères de promotion

Un second adaptateur réel ou une fixture indépendante sans données GNG doit démontrer l'intérêt du contrat générique. Extraire seulement les primitives indépendantes du jeu, paramétrer les allocations de banque et les palettes; couvrir clipping, cache, changement de mode, saturation, PAL/NTSC et machine réelle. Conserver les anciens replays en non-régression. Référencer les commandes, traces et hashes dans les rapports de lot.

## Compaction de cellules et admission SAT — GNG08C

La conversion SMS 8x16 vers MSX2 16x16 ne nécessite pas systématiquement une entrée SAT par cellule. Fusionner deux cellules adjacentes uniquement lorsque la ligne de couleur commune préserve tous les pixels opaques **et** transparents. Pour des masques live, vérifier les encres sur les lignes non vides avant de fusionner; une différence d'encre sur une ligne vide est sans effet. Préserver la priorité, les positions, le clipping et les flags SCT. Un refus retourne au chemin standard. Le helper GNG est spécifique au couple 32/30, C041=0 et aux corridors: ce n'est pas une API commune. `lance_pair.asm` et `lance_compat.asm` montrent le contrat, avec sept tests synthétiques du vrai worker.

`tests/framework/sprite_scanline.py` est une primitive hôte indépendante du jeu pour estimer les huit entrées admises par scanline, en comptant les lignes géométriques même si leur masque est vide. Elle ne modélise ni l'occlusion pixel, ni EC/CC, ni toutes les conditions matérielles. Utiliser une liste SAT arrêtée au terminateur, vérifier mode/taille/magnification et hauteur active. Capturer la SAT/SCT/patterns au retour exact du renderer, et filtrer le breakpoint par banque réellement mappée; un PC seul ne suffit pas en MegaROM. Comparer les publications à source SAT identique avant d'interpréter les écarts de cadence. GNG08C: 336 -> 228 lignes potentiellement rejetées pour 172 cellules, aucun changement de masque/encre. La validation visuelle et physique reste à faire. Voir [rapport GNG08C](../games/GhoulsNGhosts/GNG-08C-VALIDATION.md).

## Intégration progressive dans main — décision propriétaire du 17 décembre 2026

Dès que la généralisation d'une brique est démontrée, intégrer cette brique dans main sans attendre la fin du portage GNG. Préparer un lot autonome basé sur le HEAD courant de main, avec code indépendant du jeu, tests reproductibles (dont fixture indépendante ou second adaptateur), documentation d'usage, limites et preuves de non-régression des consommateurs concernés. Suivre la revue ciblée et la coordination prévues par AGENT_GOVERNANCE.md; l'autorisation propriétaire porte sur les lots ainsi qualifiés, pas sur la fusion globale de la branche GNG ni sur le déclenchement d'Actions. Vérifier le HEAD et les blobs après intégration. Les données privées et les adaptations GNG restent dans leur périmètre.

État initial : sprite_scanline.py est un candidat hôte générique déjà utilisé dans le rejeu GNG08C, mais sans qualification indépendante documentée; le contrat de composition, la compaction runtime et le scrolling restent à qualifier selon leurs propres critères. Prioriser un test autonome du modèle SAT (ordre, limite, Y wrap, hauteur active, masques vides) avant sa promotion. Ne pas imposer des tests sur matériel réel à une primitive hôte purement analytique si elle est explicitement documentée comme modèle conservateur; les garanties de comportement matériel requièrent une qualification physique distincte.

## Admission adaptative bitmap/SAT — GNG09A

En présence d'overlays temporaires et d'une copie de décor asynchrone, considérer la durée de vie de l'overlay comme une contrainte de présentation. Le modèle d'admission peut réserver une borne conservative du nombre de slots et de l'occupation par ligne de l'acteur principal (maximum sur ses variantes), puis compter tous les autres sprites avant de choisir le chemin matériel. En cas d'incertitude conserver la politique précédente; ne pas évincer arbitrairement un acteur. Le groupement de lignes réduit le coût du comptage avec un surcoût conservateur. L'exclusion des éléments HUD exige un contrat exact avec le filtre. Démonstration partielle GNG09A : 46 publications admises, 46 cellules contrôlées, aucun dépassement géométrique et simulation échantillonnée identique; l'indicateur d'effacement temporaire baisse de 325 à 258, sans preuve équivalente de gain perceptuel. Voir [rapport](../games/GhoulsNGhosts/GNG-09A-VALIDATION.md). L'algorithme runtime, l'allocation de scratch et les adresses restent propres au jeu, à qualifier indépendamment avant intégration commune.
