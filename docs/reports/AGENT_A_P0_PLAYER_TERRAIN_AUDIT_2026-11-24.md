# A001 — audit indépendant terrain joueur, 2026-11-24

- **OWNER** Agent A
- **STATUS** HOLD — déplacement et atterrissage reproduits, parité du saut et fidélité SMS ouvertes
- **BASE_SHA** main 823e70fd76f7ba04e64a833aadb02da8f3522759
- **HEAD_SHA testé** ROMs tracées fournies pour 4f625db46f1bf71a5077cc8ec38fe801eeb6a87b
- **DEPENDENCIES** archive 31013ee8b9adc5a432afb224e5ab2c17e1b58d0c, SHA-256 1e835857773a9ad851f2a520ec29ef26dfbc8200df5ee30092532171bab69bd1. CRC et 42 entrées du manifeste vérifiés. Les trois blobs DevLab correspondent aux SHA Git attendus, mais le SHA-256 concaténé f5521f0d277cc5f5dad456d6143d23d6b9aae97a6d7372a2c5d005e6a841c75b diverge de celui du README. Le paquet contient les sources z88dk. Seul le binaire openMSX a été utilisé.
- **TESTS_EXECUTED** openMSX 22.0, C-BIOS MSX2 local ramené à 64 Kio, ROM tracée et script clavier normaux fournis, deux runs séquentiels par mapper. 650 échantillons/run, traces identiques entre répétitions du même mapper. Les deux démarrent en (128,64), atteignent X=16 en maintenant gauche et terminent au sol en (48,64). Y min échantillonné ASCII8=19, ASCII16=13, contre 7 annoncé pour les deux dans le rapport C-BIOS. Même résultat local initial avec C-BIOS 512 Kio. Caméra à 0 pendant le replay. Ces observations ne suffisent pas à conclure à un défaut de physique propre au mapper.
- **EVIDENCE** SHA-256 traces ASCII8 73c021566a6d21843ba94a89099d6cc85790e51916a9146fe73adff684fde063, ASCII16 5d1952ab47a79adaf22a33616dd82ec4f68a50575d5d3f76dad1f816ba0ad36b. Capture finale commune 603a182cf765479c7bcaf2d9a42a29fee405f770005d4678ebc79e0de0f5d32a. Aucun rebuild, replay ancienne ROM, Sony ni comparaison SMS exécutés.
- **NEXT_ACTION** verrouiller les entrées et la collecte sur les ticks gameplay pour isoler la première divergence, puis reproduire ancienne ROM et descente avec comparaison SMS. H32 reste en attente du P0.
- **LAST_UPDATE_UTC** 2026-11-24 22:22 UTC
