# Lots de consolidation SMS2MSX

Consigner les écarts et les optimisations dès leur découverte. Rassembler les changements liés avant de compiler le candidat de validation. Livrer une ROM par lot, au profil demandé. Une compilation isolée convient à un changement seul ou bloquant. Associer chaque entrée à une preuve et à un critère de validation.

| État | Sujet | Preuve et critère |
|---|---|---|
| Validé | Appui bref sur un VBlank sans tick | À 30 ticks sur un affichage 60 Hz, la démo retient l’appui sur N jusqu’au prochain tick après relâchement. Le replay confirme une seule livraison de l’appui. |
| Validé | Lecture commune du bouton 2 | Penguin Land partage la lecture de N et du second bouton des deux ports. Les replays vérifient le titre, les codes et l’éditeur. |
| Validé | Marge du code fixe de Penguin Land | Initialisation vidéo déplacée en banque 4. La fin du code fixe passe de $5EF8 à $5E38, soit 192 octets récupérés. Replays de la manche 1 et de la finale validés. |
| Validé | Chargement des bitmaps compressés | Le packer hôte et le décodeur V9938 partagés ont été vérifiés dans la démo autonome, sur deux adresses VRAM qui diffèrent par le bit 16. |
| À qualifier sur le prochain jeu | Cadence, graphique et son sur des actifs indépendants | Compiler le nouveau port depuis ses propres entrées, reproduire une scène SMS et comparer les événements, les ticks et la VRAM en MSX2. |

Référencer les commandes, les hashes et les résultats des lots livrés dans `NEXT_SESSION.md`.
