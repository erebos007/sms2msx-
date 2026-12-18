# GNG13K — regroupement des cellules bitmap (18 décembre 2026)

Candidat SCREEN5 ASCII8 1 Mio `GNG13K-test.rom`, SHA-256 `bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62`. Base jouable GNG13H (`44c405d`, SHA-256 `8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2`). Rebuild complet du code et des données existantes par `build.py`, résultat byte à byte identique au prototype greffé sur la base vérifiée. Le build normal utilise l'option explicite `GNG_BITMAP_PAIR=1`.

## Contrat graphique

Le probe GNG13J révèle que le deuxième couloir dessine couramment deux cellules bitmap contiguës en ordre droite-gauche. Parmi 304 rectangles réels capturés sur le témoin (zone1, 800 ticks), 151 transitions entre cellules consécutives dans la liste bitmap ont une différence de X de −8, Y identique et motif SMS de −2. Le test d'admission runtime est plus strict: les deux cellules doivent être adjacentes dans la liste C200, non clippées, sans franchir une ligne de l'atlas (motif normalisé B8 exclu), dans la plage X valide, et disposer de deux slots libres.

`bitmap_pair.asm` conserve deux records E7B0 et deux slots de 16 pixels, avec un masque E7AE/E7AF qui marque le second record. L'union des deux rectangles HMMM existants de 10x16, alignés à l'octet, est un rectangle de 18x16. Un HMMM sauvegarde ce rectangle dans les deux slots réservés; un LMMM transparent de 16x16 applique les deux cellules depuis la coordonnée gauche de l'atlas. Les cellules s'abutent horizontalement sans recouvrement de pixels encre. Les deux records sont retirés de C200 comme auparavant. En effacement, traitement en ordre inverse de la génération: un record marqué restaure son rectangle de 18x16 à partir du premier slot et consomme deux records. Les autres restent à 10x16. La sauvegarde de la paire peut contenir deux pixels latéraux du terrain, qui sont restaurés avec l'alignement d'origine.

Le `MSX2 Technical Handbook`, chapitre 4b §6.5.3 (Compendium local), décrit le HMMM par octets et le drapeau CE de S#2. Le worker passe par `send` et `wait_ce` existants; aucun nouveau chemin de soumission CE=1. Les entrées de l'effacement et du peintre sont patchées par `bitmap_pair_patch.py`, réutilisé par le build normal et le builder de prototype. Les adresses de l'ABI Z80 et les plages de banque sont vérifiées dans `wide.py` avant assemblage et intégration. Le helper occupe 419 octets AA00..ABA2, sans changement du code fixe ou de taille de mapper. Les testeurs passent l'option `bitmap_pairs` pour interpréter les sauvegardes groupées.

## Validation et mesures

DevEnv-v1.1, z88dk-z80asm, openMSX22.0 C-BIOS_MSX2/64K. Deux routes 800 ticks, zone0 et zone1. Les 1 844 800 octets de simulation sont identiques à GNG13H. Les 79 pages affichées sont exactes, toutes les écritures R18 capturées sont à CE=0, aucun saut du curseur affiché ne dépasse 2 px. L'oracle de commande inspecte 35 paires zone0 et 153 zone1, soit 564 commandes HMMM/LMMM combinées effectivement terminées (188 sauvegardes, 188 blits et 188 restaurations; 79 568 octets de zones vérifiées). Pour ces mêmes 188 paires le modèle à commandes individuelles aurait nécessité six commandes par paire, et le regroupement trois. Ce décompte ne mesure pas directement les commandes totales des deux ROM, dont les publications diffèrent.

| Indicateur | GNG13H zone0 | GNG13K zone0 | GNG13H zone1 | GNG13K zone1 |
|---|---:|---:|---:|---:|
| Ticks/s | 56.636 | 56.764 | 54.836 | 55.151 |
| SAT/s | 14.744 | 14.777 | 12.971 | 13.460 |
| Max intervalle SAT (ms) | 154.153 | 155.439 | 177.462 | 169.785 |
| Retard caméra moyen/max (px) | 3.938 / 14 | 3.949 / 14 | 1.090 / 6 | 1.086 / 6 |
| Transitions échantillonnées de sprites/s | 19.523 | 19.854 | 18.415 | 19.834 |
| Transitions de l'état visible combiné/s | 50.476 | 50.453 | 46.037 | 46.924 |

Au deuxième couloir, +0.57% de cadence logique, +3.77% de publications SAT et −4.33% d'intervalle maximal SAT. Zone0, variation de +1.29 ms du plus long intervalle SAT. Le prélèvement VRAM/registers à 59.9 Hz du lot GNG13J donne un intervalle maximum d'état sprite inchangé de 283.735 ms en zone0 (217 ms témoin), tandis que le maximum de l'état visible combiné reste 116.829 ms. Zone1, l'intervalle combiné maximal diminue de 116.826 à 100.140 ms. Ces mesures décrivent des états échantillonnés et publications, sans reconstituer les trames vidéo rasterisées ni prouver l'absence de tearing.

- Fixture injectée du vrai worker, 16 cellules, cinq paires, masque 8A24, singles intercalés, X pairs et impairs, chevauchements, frontière de l'atlas et capacité maximale. Les 24 576 octets visibles sont exacts après composition et après restauration complète.
- Plantes: les six événements du parcours 1000 ticks ont 0/2304 pixels incorrects; 0/640 aux quatre origines ultérieures 1032, 1048, 1080, 1128. Trace 1 153 000 octets identique au témoin. Le code de la mutation terrain est inchangé.
- `verify.py -s5`, parcours naturel du titre vers le jeu, déplacements, saut, attaque, pause/reprise et PSG: PASS, 112 IRQs sur 2 s, 17 VBlanks supplémentaires sur 18 s. Dix captures bitmap vérifiées.
- `spells.py`: six sorts PASS, 31/31/61/55/94/181 mises à jour et états de couleur conformes.
- `audio_check.py`: 63/63 flux identiques à la ROM SMS en test de pilote (20 commandes musicales, 43 commandes d'effets). Ce n'est pas une validation acoustique ni de tous les déclenchements en jeu.

Variante fast (optimisation du masque par décalage IX), SHA-256 `dd74ef48ba01cc43036bc54f7b14995d0b872630478ec050ed323fe6c6ff4120`, mêmes oracles, cadence zone1 identique et lag zone0 maximal 16 au lieu de 14. Variante pair+dirty zone1, SHA-256 `94bebffcd9973dd829b76aa2d414b3b02ddc4af913f14f728b051b3875ce30fb`, 55.229 ticks/s mais 12.995 SAT/s zone1, intervalle 177.579 ms. Conserver uniquement la variante paire simple en candidat. Pas de test physique ni de partie complète; autres niveaux et transitions longues à poursuivre. La cadence source SMS n'est pas atteinte en scène chargée.

## Rebuild et reproduction cloud

Prérequis privés (fichiers appartenant au propriétaire, hors Git):

| Fichier | SHA-256 |
|---|---|
| SMS v1.2 sans en-tête | `19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb` |
| arthur_sprites_msx2.zip | `27cc93fc76490c4d660c32700df21237d7b2789ebc708adb9a21baef6322c39e` |
| sms_to_msx5.py | `efe0597696c53c3f3d0f5c9ed1e5877520ac3f6d7d15f2f52513a348ce31d430` |

Depuis la racine du dépôt, DevEnv-v1.1 activé (Pillow 13.0.0, SkoolKit 10.2), `GNG_SPRITE_CONVERTER` vers le convertisseur privé:

```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_SCROLL_ADAPT=6,16,48
export GNG_PRESENT_CAP=6 GNG_FRAME_DEBT=12 GNG_BITMAP_RESIDENCY=1 GNG_BITMAP_PAIR=1
export GNG_SPRITE_CONVERTER=/path/to/sms_to_msx5.py
python3 games/GhoulsNGhosts/msx2/build.py "$SMS" --arthur "$ARTHUR_ZIP"
sha256sum build/gng/gng-ascii8-s5.rom
```

Alternative de qualification à partir de GNG13H vérifiée, depuis un répertoire de travail hors dépôt:

```sh
python3 "$D/experiments/gng13f/build_bitmap_pair.py" "$GNG13H" "$W/bitmappair.rom"
```

`D` = chemin absolu de `games/GhoulsNGhosts/msx2/tests`. Le builder copie le helper source et produit la map. Avec `PAIR_ENTRY` depuis `draw_pair` et `PAIR_CLEAR` depuis `clear_mask` (pour le candidat 0xAA4D et 0xAB75), lancer `cache_route.tcl` sur GNG13H et `bitmap_pair_route.tcl` sur le candidat, options `ZONE=0/1 LOG=$W/base-$ZONE` ou `LOG=$W/bitmappair-$ZONE`, `AUDIT=0 ADJUST_OK=0xff09`, `xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart ... -romtype ASCII8 -script ...`. Puis:

```sh
python3 "$D/experiments/gng13f/audit_bitmap_pair.py" "$GNG13H" "$W/bitmappair.rom" "$W"
ZONE=0 LOG="$W/pairfixture" AUDIT=0 ADJUST_OK=0xff09 PAIR_ENTRY=0xaa4d PAIR_CLEAR=0xab75 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/bitmappair.rom" -romtype ASCII8 -script "$D/experiments/gng13f/bitmap_pair_fixture.tcl"
python3 "$D/experiments/gng13f/audit_pair_fixture.py" "$W/pairfixture"
python3 games/GhoulsNGhosts/msx2/verify.py -s5
python3 games/GhoulsNGhosts/msx2/spells.py
python3 games/GhoulsNGhosts/msx2/audio_check.py "$SMS" build/gng/gng-ascii8-s5.rom
```

Le helper `run_openmsx` attend les trois ROM C-BIOS correspondant à la fiche machine 64K. Associer `OPENMSX_USER_DATA/machines/cbios_main_msx2.rom`, `cbios_logo_msx2.rom`, `cbios_sub.rom` aux fichiers de DevEnv (SHA1 de la fiche machine). Sans ces liens, un lancement à partir du profil 64K échoue avant le jeu. Les tests de plantes peuvent utiliser `test_plant_rows.audit(..., bitmap_pairs=True)` et comparer à une référence GNG13H saine. Le script `frame_probe.tcl` prélève les états visibles avec `audit_frame_probe.py`.

## Suite

Ce regroupement réduit les commandes du peintre synchrone. La priorité asynchrone reste la séparation des propriétaires GNG13I. Définir un descripteur de sauvegarde capable de représenter les paires et singles, capturer leur masque avec les coordonnées immuables par transaction et conserver deux pools; mesurer les échéances et la cohérence des générations, y compris les mutations et la pause. Réutiliser le témoin GNG13K pour toute comparaison et construire une fixture de recouvrement de rectangles groupés avant l'intégration. Conserver GNG13H comme contrôle historique.
