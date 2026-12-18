# Protocole SMS Z80

Le script sms.py accepte un fichier de trace ordinaire puis un second fichier d’essais contrôlés. Les deux utilisent une ligne par paire décalage fichier et PC en hexadécimal, sans en-tête. Pour décrire seulement des essais contrôlés, fournir un fichier ordinaire vide. Une adresse commune est classée ordinaire.

```sh
python3 scripts/sms.py extract original.sms projet normal.txt controle.txt
python3 scripts/sms.py build projet sortie.sms
python3 scripts/lab.py validate original.sms projet
```

1. **RAM.** Inspecter ram.csv et coverage.csv. Les 8 192 lignes de RAM couvrent C000–DFFF avec des noms neutres. Les références directes entre parenthèses excluent les accès via pointeurs et les miroirs. Compléter avec les lectures et écritures du cœur émulé. Dans les sources, * indique une visite ordinaire, ~ une visite contrôlée seule et ? une proposition statique. Les colonnes normales et controlees comptent les instructions décodées. La dernière colonne recense le nombre de points observés restés indécodables.
2. **Personnage.** Modifier une entrée à la fois sur deux parcours synchronisés. Remonter des ports aux copies RAM, fronts montants, champs IX, vitesses et animations. Confirmer les fractions par un test de propagation de retenue.
3. **Entités.** Journaliser le registre d’index, le type, l’état, la banque et la cible des sauts indirects. Tester les contacts sur une grille incluant les bords. Une entrée forcée en RAM doit rester dans une exécution distincte. Conserver le numéro de trame et la valeur injectée.
4. **Décor.** Reconstituer la table de zones, les pointeurs et les transformations de coordonnées. Vérifier les propriétés aux mêmes coordonnées avec la routine originale. Distinguer une fenêtre initiale et une carte complète. Les scripts ne déduisent pas automatiquement les conventions de niveau d’un jeu inconnu.
5. **Graphismes.** Confirmer le format en examinant le décodeur Z80 avant d’utiliser blocks.py. Ce profil particulier exige trois mots little-endian, signature 1, nombre de blocs de 32 octets entre 1 et 512, décalage de la table des modes. Deux bits par unité, poids faibles d’abord. Les modes sont zéro, brut, masque de présence sur 32 bits et masque avec XOR cumulatif par pas de deux dans chaque moitié de 16 octets. Vérifier les résultats contre les écritures VDP ou la RAM. Un candidat structurel peut contenir des données non graphiques.

```sh
python3 -m pip install Pillow
python3 scripts/blocks.py export original.sms blocs
python3 scripts/blocks.py import original.sms blocs reinsertion.sms
python3 scripts/sms.py check original.sms reinsertion.sms
```

Les PNG conservent les indices des quatre plans. L’import conserve les masques et dépend de la référence. Les entrées non représentables sont rejetées. Après confirmation, préparer un nouveau dossier de projet et y copier les entrées validées de blocs/index.json dans data.json. Chaque entrée donne offset inclus et end exclu en décimal. Ces plages seront protégées lors de la prochaine extraction. Une incohérence avec une trace doit être résolue avant de conclure.

6. **Audio.** Suivre les demandes jusqu’au pilote et isoler les descripteurs des voix. Capturer les écritures du port PSG en lignes « PSG 9F » avec l’octet en hexadécimal et chaque début de trame en ligne « F 0 », « F 1 », etc. Exécuter `python3 scripts/lab.py vgm journal.txt sortie.vgm`. Le profil suppose un SN76489 à 3 579 545 Hz et 60 trames par seconde. La synchronisation est arrondie à la trame. Adapter pour PAL et autres puces.
7. **Reconstruction.** validate assemble les seules sources dans un répertoire temporaire, compare les octets et exige le rejet d’une mutation. Archiver les scripts, les versions, les tests et les limites. Vérifier également l’archive extraite. Conserver les ressources du jeu uniquement dans le projet utilisateur.

## Tests isolés

Avec `python3 scripts/lab.py routines original.sms cas.json`, utiliser une liste JSON de cas indépendants en décimal. Exemple pour une routine de test fictive en 0100h qui incrémente (HL) puis retourne.

```json
[{"pc":256,"bank":2,"registers":{"HL":49152},"ram":{"49152":12},"expect":{"49152":13},"carry":0}]
```

bank sélectionne la page 8000–BFFF, les deux premières pages restent fixes. La routine doit revenir via RET, avec SP initial DFFE et sentinelle FFFF. Chaque cas est limité à 100 000 instructions. Utiliser pour les calculs isolés sans interruptions, sans changement de mapper, sans dépendance au miroir RAM ni périphériques. Pour le reste, instrumenter l’émulateur réel. Au moins une valeur attendue ou la retenue doit être fournie.
