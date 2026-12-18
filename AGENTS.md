# SMS2MSX — Instructions de travail

La directive du propriétaire du 7 décembre 2026 confie à Codex local le développement, l’intégration, les tests et la documentation. Les anciennes affectations A/B/C sont historiques. Conserver et exploiter leurs branches, rapports et preuves techniques. Suivre l’ordre de reprise dans NEXT_SESSION.md, puis les rapports et sources pertinents au chantier.

Travailler sur codex/local-continuation, issue de main. Utiliser des commits atomiques. Préserver les branches historiques et intégrer uniquement les changements relus et justifiés. Toute publication significative et toute fusion distante nécessitent l’autorisation du propriétaire. Ne déclencher aucune GitHub Action, directement ou indirectement. Ne jamais modifier l’historique à distance de manière destructive.

Consulter les sources techniques originales avant les travaux qui en dépendent. Conserver les dépendances d’ordre logique observables, les états, les effets de bord sur le jeu, les constantes et les calculs signés, modulaires ou à virgule fixe. Documenter les correspondances et vérifier les résultats sous émulateur. Réutiliser et améliorer les interfaces WORLD/SCREEN/PNT, le scheduler VDP, le banking et les outils d’assets selon les besoins du portage. Choisir les modes et techniques de rendu adaptés au V9938, à la VRAM et au mapper de la cible demandée.

Réutiliser le DevLab installé. Vérifier les six variantes historiques, les marges du code fixe et des banques, les restaurations de banques et le budget VBlank selon le changement. Distinguer analyse statique, tests hôtes, replays injectés, replays naturels, comparaison SMS/MSX2 et validation physique. Rejouer T01–T08 lorsqu’une modification ou un incident le justifie. Poursuivre les travaux indépendants si une validation est bloquée.

Conserver localement les ressources privées, ROM SMS originales, BIOS, dumps et sources privées. Exclure ces fichiers, les outils installés et les sorties locales de Git. Aux jalons, consigner le commit source, les paramètres, commandes et résultats, les limites et les preuves dans NEXT_SESSION.md et les rapports concernés. Pour chaque lot de ROM, conserver les deux mappers, les SHA-256, maps, symboles et captures pertinentes.

## Portage à partir du code source SMS

Pour tout comportement, partir de la routine Z80 SMS originale, de ses tables et de ses transitions d’état. Tracer les appels et les cas limites avant de porter la logique. Adapter les représentations et les accès matériels pour le MSX2. Comparer les résultats et la cadence avec la version SMS, puis optimiser les points mesurés. Consigner les écarts et les cas encore ouverts dans le dépôt. La méthode réutilisable est décrite dans docs/FRAMEWORK_ARCHITECTURE.md.

Précision du propriétaire du 18 décembre 2026. L'ASM Z80 SMS fait foi pour la logique de jeu, les comportements, les collisions et leur cadence. Les choix dictés par l'architecture SMS peuvent être entièrement repensés pour le MSX2. Réévaluer notamment le renderer, le stockage, les accès VRAM, les transferts, l'ordonnancement et les modes VDP, à partir de mesures sur le matériel cible et des résultats observables dans le jeu. Une modification des règles ou comportements exige l'accord explicite du propriétaire.

Noter les bugs et optimisations à mesure dans `docs/FRAMEWORK_LOTS.md`. Regrouper les changements liés en un build de validation et une release ROM selon le profil demandé. Un build isolé se justifie pour un changement seul ou bloquant pour la suite. Limiter les lectures et sorties aux éléments utiles à la décision.
