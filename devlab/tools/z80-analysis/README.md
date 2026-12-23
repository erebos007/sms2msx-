# SMS2MSX — qualification statique/dynamique Z80 v1

Outil générique, sans code ni données de jeu tiers. Le fixture synthétique teste un changement de banque Sega et les deux chemins d'un branchement conditionnel ; les résultats ne qualifient aucun jeu commercial.

## Rejouer

```sh
./run.sh /path/DevEnv-v1.1 /path/ghidra_12.2_PUBLIC /path/jdk25 /path/rea-local /path/new-output
```

Le dernier dossier doit être inexistant. Dépendances : Python 3, z88dk-z80asm, Gearsystem MCP 3.9.25, Ghidra 12.2, JDK 25, REA 7.2.0. Pas de Git, réseau, ni CI.

## Contrat

`analyze.py` prend une ROM headerless et un mapping explicite des trois fenêtres 16 KiB, avec les 1 024 premiers octets fixes. `ExportBank.java` ne présume pas que tout le ROM contient du code. Les entrées sont explicites ; le désassemblage et le pseudo-C sont conservés séparément. Chaque instruction est relue depuis les offsets physiques et comparée aux octets originaux. Les références aux registres du mapper sont signalées ; les références ROM ne valent que pour la vue statique sélectionnée. `compare.py` associe la trace CPU Gearsystem à la clé (banque,PC), pas au PC seul. La comparaison échoue pour toute instruction non couverte ou divergente. Les fronts dynamiques et les événements mapper sont conservés.

## Résultat

- SHA-256 du fixture : 23f462beb861d14edcc17ee3d08d7ae92e91ec9b58fd55ee1059885597b86197.
- 25 + 19 lignes d'instructions statiques, correspondant à 27 identités physiques/logiques uniques exécutées dans la trace.
- 40 événements CPU rapprochés, 0 non couverts, 0 divergences, 2 événements mapper.
- RAM C010-C012 : 22 33 44, attendu et observé.
- Mutation de la trace (3E 44 → 3E 45) rejetée : exactement 1 divergence.
- REA importe les 5 exports et vérifie leurs empreintes ; 0 relations sémantiques. Ne pas attribuer à REA le raisonnement réalisé par Ghidra, les scripts ou l'analyste.

## Limites

Les adresses indirectes, les changements de mapper sur plusieurs instructions, la RAM cartouche, les mappers autres que Sega, les instructions traversant une frontière de fenêtre, les interruptions et les appels interbancaires non exécutés nécessitent des tests supplémentaires. Les références RAM indirectes ne sont pas exhaustives. Une trace prouve l'exécution d'un chemin, pas son exhaustivité. Pas de ROM ou d'assets de jeu tiers inclus. Aucun commit GitHub, aucune CI.
