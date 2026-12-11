# Portage SMS2MSX avec un agent IA

Ce guide complète le [tutoriel](TUTORIEL_PORTAGE.md). Installer ou ouvrir le [skill du dépôt](../skills/sms2msx-port/SKILL.md). Dans un environnement Codex, installer le dossier complet du skill sous le répertoire personnel des skills si la découverte automatique est souhaitée. Garder les références avec le skill.

## Demande de départ à copier

> Porte mon jeu original SMS vers MSX2 avec SMS2MSX. Les sources sont dans [chemin]. La commande SMS est [commande]. La référence locale est [ROM ou instruction de build]. Les assets sont [dans les sources / déjà extraits dans ce dossier]. La cible souhaitée est [MSX2 V9938, mapper, taille, PAL/NTSC si imposés]. Commence par [scène et résultat attendu], vérifie au clavier dans openMSX, puis avance par lots. Conserve les règles de l’ASM SMS et demande mon accord pour toute modification de comportement. Laisse les entrées privées et les sorties locales hors Git.

## Parcours d’exécution

1. Consulter `AGENTS.md`, `docs/FRAMEWORK_INPUTS.md` et seulement les entrées pertinentes de `NEXT_SESSION.md`. Identifier les versions, les répertoires et les dépendances. Lancer `make framework-check` sur un nouveau DevLab. Garder une preuve séparée pour un outil qui manque ou un test qui échoue.
2. Inventorier une fois les sources, les includes, les binaires et les actifs. Identifier les callbacks à brancher et les routines SMS correspondant à la scène. Résumer les lacunes qui bloquent réellement la comparaison. Continuer les travaux indépendants pendant une clarification.
3. Construire le premier lot en ASM Z80. Isoler l’adaptateur dans `games/<jeu>/` et les sources privées en dehors de Git. Conserver les liens routine source → routine portée → test. Utiliser l’analyse statique et les sondes ciblées pour isoler les divergences, puis vérifier par un replay utilisateur.
4. Maintenir une matrice des niveaux et systèmes, avec prévu, implémenté et testé. Après la scène initiale, étendre les replays au jeu entier et aux transitions. Inclure les manettes, l’audio et la persistance selon le périmètre. Mesurer avant chaque optimisation substantielle et garder une référence comparable.
5. Grouper les écarts et optimisations dans `docs/FRAMEWORK_LOTS.md`. Produire une ROM par lot et consigner le statut dans `NEXT_SESSION.md`. Un build isolé est utile pour un changement seul ou bloquant. Les commandes de build et de replay doivent tourner depuis la racine du dépôt ou expliciter un autre répertoire.

## Fiche de validation à remplir par lot

| Champ | Contenu |
|---|---|
| Référence | Identité de la ROM SMS ou du build, hash, région, labels et banques. |
| Adaptation | Points d’entrée et fichiers, décisions de représentation, justification des écarts autorisés. |
| Cible | Profil MSX2, mode vidéo, cadence, mapper, taille, commit et SHA-256. |
| Preuve | Commande, entrée utilisateur, résultat attendu et observé. Préciser s’il s’agit d’analyse, de sonde injectée, de replay naturel ou d’essai physique. |
| Coût | Ticks, présentations, temps, dépassements ou marge des banques selon le changement. |
| Reste ouvert | Scènes, comportements ou profils encore non vérifiés avec le blocage concret. |

Les preuves appartiennent au build mesuré. Indiquer clairement lorsqu’une scène est un prototype. Limiter les sorties d’outils aux traces qui expliquent une décision. Respecter l’autorisation requise par `AGENTS.md` avant toute publication.
