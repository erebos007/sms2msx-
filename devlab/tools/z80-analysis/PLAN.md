# Qualification d'un export Z80 bank-aware
Périmètre : fixture SMS originale de test, aucune ROM commerciale ni donnée graphique.
Hypothèse : une vue de trois banques 16 Kio explicites suffit à distinguer deux routines au même PC. Les écritures du mapper rendent les références statiques conditionnelles ; jamais prétendre résoudre un changement de banque par simple analyse des octets.
1. Compiler un fixture indépendant avec z88dk-z80asm.
2. Importer deux vues dans Ghidra, exporter instructions, références, pseudo-C, offsets physiques.
3. Vérifier les octets contre l'entrée et séparer les deux identités.
4. Exécuter le fixture sous Gearsystem ; vérifier les signatures RAM des deux chemins.
5. Tester l'import REA du résultat, conserver la limite sémantique.
