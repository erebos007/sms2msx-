# Lots de consolidation SMS2MSX

Consigner les écarts et les optimisations dès leur découverte. Rassembler les changements liés avant de compiler le candidat de validation. Livrer une ROM par lot, au profil demandé. Une compilation isolée convient à un changement seul ou bloquant. Associer chaque entrée à une preuve et à un critère de validation.

| État | Sujet | Preuve et critère |
|---|---|---|
| Validé | Appui bref sur un VBlank sans tick | À 30 ticks sur un affichage 60 Hz, la démo retient l’appui sur N jusqu’au prochain tick après relâchement. Le replay confirme une seule livraison de l’appui. |
| Validé | Lecture commune du bouton 2 | Penguin Land partage la lecture de N et du second bouton des deux ports. Les replays vérifient le titre, les codes et l’éditeur. |
| À mesurer | Marge du code fixe de Penguin Land | Le profil natif atteint $5EF8, proche du seuil de build à $5F00. Mesurer les gains d’une extraction de routines froides sur la carte de liaison, puis rejouer les parcours des écrans et de la manche 1. |
| À qualifier sur le prochain jeu | Cadence, graphique et son sur des actifs indépendants | Compiler le nouveau port depuis ses propres entrées, reproduire une scène SMS et comparer les événements, les ticks et la VRAM en MSX2. |

Référencer les commandes, les hashes et les résultats des lots livrés dans `NEXT_SESSION.md`.
