# Plan suivi et journal de vérification

## Point de départ

Travailler sur la seule v1.2 sans en-tête externe. Conserver la référence intacte, identifier les adresses par le couple banque et PC, séparer les observations des hypothèses et bloquer la production finale si le SHA-256 change. Le build lit les sources et ram.inc. Les tests de fidélité utilisent en plus le fichier original fourni séparément.

## Méthode et contrôles

1. **RAM.** Instrumenter les lectures et écritures Z80. Numéroter les 8 192 octets, attribuer un nom aux rôles démontrés, relever séparément les références directes et les plages partagées. L’index distingue les adresses des variables logiques. La portée des 280 adresses référencées directement est plus petite que celle des accès par pointeur.
2. **Personnage.** Modifier une seule entrée à la fois. Après relâchement de droite à la trame 300, le premier relevé de C306 en trame 700 vaut 147 contre 371 avec droite maintenue. Les relevés en 1984 peuvent être multiples par trame. Recouper avec les additions de 11B7 et 11DA. Tester l’accélération, les fronts d’appui et les 36 paires d’indices d’équipement et de variante.
3. **Entités et boss.** Observer 091A et lire le pointeur indexé dans la banque physique. Relever IX, le premier octet et la destination. Étendre l’essai en déposant une seule fois un numéro de zone en RAM à 4414, séparément pour chacune des 22 entrées. Le champ +11 diminue lors des contacts et déclenche des changements de phase. Ne pas attribuer arbitrairement un nom de personnage à chaque type.
4. **Décors et niveaux.** Remonter de 4841 aux décalages de terrain et de 4414 aux pointeurs. Extraire les fiches et les fenêtres de départ. Exécuter 4841 avec le mapper simulé sur 192 positions par zone. Les 4 224 propriétés concordent, substitutions initialement nulles. Le code confirme aussi la restauration de la banque.
5. **Graphismes.** Déduire le format depuis 07DF, scanner les débuts de blocs en exigeant une consommation exacte des charges avant la table de contrôle. Interdire à la descente récursive de désassembler ces blocs. Parmi les 114 blocs compatibles, 38 ont été vus dans les parcours ordinaires et 99 dans l’union des parcours ordinaires et contrôlés. Exécuter le décodeur du jeu sur les 114 blocs et comparer les octets transmis au port BE. Réimporter les indices exportés en reconstruisant les charges. Le résultat est identique. Un bloc compatible peut stocker autre chose que des graphismes.
6. **Musique et effets.** Extraire les tables, segmenter les intervalles et exécuter le pilote sur chaque identifiant. Comparer les 63 intervalles concaténés à la banque 02 et reproduire les VGM. Les trois parcours ordinaires fournissent également une capture PSG par trame.
7. **Finalisation.** Régénérer les sources dans un répertoire vide et comparer leurs fichiers, puis reconstruire la ROM, les index et les ressources. Exécuter 136 tests ciblés sur Z80, les sondages de terrain et les tests du décodeur. Modifier DI en EI dans une copie temporaire. Vérifier le rejet du build et l’absence de fichier de sortie. Comparer enfin les journaux obtenus sur la référence et sur la ROM assemblée.

## Reproduction

Les commandes figurent dans README.md. Le script tests/replay.sh compile la révision ebb3fe198834b655162aed6a58cba270ff3de508 de SMS Plus GX avec tests/trace.patch. Les trois parcours ordinaires font 6 000 trames chacun. Les 22 essais contrôlés font 1 200 trames chacun, avec droite et les boutons simulés. Le numéro de zone est injecté uniquement dans la RAM émulée lors du premier passage en 4414. Le fichier ROM reste intact. Ces essais ne reproduisent pas les conditions d’une progression naturelle jusqu’à chaque zone.

Les 25 journaux de la reconstruction ont été comparés individuellement à ceux de la référence. Les mesures sont reproductibles depuis une copie fraîche du cœur. Le marquage des sources distingue les 7 262 adresses normales et les 4 120 supplémentaires en contexte contrôlé. L’index de branchement conserve aussi le numéro du parcours. Les 6 363 autres instructions proposées reposent sur l’analyse statique. Les 224 560 octets hors instructions sont conservés comme données, dont 111 629 octets de blocs compressés.

## Limites d’interprétation

Une adresse inventoriée peut encore avoir un rôle inconnu. Les contrôles ne prouvent pas que chaque instruction proposée est du code, que tous les chemins des boss ont été joués ou que toutes les ressources utilisent le même format. Les points de départ sont rendus avant les modifications dynamiques. Une restitution intégrale des symboles et commentaires du développement d’origine ne peut pas être déduite des octets seuls. Les livrables couvrent les étapes 1 à 7. Le plugin reste inchangé.
