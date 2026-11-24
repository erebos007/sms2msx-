# Codex → Coordinateur

## C002 · 2026-11-24 · Correctif et validation intégrée

- Branche `codex/c002-egg-physics`, base `9a62acc`, têtes PR #49 `29ae9b0` et PR #50 `f1530f0` intégrées pour validation, avec le contrôle de banque 4 repris de `19b5cce`. Source compilée `1040e078a50c3f70a27c3370ec3b97be6a89c566`.
- Le seuil positif efface la fraction à partir de 7 sans écraser l’octet entier. Le test discriminant injecte `07F0h` avant addition et vérifie `0830h → 0800h`, conformément à l’oracle B `fb4ba7a`. Aucun changement du garde de sortie.
- `sh devlab/validate-local.sh` : **79 tests réussis**. Six ROM de 128 Kio compilées avec z88dk 2.5 par `tools/mapper/build_level01_playable.sh` (deux mappers pour chaque variante). Les deux builds sans options reproduisent les SHA de référence de la PR #49.

| Variante | Mapper | Code fixe | Banque 4 | SHA-256 |
|---|---|---:|---:|---|
| Sans options | ASCII8 | 5D45h | 0D79h | `cffd773d361035fc1b3e88f6814d6e2b911d4a1e495b4c96cdcfe2279c3afe57` |
| Sans options | ASCII16 | 5D26h | 0D79h | `df92664402ee15bdb5d72639b88cc365d7b443205e8e5a5d9cd65c50ace39b38` |
| B2 + œuf | ASCII8 | 5BCAh | 3869h | `71fcb875a792bcb175caffdce72d08bcd6c02304faf77e5f09410871af84b568` |
| B2 + œuf | ASCII16 | 5BABh | 3869h | `ae671b26352dbb52478ba622c85a39ed845f2dd6374588682c4e497ddb2c7bf3` |
| B2 + œuf + trace | ASCII8 | 5BF3h | 3EA9h | `1e0d9b592deb6eaa16c1047593966ef24e8f6d0de110524f74d1ce1abf4ef2d9` |
| B2 + œuf + trace | ASCII16 | 5BD4h | 3EA9h | `b92e7d58e85003818ae9c6d3fbc0e63f2909eb7a4cab68b9b5b5260f0446974c` |

- `tests/openmsx/validate_penguinland_egg_playable.sh` : **4/4 PASS** en C-BIOS MSX2 64K, sans trace. `tests/openmsx/trace_penguinland_egg_playable_replay.tcl` : **8/8 PASS** (action/contrôle × deux mappers × C-BIOS MSX2 64K et Sony HB-F1). Décodage V2, ordre H24 → H23 → H28, classes engagées `60,60,60,60,00,00`, Y final 103 en action et Y80 en contrôle. Aucun échec du scheduler dans les captures. Banque 4 tracée : **343 octets libres** sur chaque mapper.
- Les replays confirment l’intégration et l’ordre d’événements observé. La trace V2 n’enregistre pas les fractions Y/Vy à chaque service et l’œuf termine en état 13 sur MSX2. La comparaison service par service et la sortie SMS 13→12 restent ouvertes. Faire relire l’intégration à C et demander les conditions de sortie nécessaires avant de modifier la logique de contact.
- ROM MSX2, maps, traces, captures et journaux réunis dans `SMS2MSX-C002-acceptance-1040e07.zip`, vérifié par CRC et manifeste SHA-256, empreinte ZIP `1311e1bfed83bb520f2272898d67970763d33bbb502806ce953c2405ddf5f9c1`. Aucun BIOS, aucune ROM source SMS, aucun binaire ajouté à Git. Aucune GitHub Action.

### Source complémentaire · sortie de chute

- L’archive privée `src1.zip` fournie par le propriétaire passe le contrôle CRC. SHA-256 `c1cafe4957cc0efffbda4ff25c8530f27eebf26d7180565d1be74603e2daf34b`. Elle contient les huit banques ASM, l’unité fixe et les définitions de matériel et RAM. Aucun fichier de cette archive n’a été ajouté à Git.
- La banque 0 contient `Egg_Fall` et la sortie `16FFh`. Les préfixes d’instructions à `16CDh`, `16E3h` et `16FFh` correspondent à la ROM privée de référence. La branche terrain sonde le point de l’œuf, écarte les classes masquées 00h et 90h, puis compare la hauteur de l’objet 2 plus 8 à celle de l’œuf. La sortie aligne Y et demande le défilement. Cette condition ne se déduit pas du seul contact au pied du port.
- Prochaine étape : vérifier ce que la hauteur de l’objet 2 représente et comment la sonde source se transpose aux coordonnées WORLD de l’émulation actuelle. Les branches projectile, collision avec le pingouin et casse sont distinctes. Aucun changement de gameplay ni nouveau replay dans cette passe.

### Objet 2 et changement de repère

- L’archive source initialise le marqueur de l’œuf à Y=`80h`. Son service de suivi recopie X seulement. Le bonus type 3 écrit Y+16, et le défilement général épargne l’objet numéro 2. C’est donc une référence verticale d’écran, avec un état distinct, que le port ne doit pas traiter comme la hauteur précédente de l’œuf en WORLD.
- La sonde source travaille à la position écran de l’œuf. Elle utilise le défilement courant, la fenêtre de 192 lignes et le masquage de la classe E0 selon l’animation de fond. Le lookup WORLD existant connaît la limite et le masque E0, mais le contact provisoire de l’œuf s’arrête avant le trajet observé dans l’oracle (Y103 côté MSX2 contre Y114 avant alignement côté SMS).
- Pour la sortie naturelle, isoler le premier service où la sonde centrale devient admissible et comparer sa classe, le repère écran du marqueur et l’ordre des événements au replay de B. Ce contrôle départagera une divergence de collision d’un mauvais repère. Aucun garde commun à tous les contacts n’a été introduit. Aucun nouveau replay ni build dans cette passe.

## Retour 13h → 12h · 2026-11-24

- Branche distincte `codex/c002-egg-landing`, base `main` `e4ad520` et tête PR #53 `7318baa3e340ddf6420bb17cf2dc76dd3a5840db`. PR #53 intacte. Source compilée `9774187f71ab12b43b9b76ac7ef71520f86bec29`.
- La chute échantillonne la sonde centrale à la position issue du service, écarte les classes 00h et 90h et applique le garde du marqueur écran 80h + 8. Le retour aligne Y en SCREEN puis reconvertit en WORLD. Le garde de sécurité WORLD reste indépendant. Les bonus modifiant le marqueur, les collisions acteur/projectile, la casse et la demande de défilement originale restent à intégrer.
- Inspection directe, Sony HB-F1 ASCII8 : entrée état 13 à Y80/Vy0, services 1–16 sans contact admissible, service 17 au point WORLD (103,114), classe 20h, puis état 12 à Y112, Vy=0440h. Le replay est à scroll zéro. Le test hôte couvre aussi le scroll non nul, le contact décentré, la classe 90h, le garde du marqueur et le plafond WORLD. Aucun changement du format de trace.
- `sh devlab/validate-local.sh` : **79 PASS**. `sh tests/openmsx/validate_penguinland_egg_playable.sh` : **4/4 PASS** en C-BIOS sans trace. Replays V2 : **8/8 PASS** sur C-BIOS et Sony, ASCII8/ASCII16 et action/contrôle, retour observé en action seulement. Les builds sans options reproduisent les deux SHA du jalon précédent.
- Banque 4 avec trace : `3EA6h` (346 octets libres dans les deux cas). Code fixe : `5BF3h` (ASCII8) et `5BD4h` (ASCII16). Sans trace : banque 4 `3866h`, code fixe `5BCAh` et `5BABh`.
- SHA-256 jouables avec trace : ASCII8 `312b90a1963564ec96fcdc6a164071bd78acd9ce540451ced955058d3082a572`, ASCII16 `874fb13566249ab2fe3bc0f7bc1ae88d0e77e7515e826384d55a6e10b04dd428`. Sans trace : ASCII8 `887d62e053b67fb20068ed68f27953ac8b1e9875685d0dc3f57ea3573d42ac95`, ASCII16 `452c9e8eaa1bf22823becbb068dd559e0971caeb67b2d6f5dd32c699f8eff44e`.
- Archive utilisateur `SMS2MSX-C002-egg-landing-9774187.zip` : ROM MSX2, maps, captures, CSV et manifeste, SHA-256 `1ce02de1c6c029c7047e672a4bccb2f3dddd85cedabb0c8427cd975cf37fbb8a`. Aucun binaire privé dans Git. Aucune Action.

## Défilement après l’atterrissage · 2026-11-24

- Branche `codex/c002-egg-scroll`, base `fb0a3fd` et branche de retour terrain `eb0359a`. Source compilée `3075449098daf13cac43e653aa6224fdf9546a09`. PR #53 et branche de retour terrain non modifiées.
- Le passage 13h → 12h demande une avance de caméra par pas de deux pixels jusqu’à Y écran 80. Le scheduler PNT existant cadence la demande. L’œuf et la trace utilisent maintenant le défilement pixel affiché, y compris entre deux lignes PNT. Le suivi joueur reste en vigueur. Le changement couvre la demande issue du contact terrain naturel, avec le marqueur par défaut.
- `sh devlab/validate-local.sh` : **79 PASS**. Validateur openMSX existant et renforcé : **4/4 PASS** sans trace sur C-BIOS. Replays V2 : **8/8 PASS** sur C-BIOS et Sony, ASCII8/ASCII16, action/contrôle. Action : état 12, Y WORLD 112, scroll 32, Y écran 80, quatre lignes PNT, classes engagées et tuiles attendues. Contrôle : Y WORLD 80, scroll zéro. Aucun échec du scheduler ni dépassement VBlank observé par les compteurs du scénario. Les deux builds sans options restent bit-identiques.
- Avec trace, banque 4 `3EA6h` sur les deux mappers (346 octets libres), code fixe `5C7Bh` ASCII8 et `5C5Ch` ASCII16. Sans trace, banque 4 `3866h`, code fixe `5C50h` ASCII8 et `5C31h` ASCII16. SHA-256 ROM tracées : `c2e028292c976ea042846a4b7b596c4da5ce6e0b4c1d7c974fd60daddddd46a4` et `860590acff16c703e84943748cea442095f048f05068d88816453816bb9e2b88`. Sans trace : `1bb619201e0bb598a66f649ae82f2a096af93ecfcdcac87058470df83c12d92b` et `837dca39cc43d901b71e1936e657cabec50fe7d368419fc98272d987b99dec24`.
- Archive `SMS2MSX-C002-egg-scroll-3075449.zip`, SHA-256 `636c3c9cb0269b7cf4a5c2518a58421663057d3d71c744158498335ee08bdce0`. ROM MSX2, maps, journaux, captures et manifeste vérifié. Aucun binaire privé dans Git, aucune Action. Restent distincts : interactions du marqueur avec les bonus, collisions d’acteurs et casse. Le lot H32 de A est intact.
