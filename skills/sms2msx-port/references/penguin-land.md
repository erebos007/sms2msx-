# Retour d’expérience Penguin Land

## Chemin suivi

Le pilote a commencé par établir une référence SMS et porter une tranche jouable. L’analyse s’est ensuite concentrée sur les transitions et collisions observables, la représentation des coordonnées, le flux graphique et le coût de chaque étape. Les chemins critiques du runtime ont été repris en Z80. Les essais SCREEN 4 et SCREEN 5 blit ont permis de comparer des sorties vidéo à partir d’un même besoin de jeu. Le profil de livraison courant est SCREEN 5 blit. Les recettes SCREEN 4 ont leur propre validation dans le DevLab.

Les correctifs ont ensuite couvert les acteurs, les collisions et les cas limites, puis la musique, les bruitages, les animations, les écrans, la progression et l’éditeur. Les tests de parcours se font par commandes clavier à partir du titre. Le mode de développement aide à explorer. Il ne valide ni une trajectoire normale, ni une campagne complète.

## Cas à rejouer avant de généraliser

- **Rocher dupliqué, manche 30.** Sur SMS, `SlideBlock_Init` programme l’effacement à $1898 et $08E5 l’applique dans le même tick. Le port l’appliquait un tick plus tard. Le test isolé a observé deux objets actifs pour la même case avant correction et un après. Retenir la responsabilité de la case d’origine et tester ensemble la file d’acteurs et la mutation du terrain. Voir le commit `b4b8209`.
- **Puits de droite, manche 2.** Dans le replay MSX2, l’œuf touche le support à Y écran=149 et le repère vaut 128. `Egg_Fall` en $16E3–$16EB teste repère + 8. La casse observée concorde avec ce test. Conserver ce cas comme preuve ciblée. Le replay normal reste partiel à Y monde=384 et la manche 50 a seulement été entamée.
- **Cadence et musique.** Un gain de temps CPU en médiane ne garantit pas une nouvelle image. Comparer plusieurs secondes avec des entrées équivalentes. L’ajustement de cadence du pilote se mesure aux positions et au compteur Time. La musique doit rester indépendante du saut d’images.
- **Gangow tronqué et écrans corrompus.** La limite de sprites par ligne impose des décisions de visibilité au niveau des groupes. Un écart entre les 192 lignes chargées et la hauteur VDP active peut laisser visibles des pixels obsolètes. Les captures SMS/MSX2 et les lectures VRAM servent à distinguer données, conversion et composition.
- **Déblocage temporaire.** Les tests ont contrôlé l’entrée en manche 50, une empreinte SRAM identique et le retour à 30 manches après redémarrage. Le code a été ajouté sur autorisation explicite. Voir `b924e1b`.

## Entrées dans le dépôt

- `docs/FRAMEWORK_ARCHITECTURE.md` décrit les frontières et les correspondances SMS.
- `docs/reports/SCREEN4_G3_OUTI8_DEFAULT_2026-11-21.md` décrit les mesures émulateur pour les rafales G3 et leur repli.
- `tests/openmsx/verify_penguinland_egg_fall.py` et `verify_penguinland_block_contacts.py` illustrent les vérifications ciblées.
- `NEXT_SESSION.md` conserve les identifiants de ROM, les commandes de build et les traces locales. Les ressources et captures privées restent locales.
