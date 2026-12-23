# GNG08D — qualification partielle des cinq autres armes (2026-12-17)

ROM inchangée GNG08C SHA256 9a63a4d9b77c3a6c9ef5da4a934ada7f1d0dadca4dde252767f23085465c076a, SMS v1.2 SHA256 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb. C041 injecté au premier tir, entrées clavier/manette ensuite. Le test ne passe pas par la boutique ou l'acquisition naturelle ni la routine de chargement des motifs 0CCD; les comparaisons de masques/encre portent exclusivement sur la chaîne live VRAM->SAT/SCT, et ne prouvent pas la fidélité des motifs d'équipement à l'original.

| C041 | Publications MSX | Cellules vérifiées | Lignes potentiellement rejetées | Comparaisons SMS ordonnées |
|---|---:|---:|---:|---:|
| 1 | 63 | 182/182 | 168 | 24/37 initialement, 32/37 après recalage |
| 2 | 63 | 186/186 | 2 | 37/37 |
| 3 | 63 | 182/182 | 300 | 37/37 |
| 4 | 63 | 182/182 | 273 | 37/37 |
| 5 | 64 | 186/186 | 317 | 37/37 |

918/918 cellules conservées, 316 publications; saturation estimée non résolue. Toutes les cellules source ont un correspondant de position, masque et encre live. Les tests Gearsystem à droite n'établissent ni le cycle complet d'impact ni l'acquisition naturelle.

## Première divergence arme 1

Tick MSX31 / frame SMS23 : deuxième tir Y132 MSX contre Y124 SMS, X et motif identiques. Analyse statique : routine SMS 2C5C..2CA3, copie vérifiée à l'identique en ROM MSX offset 42C5C. Pour arme 1 et variante, ajoute +4 ou -4 à la position selon C049 bit3 (branche 2C76 ou 2C96). Au deuxième appel MSX tick31 C049=140 (bit3=1); SMS frame23 C049=128 (bit3=0). Premier appel 122/110, bit3=1 des deux côtés. L'écart de phase au démarrage est de 12 ticks. Rejeu SMS avec 20 ticks d'attente au lieu de 8 : 37/37 listes identiques après tri, 32/37 identiques dans l'ordre. Les cinq écarts résiduels sont exclusivement des permutations de deux tirs aux ticks 41,53,58,70,87; ne pas les masquer dans la qualification stricte SAT. Hypothèse : phase du parcours des fiches et historique d'allocation distincts; non démontrée. Aucun bug SMS original établi, aucune modification du moteur.

Protocole : source DevEnv, OPENMSX_USER_DATA, python games/GhoulsNGhosts/msx2/tests/test_weapon_matrix.py "$SMS" "$GNG08C" "$EVIDENCE" 1 2 3 4 5. Sortie non nulle attendue tant que l'ordre diffère. Premier script exécuté sur les cinq armes, recalage séparé exécuté sur arme 1 avec les traces; la consolidation finale (hash d2d203e04ba88d323c4f3977b00580bb5752d6bd) est syntaxiquement vérifiée, mais le rerun intégral a dépassé le délai local après la première capture. Les résultats restent ceux des sous-tests réellement exécutés.

## Framework et suite

Qualification indépendante de sprite_scanline.py : cinq tests PASS, oracle raster (167680 comparaisons), non-régression sur 114 publications GNG08B/C archivées. Lot autonome 9c6c12a59ed136ff0f1489c2fc27dbbd5f8ad9e7, PR #62 vers main, trois fichiers ajoutés, mergeable clean, revue coordinateur requise. Aucun binaire modifié, aucune Action. La généralisation mathématique ne vaut pas qualification physique. Poursuivre la validation de l'acquisition réelle et des trajectoires avec démarrages alignés sur C049 et l'historique des fiches, avant compaction d'autres armes. Ensuite GNG09 plantes/squelette. 
