# Z80-RE-01 — qualification locale, 20 décembre 2026

Le lot est indépendant des jeux du dépôt. Tests exécutés puis répétés depuis une extraction neuve de l'archive de livraison.

- Ghidra 12.2 / Temurin 25.0.5.1+2, REA 7.2.0, Node 24.24.0, DevEnv-v1.1 (z88dk-z80asm et Gearsystem 3.9.25).
- `run.sh` : PASS, 40 événements CPU rapprochés, 27 identités uniques, zéro divergence, zéro instruction non couverte, deux événements mapper.
- RAM C010–C012 : 22 33 44 (attendu = observé).
- Contrôle négatif (3E 44 → 3E 45 sur la trace) : rejet pour exactement une divergence.
- REA : inventaire des cinq fichiers, empreintes calculées, zéro relation sémantique.
- Fixture headerless 64 Kio SHA-256 : 23f462beb861d14edcc17ee3d08d7ae92e91ec9b58fd55ee1059885597b86197.
- Archive de qualification livrée au propriétaire SHA-256 : 7562a48d2b3f8ab0e120f7a7f5413c844bc27ccf6457ab2ff7c374b774b3fc1a.
- Les traces et exports générés, les exécutables installés et les images ROM restent hors Git ; ils sont reproductibles par la commande documentée dans README.md.

Aucune modification de moteur de jeu. Aucun résultat de qualification d'un jeu commercial. Aucun workflow CI requis pour ce lot.
