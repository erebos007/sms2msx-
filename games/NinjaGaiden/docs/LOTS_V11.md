# Lot v11 : prototype 1 de defilement materiel (R#18)

Base : v10 (`c79ceab`). Sources lues : Grauw, *Scrolling on MSX* ; openMSX, *V9938 VRAM timings* (parties I et II).

## Ce que disent les sources
- V9938 : pas de defilement horizontal materiel (R#26/R#27 = V9958). R#23 = vertical, pixel par pixel. R#18 = ajustement de l'affichage, 16 pas d'un pixel (H = 1..7 : vers la gauche, H = 8..15 : vers la droite). Les bords suivent le registre et "flippent".
- R#18 ne doit pas changer pendant une commande de copie (corruption de VRAM).
- Methode de Grauw : copier 1/16 de l'ecran par pas d'un pixel vers une page alternee, basculer la page tous les 16 pixels, masquer les bords avec des sprites. 50 images/s, mais temps pour un seul sprite logiciel ; recommandee pour une image simple, du 25/30 images/s ou une zone plus petite que 256x212.
- Commandes VDP : debit fixe par les creneaux d'acces a la VRAM : 154 par ligne ecran coupe, 88 sprites coupes (cas du moteur : R#8 = $0A), 31 sprites actifs. Activer les sprites materiels divise donc par environ 3 le debit des copies.

## Prototype 1 : rattrapage du defilement par R#18
Le moteur ne presente que toutes les ~8 images. Entre deux presentations, `adj_core` decale l'affichage de l'ecart entre le defilement SMS courant ($F018) et celui de la page visible (DISPX, fixe a la bascule), de -8 a +7 pixels. Ecart > 24 pixels (changement de scene) : pas de rattrapage.
- Appele a chaque IRQ (entree de bascule A003) et a chaque dispatch du moteur (A01B), uniquement quand `vdp_busy` indique le repos.
- Arithmetique verifiee par interpreteur Z80 contre une reference Python (4 000 cas, 0 ecart). Aucune ecriture si H est inchange ou si le VDP est occupe.
- Emulateur local : 743-750 ticks sur 900 images (v10 : 749), R#18 suit le defilement dans le bon sens (SMS_SX decroit -> H = 2, 4, 6, 7...). Le VDP n'y est pas modelise : l'effet visuel ne se juge que sous openMSX.

## Limites connues de ce prototype
- La page entiere se decale, y compris la zone du HUD (R0 bit 6 = lignes du haut fixes) et les sprites : jitter de 0 a 7 pixels par periode de presentation.
- Portee de 8 pixels vers la gauche : a 1,5 pixel/image, le rattrapage sature apres ~5 images ; le decor se fige ensuite jusqu'a la prochaine presentation.
- Les bords prennent la couleur R#7 (noir en general), sans masque par sprites.
- Les sprites (Ryu, ennemis) restent a ~6 images/s : ce prototype ne les traite pas.

## Evaluation prevue (CI openMSX)
Le rapport du run contient `valeurs_R18` (histogramme de R#18 par image). L'analyse des captures donne le nombre de paires "uniformes" et "en arriere" : une valeur "en arriere" non nulle signalerait un sens de rattrapage errone.
