# Modèle hôte d'admission SAT par scanline

Qualification 2026-12-17, dérivé de GNG08C (09edc1c424a151e99ac0749e29d1cd40e86fe7d9). Ce module Python sans dépendance de jeu est un outil analytique conservateur, pas un émulateur V9938 ni un contrat de timing physique.

## Utilisation

```sh
python3 tests/framework/test_sprite_scanline.py -v
```

Importer depuis tests/framework/sprite_scanline.py. admitted(entries,y,height=16,limit=8) renvoie les indices des premières entrées géométriquement présentes. blocked_rows(entries,index,mask,inks,visible_height=192) renvoie les lignes locales non vides et d'encre basse non nulle exclues par le modèle 16x16/8 slots. Une entrée est (Y,X,pattern,reserved); Y est top-1 modulo 256. Fournir au plus 32 entrées SAT dans l'ordre, préalablement tronquées au terminateur D8 pour Sprite Mode 2. Pour un sprite 16x16 complet, fournir des masques par ligne agrégés sur ses deux moitiés, ou analyser chaque moitié séparément avec le même index SAT. Le modèle compte les entrées géométriques même si les masques sont vides; il ne simule pas l'occlusion pixel, EC/CC/IC, R8.TP, les particularités de la magnification ou les timings. Ne pas utiliser blocked_rows avec des sprites de hauteur différente. Les paramètres alternatifs d'admitted sont uniquement des variantes mathématiques.

## Preuves

Cinq tests PASS, indépendants de GNG : priorité et limite, Y wrap et hauteur active 192/212, masques vides et nibble d'encre, 255 valeurs de Y hors terminateur, 400 configurations pseudo-aléatoires (seed 9938) comparées à un oracle par expansion des lignes. 167680 comparaisons d'admission (255+400)*256. Python standard, aucun actif privé. SHA256 module 104db0115a7d86cf5bacddabd554042845f45bb7065756bbab0e79db7a0e705d; test ad2ad62fa61712f67de6a077dd57068a937720acfb7cfb6796a679e2cbb1d3b6. Non-régression sur traces VRAM existantes GNG08B/08C : 216/212 cellules vérifiées, 423/291 lignes potentiellement exclues, mêmes résultats que le rapport GNG08C. Ce n'est pas un nouveau rejeu émulateur. Aucun binaire de jeu modifié; aucune garantie physique nouvelle.

Les tests autonomes justifient la généralisation du modèle mathématique uniquement. Les futurs comparatifs matériels devront observer la SAT, le mode vidéo, les pixels réellement produits et le statut VDP. Le regroupement runtime de la lance, le cache de pose, la palette et le scrolling restent hors de ce lot.
