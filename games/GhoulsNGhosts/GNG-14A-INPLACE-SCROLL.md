# GNG14A — défilement dans la page cachée propre

Témoin GNG13K `bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62`. Base de livraison inchangée.

## Sécurité du transfert

La fixture autonome `tests/framework/test_vdp_inplace_scroll.py`, sans actifs de jeu, vérifie à 50/60 Hz les deux directions. HMMM 224x32 en place, sens DIX adapté, copie complémentaire 16x192 depuis l'autre page et uploads CPU d'arête sur les lignes dont le HMMM source est terminé. 65536 octets VRAM exacts par route sûre, cinq uploads pendant un autre HMMM actif. Temps 110.351/110.467 ms à 50 Hz et 112.005/111.897 ms à 60 Hz. Les quatre contrôles volontairement incorrects, qui écrivent dans des lignes encore lues par CE, produisent chacun 1536 octets erronés. Source technique: MSX2 Technical Handbook (Compendium local), chapitre 4b §6.5.3, DIX bit 2.

## Runtime expérimental

Zone1 uniquement, si cached désigne la page propre à O−/+16, préparer l'origine O+/−16 en décalant la page cachée de 32px en place. E7A1 mémorise uniquement les lignes source consommées à CE=0; le garde resident FFE0 diffère l'upload de 32 lignes tant que la source correspondante est encore en vol. Le worker copie ensuite la colonne intermédiaire de 16px depuis le front; les sauvegardes acteurs sont effacées seulement si elles croisent cette colonne. Compensations HUD et progression de commit existantes, invalidation de cached avant le premier HMMM destructif. Le code resident additionnel 27 octets est copié jusqu'à FFFA, avant FFFF (registre de sous-slot). La variante cache attend que les lignes du bloc suivant un hit soient sûres avant de laisser le flux existant sauter les blocs cache. La variante dirty réduit aussi les colonnes copiées en place en comparant la page précédente propre au terrain cible; la table privée est générée en banque physique 65 vérifiée vide. Pas de généralisation en zone0 mutée.

| Profil | Zone0 ticks/s / SAT/s / gap ms / lag max | Zone1 ticks/s / SAT/s / gap ms / lag max |
|---|---|---|
| GNG13K | 56.764 / 14.777 / 155.439 / 14 | 55.151 / 13.460 / 169.785 / 6 |
| in-place | 56.609 / 14.808 / 155.449 / 16 | 55.668 / 12.123 / 173.873 / 6 |
| avec cache | 56.609 / 14.808 / 155.449 / 16 | 55.297 / 12.873 / 177.845 / 6 |
| dirty + cache | 56.609 / 14.808 / 155.449 / 16 | 54.980 / 13.625 / 175.842 / 6 |

Deux routes de 800 ticks par profil, traces C049+C300..C77F identiques à GNG13K, 79 pages affichées exactes par profil, paires bitmap vérifiées, R18 à CE=0. En zone1, 23 anciennes pages vérifiées propres par profil. In-place: 255 bandes 494592 octets, 23 colonnes front 35328 octets, 131/138 uploads d'arête pendant CE. Cache: 77/81 uploads pendant CE. Dirty + cache: sept bandes entièrement vides, 394112 octets in-place (−100480 par rapport au premier profil), 78/81 uploads pendant CE. Aucun profil améliore suffisamment les deux cadences et le retard de caméra. Pas de nouveau candidat ni de validation physique/modes longs.

## Reproduction et suite

Depuis un répertoire d'expérimentation, `D` = chemin absolu `msx2/tests`, DevEnv activé:

```sh
python3 "$D/experiments/gng13f/build_inplace_scroll.py" "$GNG13K" "$W/inplace.rom"
python3 "$D/experiments/gng13f/build_inplace_scroll.py" "$GNG13K" "$W/inplace-cache.rom" --cache
python3 "$D/experiments/gng13f/build_inplace_scroll.py" "$GNG13K" "$W/inplace-dirty.rom" --cache --dirty
```

`inplace_scroll_route.tcl` deux zones, `PAIR_ENTRY=0xaa4d` et mêmes variables que GNG13K. Pour dirty, `INPLACE_DIRTY=1 DIRTY_DECISION=0x...` (dirty_decision de la map). `audit_inplace_scroll.py GNG13K CANDIDATE W PROFILE` (témoins `bitmappair-0/1`). SHA-256 inplace `3a1d25543cf26af55e19bacd02428ec5c2fbd14282c663b740639f8e4603af7b`, cache `f4ea34a02ee790c0610a58c1a5edfdc36e97dcf75ee354cce580278a647ddfd5`, dirty `bac26f5d17f5f2760101eee40ac0915ff0c74fabebb748b1dbb05c1e02fcb912`.

Décision: conserver GNG13K. Les nouvelles primitives sont qualifiées, mais les gains de volume sont absorbés par le scheduler. Reprendre le profilage des temps CPU de peinture/SAT et des attentes CE sur le nouveau témoin avant de choisir le prochain goulot; éviter de multiplier les réglages de géométrie sans preuve de gain.
