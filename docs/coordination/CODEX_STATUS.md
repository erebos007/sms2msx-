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

## B003 · garde du contact terrain · 2026-11-24

- Branche `codex/c002-egg-b003` basée sur le défilement `b4d1202` et réconciliée avec `main` `045d2ab`. Source testée `6788ffddbe7e3c77ae028d5cbae238879fd1ecc0`. Les branches de PR55 et de défilement sont intactes.
- La chute utilise la hauteur SCREEN du marqueur (initialisée à 80h), applique l’addition 8 bits avant comparaison, le filtre de classes 00h/90h et le masque E0 conditionnel à C19C. Le cutoff B8h empêche la lecture WORLD. Le repère SCREEN est calculé depuis le défilement effectivement affiché. L’animation du fond reste à intégrer au runtime (C19C=0 pour le moment) et aucun bonus ne met encore à jour le marqueur. La branche après cutoff ou garde échoué reste différée : aucune implémentation des deux résultats C15C, du rollover VRAM SMS, des collisions d’acteurs ou de la casse.
- Oracle B003 à `19cab72` : SHA de référence, neuf signatures ROM et **23/23 vecteurs** vérifiés. Les mêmes **23/23** cas passent sur la décision C partagée après projection des issues SMS `16F4h`/`171Eh` sur « issue de manche à traiter ». Ce test porte sur le routage du contact, pas sur l'exécution de ces issues. **79 tests hôtes** réussis, dont un cas où abaisser le marqueur empêche la sortie dans l’acteur.
- Six builds ASCII8/ASCII16 validés par map, `tests/openmsx/validate_penguinland_egg_playable.sh` **4/4** sans trace C-BIOS, replays V2 **8/8** sur C-BIOS et Sony. Sur action : retour 12h à Y112, caméra à 32 px, mutations H23 et PNT attendus. Contrôle : état 12h à Y80, caméra fixe. Aucun échec scheduler ou dépassement VBlank observé. Les SHA sans options sont identiques aux références.
- Banque 4 : `3F28h` avec trace (**216 octets libres**), `38E8h` sans trace. Code fixe avec trace : `5C7Bh` ASCII8, `5C5Ch` ASCII16. SHA-256 ROM tracées : `20f7532817d563e7c4205832efa68136791cdc5ce69573871cfff71d482fc2be` et `ecf1bb768a4d29a6eacbe8e1c2068807373e0ee0e5d748faa160729be1c7d1ca`. Sans trace : `eb42330df6ed7c9d9d03e0e1cb3f5090d3752aedcfbb9ee880a775cee53ff632` et `12867ca80cb13c531e8d680f88d40ad7a76ef97bb359363f7b20397ea7b48332`.
- Archive `SMS2MSX-C002-B003-6788ffd.zip`, SHA-256 `1161d105f99e966c0ac7da154093d20770f22f732c55fda94227670c58c5c2e8`. Tous les journaux et fichiers archivés sont dans le manifeste vérifié. Aucune ROM SMS ni BIOS dans l’archive ou dans Git. Aucune Action.

## Manche perdue après la chute · 2026-11-24

- Branche `codex/c002-egg-break`, base `fb03b29` et PR56 `929d921` gelée. Source compilée `76b366da5f2bff0217f78e7ad606e53390ae4d09`.
- L’échec du garde du marqueur après contact central admissible ou le franchissement de B8h met fin à la manche. Le second cas court-circuite la lecture WORLD. La perte arrête les mises à jour et met le bord en rouge (index palette 8). Relancer la ROM pour rejouer. Le chemin couvre les rangées du terrain actuellement jouable ; l’extension post-carte C15C >= 3Dh, l’animation de casse, le son et la relance interne restent à faire.
- **79 tests hôtes**. **12 replays ordinaires PASS** sous openMSX (4 sans trace sur C-BIOS, 8 tracés C-BIOS/Sony × deux mappers), et **4 replays de perte injectée PASS**. Ces quatre derniers forcent le marqueur à 68h au débogueur avant CTRL, voient la perte à Y114, le bord rouge, le compteur d’images figé et zéro erreur scheduler/VBlank. Le seuil B8h est couvert par le test hôte, pas par un replay naturel. Le scénario naturel et le contrôle ne déclenchent pas de perte. Les deux ROM sans options reproduisent les SHA de référence.
- Banque 4 avec trace : `3F44h` (**188 octets libres**), code fixe `5C9Ch` ASCII8 et `5C7Dh` ASCII16. Sans trace : banque 4 `3904h`, code fixe `5C71h` et `5C52h`. SHA ROM tracées : ASCII8 `8c4af6d07f79b5f2a0d2ecd3140b36e790d00ee87e8aa46fded6c1b4bd700e41`, ASCII16 `160e38fcca05daa92a1d43c32f3988d84a67894844a467e9489aeaa3a4893c70`. Sans trace : `d48d1f71f2ae9fd768c010c9f6a6d4ab1848753a218d2d53a19eb18f1653cae0`, `8c6a0b2320c6b3a8e9c73fc2191fd4a919e69216ef8004aa96fb746f939de892`.
- Archive `SMS2MSX-C002-egg-break-76b366d.zip` SHA-256 `ee3cb5bce88dc03f4222d723d19066e833c2b82d6cd342fefe1a15e54a11ba61`. 93 entrées, CRC et manifeste intégral vérifiés. Aucun BIOS ni ROM SMS. Aucune GitHub Action.

### Assistance bornée à A002

- PR54 HEAD exact `938e4ddeafdbc10df172434680a7836a9f9a02e5` : `rock40_h32.c` compilé en objet par z88dk 2.5 avec `+msx -subtype=rom -pragma-define:MAPPER_<mapper> -DPL_MUTABLE_BANKED -c` pour ASCII8 et ASCII16. `CODE_5` = **715 octets** dans les deux objets. Ce contrôle mesure le module sur Z80. Aucun lien MegaROM, replay H32 ou changement du code d’A.

## Rejouer le niveau 1 après une casse · 2026-11-24

- Branche `codex/c002-round-retry`, source compilée `c1b22ef13bf4a1e05fc5e0b7939c05de8e24a6ce`, sur le jalon casse `76b366d`. `origin/main` relu à `fb03b29`. PR56 reste au checkpoint `929d921`.
- Sur le bord rouge, une nouvelle pression Espace ou bouton A suivie d’un relâchement recharge le niveau 1. Le chargement rétablit terrain, acteurs, caméra, bord et état du scheduler. Les traces repartent du premier événement.
- `PYTHONDONTWRITEBYTECODE=1 sh devlab/validate-local.sh` a réussi les 79 tests. Le validateur openMSX standard a réussi les 4 replays C-BIOS sans trace. Le script V2 a réussi les 8 replays habituels (C-BIOS et Sony HB-F1, deux mappers, action et contrôle). Les deux ROM sans options reproduisent les SHA de référence.
- Quatre replays supplémentaires sous openMSX 22.0 valident la relance sans trace, sur les deux machines et mappers. Le débogueur force le marqueur à 68h pour déclencher la casse à Y114 après CTRL. Pendant le maintien d’Espace, les compteurs d’images sont figés. Après relâchement, la caméra, le terrain, l’œuf à Y80, le bord d’origine et le joueur au X initial sont rétablis. Le joueur se stabilise à Y96 sans entrée. Le replay couvre Espace, le bouton A utilise le même chemin d’entrée. Les vies, l’animation de casse et la victoire restent à intégrer.

| Variante | Mapper | Code fixe | Banque 4 | SHA-256 |
|---|---|---:|---:|---|
| Jouable | ASCII8 | 5CE5h | 3904h | `480f505ee287d6a708feb49ae7059dd413df7e41c9911d671644cf4f808470fe` |
| Jouable | ASCII16 | 5CC6h | 3904h | `8a1e8123d4976916ca4d2741c38a5355e98e82a52e6e8b8db1b8be622ddd73a0` |
| Avec trace | ASCII8 | 5D19h | 3FABh | `6e1e225cf991af24311a4745d76a240b0e27470f6a6fbea37515d0f6dcdab771` |
| Avec trace | ASCII16 | 5CFAh | 3FABh | `2af6aa2cb42edaefb6c3d0239de183bc0393ceae758a08d8eeefba6231120138` |

- La banque 4 avec trace dispose de 85 octets. Archive locale `SMS2MSX-C002-round-retry-c1b22ef.zip`, SHA-256 `e6cbc64d9f4d1520d9fe6290153ea787b5640dbae3e333c79b6601f2461c6208`, 94 entrées vérifiées avec CRC et manifeste. Elle contient les ROM MSX2, maps, replays, journaux et captures. Aucun binaire privé dans Git ou dans le ZIP. Aucune GitHub Action.

## Trois vies par partie · 2026-11-24

- Branche `codex/c002-round-lives` sur le jalon de relance `4238b5f`. Source compilée `4affc6321d252f2c7d9afef0a499f9aa0ee584f1`. Directives relues sur `origin/main` à `fb03b29`.
- Le code SMS privé confirme l’initialisation à trois vies et le retrait d’une vie par manche perdue (ram_Lives, C119h). Sur MSX2 le niveau est relancé avec les vies restantes, le bord rouge sombre distingue la fin de partie et la pression suivante démarre une nouvelle partie à trois vies. Le compteur reste interne. Le HUD, la présentation originale et l’issue victorieuse restent à traiter.
- 79 tests hôtes (`sh devlab/validate-local.sh`), 4 replays ordinaires sans trace via `tests/openmsx/validate_penguinland_egg_playable.sh` et 8 replays ordinaires tracés via `tests/openmsx/trace_penguinland_egg_playable_replay.tcl` réussis. Quatre replays additionnels C-BIOS/Sony × ASCII8/ASCII16 valident 3 → 2 → 1 → 0 → 3 et le maintien de la fin de partie tant qu’Espace reste enfoncé. Le premier contact utilise un marqueur forcé, les deux pertes suivantes injectent directement le signal de perte.
- Code fixe jouable ASCII8/16 : 5D0Dh/5CEEh, banque 4 3904h. Avec trace : 5D41h/5D22h, banque 4 3FABh (85 octets libres). Builds sans options bit-identiques aux références.
- SHA-256 ROM jouables ASCII8/16 : `d6d429d40f538ca042a31d20a0ea45b5b22fb2c44045a02f6710b7d0fcfc876b` et `9c94b4a5a69d9eb1d3cb224947b8ef09bdf8ca95152eff337860a9da570b5284`. Avec trace : `10c58a048953731a3892b9128282bc5f05f7068550bd7fb95f1125827ef03b9f` et `19127fc3f54e4377147fa1cb28a754f68dcd3bdfef6005131cedb57378821123`.
- Archive locale `SMS2MSX-C002-round-lives-4affc63.zip`, SHA-256 `329bb2858b3e284d3d02b672d9d260f354cff8e13a46fe7e68b96a46dec56191`, 100 entrées contrôlées, ROM MSX2 et résultats seulement. Aucune GitHub Action.

## Chute de l’œuf au bas de la carte · 2026-11-24

- Branche `codex/c002-bottom-cutoff`, sur le jalon trois vies. Source compilée `31d40aa1621d0f37e82169e99512b784dfca4546`. `origin/main` relu à `fb03b29`.
- La décision de chute en SCREEN précède désormais la limite d’affichage WORLD. À caméra 688, Y871 correspond à B7h et reste en vol, Y872 atteint B8h et déclenche la perte. Les lectures de classe restent bornées à la carte. Le test hôte reproduit les deux frames consécutives. Le seuil exact a été vérifié sur l’acteur compilé pour l’hôte.
- 79 tests via `devlab/validate-local.sh`, 4 replays ordinaires sans trace via `tests/openmsx/validate_penguinland_egg_playable.sh` et 8 replays ordinaires tracés via `tests/openmsx/trace_penguinland_egg_playable_replay.tcl` réussis. Builds sans options bit-identiques. Code fixe jouable ASCII8/16 5D0Dh/5CEEh et banque 4 3919h. Avec trace 5D41h/5D22h et banque 4 3FC0h, soit 64 octets libres.
- SHA-256 ROM jouables ASCII8/16 `54782e57795967805e88fb8e9461fda374712e597429ca4c2f340c351c314515` et `7cd67edeee3fc60c039ad88736022dc36830ede48e0a67e3d45f70ca43a95035`. Avec trace `45b54a462b00aab264c10ae4c643a538f62807789a54f1700305c95f0a4ca639` et `2d1cb056e4e73d162ccdd7da76ac3354146df69921d456fe0a5080720f6cadc4`.
- Victoire SMS : `Egg_Broken` bifurque vers `171Eh` à `ram_MapRow >= 3Dh`, rétablit l’état 12h, aligne Y et lance la séquence de fin. Le compteur commence à 0Ch puis avance tous les 16 pixels. Le port plafonne à la rangée source 37h (688 px), tandis que le seuil 3Dh correspond à 784 px. `Scroll_Update` copie les sept bandes de 128 octets 37h–3Dh depuis banque 5, CPU B740h (offset ROM 17740h), vérifiées dans la ROM privée. Les bandes représentent 448 entrées et 102 indices de motifs distincts. Conversion du décor post-carte et intégration de la fin de manche restent ouvertes.
- Archive locale `SMS2MSX-C002-bottom-cutoff-31d40aa.zip`, SHA-256 `552c8d62a502235ead95f93f4bd9e1e0ce32ba4d9a73dc06ee35f8bedc44f3ad`, CRC et manifeste vérifiés. Aucune GitHub Action.

## B007 · Temporisation et relance d’une manche perdue

- Branche `codex/c002-b007-miss-timer`. PR56 intégrée à `origin/main` `3973bc1`, repris dans la branche avec les jalons casse, relance, vies et seuil bas. Source compilée `c4b73395acf6e6aea15bf069638f98466e6e6d6c`.
- Oracle B007 `c63d2a9` exécuté sur la ROM privée vérifiée. 12 signatures, 10 sorties, 5 dispatchs et 5 cas de temporisation réussis. Le port maintient la scène de perte durant 240 services VBlank puis relance si une vie reste. À zéro vie, une nouvelle pression après la temporisation démarre une partie. Cette passe couvre la perte. La branche victoire 171Eh reste liée au décor et au défilement post-carte. Son et animation de perte restent à intégrer.
- 79 tests sous `devlab/validate-local.sh`. 4 replays ordinaires via `tests/openmsx/validate_penguinland_egg_playable.sh`, 8 via `tests/openmsx/trace_penguinland_egg_playable_replay.tcl`, 4 de perte via `miss.tcl`, tous réussis. Sur C-BIOS et Sony, ASCII8/ASCII16, les trois pertes de chaque replay montrent toutes les valeurs de 240 à 0, la relance sans entrée avec deux puis une vie et la fin de partie jusqu’au relâchement d’Espace. Première perte par contact après réglage du marqueur, deux suivantes par injection du signal de perte. ROM sans options bit-identiques.
- Code fixe ASCII8/ASCII16 5D29h/5D0Ah et banque 4 3919h en jouable, 5D5Dh/5D3Eh et banque 4 3FC0h avec trace (64 octets libres). SHA-256 des ROM jouables `8ef5afb0e6d0f7f69d419c4e805a24872f379542c904fac3b3d5b8ce1785ef69` et `d759c2904a9b9abb0df5a23a3f8d7ed547747d74ea485d3b6d0b1612855dfeea`. Avec trace `4f2294602c316200136f33c7ddbeee6a8e5abf0ebafd0b1a61c67d8232fd131c` et `0a6eb642ae4afa945e848bc7accaa6ca4a01084ba188f8f8709f903a5e53fa5c`.
- Archive locale `SMS2MSX-C002-B007-miss-c4b7339.zip`, SHA-256 `6b58d4b414b59e6c0ee053ad55ec0e7148d8b0977a07e3f5dc4cf2e41c61b827`, CRC et manifeste vérifiés. Aucune GitHub Action.

## Niveau 1 · Conversion du décor après la carte

- Branche `codex/c002-postmap-assets`, source `fe26ef651293c6ad3a8fbea2c96f31c5e9121dda`, sur le jalon perte B007 `5f31f75`. Directives relues sur `origin/main` à `3973bc1`.
- `tools/mapper/build_level01_playable.sh` génère désormais, en mode œuf jouable, les 14 rangées de tuiles et l’atlas SCREEN 4 local sous `build/screen4-assets/postmap`. Le convertisseur vérifie le SHA de la ROM fournie, récupère les motifs du chargement SMS banque 5 A7A0h et les entrées de la table B740h, décode les retournements H/V, sépare les classes de terrain et réutilise la réduction G3. Les 64 entrées FFFFh de la dernière bande sont affichables comme tuiles vides dans la conversion locale. Leur classe F0h est conservée dans la sortie. La réduction SCREEN 4 perd 193 pixels dans l’atlas unique.
- Vérification indépendante par décodage des plans SMS et lecture des tables G3 : **448 entrées, 3 072 lignes graphiques, les quatre orientations et les 64 sentinelles**, manifeste SHA vérifié. Un fichier tronqué est rejeté avant création des sorties. Atlas de 119 motifs, compatible avec les 110 identifiants existants après réindexation. Empreinte du manifeste `db8d1e1e272c30392bcb096c7b8b1f2d989891b580f29ffd0b52c861ecc0e064`.
- **79 tests hôtes, 4 replays sans trace C-BIOS, 8 tracés C-BIOS/Sony** réussis via le DevLab et les scripts openMSX existants. Les six ROM ASCII8/ASCII16 reproduisent bit à bit celles du jalon B007. Banque 4 avec trace 3FC0h.
- Étape suivante : placer le décor dans une banque disponible puis alimenter le PNT au-delà du terrain courant. Les données générées sont prêtes pour cette intégration. Le scheduler, la visibilité à l’écran et l’issue gagnante restent à intégrer et tester. Aucun fichier dérivé de la ROM privée dans Git. Aucune Action.

## Niveau 1 · Défilement du décor après la carte

- Branche `codex/c002-postmap-stream`, `origin/main` relu à `a2685e0`. Source ROM `2929ea9bc2a99f819ecb1a85e4cbfb96f31a4192`, capture stabilisée par `f840730`. La PR57 est indépendante.
- La banque 6 fournit les motifs, couleurs et 14 rangées post-carte. L’atlas est chargé pendant l’écran masqué. Le scheduler PNT et son chemin de récupération prennent les rangées immuables en banque 6 lorsque la rangée sort du terrain mutable. La caméra peut aller jusqu’à 784 px. Le passage naturel des acteurs vers cette zone et la branche de victoire B007 restent ouverts.
- **79 tests hôtes et 16 replays openMSX réussis**. Les 4 replays ciblés de `tests/openmsx/penguinland_postmap_replay.tcl` posent la cible caméra à 784 au débogueur sur ASCII8/ASCII16 et C-BIOS/Sony. Ils vérifient 14 rangées, 6 rangées de remplissage et les motifs/couleurs dans les 4 sections VRAM. Aucun échec scheduler ou dépassement VBlank relevé. Les 12 replays habituels action/contrôle réussissent. La capture tracée attend désormais une séquence paire pour éviter de lire un instantané en cours d’écriture. Les deux builds sans options restent identiques.
- Code fixe ASCII8/ASCII16 5D55h/5D36h sans trace et 5D89h/5D6Ah avec trace. Banque 4 393Fh/3FE6h (26 octets libres avec trace), banque 6 0AAAh. SHA-256 ROM jouables `240a7ce03e5adef4491e6d9113589e2fd2ecf0d832c0aa86a6495ba97766e3da` et `e274b0cdd82b63bc84ffb03ca0c268afd5baa06c1b693e7007dfaa281c26640b`.
- Archive pour A `SMS2MSX-C002-postmap-stream-2929ea9.zip`, branche `codex/validation-archives`, commit `40157b59e780afdc1de252210cd0cfa387e53a06`, chemin `artifacts/validation/SMS2MSX-C002-postmap-stream-2929ea9.zip`, SHA-256 `8976dcd072c1c3c2cb1bf51427d1c1d87f6ee32714f251ddf79e9d7cfac1113d`. Contrôlé après récupération. Aucune Action.

## P0 · Vérification visuelle des acteurs dans la ROM 2929ea9

- Directive P0 relue sur `origin/main` à `d1b6a96`. Les replays ciblant la fin du niveau forçaient la caméra et ne validaient ni le placement des acteurs ni l’apparence du pingouin. Les deux captures ordinaires montraient des graphismes provisoires difficiles à distinguer du fond.
- Contrôle direct après 11 secondes, openMSX C-BIOS, ROM non tracées exactes `2929ea9`, ASCII8 et ASCII16. Les deux SAT en VRAM AA00h sont identiques : `5f b0 00 00 4f 67 08 00 d8 00 00 00`. Le joueur est à (176,96), motif 0, couleur E sur ses 16 lignes. L’œuf est à (103,80), motif 8, couleur F sur ses 16 lignes. Les motifs en A000h correspondent aux masques monochromes `playable_patterns`. Les deux objets sont émis dans la SAT. Les véritables graphismes d’acteurs SMS ne sont pas encore raccordés.
- Côté SMS, `Object_AddSprites` applique des offsets signés à une ancre d’acteur. Les tables d’images initiales du pingouin et de l’œuf sont 1452h et 1843h. L’image de départ du pingouin comporte huit tuiles 8×8 dans une emprise 24×24, celle de l’œuf quatre dans une emprise 16×16. Le port combine actuellement le coin supérieur gauche de sa boîte de collision avec l’origine du sprite. Intégrer l’art source avec un ancrage explicite et vérifier la collision séparément.
- La collision jouable est encore fondée sur `ID de motif > 4`. La marche SMS sonde le terrain et utilise le masque E0h, avec des cas spéciaux et des points de sonde différents. Une inversion globale des IDs ne reproduirait pas ces règles. L’écart de placement en mouvement et le replay comparatif normal restent à reproduire. Aucune modification de ROM pendant cette vérification.

## P0 · Collision du pingouin sur la plateforme de départ

- Branche `codex/c002-player-terrain`, source `4f625db46f1bf71a5077cc8ec38fe801eeb6a87b`. L’ancienne règle laissait passer les motifs 1–4, alors que le terrain du niveau les associe à la classe 20h des murs. Elle bloquait les motifs 25–36 et 82–85 associés à la classe 00h. Le port utilise désormais le plan de classes mutable, le masque E0h confirmé par `Penguin_Walk` et une boîte 16×16. Le coin de départ (128,64) correspond à l’ancre SMS (136,80) pour cette boîte.
- Replay clavier sans injection `tests/openmsx/penguinland_player_terrain_replay.tcl`, ROM historique `2929ea9` puis nouvelle ROM, quatre combinaisons ASCII8/16 × C-BIOS/Sony par version. Avant : départ (176,96), déplacement coincé à (160,96) sous la surface de la première plateforme. Après : marche à Y64, arrêt à X16 contre le mur malgré gauche maintenue, saut et réception à Y64 puis marche vers la droite. Les relevés mémoire ne montrent aucune erreur de scheduler ni dépassement VBlank dans ces replays.
- 79 tests locaux, six builds z88dk et huit replays ciblés réussis. Sans options bit-identique. Fin de code fixe jouable 5D59h/5D3Ah, avec trace 5D8Dh/5D6Eh, banque 4 avec trace 3FE6h. Le scénario historique de creusement attend des positions de l’ancien contrôleur et reste à recaler sur une entrée naturelle. Le replay SMS comparatif, la descente avec caméra et les graphismes sources restent à valider. Aucun changement de victoire/post-carte.
- Archive `SMS2MSX-C002-player-terrain-4f625db.zip`, commit `31013ee8b9adc5a432afb224e5ab2c17e1b58d0c` sur `codex/validation-archives`, sous `artifacts/validation/`. SHA-256 `1e835857773a9ad851f2a520ec29ef26dfbc8200df5ee30092532171bab69bd1` revérifié après récupération. Aucune Action.

## P0 · Premier bloc creusable et palette de manche

- Branche `codex/c002-dig-palette`, source `cc136aac2ed7ec43e24ea64ba71b6057cdf108f2` sur `codex/c002-player-terrain`. H24 reçoit désormais le point d’appui SMS (+8,+16 depuis le coin de la boîte 16×16) en jeu normal. Au relâchement du déplacement, la boîte s’arrête pour permettre l’alignement dans une ouverture de 16 px.
- L’ancienne ROM reconnaît l’appui CTRL mais refuse le bloc. La nouvelle accepte l’appui au départ, joue les six phases, puis permet d’entrer au clavier dans le trou et de se réceptionner à (112,80) depuis (128,64). Quatre replays avant et quatre après, C-BIOS/Sony × ASCII8/16. Aucune injection. Les coordonnées lues par le replay servent uniquement à relâcher ou presser la direction.
- La palette statique reprend `Round_Setup` (CRAM 209Ah et substitutions 0/10 de `Round_SetColors`), avec bordure fixée à l’indice 0. Les vingt motifs d’animation 11Ch–12Fh sont décodés en Mode 4 depuis la banque 5 de gameplay, puis convertis en SCREEN 4. Les motifs de base préexistants ont été conservés. Le pingouin et l’œuf gardent leurs silhouettes provisoires. Le parcours complet, les variantes de creusement et la fidélité dynamique des couleurs restent ouverts.
- 79 tests locaux. Six builds z88dk, sans options bit-identiques. Code fixe tracé 5DA7h/5D88h et banque 4 3FCFh. ROM jouables ASCII8/ASCII16 `12ed6568a1f9013fc72a7ee47ddd3cc24d2342c02cc5d5082b17d90f128f1ee6` et `a617ed8ed387cc78bd52a1ecfb11705de4a0126b76f6ef4675357f451faf886b`.
- Archive `SMS2MSX-C002-dig-palette-cc136aa.zip` sous `artifacts/validation/`, commit `52bfa1f25e3ad7f5a2511d82288938e07a333a8a` sur `codex/validation-archives`, SHA-256 `88d78abcf56b27e5b597807907a93ae8e5b375cb8dccbce78a55f4ba14475ed1` vérifié après récupération. Aucune Action.

## P0 · Retour utilisateur sur les touches du build cc136aa

- Rejoué dans openMSX 22.0, 12 combinaisons (sans options, jouable et tracée × ASCII8/16 × C-BIOS/Sony). Les 12 reçoivent gauche/droite et Espace via la matrice. Sur les builds jouables, le mouvement va de X128 à X16 puis repart à droite. Espace fait passer Y64 à Y7 ou Y13 selon le profil. Le build sans options reste l’ancien prototype.
- L’injection de frappes hôte XTest dans la fenêtre sous Xvfb n’a déclenché aucun mouvement ni événement hôte observé, malgré la demande de focus. Le trajet clavier réel du poste utilisateur reste à isoler. Aucune régression ROM établie par la matrice, aucune retouche du contrôleur dans cette passe.
- ZIP simplifié remis dans le chat, avec uniquement les deux ROM jouables `cc136aa` sous des noms explicites. Fichiers comparés octet par octet avec le ZIP de validation publié à `52bfa1f`. Le cas utilisateur reste ouvert.

## P0 · Creusement en bas du niveau et cadence

- Branche `codex/c002-frame-pacing`, source `462c041e79d4351b66982a9360cb2bc4036cf083`. Le défilement peut dépasser 688 px, mais l’adaptateur H24, la conversion d’ancre et la mutation WORLD bornaient encore leurs entrées à l’ancienne limite. Le joystick/CTRL et les écritures utilisent désormais la même limite que la caméra du mode jouable. Les modifications de blocs restent bornées à la carte mutable.
- Quatre replays de départ sans injection montrent six phases, ouverture et réception. Le temps du premier CTRL à la phase 6 passe de 3,38–3,46 s à 1,38–1,44 s. H23 SMS observe 63 images. L’ajustement local utilise quatre services entre phases sur cette version MSX2, où le jeu ne se met pas à jour à chaque VBlank. C’est un réglage de durée observée, pas une correction de l’ensemble de la cadence de jeu.
- Quatre diagnostics `tests/openmsx/penguinland_lower_dig_probe.tcl` (ASCII8/16 et C-BIOS/Sony). Le débogueur place la caméra à 736 px et le pingouin devant un bloc classe 20h de la dernière plateforme. CTRL est accepté et les six phases aboutissent à la mutation VRAM 1/3 vers 25/27. Le blocage initial a été reproduit séparément dans la version intermédiaire : même appui accepté, zéro mutation après les six services de phase. Parcours naturel intégral encore à valider.
- 79 tests hôtes, plus le cas H24 hôte en mode jouable à 736 px sous UBSan. Six builds z88dk, sans options bit-identiques, banque 4 avec trace 3FCFh, fins du code fixe 5DA7h/5D88h. ROM jouables ASCII8/16 SHA-256 `b21a49cf2da1961c547f41487f350c8a3d98549aa99dbfacba3bbabb16bcf3aa` et `2eb50a347194d7462f0fadd0fb42048de338bfea85e0276893553136386e571a`.
- Les 90 motifs de base du décor correspondent pixel par pixel, avant réduction SCREEN 4, à la banque de gameplay SMS et aux orientations de l’index. Ce contrôle porte sur l’atlas. L’agencement affiché, les variantes dynamiques et le sprite du pingouin restent ouverts.
- Archive A `SMS2MSX-C002-lower-dig-462c041.zip`, commit `1d655eb6a55115cd2fc24e306dcd97fd9a401135`, chemin `artifacts/validation/SMS2MSX-C002-lower-dig-462c041.zip`, SHA-256 `4ab2709ebea1832152616ee6bcaba262f191a89385fce647d7146309c183b776` revérifié à distance. Aucune Action.

## P0 · Poses SMS du pingouin et de l’œuf

- Branche `codex/c002-source-sprites`, source `9d9a6fa0b9847ddad37b5e6002ddf1ec522249ba`, directive lue sur main `823e70f`. Les poses de repos gauche/droite et l’œuf proviennent des tables d’objets 1452h/1843h et des motifs réellement chargés par Gfx_FrameUpdates en banque 3, tables 093Ah et 0926h. Les offsets SMS sont appliqués depuis l’ancre. Deux couches permettent jusqu’à deux couleurs par ligne et par morceau 16×16 dans la palette commune. La marche, le saut et le roulement utilisent encore ces poses fixes. Le haut du sprite reste soumis au clipping du backend et les couleurs sont réduites. L’agencement du décor reste ouvert.
- 79 tests locaux, six builds, ROM sans options bit-identiques. Banque 4 tracée 3DCDh (563 octets libres), banque 6 1199h, code fixe tracé 5D97h/5D78h. Code SAT en banque 6.
- 4 replays openMSX sur ASCII8/ASCII16 × C-BIOS/Sony ont comparé les 576 octets de motifs, l’ordre SAT, le changement de direction, les couleurs par ligne et l’absence de dépassement relevé. 4 replays CTRL ont ouvert le bloc. Trois se posent au niveau inférieur, celui Sony ASCII16 s’arrête à X114 au bord. 4 diagnostics placés à 736 px ont conservé les six phases et la mutation VRAM. Le parcours naturel complet et la comparaison visuelle avec un replay SMS restent à faire.
- Archive `SMS2MSX-C002-source-sprites-9d9a6fa.zip` à `b6bae02ec0bc2b57170b07a742cd2888aef45490` sous `artifacts/validation/`, SHA-256 `2577d753fab195aa5de96a9f8bfe83f6224a291aa8a81e579e88146e9114e00b`. Archive récupérée et empreinte revérifiée. Aucune Action.

## P0 · Couleurs de l’œuf au changement de direction

- ROM source `73521ed72cac55983cd9c3bcafa624cd594c9c0e`, branche `codex/c002-sprite-color-address`. Le V9938 lisait les couleurs des entrées 0/1 pour l’œuf placé aux entrées 8/9. R#5=54h masquait les bits d’adresse 7 et 8. R#5=57h en jeu actif permet les lectures propres à chaque sprite et conserve SAT AA00h, couleurs A800h.
- 4 replays de l’ancienne ROM et 4 de la nouvelle, ASCII8/ASCII16 × C-BIOS/Sony dans openMSX 22.0. Sur le même trajet gauche → droite → gauche, l’ancienne version modifie la zone de l’œuf au premier changement et la restaure au second. Dans les 4 captures corrigées, les pixels de la zone de l’œuf sont identiques dans les trois poses. Le pingouin change toujours de pose. Aucun dépassement relevé aux captures.
- 79 tests locaux et six builds. Les ROM sans options gardent leurs empreintes. Quatre replays CTRL ouvrent le bloc, trois poursuivent la réception, Sony ASCII16 termine au bord comme sur le jalon précédent. Les animations et la fidélité complète des couleurs restent ouvertes.
- Archive `artifacts/validation/SMS2MSX-C002-sprite-colors-73521ed.zip` au commit `f7e35d45d8a43f3ecb15aae23061451d379a5aab`, SHA-256 `abab56f830b2e5f5b4be5b11c9c7e473684c568fc64f1bd71dec047624eea1da` revérifié après récupération. Aucune Action.

## P0 · Pose de départ et sens du pingouin

- Source `09492d705192d569ecb2dfe4f794324965a96b01`, branche `codex/c002-penguin-facing`. Le convertisseur précédent lisait deux entrées avec un décalage d’un mot et interprétait un pointeur hors banque comme des motifs. Désormais il reproduit l’indirection de Gfx_FrameUpdates via 0938h. Les images SMS 1 (gauche et départ) et 2 (droite) proviennent de la banque 3 aux adresses 8000h/9400h.
- 4 replays openMSX C-BIOS/Sony × ASCII8/ASCII16. Contrôle indépendant du masque opaque de chaque pose en décomposant les huit tuiles SMS et en les comparant aux motifs lus en VRAM. Séquence gauche, droite, gauche confirmée dans la SAT. Pixels affichés de l’œuf stables et motifs/couleurs de celui-ci identiques au jalon précédent. Les poses restent statiques, la conversion des couleurs SCREEN 4 reste approximative.
- 79 tests hôtes, six builds dont sans options bit-identiques. 4 replays CTRL ouvrent le bloc. Trois poursuivent la réception. Sony ASCII16 termine toujours au bord X114 comme au jalon précédent.
- ZIP `artifacts/validation/SMS2MSX-C002-penguin-facing-09492d7.zip`, commit `71de6e52127edcc61a755ce3e2a9a7765f1314d2` sur `codex/validation-archives`, SHA-256 `a35c396cf63c5dabd0ddbf76f73d1d1a20933fb4c7e2b1a731498fd83cc0f4ad` revérifié après récupération. Aucune Action.

## P0 · Réactivité des déplacements et du saut

- Source `8510f7d7027df4fa538c595e45854c0231d3807e`, branche `codex/c002-responsive-movement`. La SAT du pingouin et de l’œuf utilise désormais leur limite démontrable de six couches par ligne au lieu de recompter les lignes pour chaque sprite. Elle conserve le clipping, le traitement de D8h et le terminateur. Au relâchement de la touche de saut en montée, la vitesse verticale est divisée par deux, comme la règle SMS dans Object_Gravity, avec l’arrondi du moteur provisoire.
- 4 replays chronométrés avant et 4 après sur C-BIOS/Sony × ASCII8/16. À la plateforme de départ, cadence 9–10 → 24–26 mises à jour/s au repos, trajet gauche de 8–10 → 20 px pour le même appui. Saut court environ 0,8–1,1 s après, saut maintenu environ 1,8–2,1 s. La physique 8.8 d’origine et la cadence pleine restent ouvertes.
- 4 replays de poses vérifient motifs et couleurs identiques au jalon précédent, aucune surcharge VBlank observée. Le petit défaut signalé de la pose droite reste à isoler. Les 4 replays CTRL ouvrent le bloc et se réceptionnent (112,80). 79 tests hôtes, six builds sous limites, défaut bit-identique.
- ZIP `artifacts/validation/SMS2MSX-C002-responsive-movement-8510f7d.zip`, commit `e45dc6d554482e9d92ebbeb78058199736027c8e`, SHA-256 `ae56cf5cc7bcca660af5ac26c56a9d5479a7c08641e080146fbe22f00e46fca9`, revérifié après récupération. Aucune Action.

## P0 · Recul de caméra pendant la descente

- Source `64890585cc0230169c93515d29f079071fd7e04e`, branche `codex/c002-smooth-camera`. Les deux acteurs alimentent une cible de caméra qui progresse de deux pixels maximum par mise à jour. Les rangées PNT hors écran sont envoyées par blocs de 32 octets dans le même VBlank, avant la publication de R#23.
- 4 diagnostics de chute avant et 4 après sur C-BIOS/Sony × ASCII8/16. Après placement du joueur en haut d’une chute, la simulation normale affiche avec l’ancienne ROM des bonds jusqu’à +15 px et des reculs de 7 px. La nouvelle ROM affiche exactement 24 pas de +2 px jusqu’à 48 px, sans dépassement VBlank. Quatre diagnostics de caméra jusqu’à 160 px passent aussi sans dépassement, contre un dépassement relevé par scénario sur l’ancienne ROM. Le parcours complet au clavier n’a pas été reproduit.
- 4 replays CTRL au clavier passent jusqu’à la première réception. 79 tests locaux, six builds sous les limites et ROM sans options bit-identiques. Aucune Action.
- Archive `artifacts/validation/SMS2MSX-C002-smooth-camera-6489058.zip` au commit `39447901152fbdc35c433e5bd398bb4facda973e`, SHA-256 `80ac43c006439bd251438b5d2f3c65e5c644f7dfe044c92b3d6148aeacc30e72` revérifié après récupération.

## P0 · Animation de marche du pingouin

- Source `dc2fa8b` sur `codex/c002-walk-poses`, base défilement corrigé. Les deux premières poses distinctes de marche SMS (7/9 à gauche, 8/10 à droite) alternent pendant un déplacement au sol. La pose de repos revient à l’arrêt. Le rythme utilise le compteur MSX2 actuel, la séquence complète, le saut et la fidélité de la cadence SMS restent ouverts.
- 79 tests locaux, six builds sous limites, sans options identiques. Quatre replays clavier vérifient les deux poses par sens, les indices de l’œuf et l’absence de dépassement VBlank. Quatre replays CTRL réussissent jusqu’à la première réception. Aucun parcours complet effectué.
- `artifacts/validation/SMS2MSX-C002-walk-dc2fa8b.zip` au commit `448bc6f4e94745120f3057cc9bfac6536c7ee6a4`, SHA-256 vérifié `0683fe06675b105079429a8c62d4437bb8263399a666572538774080fd0f53ad`. Aucune Action.

## P0 · Pose aérienne dans les deux sens

- Source `b67eb55519b35e509d70918da42520b7111a495b`, branche `codex/c002-air-poses`. Audit B013 : les descripteurs du convertisseur sont déjà décodés en Y signé, X signé, motif non signé. L’art provient de la table dynamique de la banque 3. Les premières poses aériennes SMS 11h et 12h s’affichent en l’air selon le sens, le sol sélectionne de nouveau la marche ou le repos. Les couches identiques (pixmap et couleurs) sont mutualisées pour garder l’atlas à 1 984 octets sur 2 048. Les poses aériennes suivantes et les lois de mouvement ne faisaient pas partie de ce changement.
- 79 tests hôtes, six builds sous les limites, sans options bit-identiques. Quatre replays clavier C-BIOS/Sony × ASCII8/16 vérifient les poses aériennes dans les deux directions et le retour au sol, sans dépassement relevé. Quatre replays CTRL passent jusqu’à la réception. Parcours complet et comparaison SMS/MSX en mouvement restent ouverts.
- Archive `artifacts/validation/SMS2MSX-C002-air-poses-b67eb55.zip` au commit `e180775ebac40d9b56a0e073a8a04cd8c7cae876`, SHA-256 distant vérifié `e8afce568a31bff19093adc34c539ebf27eef25a2877d968324b103d74114527`. Aucune Action.

## P0 · Impulsion et gravité du saut

- Source `9ed946f`, branche `codex/c002-jump-impulse`. B012 (`99f5c04)) : sonde à 40 px au-dessus de l’ancre du pied, impulsion 8.8 de −3,5 px/service en classe 00 et −2,5 si masquée E0 non nulle. Intégration subpixel avec gravité 20h et réduction à la libération. L’état de bonus C2A9, les sondes exactes de réception et le déplacement latéral SMS restent ouverts. La collision conserve la boîte actuelle.
- Quatre replays clavier C-BIOS/Sony × ASCII8/16, tous démarrés normalement. Vitesse lue après le premier service −864/256, après application de la gravité à l’impulsion −896/256. Sommet Y43 sur appui bref et Y13 sur appui maintenu, départ et réception Y64. Pas de dépassement VBlank dans ces cas. Le cas du plafond solide n’a pas été rejoué dans openMSX. Quatre replays CTRL passent jusqu’à la réception.
- 79 tests hôtes, six builds sous limites, sans options bit-identiques. Archive `artifacts/validation/SMS2MSX-C002-jump-impulse-9ed946f.zip` au commit `b939db5626aed0778fb2c1606ff0a9346de04ed3`, SHA-256 distant vérifié `46bfecdc7adb0a22dcc08906a6082bd1ba1a039dadbb7f97e49f30c2b417631d`. Aucune Action.

## P0 · Sondes d’appui du pingouin

- Source `d4910d7`, branche `codex/c002-foot-probes`. B011/B012 : l’appui et la réception sondent les classes aux deux points X±5 depuis l’ancre, masque E0 et exception B0 à droite. Le balayage pixel par pixel et les collisions latérales/plafond restent ceux du port. C19C reste à zéro et la réception n’émule pas encore toute la FSM SMS.
- Quatre replays clavier de saut retombent à Y64. Quatre replays de creusement descendent jusqu’à Y80, dont Sony ASCII16 à X110 au lieu de X112. Aucun dépassement VBlank observé. L’exception B0 n’a pas été exercée sous openMSX et le parcours complet reste à valider.
- 79 tests hôtes, six builds sous limites, sans options identiques. Code fixe tracé 5E9Eh/5E7Fh, banque 4 3EC6h. Archive `artifacts/validation/SMS2MSX-C002-foot-probes-d4910d7.zip` au commit `0ae54e5a97a435077aefc51d591a06564564ed40`, SHA-256 distant vérifié `0538798baa874c5b92722156d8e3d1cc3535500fec49cd82fff6047bbda80643`. Aucune Action.

## P0 · Sondes latérales et première descente avec caméra

- Source `d142c228614ade611bf958a173497ec4b9b04af7`, branche `codex/c002-side-probes`. Object_ProbeSide reconstruit depuis 07C8h et table 0828h : X ±6 de l’ancre dans le sens du mouvement, pied Y−1 et Y−13, masque E0. Le balayage MSX2 reste par pixel et plafonds, poussée, règles d’état SMS supplémentaires et C19C restent hors du correctif.
- Replay clavier normal à droite, CTRL, ouverture, puis déplacement vers le vide. Quatre combinaisons ASCII8/16 × C-BIOS/Sony atteignent Y128, caméra +16 sans recul ni pas observé supérieur à 2 px. La même séquence descend aussi sur la ROM précédente, avec des X finaux distincts. Les huit cas de descente (avant/après) enregistrent chacun un dépassement VBlank. Les quatre replays mur s’arrêtent à X14 puis repartent. Les quatre replays saut et les quatre replays de réception après le premier creusement passent. Le parcours complet et le replay SMS apparié restent ouverts.
- 79 tests hôtes, six builds sous limites, sans options identiques. Tracé code fixe 5EACh/5E8Dh, banque 4 3F25h. ZIP `artifacts/validation/SMS2MSX-C002-side-probes-d142c22.zip`, commit `61f6893f1f33ddb45c8415210a315f47ba7975a1`, SHA-256 distant vérifié `ce560bb551ce1399de42474070382d1a421b43381ad9df67e7977d4c8f154687`. Aucune Action.

## P0 · Saut contre les murs et budget VBlank à la réception

- Source `84ed5f99e4c0e86e696b3102d83dad819b65f49d`, branche `codex/c002-vblank-color-range`. Le balayage ascendant reprend les deux sondes SMS à X±5 de l’ancre au bord supérieur. La réception conserve ses sondes d’appui. La préparation des rangées précède le VBlank, les écritures VDP partagent la page 2 et l’envoi de couleurs se termine au dernier sprite modifié.
- Sur ASCII8/ASCII16 × C-BIOS MSX2/Sony HB-F1, huit replays au clavier sautent contre les murs X14 et X225, montent à Y38–41, puis retombent à Y64. Quatre essais de plafond démarrent avec un placement par le débogueur sous un bloc solide à (48,96), puis utilisent la touche de saut. Dans ces quatre cas le saut est consommé et Y reste à 96. Quatre sauts libres et quatre replays de creusement passent. Quatre descentes au clavier atteignent Y128, caméra 16, avec zéro dépassement VBlank contre un par replay sur le candidat précédent. Le parcours intégral et la comparaison SMS/MSX appariée restent à effectuer.
- Six builds z88dk via `tools/mapper/build_level01_playable.sh`, code fixe tracé 5DB4h/5D95h et builds sans options bit-identiques au candidat précédent. 79 tests locaux. Aucune Action.
- ROM ASCII8 SHA-256 `bd02c6b7f46ae9c1a840160eca8886e84a6c46ded639ecbc3ecf61ad6a3386c8`, ASCII16 `e08efe1d1ba02af452b4df4da3be9c8706b2b0a1765e686463f2a9536d48267a`.
- Archive `artifacts/validation/SMS2MSX-C002-wall-vblank-84ed5f9.zip`, commit `eb26aba48831823ff23a267bfb3206631f0aaaf5`, SHA-256 distant vérifié `19de191dd984b09fab8a048023b699ed2d9d0d8b74de07793261ade2c9045fb1`.

## P0 · Creusement pendant une mise à jour du défilement

- Source `8c85717f64899c848c836d13c7af6b5dbdd5d85b`, branche `codex/c002-dig-during-scroll`, basée sur le candidat mur/VBlank. Une pression CTRL mise en attente par un transfert PNT conserve ses coordonnées et son orientation au moment de la pression. Le moteur vérifie la classe WORLD courante avec cette origine, puis rafraîchit les tuiles avec la ligne du planificateur courant.
- Le test C `tests/test_button2_live.c` passe avec GCC et UBSan/bounds. Il simule un changement de ligne PNT, de position et d’orientation entre la pression et son traitement. Seul le bloc visé à la pression est détruit. Le franchissement exact de cette fenêtre de transfert a été testé côté hôte.
- Rejouer `tests/openmsx/penguinland_natural_descent_replay.tcl` avec `SECOND_DIG=1` et `PROBE_OUT` sur la ROM intégrée. Les quatre combinaisons ASCII8/16 × C-BIOS/Sony atteignent Y144, caméra 32, deux creusements et douze phases observées, zéro dépassement VBlank. Aucune écriture mémoire dans ce replay. Le parcours intégral et la comparaison appariée SMS/MSX restent ouverts.
- 79 tests de `sh devlab/validate-local.sh`. Six builds via `tools/mapper/build_level01_playable.sh` et ROM sans options bit-identiques. Banque 4 tracée 3F0Ah, banque 6 1B5Ch, code fixe tracé 5DB4h/5D95h. Aucune Action.
- ROM ASCII8 SHA-256 `6cd42baa97c4fd1c55692a8b57996f9c8a5b24ab640be740cb7792aaf48a0676`, ASCII16 `b72b292c2c6000fa22d373c4a0431843e0c021b2714923c0518d06737669c1db`.
- Archive `artifacts/validation/SMS2MSX-C002-dig-scroll-8c85717.zip`, commit `cb96944631dc5cdfd7b17ca3862f7589a0c11cde`, SHA-256 distant vérifié `b0155fb6f07698c33ebca389c1d23f95c3683437c10dd8e3afd70698822d9794`.

## P0 · Comparaison SMS/MSX2 du saut après approche latérale

- Replays `6d5239a` sur `codex/c002-paired-wall-replay`, ROMs MSX2 `8c85717` (aucune modification du runtime dans ce jalon). Sur Gearsystem, `tools/re/penguinland/replay_h16_button2.py --wall-jump left|right --screenshot ...` démarre normalement le jeu puis n’envoie que les commandes. Sur openMSX, `PAIRED_SMS=1` et `WALL_KEY=16|128` activent les captures et un appui de saut de 0,4 s.
- À gauche, ancre SMS X21,6875 et MSX2 X22. Les deux décollent et retombent à Y80. À droite, l’œuf SMS passe de X184 à X231 durant l’approche du joueur, qui s’arrête à X216,5. Le joueur MSX2 atteint X233, avec l’œuf du scénario H28 initialisé à X103,25 et sans poussée intégrée. Le cas droit confirme le saut MSX2 au mur et révèle une divergence d’interaction avant le saut. Il ne fournit pas une équivalence SMS du mur droit.
- Sommet échantillonné de l’ancre du pied à Y30,125 sur SMS, Y41–45 sur MSX2. Même durée nominale d’appui, horloges de service et échantillonnage différents. Les huit replays openMSX (deux directions, deux mappers, deux machines) retombent à Y80. Quatre replays de deux creusements atteignent Y144, caméra 32. Le test de descente lit maintenant D80A/D80B, compteur VBlank 16 bits, zéro dans les quatre cas. 79 tests locaux passent.
- Prochaine intégration gameplay côté Codex : démarrage œuf naturel et transfert de Vx via Penguin_PushEgg (13E9h, sondes X±9 avant transfert), en séparant le bootstrap H28 des replays normaux. A reste sur Gangow/Cameel. Pour éviter une collision de budgets, la banque 4 tracée est à 3F0Ah et la banque 6 à 1B5Ch sur 4000h dans la ROM testée.
- Archive `artifacts/validation/SMS2MSX-C002-paired-wall-6d5239a.zip`, commit `84fd35e67056320ee78bcb179b4df378d7618b44`, SHA-256 distant `bbd2b80178b7969090a2dbc13ba08ad6cba93df57315c3154f01806d692b3e59`. Captures et traces, aucune ROM SMS ni BIOS, aucune Action.

## P0 · Placement naturel et poussée de l’œuf

- Source `e3f6c40ec9ac25bfa9386cf1a0494a8d8b0120b7`, branche `codex/c002-natural-egg-push`. Niveau 1, œuf en état 12h à l’ancre (184,80). La poussée au sol utilise le point avant du joueur (0BB2h) et les sondes de l’œuf X±9, pied Y−1/Y−13 (13E9h). Cette tranche transmet le déplacement horizontal actuel du joueur à l’œuf quand les pieds sont à la même hauteur. Alignement vertical, inertie et rebond SMS restent à intégrer.
- `tests/openmsx/penguinland_egg_push_replay.tcl`, `EGG_X_ADDR` extrait du symbole `_pl_preview_egg_x` dans la map, `PROBE_OUT` obligatoire. Huit replays au clavier (tracé et non tracé, ASCII8/16 × C-BIOS/Sony) démarrent joueur X136/œuf X184 à Y80 et atteignent joueur X212/œuf X232. La paire SMS observée donnait X216,5/X231. Aucun dépassement VBlank. Quatre replays non tracés de deux creusements atteignent Y144, caméra 32, zéro dépassement. La poussée vers la gauche et la chute après poussée restent à rejouer.
- Six builds via `tools/mapper/build_level01_playable.sh`, ROM sans options identiques, 79 tests hôtes. Code fixe tracé 5DE8h/5DC9h, banque 4 tracée 3F70h et banque 6 CODE+RODATA 1CE3h. Pour A : le calcul de poussée occupe 0187h en banque 6 et la marge restante en banque 4 tracée est 0090h. Confirmer la prochaine allocation d’acteur avec C.
- `SMS2MSX_EGG_H28_START=1` conserve le placement de diagnostic. L’ancien validateur H28 action/contrôle reste rouge sur son attente SAT (2 entrées attendues, 10 observées) et son trajet (Y80 attendu, Y64 observé). Ces valeurs sont aussi reproduites sur le build précédent `8c85717`. Ce replay ne valide pas la transition H28 dans ce jalon.
- ROM ASCII8 SHA-256 `4302ddd1d9f3d26c208e5b51b5849a945b820cfadd00238bafabb98f403956f8`, ASCII16 `e155d07e8778d650eb87f9b9052a3aa925e811843c2593c05f18bf3d80fb7eca`. Archive `artifacts/validation/SMS2MSX-C002-egg-push-e3f6c40.zip`, commit `9cb8d18d4feb9a3c187c041729e2ad3e7af43718`, SHA-256 distant vérifié `82dfd84383b2868959bffe5ccade06da7c9a01d0f0caccd55e464581692f6da5`. Aucune Action.

## P0 · Poussée à gauche et chute naturelle après creusement

- Scripts `ab34ef7` sur `codex/c002-natural-egg-fall`, ROM gameplay `e3f6c40`. Sur les quatre combinaisons ASCII8/16 × C-BIOS/Sony, le pingouin saute par-dessus l’œuf, revient vers la gauche et pousse l’œuf jusqu’à X154–156. Aucune injection mémoire.
- Sur les quatre combinaisons, pousser à droite puis creuser avec CTRL déclenche un creusement en six phases. L’œuf passe de 12h à 13h puis revient à 12h sans perte de manche, WORLD Y80 → Y96, caméra 0 → 16. Gearsystem 3.9.25 reproduit le même enchaînement au départ normal sur SMS : X231, états 12h → 13h → 12h, Y SCREEN final 80 + C15B 16 = WORLD Y96. MSX2 X232. Le temps par service et l’inertie ne sont pas comparés.
- Reproduire avec le replay openMSX `penguinland_egg_push_replay.tcl`, `PUSH_LEFT=1` ou `DIG_AFTER_PUSH=1`, et côté SMS `replay_h16_button2.py --wall-jump right --dig-after-push`. 79 tests locaux passent. Archive `SMS2MSX-C002-natural-egg-fall-ab34ef7.zip`, commit `7a6353c04957b96771ddbcb6fef3f755c0252354`, SHA-256 distant vérifié `e6939c23f3a03b1ca08070c4114b7d8ffce66afab16f3911bf30f4c5964edd13`. Aucune Action.

## P0 · Roulement de l’œuf repris du Z80

- Source `e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20` sur `codex/c002-egg-roll-8-8`. La tranche de `Penguin_PushEgg` au sol transmet Vx et efface les vitesses si les sondes bloquent. Après le test terrain de l’état 12h, `Egg_Roll` reprend les sondes X±9/Y−1/Y−13 et inverse Vx en cas de blocage. `Egg_RollAnim` cumule Vx dans C28C, `Egg_MoveX` avance avec l’ancien Vx puis applique le freinage signé 10h. `Egg_SetHitbox` applique la correction de Vx du tableau 1852h. `Egg_StartFall` efface Vx dans le cas non couru.
- Adaptations ou branches encore absentes : conversion du Vx entier actuel du pingouin, contact limité aux pieds à même hauteur et au sol, pose et boîte de l’œuf fixes, états de course/sur l’œuf, interaction inverse de l’œuf avec le joueur (1590h), collisions avec les autres objets. Le réglage du joueur et la parité SMS service par service restent ouverts.
- 79 tests hôtes et test C autonome avec UBSan pour le rebond, le freinage et l’ajustement angulaire. Douze replays openMSX ASCII8/16 × C-BIOS/Sony valident poussée à droite, poussée à gauche avec mouvement après relâchement et chute Y80→96 avec caméra 16. Six builds, ROM sans options identiques. Code fixe tracé 5DE8h/5DC9h et banques 4/6 à 3F4Fh/1DD8h.
- SHA-256 ASCII8 `c5ea7dd6685a54e902e27e20da295465330e617f04541298f5dba9edfe580160`, ASCII16 `092470bc87a9f2fd162b6dcd43c6183dbb39b1e386ff3cc615aeaf3d0dfee6bf`. Archive `SMS2MSX-C002-egg-roll-e5c2bae.zip`, commit `93f9b272629bfebb0e4bb7a32761039f8d990e09`, SHA-256 distant `7509abcadb2e6bde6d1ab1c2e913784afd85a49367a22295a5e5b2bf54d6323e`. Aucune Action.

## P0 · Géométrie de contact joueur–œuf

- Source `af5e3510dd3523ab48d14656f222ab816d2b12e5` sur `codex/c002-egg-contact-z80`. Penguin_Init et Egg_Init règlent leurs boîtes à X−7/+7 et Y−14/0, indépendamment des sprites. Collide_PenguinPush et Range_Overlap testent le recouvrement vertical et le point X±8 dans l’intervalle horizontal de l’œuf. Penguin_PushEgg lit les sondes à partir du pied de l’œuf. Le port exigeait auparavant la même hauteur de pied et utilisait les limites des sprites. Ce jalon couvre le chemin de marche avec Vx non nul.
- Douze replays clavier ASCII8/16 × C-BIOS/Sony. À droite joueur X218/œuf X232, auparavant X212/X232, original SMS X216,5/X231. La poussée à gauche conserve le roulement après relâchement. Après creusement l’œuf se pose à Y96 et la caméra atteint 16. 79 tests locaux et test C avec UBSan pour les limites de contact. Six builds, ROM sans options identiques, banques 4/6 tracées 3F4Fh/1DD0h.
- Le Vx du pingouin, la branche de contact à Vx nul et l’alignement réciproque joueur/œuf restent à reprendre. L’écart final à droite reste mesurable.
- Archive `SMS2MSX-C002-egg-contact-af5e351.zip` au commit `028e71cfb3c32dbd58381175c280b8c5d436fad8`, SHA-256 distant `08cb56ad3ff2b905e5bfe3efb6bb83458a92d11a8f2b812e4b081157eaea6a8e`. Aucune Action.

## P0 · Sonde centrale d’appui du pingouin

- Source `077c755`, branche `codex/c002-player-center-floor`. Penguin_Walk (0D3E) et Penguin_Air (11D2) sondent X±5 pour le masque E0h puis excluent B0h à l’ancre centrale. Le port appliquait l’exclusion à la sonde droite. La condition supplémentaire E0h liée à l’animation du décor dans Penguin_Air reste ouverte, ainsi que l’ordre d’exécution complet des états.
- Test C local avec UBSan de la fonction extraite : B0h au centre rejette, B0h à droite avec appui à gauche accepte, sondes latérales vides rejettent. 79 tests DevLab. 16 replays openMSX (poussée droite/gauche, chute de l’œuf, deux creusements) sur ASCII8/16 × C-BIOS/Sony. Le trajet du second creusement relâche désormais la direction à la position cible plutôt qu’à une échéance fixe. Six builds, ROM sans options bit-identiques, banques 4/6 tracées 3F4Fh/1DD0h.
- Archive `SMS2MSX-C002-center-floor-077c755.zip`, commit `3b27e59885b2a005e639b15522284ecedaaefb0b`, SHA-256 distant `6f3246ca33221dffc0d6e908dff1e41a7cd2b35bb5fcd471a9badb0dce909549`. Aucune Action.

## Arbre de reprise Z80

1. Partir du checkpoint de C et du premier écart du parcours normal. Lire la routine Z80, ses appelants, tables et état avant de qualifier l’écart.
2. Si le code MSX2 reproduit la routine, conserver le port et passer à la première divergence suivante. Si l’écart vient d’une interface matérielle, isoler l’adaptation et conserver l’ordre des effets du jeu.
3. Si une garde, un calcul ou une transition diffère, traduire la tranche dont les entrées sont disponibles et écrire un test qui distingue le port précédent de la règle Z80. Si une entrée manque, identifier son producteur dans le Z80 et traiter cette dépendance ou poursuivre une tranche indépendante.
4. Compiler les deux mappers, contrôler les banques et les builds sans options, puis rejouer le parcours normal. En cas d’échec, isoler le premier service divergent avant d’étendre le chantier. Publier la tranche testée et repartir du prochain écart.

## P0 · Service de transition marche → saut

- Source `3b97c59` sur `codex/c002-jump-state-transition`. Penguin_Walk (0D3E–0D5C) contrôle le support avant de dispatcher Penguin_StartJump. Celui-ci arme Vy et revient au dispatcher. Penguin_Air intègre au service suivant. Le port contrôle désormais le support au moment du saut et sépare les deux services. L’état de bonus et la FSM horizontale restent à porter.
- Le replay openMSX du saut observe Vy FC80h à Y64 avant le premier déplacement pour deux appuis, puis la réception. Vingt replays sur ASCII8/16 × C-BIOS/Sony, couvrant aussi la poussée dans les deux sens, la chute de l’œuf et deux creusements. 79 tests DevLab, six builds, sans options bit-identiques. Banque 4 tracée 3F76h, banque 6 1DD0h.
- Application de l’arbre : la classe E0 dépend de BgAnim_Tick et de Tile_AtPointRaw, avec filtrage commun au décor et aux sondes. Cette entrée manque encore dans le runtime. La tranche de transition saut est indépendante de cette intégration pour les cas testés. Prochaine reprise indépendante : Penguin_WalkInput, vitesse horizontale et ses appelants.
- Archive `SMS2MSX-C002-jump-transition-3b97c59.zip`, commit `1cbe5d5a96bd83960a1d4aa19029037082c56ec7`, SHA-256 `e96cddbbeb6b6f164feeb2e9b376ee0bf254406042a1eaf042ac7f3e24803ca1`. Aucune Action.
## Règle permanente de portage

- Branche `codex/source-first-porting`, consignes au commit `13cf46b3aade6703e2d24204e78be92b13adb9fd`. Pour revue par C : les routines Z80 disponibles guident l’implémentation. Les replays vérifient la correspondance et les écarts sont documentés. Appliquer la règle aux prochains travaux sur la poussée et le roulement de l’œuf. Vérifications : `git diff --check` et déclencheurs des workflows manuels.
