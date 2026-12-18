# Frontiere logique / machine (Ninja Gaiden)

Principe fixe par le porteur : le code ASM Z80 d'origine fait foi pour la **logique** (comportements, collisions, ennemis, minuteries, hasard, regles de defilement), pas pour son **rapport a l'architecture SMS** (VDP, E/S, synchronisation, limites materielles). La couche machine peut etre remplacee librement tant que les sorties de la logique restent respectees.

## Audit des sources SMS (banque00..15)
- Lectures de la VRAM par la logique : 5 `in a,(PORT_VDP_DATA)` en banque00, toutes pour lire la table de noms (collisions). Satisfaites par la copie en RAM `NAMES`.
- Registre d'etat VDP : `ram_VDPStatus` est ecrit par `VBlank_Handler` mais jamais relu. Aucune dependance aux drapeaux de collision ou de depassement de sprites. Seules lectures du statut : attentes de VBlank et la detection PAL/NTSC de banque15 (`b15_loc_BB4E`, boucle de 2 710 tours, resultat dans `ram_DFF1`).
- Sprites : la logique ecrit la table en RAM ($C300 : 64 Y, puis 64 couples X/tuile). `SAT_Upload` envoie cette table en inversant l'ordre une image sur deux (rotation anti-scintillement liee a la limite de 8 sprites par ligne du VDP SMS) : specifique a la machine.
- Table de noms et motifs : la logique prepare un tampon en RAM ($C400, 22x32 cases) et les motifs ; `VRAM_NameTable_Update`, `VRAM_Copy`, `Palette_Upload` les envoient. Sorties pures.
- Synchronisation : la logique tourne en pas de VBlank (`Wait_VBlank` / `ram_FrameWait`). La cadence (50 Hz sur la version EU) fait partie du comportement : les durees d'actions en dependent.
- Entrees : manettes (`PORT_IO_A/B`), son (PSG, appel du pilote en banque 7 a chaque VBlank).

## Ce qui est sacre
Mise a jour des objets, collisions (lecture de la table de noms), apparitions/disparitions, minuteries, hasard, declencheurs de defilement, cadence de simulation, valeurs de `ram_*` qui decrivent l'etat du jeu.

## Ce qui est libre
Envoi des tables au VDP, ordre et rythme de presentation, format des motifs et palettes, defilement materiel ou logiciel, rotation des sprites, sprites materiels ou logiciels, emulation de ports. Les routines natives deja ecrites (`nt_blit`, `nm20`, `sh_try`) sont de ce type.

## Preuve de non-regression visee
Traces de sorties logiques par tick (defilement, table de sprites, empreinte de la table de noms, position et etat de Ryu) comparees entre la reference SMS (Gearsystem) et la ROM MSX2, entrees identiques. Une divergence de trace designe un bug de logique ; une difference de rendu seule n'en est pas un.
