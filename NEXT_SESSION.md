GNG14M complément : zone08 REACH20/JUMP8 → 08→00 T2045, aucun acteur 4B ; log SHA `4e5895480046f41b361ff04a21ec691ff79181f28574fc14d8aa0439e4ee4213`. Archive privée diagnostics SHA `52bb2f104e4218021f5709077e332147dae6febb0495cd59131cbb8b1a4d3f31`, non publiée sur GitHub.

GNG14M-CLOUD (19/12/2026) — [diagnostic des boss et preuves](games/GhoulsNGhosts/GNG-14M-CLOUD-BOSS-DIAGNOSTIC.md). Aucun changement de ROM ni de logique. ROM DEV SHA `54c2b16a...` vérifiée ; openMSX C-BIOS_MSX2 exécuté. Victoire zone05→18 T1558 reproduite. Zone07: défaite T831 avec stratégie de référence, T633 sans cible 32, T1754 avec saut période 8 ; aucun acteur 4B. Nouveau script `analyze_boss_route.py` compilé et exécuté sur les journaux. Six boss 07/08/10/11/14/15 restent ouverts. Shell GitHub DNS bloqué ; `zcc` absent, doctor/validate-local/framework-check non certifiés. [Rapport complet](games/GhoulsNGhosts/GNG-14M-CLOUD-BOSS-DIAGNOSTIC.md). Aucune CI lancée.\n\nGNG14L-CLOUD — [qualification cloud et deuxième victoire](games/GhoulsNGhosts/GNG-14L-CLOUD-QUALIFICATION.md). Standard récupéré au SHA exact, DEV reconstruit bit-identique. Zone05→18→06 validée au clavier DEV T1558/2271 et standard T1516/2095. Zone02 non-régression. Six combats restent ouverts (7/8/10/11/14/15). Oracle SMS zone14 600 ticks exacts, CA20 T438 reproduit. DevEnv ASM/openMSX/Gearsystem opérationnel ; framework-check bloqué par zcc/m4.

GNG14L-DEV — [menu 00–21 et combat gagné](games/GhoulsNGhosts/GNG-14L-DEV-MENU.md), GNG14L-dev.rom SHA `54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619`. 22 choix clavier exacts; victoire zone02, transitions 02→17→03 aux ticks 555/1027 sur DEV et standard. Sept autres combats ouverts. [Prompt cloud](games/GhoulsNGhosts/GNG-CLOUD-HANDOFF.md).

GNG14L — [ordonnancement des files sources au tick logique](games/GhoulsNGhosts/GNG-14L-SOURCE-QUEUE.md), GNG14L-test.rom SHA `5fe77bc36121caf344c4cb7f3b4fc2cd88823b06ee71ea2cf1878adbc57747d5`. 1 800 ticks acteurs SMS exacts zones 5/11/14, 1 799/1 800 flags source exacts (CA20 Z14 T438 transitoire), 23 184 frontières générales avec un service 0684. 20 zones clavier et 8 boss PASS. Prochain lot : références SMS plus longues, combats/transition naturels et optimisation VDP. Témoin K conservé.

GNG14K — [budget VRAM et qualification des zones avancées](games/GhoulsNGhosts/GNG-14K-WIDE-BUDGET.md), GNG14K-test.rom SHA `bc3b550d528272f149b750a71f298a21b496ff330964951010f98d895b193640`. 32 tuiles/callback (zone13 job réel 50), parcours clavier 20 zones ×1200 ticks, huit dispatchs boss PASS. Traces déterministes avec RNG contrôlé exactes 17/20. Divergences 5/11/14; portes source CD3A/CA20 liées au rythme des VBlank. Prochain lot : service source 0684/0692 indépendant du rendu, comparaison SMS, combats et transitions. Candidat optionnel, GNG14J témoin.

GNG14J — [renderer générique asynchrone](games/GhoulsNGhosts/GNG-14J-GENERIC-ASYNC.md), GNG14J-test.rom SHA `9a7e0a1d8b831b2ff053dd9b2ad3b7652a864b6f8286810db3851e7607f6cf9a`. Candidat optionnel, base GNG14I. 22 initialisations, 20 zones générales défilées, 244 pages et 4 131 descripteurs exacts ; zone5 14,00→42,24 ticks/s. FIFO bitmap séparée non retenue. Prochain lot : quota de replay des tuiles par fenêtre, parcours des zones avancées et pause/reprise. Le rapport contient les commandes de rebuild et qualification.

GNG14I: [préparation asynchrone des motifs du joueur, double cache](games/GhoulsNGhosts/GNG-14I-PREWARM.md), GNG14I-test.rom SHA 0695e9c54ff18aa4cfb20ebeb2f92731dd99c969b7b1c67d50029bfc0ecf34cf. Zone1 18,290 SAT/s, 3,060 ms, 55,993 ticks/s; gap visuel combiné 100,138 ms. Transition clavier atteinte, plantes vérifiées. Candidat optionnel; GNG14H témoin. Suite: préparation des descripteurs bitmap et réduction d'accès VRAM.

GNG14H: [cache par plages, admission concurrente](games/GhoulsNGhosts/GNG-14H-RANGE-ASYNC.md), GNG14H-test.rom SHA 6245ce1f07b2a3d60bdb940d82625158531b0f944deb3ea17928c3e94a646a77. Zone1 coût SAT 3,605 ms, 56,331 ticks/s, 48,272 changements combinés/s. GNG14G témoin. Suite: préparation des motifs du joueur dans réserve indépendante pendant CE actif.

GNG14G: [cache des motifs par génération](games/GhoulsNGhosts/GNG-14G-SOURCE-CACHE.md), ROM locale GNG14G-test.rom SHA c3d9439d84a2654c12e6994516206889dbeda662bba32596f08036d9543eafac. Zone1 17,016 SAT/s et 4,188 ms SAT, 55,268 ticks/s, plantes zone1 0/13056. Candidat optionnel, GNG14F témoin corrigé. Suite: invalidation par plages et ordonnancement CPU/VDP.

GNG14F: [correction plantes des deux couloirs](games/GhoulsNGhosts/GNG-14F-PLANT-CORRIDORS.md). ROM locale GNG14F-test.rom, SHA 6ed50f09457c599584e877620db4be00cb10d7265a7d58afb9c1483d0712fa15. Zone1 8462→0 pixels erronés/13056, zone0 0/2304, traces identiques. Prochain chantier cache par génération.

GNG14E: [profilage/cache et transferts SAT](games/GhoulsNGhosts/GNG-14E-SPRITE-PROFILES.md). 617/831 cellules déjà identiques. Les rafales CPU baissent le coût SAT Z1 de 5,527 à 5,040 ms, mais les changements combinés échantillonnés baissent de 46,510 à 42,205/s. GNG14B reste le candidat. Prochaine décision: cache par génération source, instrumenter précisément les producteurs de masques/encres.

## 18 décembre 2026 — GnG GNG14B, dernier candidat

Directive du propriétaire: distinguer le contrat logique de jeu, établi par l'ASM SMS, des choix de mise en œuvre imposés par l'architecture Sega. Étudier librement les architectures de rendu MSX2, réorganiser les données et le travail CPU/VDP selon les mesures, en préservant les comportements, collisions et la cadence du jeu. Cette précision prévaut pour les prochains lots.

ROM locale `GNG14B-test.rom`, ASCII8 1 Mio SHA-256 `b82b0ce207eb5121bdaa6050b1ada68f21259022d117810e002d43aaaa96a4ec`. Profil GNG13K + `GNG_LANCE_DIRECT=1`. [Rapport GNG14B](games/GhoulsNGhosts/GNG-14B-LANCE-SAT.md). Coût SAT zone1 6.058→5.527 ms, publications 13.460→14.151/s, ticks stables; états visibles échantillonnés mixtes. Naturel, plantes, sorts et fixture lance PASS, pilote audio inchangé. Conserver GNG13K comme témoin. Prochain chantier: mesurer les mises à jour des poses/SAT et les fenêtres CE sur un parcours naturel plus long.

GNG14C: [architecture V9938 et banc de transferts](games/GhoulsNGhosts/GNG-14C-TARGET-ARCHITECTURE.md). SCREEN4 présente une perte colorimétrique minimale de 4,811%/7,818% des pixels des couloirs; HMMM/OUTI/OTIR/HMMC comparés à 50/60 Hz avec lecture exacte. Conserver SCREEN5. Étudier une préparation indépendante des motifs, couleurs et SAT en VRAM cachée, publication cohérente au VBlank.

## 18 décembre 2026 — GnG GNG13K, candidat jouable

Dernier candidat local `GNG13K-test.rom`, SCREEN5 ASCII8 1 Mio, SHA-256 `bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62`. Rebuild complet à partir de la source avec `GNG_BITMAP_PAIR=1` (profil GNG13H) byte-identique au prototype. [Rapport GNG13K et commandes de reprise](games/GhoulsNGhosts/GNG-13K-BITMAP-PAIR.md). Qualification des paires/singles, pages, simulation, plantes, parcours naturel, sorts et pilote audio terminée; gain modeste en cadence, plus net dans le deuxième couloir. L'option reste explicite. Le prochain lot doit reprendre les sauvegardes indépendantes du renderer asynchrone GNG13I en rendant les descripteurs de transaction compatibles avec les rectangles groupés de GNG13K, contrôler simultanément géométrie, propriété des pools, mutations et échéances. Comparer à GNG13K et conserver GNG13H historique.

Local: ROM dans `D:\Downloads\__Projets\SMS2MSX\!Portages\Ghoul's n' Ghosts`, source et build dans `gng-worktree`, DevEnv-v1.1 + Python 3.13 (Pillow 13.0.0, SkoolKit 10.2) et preuves dans `~/sms2msx-gng-lab` sous WSL Debian. Reprise cloud par la branche active, le manifeste des entrées privées et la procédure du rapport.

GNG13L: [concurrence des sauvegardes groupées](games/GhoulsNGhosts/GNG-13L-ASYNC-PAIRS.md). Les captures de paire/union, les deux pools et le service non bloquant sont qualifiés dans les routes. Les variantes deadline, dirty et foreground restent inférieures au candidat GNG13K en cadence graphique; aucune nouvelle release. La suite concrète consiste à examiner le HMMM en place de la page propre cachée (224px), la copie de 16px depuis le front et l'arête CPU. Précaution technique centrale: protéger les lignes source de la copie en place avant tout upload d'arête. La fixture direction/overlap et l'arbre de décision sont décrits dans le rapport. Le candidat privé et les preuves GNG13K sont archivés dans `GNG13K-candidat.zip`.

GNG14A: [HMMM en place et garde des uploads CPU](games/GhoulsNGhosts/GNG-14A-INPLACE-SCROLL.md). Fixture générique sûre à 50/60 Hz, quatre contrôles de corruption volontaires; runtime zone1 qualifié sur 23 anciennes pages propres. Pas de gain robuste de cadence. Prochaine décision à partir du profilage CPU/CE/SAT du témoin GNG13K et du profil dirty+cache, sans réessayer les paramètres rejetés.

## 18 décembre 2026 — GnG GNG13I, rendu asynchrone

Branche active `development/gng05-spell16-cram`, référence jouable GNG13H (`44c405d`, SCREEN5 ASCII8 1 Mio, SHA-256 `8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2`). Les comptes rendus GNG13E à H sont les références historiques immédiates. Reprise des sauvegardes indépendantes validée dans [GNG-13I-BACKUP-OWNERSHIP.md](games/GhoulsNGhosts/GNG-13I-BACKUP-OWNERSHIP.md), avec arbre de décision, résultats et commandes de reproduction. Aucun profil expérimental retenu en release; la cadence SAT et le retard caméra doivent encore être améliorés. Prochain chantier: éliminer les restaurations hors intersection puis mesurer la réutilisation des générations bitmap partiellement identiques.

Local Windows: copie de travail `D:\Downloads\__Projets\SMS2MSX\gng-worktree`, ressources privées dans `!Portages\Ghoul's n' Ghosts` dont le témoin `GNG13H-test.rom` et la SMS headerless, DevEnv-v1.1.zip à la racine du dossier SMS2MSX. Dans Debian WSL, `~/sms2msx-gng-lab` contient DevEnv-v1.1, le témoin `base.rom`, les cartes, sorties des tests et ROM expérimentales. Les scripts sont suivis par Git; aucun actif privé requis pour rejouer l'oracle avec le témoin du propriétaire.

GNG13J: [effacement sélectif, dirty HMMM, mesures d'état visible](games/GhoulsNGhosts/GNG-13J-DIRTY-SCROLL.md). Le préfixe conservé lors d'un HMMM est validé; les générations bitmap successives ne fournissent aucun préfixe exact réutilisable dans le corpus. Dirty zone1 améliore légèrement SAT/s et les transitions de l'état visible sans gain important de simulation. Le profil de production reste GNG13H. La prochaine mesure est le regroupement des cellules bitmap horizontales physiquement contiguës (ordre, atlas, sauvegardes, restauration), avant qualification de la cadence.

## 14 décembre 2026 — Ghouls Duo, base 91507d8

SCREEN 5 ASCII8 512 Kio. SHA-256 c219d8b71982f69468f573c0c1166b4dd89ea92ec32cd94b7e7f66cd5408f8c3.
Dans games/GhoulsNGhosts/msx2, atlas.py et paint.asm traitent les cellules 78 à BE de la première zone. Le V9938 sauvegarde le décor par HMMM et dessine par LMMM transparent. Quand le VDP est occupé, les sprites matériels prennent le relais. Les couleurs peuvent alors varier. Les poses d’Arthur restent matérielles.

Depuis la racine avec le DevLab actif, fournir les entrées privées hors Git. STUDY désigne ghouls_n_ghosts_sms_enemies_study.zip. Sans cette variable les oiseaux viennent de la SMS.

    d=games/GhoulsNGhosts/msx2
    STUDY="$ENEMIES_ZIP" python3 "$d/build.py" "$SMS" --arthur "$ARTHUR_ZIP"
    bash "$d/reference.sh" "$SMSPLUS" "$SMS"
    python3 "$d/actors.py" --route
    python3 "$d/actors.py" --ladder
    for test in facing visual_replay chest_check cadence; do python3 "$d/$test.py"; done

Sous openMSX, deux parcours de 1 800 pas, 4 341 contacts sur le premier, 748 pixels opaques vérifiés dans les deux sens et 298 mises à jour logiques en cinq secondes. Le scintillement en charge et le matériel réel restent à contrôler.

## 13 décembre 2026 — Coffres et stries après 8a8d769

Même construction ASCII8 avec --arthur et l’archive privée du lot précédent. SHA-256 reproductible 751fe3af80d61daa226d20fb9e33f879c967aa713015c4e4d48f6b4f54a52476. Palette de jeu inchangée. Les tests précédents passent séparément sur ce lot, dont 4 341 contacts, 117 pages et 300 appels en cinq secondes. Le nouveau test chest_check.py vérifie le coffre fermé puis ouvert et 35 mises à jour après effacement par impacts injectés. Voir docs/FRAMEWORK_LOTS.md pour les mesures sur les motifs et les limites.

## 13 décembre 2026 — Arthur argenté et coffres après 860257f

Essai privé ASCII8 SCREEN 5 en 512 Kio. Commandes dans games/GhoulsNGhosts/msx2/README.md. Deux constructions identiques avec --arthur. L’archive fournie reste hors Git.

ZIP 27cc93fc76490c4d660c32700df21237d7b2789ebc708adb9a21baef6322c39e
ROM d1338b85fae6f67a0ebe8ced1b3fed462e19f25762a64b28e0f27f224dbbca14

Rejeux séparés réussis sous openMSX et SkoolKit avec les références locales. actors.py aux deux départs, --actions et --route (1 800 mises à jour, 4 341 contacts, 117 pages et deux coffres), transition.py, verify.py -s5, cadence.py (300 appels sur cinq secondes contre 299 SMS, compteur de sauts 166), lifecycle.py, shops.py, audio_check.py, zones.py, bosses.py, ending.py, video_features.py et visual_replay.py. Les planches reconstruites présentent le détail maximal. Les couleurs de l’archive diffèrent volontairement des encres SMS. Contrôle physique, scènes saturées et décors après les deux couloirs à poursuivre.

## 13 décembre 2026 — SCREEN 5 ASCII8 après e93316e

Seule la cartouche ASCII8 hybride est produite par défaut. Source GNG-v1.2.sms sans en-tête. Deux constructions identiques avec build.py. Les anciens profils sont en pause. Les deux premiers couloirs, le titre et ROUND utilisent SCREEN 5. Pause, boutiques et zones suivantes conservent le moteur de repli.

Les tests du profil actif passent sous openMSX et SkoolKit. actors.py avec les deux départs, --actions et --route retrouve 1 800 états et 4 341 résultats de contact sur le trajet. cadence.py build/gng/ref-130.log donne 300 appels en cinq secondes contre 299 SMS, compteur de sauts à 166. transition.py retrouve 117 pages. verify.py -s5 mesure 120 IRQ sur deux secondes. Contrôles complémentaires réussis via shops.py, lifecycle.py, audio_check.py, zones.py (22 chargements), bosses.py et ending.py. Références locales préexistantes, tests lancés séparément.

visual_replay.py build/gng/refgfx/logo build/gng/refgfx/v260 donne zéro écart RVB sur ROUND après quantification, vingt indices remappés sur le logo et un déplacement maximal de deux pixels sur 482 images. video_features.py avec le chemin SMS vérifie 82 poses, les deux orientations et 192 paires de motifs statiques réparties sur deux zones. Restent les contours, les grandes poses, la fidélité des couleurs, les écrans de repli et les essais sur matériel réel. Détails et protocole dans games/GhoulsNGhosts/msx2/README.md.

cf752b83812586fb34c969f541f8b74b7ba651285ce24bff2926723afb015888  build/gng/gng-ascii8-s5.rom

## 13 décembre 2026 — Titre, cœurs et synchronisation après aa30898

Source unique GNG-v1.2.sms sans en-tête. Deux constructions identiques par build.py --all. Cartouche proposée en ASCII8 hybride de 512 Kio. Les autres variantes servent aux essais. Les données privées restent hors Git.

visual_replay.py build/gng/refgfx/logo compare le titre au relevé initial SMS Plus GX puis mesure 510 images openMSX. Vingt indices du logo remappés sur 47 104 pixels hors message, vingt palettes observées et clignotement actif. Déplacement horizontal maximal réduit de quatre à deux pixels sur cet essai. Les cœurs restent visibles à X=235–243 quand leur motif est actif. Le score supérieur est précomposé. Conserver comme travaux ouverts la stabilité du HUD, le détail des sprites, les zones après les deux couloirs et la validation physique.

Contrôles réussis avec cadence.py build/gng/ref-130.log (292 appels ASCII8 hybride sur cinq secondes contre 299 SMS, 169 omissions), actors.py (deux départs, --actions et --route avec 4 341 résultats de contact et 117 pages), transition.py, verify.py -s5, lifecycle.py, shops.py, audio_check.py, zones.py (22 zones sur les deux mappers hybrides), bosses.py, ending.py et video_features.py. Les scénarios injectés ne remplacent pas une partie complète.

```
ced40be99a4f133f5c1c849a11cb634117ecadc5ecdc0399ceb7f45e025898ce  build/gng/gng-ascii8.rom
6dc93f81061bb16377eb9d46f19bfea4eabf3c9d06d9e29add903d2da6c6e436  build/gng/gng-ascii8-s4.rom
4bc687fb4f017987988cd76900f76f774aea26f2b96450cf1e7287a266899b5c  build/gng/gng-ascii8-s5.rom
e7d1a82e3c1d67f25294daea9399a885c56f1b71030792473f92530b9f4d9168  build/gng/gng-ascii16.rom
bb047b501d09ad304476e03fe23ea2d17a86ddc4b80f75fac7b7dd83736bbf3b  build/gng/gng-ascii16-s4.rom
a3b1f53f031990b761e7729fefd9a6661a39359fafa9fe7cdb40e812b19da2cb  build/gng/gng-ascii16-s5.rom
```

## 13 décembre 2026 — Hybride SCREEN 5 en 512 Kio après 4c26c0c

Construction avec build.py et --all sur GNG-v1.2.sms. Les six variantes sont construites et les quatre adaptatives sont reproductibles. Les 240 colonnes de décor et les références de cache sont identiques au lot 576 Kio. Les vues initiales utilisent les 335 mêmes tuiles que le défilement. En ASCII8, le premier appel en 1984 arrive 83,4 ms plus tard à départ identique (B7A9, C049 = 90). Ensuite, 299 appels et 179 présentations omises en cinq secondes, comme auparavant.

Contrôles réussis avec les références SMS existantes via actors.py (deux départs, --actions et --route), cadence.py, transition.py, lifecycle.py, shops.py, bosses.py, ending.py, video_features.py et verify.py -s5. Les 22 chargements de zone passent sur les deux mappers hybrides. audio_check.py passe en ASCII8 hybride. La comparaison de 1 800 mises à jour retrouve les 4 341 résultats de contact. Le jeu reste en SCREEN 4 au-delà des deux couloirs. Validation physique et parcours intégral encore ouverts.

```
21ec07cd2863d6557022719462549c324c42186031a5a31fa52de063380ca2e9  gng-ascii16-s4.rom
210f8e0abe0e37a7827d98854523a060fbe24286e1ca337e4184a8f99a9bb001  gng-ascii16-s5.rom
b6cb0e1fcd5348ccf91e2892458cc5be273bba31ef5ca691cef7b33af438895f  gng-ascii8-s4.rom
dbccac963eedc9cd4b5f9b3c77fccafef9ad99f599f169d74b02340054b2d84f  gng-ascii8-s5.rom
```

## 13 décembre 2026 — Intégration V9938 après 97de943

La variante hybride de 576 Kio utilise les éclairs de la SMS, un cache HMMM en page 1 et une couche OR sur la tuile 2 du joueur en zones 0 et 1. La ROM SCREEN 4 est inchangée. Le changement de mode en milieu d’image reste hors jeu. Lancer preflight.sh selon games/GhoulsNGhosts/msx2/README.md. Campagne complète réussie sur openMSX avec la réassemblée SMS v1.2 et SMS Plus GX ebb3fe1.

Sur cinq secondes de marche, les deux hybrides atteignent 299 mises à jour comme la SMS. En ASCII8, 179 publications de sprites sont omises contre 164 auparavant. Les 4 341 résultats de contact concordent sur le rejeu de 1 800 mises à jour. Les 240 bandes du lot 25ffbd0 correspondent après normalisation des indices de gris et de flash. Vérifier la lisibilité et la fluidité sur MSX2 réel et poursuivre la partie au-delà du premier passage de zone.

```
b6cb0e1fcd5348ccf91e2892458cc5be273bba31ef5ca691cef7b33af438895f  gng-ascii8-s4.rom
96d85303cf37bdbd2d41b9a691ee817f37a5b1f7d9434e7a590603840e755bbf  gng-ascii8-s5.rom
21ec07cd2863d6557022719462549c324c42186031a5a31fa52de063380ca2e9  gng-ascii16-s4.rom
5e1db3f42cd2c970ca0d1b02468991b728d4fae9a00d3a63e7d12d9bc7b7e58b  gng-ascii16-s5.rom
```

## 13 décembre 2026 — Depuis 305099d, compression et contacts

ROM hybride de 576 Kio. Les 1 440 blocs restent identiques. Le correctif de C800 rétablit les 4 341 résultats de 2F46 sur 1 800 appels joueur. Campagne preflight.sh complète réussie avec les deux mappers. Voir games/GhoulsNGhosts/msx2/README.md et docs/VDP_PROBE.md. Essais de palette, cache, sprites OR et changement de mode séparés du jeu. Raccord instable et validation physique en attente.

```
b6cb0e1fcd5348ccf91e2892458cc5be273bba31ef5ca691cef7b33af438895f  gng-ascii8-s4.rom
3f972cd1d7608be3bf5e60669ffbb6801ac3d8a17e88cd9bcdb5aec6330f7ba7  gng-ascii8-s5.rom
21ec07cd2863d6557022719462549c324c42186031a5a31fa52de063380ca2e9  gng-ascii16-s4.rom
6cb2dc4f23f8fee6306125ebc43d06b15b700076bd75767af671a039e0eef576  gng-ascii16-s5.rom
```

## 13 décembre 2026 — Compactage depuis 57d2e77

Construction ASCII8 par défaut avec build.py et la SMS v1.2. Comparatif complet avec --all. SCREEN 5 passe de 1 024 à 640 Kio par déduplication sans perte de 1 440 blocs. SCREEN 4 inchangé. Voir README MSX2 pour la cadence, les contrôles audio et les limites matérielles.

```
fa0e4c9552763cc6446841b193fb5485b720f11a124f9cd2ea4aa07728018cf6  gng-ascii8-s4.rom
dc4ce70d0d2d68bcb94415d68fd9e6a811b239b2da7e0c85ea6108afe560f614  gng-ascii8-s5.rom
```

## 13 décembre 2026 — Deux couloirs SCREEN 5 et retour des boutiques

Passage 0 → 1 au clavier en 1 678 appels sur les quatre cartouches. Les 234 pages contrôlées sur ce trajet concordent. Les deux menus retrouvent le mode de jeu après le choix. Les entrées des boutiques, les huit zones de boss et la fin sont forcées dans les tests. Voir preflight.sh et le README MSX2. Suite à vérifier en partie continue, dont le passage au premier boss et les portes, puis sur matériel.

```
3492f62f0840fc3f59a6c89175a2a99746d8b1902b6862f97ca17124d325c0ee  gng-ascii16-s4.rom
4392e3b8155f81ce76df89a47429531545533612ef33df28c9afe34e3a242a34  gng-ascii16-s5.rom
fa0e4c9552763cc6446841b193fb5485b720f11a124f9cd2ea4aa07728018cf6  gng-ascii8-s4.rom
736a324e88e8d2501d6b664e2077a985754e378c5f366ff3d9bc6c2af29e1f98  gng-ascii8-s5.rom
```

## 13 décembre 2026 — Préversion contrôlée

Tests a93a3cc sur les binaires inchangés de 6b7494d. Lancer preflight.sh selon games/GhoulsNGhosts/msx2/README.md. Les quatre variantes passent le parcours injecté de 600 mises à jour et le retour naturel au titre suivi d’une seconde partie. 88 contrôles de chargement et 100 contrôles du bitmap réussis. Les empreintes restent celles du lot synchronisé. Priorité suivante, valider le passage naturel de la zone 0 à la zone 1 et les boutiques. Aucune validation physique.

## 13 décembre 2026 — Synchronisation de la marche

L’écart au 125e appel est résolu. Base 6883037. Le test actors.py aligne le départ par C049 et les huit parcours de 300 appels passent après correction du transfert 29A1. Voir games/GhoulsNGhosts/msx2/README.md pour le protocole. Prolonger la comparaison aux actions et aux transitions. Les anciens diagnostics du 125e appel sont historiques.

## Mise à jour du défilement SCREEN 5

La prélecture des bandes de 16 pixels et la réutilisation de page ramènent l’écart maximal à 9 pixels sur la marche de référence. Voir games/GhoulsNGhosts/msx2/README.md pour les pistes V9938 et les mesures. Les captures de verify.py sont désormais facultatives.

## Ghouls v1.2 — Essais natifs du 13 décembre 2026

Les commits 45fc2c2, ad83951 et ab95f69 ajoutent les routines partagées, le port SCREEN 4 et un essai SCREEN 5 en zone 0. Lire [les mesures et les commandes](games/GhoulsNGhosts/msx2/README.md) et les empreintes de docs/FRAMEWORK_LOTS.md. Les deux mappers passent les tests clavier et pause. Le suivi de 1984 révèle une divergence de position au 125e appel malgré la cadence améliorée. Comparer les fiches des ennemis et la première collision au fil des mises à jour. Réduire le retard de caméra, vérifier les transitions naturelles, puis évaluer la généralisation du bitmap. Les ROM et traces restent locales.

## Lot framework — Tutoriel et validation reproductible

Le parcours d’installation et de portage se trouve dans docs/TUTORIEL_PORTAGE.md. Le guide docs/PORTAGE_AGENT.md donne la demande de départ et la fiche de validation. Le contrat d’entrée reste dans docs/FRAMEWORK_INPUTS.md.

Sur Armada, un checkout exporté sous Linux a réutilisé le DevLab installé. Doctor OK. La matrice make framework-check valide la ROM2 et les quatre profils ASCII8 SCREEN 4 et SCREEN 5 en 50 et 60 Hz. Les 79 tests hôtes de devlab/validate-local.sh passent. Les tests isolent les écritures openMSX et chargent le profil C-BIOS suivi dans le dépôt. L’installation complète sur une machine neuve reste à vérifier.

## Synchronisation des travaux locaux

Les variantes C de mise au point de Penguin Land conservent leurs changements de forage, de réaction à Gangow et de composition SAT. Elles sont archivées comme base de diagnostic. Leur profil hybride échoue à la liaison sur les mêmes symboles de campagne et de démo avant et après intégration de ces changements. Le candidat natif Z80 suit sa chaîne habituelle.

L'outil `tools/extract/capture_penguinland_psg.py` est versionné. Essai local sur la requête SMS $86 avec 128 ticks. La ROM d'entrée, la cartouche temporaire et la trace restent hors Git. Les caches Python sont ignorés.

## Lot framework — Kit de départ et marge du code fixe

Source 1f06845. Candidat Penguin Land ASCII8 256 Kio dans validation-locale/framework/pl-starter, SHA-256 66c6354cf5a42de5eb589f4dc78a13843e4a4061821ed886ebc92208b4c7ada5.

- L’initialisation vidéo froide est en banque 4. Le code fixe finit à $5E38 contre $5EF8, soit 192 octets récupérés. En openMSX, la manche 1 rejoint la 2 avec trois vies et zéro dépassement VBlank relevé. La finale conserve ses images et attend un nouvel appui sur Espace.
- Le chargeur V9938 RLE est partagé. Le kit isolé sans répertoire games a compilé SCREEN 4 NTSC et SCREEN 5 PAL en ASCII8, et validé le packer avec des lectures VRAM sur deux pages. Le test d’appui bref fonctionne aussi en ROM2.
- Le kit est prêt pour une première scène d’un second jeu. La validation sur ce jeu déterminera les adaptations qui méritent de rejoindre le moteur.

## Lot framework — Appuis courts et bouton 2 partagé

Source fb749b6. Candidat Penguin Land SCREEN 5 blit, profil auto, ASCII8 256 Kio dans validation-locale/framework/pl-shared-input. SHA-256 f3d8490a163ec41a82cc12e0eb803b824c5a2af60b059448141bf316bf9827d9. Fin fixe $5EF8.

- Les appuis détectés pendant un VBlank sans tick restent en attente jusqu’au tick suivant. La démo à 30 ticks sur 60 Hz vérifie un appui sur N relâché avant le premier tick puis consommé une seule fois.
- Le bouton 2 partage la lecture N/manettes dans le cœur et dans les chemins Penguin Land. Les replays openMSX valident les codes, la sélection de la manche 50 avec progression SRAM inchangée, les slots d’éditeur et la fin de la manche 1 au clavier avec zéro dépassement VBlank relevé.
- Le suivi des prochains bugs et optimisations se fait dans docs/FRAMEWORK_LOTS.md avant regroupement en une release.

## Lot framework — Transactions vidéo partagées avec Penguin Land

Source 493f966. La mise en tranches PNT est désormais dans src/backend/msx2/pnt_chunk_upload.asm. Penguin Land la garde en banque 4 et appelle les symboles génériques. La soumission V9938 et l’attente de commande de SCREEN 5 sont dans vdp.asm et servent aussi dans la démonstration autonome.

- SCREEN 5 blit, profil auto, ASCII8 256 Kio, validation-locale/framework/pl-shared-s5. SHA-256 1ae385b61c297581cef67905e804ddd79a711a9a5daecaf4130533ce7d51b2b5. Fin fixe $5EF3.
- SCREEN 4, profil diagnostic à deux manches, ASCII8 128 Kio, validation-locale/framework/pl-shared-s4. SHA-256 5e5aa2ee1642bbce04eeb9e167955c24787fb9162d773a74a261c91394c8ff8a. Fin fixe $5D91.
- Les deux ROM rejouent la manche 1 au clavier, rejoignent la manche 2 avec trois vies et zéro dépassement VBlank relevé, et chargent le même CRC de carte. L’intégration est locale à la couche transactionnelle. Le renderer complet et le scheduler du pilote conservent leurs décisions propres au jeu.

## Lot framework — Profil ASCII8, présentation et compilation

- Builds indépendants de Penguin Land dans validation-locale/framework. ROM2 16 Kio et quatre ROM ASCII8 32 Kio, SCREEN 4 et SCREEN 5 en PAL et NTSC. Les suites openMSX lisent la VRAM avant et après le changement de couleur, vérifient les entrées clavier et le PSG et comparent les ticks aux VBlanks après trois HALT de charge simulée. La ressource de palette est en CODE_1 dans les MegaROM.
- Horloge du framework : spécialisation à fréquence logique et physique égales. Avec un seul VBlank écoulé, 188 → 77 T sur le chemin à partir du test du delta, d’après les timings d’instructions Z80 hors attentes. Coût de 10 octets, sans modification du chemin fractionnaire PAL. Ce gain concerne le cœur partagé.
- Penguin Land SCREEN 5 blit, profil auto, ASCII8 : mesures de la compilation par défaut, -SO3, puis -SO3 --opt-code-speed. Les trois ROM font 262 144 octets, fin fixe $5EF3, SHA-256 98d6946924ebf4d1240eb93cd7ffbd00a150c9c61c6694db2e46841c0ed96db7. Les options n’ont changé aucun octet du candidat Z80. Commandes dans validation-locale/framework/compile-variants.sh.
- Les modules vidéo de démonstration vérifient l’interface et le banking d’une case. Les renderers complets du pilote et son runtime restent à raccorder au cœur commun.

## Lot — Logos du titre et comparaison du puits de la manche 2

Source e927af7, ASCII8 256 Kio dans validation-locale/video-outputs-title-logos. SHA-256 d64aace8ac109312da19cdf8e86be3c9093d6e38c954d9441a5d9039d93b7fbc. Les logos fournis e7 et MSX2 sont intégrés aux coins du titre en SCREEN 5. Le test openMSX confirme l’écran en VRAM, les codes et une première séquence de déplacement dans la manche 50.

Dans le replay normal de la manche 2, l’œuf à X=229 touche le support avec Y écran=149, caméra=304 et repère=128. Le seuil vaut 136. Egg_Fall SMS teste le repère + 8 aux adresses $16E3–$16EB puis Egg_Broken gère la casse en $16ED. Les variantes de rattrapage au clavier atteignent la même décision. Le passage est à reprendre à Y=384. Aucune victoire enregistrée pour les manches 2 ou 50.

## Lot — Déblocage temporaire des 50 manches

Source b924e1b. ASCII8 256 Kio, validation-locale/video-outputs-dev-unlock. SHA-256 0e73ee3c1c1829f75360ce7b149e27bccb3df04374d2a581a323134a9997b6e5.

- Dans GAME START, Haut Haut Bas Bas Gauche Droite Gauche Droite puis Espace N ouvre les 50 manches pour la session. N Espace garde sa fonction d'invincibilité. Les deux jouent la requête PSG $86 et affichent un flash blanc de six VBlanks.
- Le sélecteur consulte le drapeau RAM sans changer la borne enregistrée. Les avances automatiques sont suspendues pendant ce déblocage pour éviter de persister un saut de manche. Test openMSX au clavier : entrée en manche 50, empreinte SRAM identique et retour à 30 après redémarrage. Le code SMS de test sonore garde son chemin distinct.
- Dans la manche 2, les variantes après Y=384 font tomber l'œuf lorsqu'il roule vers le puits de droite. Le replay normal reste partiel ; aucune victoire n'est enregistrée.

## Lot — Crédit final sur deux lignes

Source deb6cb5, ASCII8 256 Kio, validation-locale/video-outputs-final-credit-two-lines. SHA-256 e53b00cd05d8cb02045059740812fa4001fcfa9fec9e9455c12e579bc8f111b2.

Deux lignes centrées avec 2026 à la suite de CODEX. Le test openMSX confirme l'attente d'un nouvel appui sur Espace, N ignoré, puis le panneau THE END d'origine vérifié pixel par pixel et le retour au titre.

## Lot — Écran de crédit MSX2 2026

Candidat ASCII8 de 256 Kio, source 3adc67f, profil auto et code de développement. Dossier validation-locale/video-outputs-final-credit-2026. SHA-256 fc0f8be225979c44ba241b8b5c177c5600094a0830bb2f9c21be8598c6ffc445.

- Après l’animation SMS, le crédit est ajouté à l’illustration par un rectangle de huit lignes. Les chiffres proviennent du même atlas que les lettres. La chasse suit la largeur réelle du glyphe, avec un pixel entre glyphes et trois pixels pour une espace explicite. Le mockup annoncé n’était pas disponible.
- La scène attend un nouvel appui sur le bouton 1. Le test openMSX atteint la finale via un raccourci de diagnostic, vérifie l’image en VRAM pendant un appui déjà maintenu puis après N, passe avec Espace et retrouve le panneau THE END puis le titre. L’image RVB de THE END est identique à la précédente.

## Lot — Rocher dédoublé dans la manche 30

- Sur le port, la cellule source restait de classe $40 après la première mise à jour du bloc. Deux poussées successives pouvaient réserver deux objets pour la même cellule. Sur SMS, SlideBlock_Init en $1898 programme la suppression, puis la routine en $08E5 l'applique au cours du même tick. Le port efface désormais la cellule pendant la première mise à jour, après avoir sondé le bloc au-dessus.
- Le test isolé openMSX initialise le pingouin et le compteur de course près du rocher de la manche 30, puis maintient Gauche. Les traces before/after dans validation-locale/video-outputs-round30 montrent deux objets à la cellule (20,18) avant correction et un seul après. La routine est commune à toutes les manches.
- Candidat ASCII8 de 256 Kio en profil auto, avec le code de développement. SHA-256 712d92e75c2087ada11a15fe3359f5a31c5b070fe6ae57ad58e581669aa064a4.
- Procédure confirmée par le testeur pour le code d'invincibilité : sélectionner « GAME START », puis saisir Haut Haut Bas Bas Gauche Droite Gauche Droite N Espace.

## Lot — Replay de la manche 2 et crédit sous l’illustration finale

Candidat ASCII8 de 256 Kio, source `9887cd0`, profil auto avec `SMS2MSX_DEV_EGG_CODE=1`. Dossier `validation-locale/video-outputs-dev-route`. SHA-256 `c94760fba7243411d83e2019dbaebbd72486839bbda5fc88af475a5c9ed5b1e2`.

- Le code de développement conserve le suivi de caméra ordinaire sur les chutes normales et n'active le suivi de secours que si nécessaire. Pour comparer une route protégée et normale, vérifier les coordonnées monde et le défilement, puis rejouer depuis le titre sans protection.
- Manche 2, commandes au clavier seules, positions lues dans openMSX. Le détour depuis Y=320 passe par une chute dirigée vers la droite pour rejoindre l'autre côté de l'œuf. Le replay `round02-normal-y384` rejoint Y=384 sans activer le code. Une chute directe depuis cet endroit jusqu'à Y=448 fait perdre l'œuf en jeu normal. La route complète reste à trouver.
- Le crédit est sous l'image finale, avant le panneau THE END. La capture `illustration-finale-vram.png` reconstruit les pixels lus dans openMSX. Le saut à la finale a servi uniquement à cette capture.

## Lot — Codes du titre, Gangow et crédit MSX2

Source `856b3cc`, candidat ASCII8 SCREEN 5 blit 256 Kio dans `validation-locale/video-outputs-dev-credit`. SHA-256 `2ac914793c5e5f3b79227132114eb8c9343a35c37bd466c25d9ac85ee6b6decd`. Code fixe $5EFB. Construction habituelle avec `SMS2MSX_DEV_EGG_CODE=1`. Une construction standard désactive ce code.

- `Title_SecretCode`, table SMS $4BA8. Sur le premier menu du titre, Gauche Gauche Droite Droite Bas Haut Gauche Droite, puis bouton 1 ou 2, lance le test sonore. Avec le profil de développement, Haut Haut Bas Bas Gauche Droite Gauche Droite N Espace protège l’œuf jusqu’au redémarrage. Le code confirme par un son. Les causes de perte propres à l’œuf passent par une garde, les chutes protégées font suivre la caméra et l’abandon volontaire reste possible. L’activation est testée au clavier et la protection par une chute provoquée au débogueur pour isoler le cas.
- Le mode 2 du V9938 limite la visibilité à huit sprites par ligne. Dans la scène de concurrence reconstituée sous openMSX, la ROM précédente plaçait tous les motifs de Gangow en SAT mais en perdait sur 64 recouvrements motif-ligne. Le candidat rend les huit motifs de l’ours dans cette scène. La SAT donne la priorité aux ours devant les obstacles et refuse un groupe entier si son recouvrement excède le budget. Cette règle conservatrice peut masquer ponctuellement un acteur plutôt que de tronquer son sprite.
- La dernière image de la finale porte la ligne « MSX2 PORT: EREBOS007 & CODEX ». Vérifiée dans le bitmap généré et dans la VRAM openMSX. Le parcours de la manche 1 à la 2 passe, code dormant, avec trois vies et zéro dépassement VBlank relevé au panneau.

## Lot — Fondu de perte et abandon pendant un bonus

Source `d245244`, ASCII8 SCREEN 5 blit, 256 Kio, dossier `validation-locale/video-outputs-fade-freeze`, SHA-256 `7aa74063fbe2aef9601186ff7478cab0ce309a0a52b870cb939e2e6ca2a282e0`. Fin fixe $5EE5, banque 4 $3FC6. Génération par `build-audio.sh`, profil auto.

- `Miss_Run` appelle `Sound_FadeOut` puis demande $90. `Sound_Fade` arme le niveau 5, avance toutes les 30 interruptions et arrête au niveau 12 après 210 interruptions. Le port conserve la cadence et applique l’atténuation à la sortie AY à partir des volumes musicaux bruts. Le canal C reste au bruitage tant que celui-ci joue. L’écriture du volume musical lors de sa restitution utilise la même atténuation.
- `Bonus_Special` pose `ram_C2AA`. `Objects_Update` ne met à jour que les bonus pendant ce gel, puis `State_Game` exécute encore `CheckGiveUp`. Le port échantillonne les deux boutons pendant la branche gelée et partage le compteur de l’abandon normal.
- `probe-freeze-fade.py` force le drapeau de gel pour isoler le cas limite. Le clavier remet le compteur à zéro au relâchement, déclenche l’abandon au tick 256 pendant le gel, puis le bruitage démarre alors que le fondu est armé. Les 18 valeurs envoyées aux trois volumes AY sur les six paliers et la coupure de la musique sont vérifiées dans openMSX. Le parcours de la manche 1 rejoint la 2 avec trois vies et zéro dépassement VBlank relevé.

## Suite du parcours clavier — œuf intact à Y=320 dans la manche 2

Le replay local `validation-locale/video-outputs-keyboard-campaign/round02.template.tcl` repart du titre et conserve le détour qui évite l’écrasement contre le mur. Le pingouin ouvre un passage latéral, pousse l’œuf sur le bloc friable à X=201, passe du côté gauche avant la chute et creuse sous l’œuf. À 2 088 ticks l’œuf est intact à Y=320. Le journal de ce préfixe et des tentatives suivantes est `round02-y320.txt`.

Après ce dernier creusement, le pingouin reste à X=176, Y=256. Les essais de déplacement et de saut butent dans le couloir. L’alignement de `loc_0FD1` et les sondes d’`Object_ProbeSide` sont présents dans l’ASM SMS. Il reste à trouver un autre accès au palier avant ce creusement. Aucune victoire revendiquée, aucun patch de ROM.

## 2026-12-11 — Parcours clavier intégral en cours, manche 2

`validation-locale/video-outputs-keyboard-campaign/deck.py` et `round02.template.tcl` rejouent un préfixe depuis un démarrage à froid, sélection de la manche par Espace et Haut comprise. Les points d’arrêt lisent les coordonnées et déclenchent les appuis clavier. Aucune écriture RAM ou VRAM, modification du PC ou recharge de sauvegarde. Sur le candidat ASCII8 256 Kio `ded991e`, l’œuf progresse de Y=80 à Y=256 par sept actions acceptées de bouton 2, des déplacements et des sauts. À 1 620 ticks, l’œuf est intact à X=231 et le pingouin à X=210, Y=224. La manche reste en cours.

Les essais de descente directe sur l’œuf contre le mur déclenchent l’écrasement dans `_pl_onegg_runtime_enter`. La comparaison avec `loc_10B4` de la banque SMS 0 confirme la règle lorsque les deux sondes latérales sont solides. Le préfixe est réutilisable pour chercher un passage qui évite cet écrasement. Aucun correctif ROM confirmé. Les victoires intégrales des manches 2 à 50 restent à démontrer.

## 2026-12-11 — Vérification en jeu des manches 2 à 50

ROM locale du lot `ded991e`, SCREEN 5 blit, ASCII8 256 Kio, SHA-256 `82bd813f88e83e242bcff097bc2b938ad696a1fccf0dd30091df3cd909be424f`. openMSX avec C-BIOS MSX2 64K et ASCII8SRAM8 isolé. Sondes et journaux dans `validation-locale/video-outputs-rounds02-50`.

- `probe.py` a exercé 270 ticks de jeu par manche (13 230 au total) avec les flèches, Espace et N. La sélection des manches est pilotée au débogueur. Chaque manche publie des images, décrémente TIME et déplace le pingouin. Aucun blocage ni transition de perte sur cette séquence.
- `probe-terminal.py` laisse le moteur défiler jusqu’à Y=784 puis place un œuf en vol près de l’arrivée. Son intégration déclenche la victoire par le chemin normal. Les 49 livraisons s’enchaînent de la manche 2 à la manche 50, finale et retour au titre compris. Référence de la condition terminale dans l’ASM SMS, `Egg_Broken` puis `loc_171E` lorsque `ram_MapRow >= $3D`.
- Les essais vérifient les commandes, les traversées de caméra et les transitions, sans résoudre les 49 puzzles au clavier de bout en bout. Aucun écart confirmé dans ces essais. La ROM existante reste le candidat.

## Lot — Manche perdue et contrôle des 50 cartes

Source `ded991e`, candidat SCREEN 5 blit ASCII8 256 Kio dans `validation-locale/video-outputs-miss`. SHA-256 `82bd813f88e83e242bcff097bc2b938ad696a1fccf0dd30091df3cd909be424f`. Fin du code fixe $5EF1.

`Miss_Run` applique à l’œuf le descripteur SMS $2B5A, huit motifs à partir de $30 dans l’atlas de la manche. Le convertisseur natif reprend ses positions et partage ses masques avec le cache SAT existant. L’image terminale doit être publiée même lors d’un abandon qui tomberait sur un tick sans rendu. Le contrôle a relu les quatre couches de la pose dans la SAT VRAM active. Le registre de bordure garde sa couleur pendant les 240 VBlanks. La vie est retirée à la sortie du délai, comme lors de l’entrée de `RoundIntro_Run` dans le cas `loc_1DAA`.

`probe-miss.py` exerce un abandon au clavier, une reprise avec deux vies, puis une perte injectée avant le choix de rendu et le retour automatique au titre après la dernière vie. `probe-campaign.py` charge les 50 manches par injection au point d’entrée normal de la manche. La comparaison des 176 000 cellules de collision avec les cartes extraites du SMS passe. Le replay clavier de la manche 1 rejoint la manche 2 avec trois vies et zéro dépassement VBlank relevé. Ces vérifications couvrent le chargement de toutes les manches et le parcours de la première.

## Lot validé — Commandes et transitions

Cinq corrections dans le candidat ASCII8 SCREEN 5 blit, 256 Kio, source `360cf93` et dossier local `validation-locale/video-outputs-transitions`. SHA-256 `7b9690bc13167cc98a06e700afd03fc66b3bb1602969db67af7bd9d1914c02d3`. La limite du code fixe reste à $5EFE.

- `CheckGiveUp` fait perdre la manche à 256 ticks d’appui simultané. La sonde clavier confirme le retour à zéro au relâchement et la reprise avec deux vies.
- `State_Title` et `RoundIntro_Run` lisent les fronts de chacun des deux boutons comme `Joypad_Read`. La sonde maintient Espace et actionne N pour valider au titre, abréger la présentation et quitter la scène d’attente.
- `RoundWait_Run` arme le départ pour le VBlank suivant, que la scène se termine naturellement ou sur un bouton. Les pages de la scène restent complètes et le ciel fixe.
- La présentation avant la séquence finale affiche la pose de victoire du deuxième palier de `RoundIntro_Run` sans son panneau de texte. La sonde injecte l’entrée dans cette séquence, vérifie la pose, les CRC des écrans d’envol et le retour automatique au titre.

Le replay de jeu au clavier rejoint la manche 2 avec trois vies et zéro dépassement VBlank relevé. Les emplacements SRAM 01 et 15 se relisent après fermeture et relance. Les sondes locales sont dans le dossier du lot.

## Lot en cours — Abandon d’une manche

Le port reprend `CheckGiveUp` (banque SMS 0, avant `Time_Update`). L’appui simultané des deux boutons du MSX alimente un compteur à chaque tick de jeu qui traite les commandes. Un relâchement remet le compteur à zéro. Le tick 256 mène à la séquence de manche perdue, avant le contrôle de victoire. Réutiliser les entrées déjà lues par la simulation évite deux appels BIOS supplémentaires par tick. La simulation gelée par un bonus ne traite pas de commandes.

Le candidat de travail ASCII8 256 Kio est dans `validation-locale/video-outputs-give-up`. La sonde openMSX `probe-give-up.py` vérifie les touches Espace et N, un relâchement après 17 ticks, le déclenchement à 256 et la reprise avec deux vies et un compteur à zéro. La fin du code fixe est à $5EFE.

## 2026-12-10 — Emplacements SRAM et décors SMS

Le lot source `4a190c9` produit le candidat ASCII8 SCREEN 5 blit de 256 Kio dans `validation-locale/video-outputs-editor-sram`. SHA-256 `4f8e7041ddfae25f48486138d5eceab257026976a61af14329f79450b793dba5`. Construction par `validation-locale/video-outputs-adaptive-gameover/build-audio.sh` avec `MODES=screen5-blit`, `OUTPUT_DIR=video-outputs-editor-sram`, `SMS2MSX_FAST_GAME=auto` et les captures PSG `music-long.json` et `sfx-complete.json`. Fin du code fixe à $5EF7, fin des routines SRAM à $811C dans la banque 15 et banques de manches 12 et 13 de $3E67 octets chacune.

- `SRAM_RoundAddr`, `SRAM_SaveRound` et `Editor_MarkEdited` donnent les 15 entrées, le pas de 448 octets et la liste des emplacements. Transposer les offsets SMS dans la fenêtre SRAM haute ASCII8 et exécuter la routine depuis la moitié basse. Le record de 440 octets et son compteur se partagent la SRAM avec la progression à l’offset $1C20. openMSX avec ASCII8SRAM8 a relu 01 et 15 après fermeture et relance, avec leurs compteurs distincts, et a conservé le déblocage jusqu’à 50. Une cartouche ASCII8 sans SRAM conserve les emplacements en VRAM pendant la session.
- La table de noms de `RoundWait_Run` fournit le décor fixe. `BgAnim_Tick` appartient aux états de jeu et de démo. Vérifier les appels par état avant de réutiliser une animation dont les numéros de tuiles coïncident. Le contrôle des deux pages VRAM confirme que les trois rangées du ciel restent identiques et que les acteurs restent affichés.
- `Map_DrawRow` choisit les quads du mur avec `Random16` et la table SMS $24A7. Les quatre quads ont 12, 1, 1 et 2 entrées dans cette table, et le dernier quad est retourné horizontalement. Garder les codes de terrain bruts et appliquer ce tirage au chargement sur les 50 manches SCREEN 5 blit. Le registre R dépend de l’exécution, donc une capture SMS ne fixe pas les positions du motif. À la manche 12, les 3 520 classes MSX2 correspondent à la carte SMS. Le replay clavier atteint la manche 2 sur C-BIOS MSX2 64K et Sony HB-F1, avec zéro dépassement VBlank relevé au panneau de fin.

## Plan de cadence et de fidélité

1. Mesurer la construction des couches, la résolution des motifs et la préparation des couleurs séparément. Échantillonner le repos, le défilement, le creusement et une scène avec ennemis. Rapporter le temps CPU et le nombre d’images vidéo écoulées par service, en plus du compteur VBlank.
2. Réduire les écritures temporaires de la liste de sprites. Mesurer la construction directe du tampon SAT et la comparaison de palettes. Préserver l’ordre des couches, la règle D8h et les motifs du SAT affiché. Comparer les captures et rejouer le niveau sur les deux mappers et les deux profils.
3. Réduire le coût de la simulation selon le profil en mouvement. Traiter les sondes de terrain de Gangow et de l’œuf, puis les opérations 8.8 du joueur. Conserver l’ordre des objets et les effets observés dans la source SMS. À 60 Hz, une image offre 16,67 ms. Avec un envoi VDP de 3,58 ms, la préparation et les autres traitements disposent d’environ 13 ms dans la boucle actuelle.
4. Élargir les identifiants ROM de motifs et de palettes. Les quatre séries manquantes demandent 371 motifs et 300 palettes distincts avec la conversion actuelle. Conserver les 64 emplacements physiques du cache et mesurer le coût de la résolution d’identifiants plus larges. Reprendre le repos, la marche et les airs selon les séquences SMS. Tester ensuite l’état complet de creusement, avec alignement et verrou de commandes, puis les poses de contact. Rejouer le parcours après ces changements de comportement.
5. Valider le budget et la fidélité des animations sur un MSX2 physique avant de généraliser la configuration. Enchaîner avec l’audio et la progression vers le niveau 2.

La réutilisation des palettes déjà en place est intégrée. Le replay chronométré sous C-BIOS ASCII8 dure 317,18 s émulées contre 328,74 s, soit un gain de 11,56 s. Le lot est dans `validation-locale/vdp-framerate/color-reuse`.

L’écriture directe des bandes du pingouin et la sonde de terrain Z80 de Gangow ramènent ce replay à 307,45 s. Le lot est dans `validation-locale/vdp-framerate/terrain-fast`. Le lot `walk-phase` ajoute la marche normale à huit phases et les identifiants de motifs sur neuf bits. Les palettes sont encore sur huit bits. Reprendre par l’animation de repos puis la capacité des identifiants de palette avant les séquences d’air et de creusement.

Le lot `idle-phase` ajoute le repos normal du SMS et valide le parcours complet sur les quatre configurations. Il contient 315 motifs et 247 palettes. Porter les palettes étendues avant d’intégrer les poses d’air et le creusement.

## Préparation des sprites en Z80

Sur le candidat local `validation-locale/vdp-framerate/z80-sat`, la préparation des sprites passe de 48,05 à 36,79 ms et le service entier de 100,14 à 83,45 ms au repos. Les quatre replays froids atteignent la victoire avec trois vies et 6 700 points. Les traces distinguent la préparation CPU, l’attente du VBlank et les transferts VDP. Le prochain profil doit isoler la construction des couches de sprites, puis mesurer Gangow et l’œuf séparément. [Contrats du framework](docs/FRAMEWORK_ARCHITECTURE.md#reusable-contracts-recovered-from-the-level-1-port)

## 2026-12-08 — Niveau 1 jouable du démarrage à la victoire

Le lot local `540f8a1` contient les ROM ASCII8 et ASCII16 et le replay du niveau entier depuis le démarrage. La matrice de référence couvre C-BIOS MSX2 64K et Sony HB-F1. Le replay au clavier atteint le panneau de fin en 3 837 services, avec trois vies et 6 700 points. Les preuves, commandes de reproduction et limites sont dans [le rapport du niveau 1](docs/reports/LOCAL_LEVEL01_ACTORS_ENDING_20261208.md).

La télémétrie occupe désormais une plage réservée par le linker. Le build vérifie ses limites et le replay relit les cellules de collision que l’ancienne adresse fixe écrasait. La configuration SCREEN 4 est protégée contre l’interruption BIOS et les tests relisent les registres de table au démarrage et à la victoire. [Contrats réutilisables du framework](docs/FRAMEWORK_ARCHITECTURE.md#reusable-contracts-recovered-from-the-level-1-port)

Les travaux de fidélité encore ouverts portent sur la cadence, l’animation de creusement, l’audio et la validation physique. Le panneau clôt la manche 1. La progression vers le niveau 2 reste un chantier distinct.

## 2026-12-08 — Acteurs natifs, blocs mobiles et fin de la manche 1

Le candidat local `553d685` exécute Cameel, Gangow, les rochers roulants, les bombes et les bonus de la table de manche 1. Le pool partagé de trois blocs mobiles traite la poussée H32 et les blocs déstabilisés par Button2. Le code de jeu déclenche maintenant le pool de cinq animations C0, les overlays 80/A0 et la présentation de fin avec l’attribution des points. Voir [le rapport](docs/reports/LOCAL_LEVEL01_ACTORS_ENDING_20261208.md).

H28 action·contrôle et OnEgg passent sur C-BIOS MSX2 64K et Sony HB-F1 en ASCII8 et ASCII16. L’arrivée terminale injectée affiche le panneau et inscrit 7 800 points sans dépassement VBlank sur les quatre configurations. Un placement de test suivi d’un vrai saut et d’une poussée a exercé H32 et l’attribution différée des 200 points de Gangow. Le parcours depuis le départ atteint la première partie sous la patrouille Gangow. La victoire aux seules commandes reste à démontrer. Reprendre le replay local et le plan de descente avant de déclarer le niveau terminé.

## 2026-12-08 — Issue de manche, Force Field, temps et score

Le candidat e14c231 distingue perte et victoire à la chute terminale, affiche le Force Field et tient le compteur de temps ainsi que le score BCD. Le scénario terminal est validé par injection sur les deux mappers et les deux profils openMSX. Le niveau complet reste ouvert. Reprendre par les objets de la table de manche 1, la présentation finale et le parcours au clavier. Voir [le rapport](docs/reports/LOCAL_LEVEL01_OUTCOME_FORCE_FIELD_20261208.md).

## 2026-12-08 — Sélection du saut C2A9h partagée entre sol et OnEgg

Le candidat d3cc68b partage la sélection de l’impulsion Z80 0E66h dans les deux états. Le contrôle par injection C2A9h, les replays au clavier et H28 passent sur les deux machines et mappers. Les ROM par défaut reproduisent C003. Prochaine tranche source, raccorder le bonus qui produit C2A9h. Pour C297h, recenser l’ordre des appels à Object_Gravity par objet avant de partager le compteur. Voir [le rapport](docs/reports/LOCAL_B017_JUMP_MODIFIER_20261208.md).

## 2026-12-08 — H28 et OnEgg validés dans les mêmes ROM de test

Les 12 replays passent sur C-BIOS MSX2 64K et Sony HB-F1 avec les deux mappers. La suite OnEgg a atteint puis quitté l’état au clavier dans la configuration H28. Les deux ROM B017 jouables habituelles restent identiques au lot précédent. Le prochain chantier source concerne les producteurs et consommateurs C297h/C2A9h. Voir [le rapport](docs/reports/LOCAL_C003_B017_20261208.md).

## 2026-12-08 — Reprise locale et validation C003/B017

Le dépôt complet est disponible sur codex/local-continuation, issue de df53c04. Voir [le rapport de reprise locale](docs/reports/LOCAL_C003_B017_20261208.md) pour les ROM, empreintes et replays. C003 reproduit les SHA historiques. B017 a été reconstruit au commit historique 8ab884e et l’entrée/sortie naturelle OnEgg a été vérifiée sous C-BIOS et Sony, avec les deux mappers, avec et sans trace. Le scénario H28 historique compile une autre configuration qui écarte OnEgg. La coexistence des deux comportements reste à valider. Les branches historiques et la PR 54 restent en place.

## 2026-11-30 — Functional recovery checkpoint

PR60 merged e7eecc2915b910e0ce49bdcd381175a231bea5a0: B015–B020, 15 identical blobs from 62f0fb9, static guidance only. Gangow recovery branch development/gangow-c003-reprise at b5fbebd172da47e0472045f26b9fb4269d79bff6: seven identical blobs from dccb3f1, based on post-PR60 main; not runtime-wired or newly tested. A: use current main for OnEgg/Force Field/score-time, use recovery branch for Gangow component tests, outer handler, bank/scheduler/sprite integration and both mapper replays; do not merge old branch wholesale. B: continue B021 springs/dispatch/readers from current main, retain existing evidence. C: review incremental PRs; H32 PR54 still requires adaptation. T01–T08 conditional only. No new dynamic validation claimed.

## 2026-11-29 — Reprise fonctionnelle obligatoire

T01–T08 uniquement en diagnostic conditionnel; appliquer la nouvelle directive de PROJECT_INSTRUCTIONS.md, en reprise manuelle et programmée. Réutiliser les checkpoints validés et poursuivre immédiatement les missions A/B/C. C003 intégré, pas de nouvelle réconciliation.

## 2026-11-28 — C003 integrated
PR59 merged 609eafd968e20904186262cf9f900374256a1f9b. Runtime identical to accepted candidate; only six coordination documents differ. Scoped technical baseline, full gameplay not certified. A resume from main: OnEgg then Force Field, score/time, actors. B020 static guidance accepted. PR57 already ancestor (no unique diff), PR54 requires adaptation. No Actions.

# 2026-11-21 — Coordination multi-agents intégrée (PR #5 et #2)

## Conservation des jalons reproductibles — 2026-11-26

Appliquer la procédure obligatoire de conservation des archives source complètes et manifestes de PROJECT_INSTRUCTIONS.md à chaque jalon majeur. Vérifier la récupération avant de déclarer le jalon transmissible. C003 : l'utilisateur confirme avoir transmis le ZIP source à A ; la vérification et la reconstruction restent à effectuer par A. Ne pas redemander ce ZIP sans diagnostic précis.


## Exécution autonome obligatoire

Appliquer le protocole impératif d'arbre de décision de PROJECT_INSTRUCTIONS.md dès chaque reprise : exécuter les branches successives, documenter les résultats et justifier tout arrêt. Ne pas attendre un nouveau « go » pour une opération sûre autorisée.


## Bootstrap obligatoire — bibliothèque ChatGPT

Avant tout signalement de ressource manquante, rechercher explicitement dans la bibliothèque ChatGPT et récupérer les fichiers nécessaires (DevLab, assets, sources, ROM/BIOS, archives). Appliquer la procédure détaillée dans `docs/coordination/PROJECT_INSTRUCTIONS.md`. Ne pas demander de nouvel envoi avant cette vérification.


## 2026-11-25 — Current checkpoint (supersedes historical entries below)

PR53 and PR56 merged (0b20073, 3973bc1); egg fall/contact and scroll prototype integrated, not full gameplay acceptance. PR57 loss/lives/timer independently audited by A (6 identical ROM builds, 16 replays; forced/injected loss coverage), held pending P0. PR54 H32 component scaffold held for player-dependent integration. User reported wrong sprites, missing assets and inverted movement on 2929ea9. A established wall-jump regression on d142c22 and reproduced one VBlank overrun on both mappers; B014 source probes documented, B015 natural validation pending. No complete faithful playable level certified. Codex owns core gameplay repairs, A independent acceptance plus autonomous actors, B source contracts and validation, C integration/matrix. PR58 merged 05fc73e: source-first mandatory. See current coordination task files and COORDINATOR_HANDOFF.md; historical statuses below are not current. No Actions.


**Constat vérifié sur GitHub main :** PR [#5](https://github.com/erebos007/sms2msx-/pull/5) (gouvernance) et [#2](https://github.com/erebos007/sms2msx-/pull/2) (handoff RE H01/H02) fusionnées. Les neuf documents du protocole de reprise existent désormais dans main, dont `docs/coordination/PROJECT_INSTRUCTIONS.md`, `AGENT_GOVERNANCE.md`, `RE_DEVELOPMENT_INTERFACE.md` et `COORDINATOR_HANDOFF.md`. Les notes historiques ci-dessous décrivent l'état **avant** ces fusions et ne doivent pas être lues comme statut actuel.

**Coordinateur :** consulter `docs/coordination/COORDINATOR_HANDOFF.md`, vérifier les branches et Issues #3/#4, puis poursuivre la coordination. **A :** utiliser les preuves H01/H02 intégrées sans interpréter les classes SMS comme des booléens de solidité ; préserver la préversion interactive. **B :** fournir les prédicats de collision et les traces de mutation de briques demandés dans #3/#4. Ne pas déclencher de GitHub Actions.

---

# 2026-11-21 — Interface de coordination RE agent B / gameplay agent A

Agent B : branche `research/penguinland-sms-re`, HEAD consulté `c611318f0f0586fb5d2c33d8e5e338c727d1ba08` ; **aucune PR trouvée** à cette lecture et aucune spécification B fusionnée dans `main`. Interface proposée (branche B uniquement) : `docs/coordination/RE_DEVELOPMENT_INTERFACE.md`. Ne pas modifier ni fusionner aveuglément la branche B.

Spécifications B consultées : `LEVEL01_DIRECT_ROM_CLASS_DECODER_2026-11-21.md`, `LEVEL01_ORIGINAL_TERRAIN_CLASSES_2026-11-21.md`, `TERRAIN_ATTRIBUTE_READER_0744_2026-11-21.md`, `RE_P0_COLLISION_HANDOFF_2026-11-21.md`. Fait important : source ROM level01 = 440 octets de macrocodes (16×55) ; les classes de terrain SMS proviennent des attributs des name-words, non des indices de motifs V9938. La classification actuelle `tile_id>4` reste **provisoire** ; les classes retrouvées 00/20/40/60/70/80/A0/C0/E0 **ne sont pas des solidités prouvées**. Ne pas intégrer cette table sans réponse acteur/état et test dynamique.

Demandes RE publiées : [Issue #3](https://github.com/erebos007/sms2msx-/issues/3) : prédicats terrain joueur/œuf et vecteurs de contact ; [Issue #4](https://github.com/erebos007/sms2msx-/issues/4) : destruction/mutation des briques, Button 2, C0/C2A2-C2A3 et passages œuf. Les résultats de B seront repris au fil des commits/PR, en privilégiant leurs versions fusionnées à `main`.

**Priorité immédiate inchangée :** consolider et rendre plus fidèle la ROM interactive déjà produite, sans attendre B si une information n'est pas nécessaire. Valider sous openMSX et publier ROM+SHA256 par jalon. Aucun GitHub Actions ; cinq workflows manuels.

---

# 2026-11-21 — Premier Penguin Land niveau 1 interactif en ROM ASCII8/ASCII16 (préversion)

**Livrable réalisé :** `games/PenguinLand/runtime/level01_playable.c`, `tools/mapper/build_level01_playable.sh`, `tools/mapper/run_level01_playable_local.sh`, `tools/mapper/verify_level01_playable.py` et deux scripts Tcl sous `tests/vdp/`. Le nouvel entrypoint réutilise le moteur SCREEN4/G3, le WORLD 32×110, le scheduler PNT, le chunker, la SAT Sprite Mode 2, le transfert VDP et `actor_sim` ; **aucun HUD**. `actor_sim.c` supporte désormais `PL_NO_EGG_PUSH` pour écarter uniquement du premier build la poussée non encore connectée, sans modifier le défaut et ses tests.

**Preuves locales** (openMSX 22.0, C-BIOS MSX2 V9938, z88dk 2.5) : ASCII8 + ASCII16 compilés en 128 Kio et contrôlés par deux séquences clavier déterministes chacun, toutes PASS : droite `x=176→240`, saut `y=96→81→96`, atterrissage `grounded=1`, scroll `0→32+` pixels, aucun échec scheduler et zéro VBlank overrun enregistré dans ces captures. Code fixe : ASCII8 `0x5D41`, ASCII16 `0x5D22`, sous `0x5F00`. SHA-256 ROM ASCII8 `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`, ASCII16 `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`. Le module d'acteurs a également passé son test GCC UBSan 1/1.

**Archive complète du jalon dans Bibliothèque** `/SMS2MSX/PenguinLand/Runtime/SMS2MSX_PenguinLand_Level01_InteractivePreview_2026-11-21.zip` ; SHA-256 `89cfdfe3fc8a42efa5a6fde8ad13c617185532ba1e71c390082d5dd89d2db2fd`. Contient les deux ROM, captures, échantillons RAM et rapport. Le même ZIP est disponible comme pièce jointe du chat.

**Qualification indispensable :** première **préversion interactive**, pas encore gameplay authentique complet. Les sprites sont des silhouettes temporaires, la table des collisions (`tile_id > 4` solide), les constantes physiques et le suivi caméra joueur sont provisoires ; le jeu SMS suit le second acteur, probablement l'œuf. Absents : briques destructibles, œuf, Cameel, son, victoire/défaite. **Le local a été reconstruit depuis les archives de handoff, sans clone exact de `main` (DNS indisponible)** : refaire un build à partir de `main` exact lors de la prochaine session pour conclure à la parité source. Détails : `docs/reports/PENGUINLAND_LEVEL01_INTERACTIVE_PREVIEW_2026-11-21.md`.

**Priorité suivante :** confirmer la compilation depuis un checkout exact de `main`, récupérer la classification solide depuis la ROM SMS et les sprites du pingouin authentiques, puis implémenter briques/œuf à travers WORLD mutable. Réutiliser DevLab et la directive stratégique. Ne lancer **AUCUNE GitHub Action** (cinq workflows manuels seulement). En cas de reconstruction z88dk, Bison/Flex/Modern::Perl sont dans le paquet offline ; le fichier compilateur généré `cpu_rules_action.c` (322k lignes) doit être compilé localement en `-O0` si `-O3` prend trop longtemps.

---

# 2026-11-21 — DevLab offline corrigé et conservé en Bibliothèque

Nouveau bundle offline complet (ne contient pas une compilation z88dk préconstruite) dans **Bibliothèque /SMS2MSX/Archives/SMS2MSX_DevLab_OFFLINE_2026-11-21_PATHFIX.zip** ; 74 469 061 octets, SHA-256 `572620e176b3b0a356433791a99a1a70b89a29b34fb04820032f53fb4d94a0a0`. Il remplace le chemin d'installation fragile de Bison/Flex grâce à `BISON_PKGDATADIR` explicite et aux chemins binaires isolés. Vérification propre `--verify-dependencies-only` : 9/9 SHA-256 PASS, Bison/Flex PASS, génération parser Bison PASS. Installation complète z88dk et test ROM PAS encore exécutés. Voir `devlab/PACKAGE.md`. La directive stratégique, les cinq workflows manuels et la priorité ROM jouable restent inchangés. Aucune Action déclenchée.

---

# REPRISE — 2026-11-21 — Correctifs du noyau acteur, ROM jouable encore absente

**Périmètre effectué dans cette session :** audit de `main` à `24190a755f457483a23833dae6e2118dac048290`, cinq workflows vérifiés `workflow_dispatch` uniquement, aucun lancement. La directive `docs/STRATEGIC_DEVELOPMENT_DIRECTIVE.md` reste obligatoire et prioritaire. Correctif gameplay `actor_sim.c` : contact au sol conservé au repos ; poussée de l'œuf atomique vis-à-vis des collisions **joueur et œuf**. Test hôte ciblé `tests/test_actor_floor_and_push.py` : PASS 1/1 avec GCC UBSan. Rapport `docs/reports/PENGUINLAND_ACTOR_GROUND_PUSH_2026-11-21.md`. Commits : `3b4b36a`, `0152c2f` et rapport.

**Important :** l'environnement conteneur de cette session ne contient ni checkout ni DevLab binaire : pas de `zcc`, pas d'`openmsx`, et DNS GitHub indisponible pour `git clone`. Sources consultées et commits réalisés avec le connecteur GitHub. **Aucune ROM construite ; ne pas revendiquer un vertical slice jouable.** Les tests hôtes n'équivalent pas à un test emulator. Vérifier la suite complète lors de la récupération du DevLab existant, sans reconstruction inutile.

**Prochain objectif non négociable :** fournir une ROM interactive exploitant le moteur G3, le décor réel niveau 1, les entrées du contrôleur et le SAT, puis collisions/animation/scroll. La preuve PNT intermédiaire reste un risque visuel potentiellement temporaire et n'est pas un blocage gameplay démontré. Ne pas créer de runtime parallèle, ne pas ajouter de HUD, ne pas relancer de campagne VDP, **aucune GitHub Action**.

---

# DIRECTIVE DE PILOTAGE OBLIGATOIRE — 2026-11-21

**Lire impérativement au début de CHAQUE nouvelle session, dans cet ordre :**
1. `NEXT_SESSION.md` (ce document).
2. `docs/SESSION_STATE.md`.
3. `docs/PROJECT_STATUS.md`.
4. `devlab/README.md`.
5. **`docs/STRATEGIC_DEVELOPMENT_DIRECTIVE.md` — directive stratégique de pilotage obligatoire**, conservée intégralement, sans modifier ni remplacer les spécifications, analyses, rapports techniques et autres références du dépôt.

**Priorité fonctionnelle mise à jour :** terminer brièvement la vérification de visibilité des écritures PNT partielles, choisir le correctif minimal sûr et produire **une ROM jouable avec le pingouin contrôlable, ses animations et collisions dans le décor réel du niveau 1**. Conserver et utiliser les composants existants du moteur. Ne pas entreprendre une nouvelle campagne d'optimisation VDP sans blocage démontré. Après deux jalons purement techniques consécutifs, le suivant doit démontrer une fonctionnalité jouable (sauf blocage critique prouvé). Chaque jalon fonctionnel doit produire ROM testable, tests et SHA-256.

**Gouvernance :** cette directive pilote les priorités et la livraison ; elle **ne remplace PAS** les documents techniques. Les sources du dépôt `main` restent la référence du code. Réutiliser le DevLab, ne lancer **AUCUNE GitHub Action**, conserver les cinq workflows en mode manuel et committer normalement les modifications locales testées sur `main`.

**Intégrité du document de pilotage :** SHA-256 `9a5f43ac910d132327fa566e4584344236393825c05dc4e853d4cd166ad3ea72`. Son contenu est copié tel que reçu et n'a pas été réécrit.

---

# REPRISE — 2026-11-21 — PREUVE VRAM openMSX du slot recyclé au passage caméra 31

**Jalon machine-level** : `docs/reports/PNT_SLOT_ROLLOVER_OPENMSX_CAPTURE_2026-11-21.md`. Le nouveau diagnostic `SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT=1` reproduit sous openMSX un transfert incomplet de la future ligne 63 dans le slot VRAM 31, une modification WORLD concurrente sur les lignes 31 et 36 et sur la ligne future 63, puis une récupération sélective de deux slots sous caméra figée à top=31. Une capture juste après les deux ACK de récupération, avant tout retry du stream, valide **1024/1024 octets PNT exacts** et l'absence de remplacement prématuré de la ligne 31 par la ligne 63. SHA-256 snapshot `e5d4f809c59c5aa0ff5836733488266121c3fc79ba4e495c4314dbf9bfae31d1`, identique pour ASCII8 et ASCII16 et leurs deux répétitions. La ROM de capture s'arrête volontairement au marqueur `D828h=6Eh` : ne pas lui demander un résultat final 48 octets.

**Non-régression** : scénario principal MegaROM G3/SAT mutable, sparse32/distributed, recompilé et testé avec les deux mappers : 694/694 contrôles S#2.VR positifs et VRAM PNT/G3/SAT/couleurs conforme. 50 tests hôte PASS. Aucun changement du moteur de production dans ce jalon, uniquement des macros de diagnostic, Tcl, vérificateur et rapport.

**Prochain problème** : capturer l'état partiellement écrit AVANT la réparation, analyser sa visibilité possible au raster, puis tester une mitigation safe (shadow/offscreen). Ensuite mesurer le budget CPU son/IA/collisions et passer au gameplay authentique. `OUTI×8` par défaut sur G3, `OTIR` disponible en fallback ; validation V9938 physique toujours nécessaire. Dépôt GitHub `main` fait foi, DevLab existant ; cinq workflows Actions uniquement manuels, **aucune Action à déclencher**.

---

# REPRISE — 2026-11-21 — Validation des slots PNT recyclés

**Dernier test** : `tests/test_pnt_sparse_slot_reuse.py`, documenté dans `docs/reports/PNT_SPARSE_SLOT_REUSE_2026-11-21.md`. Régression C hôte utilisant les vrais modules WORLD/dirty/recovery/scheduler/chunker : **86 transitions de caméra**, contrôle intégral du ring physique 1024 octets après chaque transition, mutations non résidentes puis prises en compte au streaming, dirty writes ordinaires, et trois interruptions de ROW à top=30/31/62 (franchissement de la frontière des 32 slots). La récupération reconstruit précisément **deux slots distincts** (ligne sortante et ligne entrante partagent le même slot), puis reprend sans écraser les modifications WORLD. 50 tests hôte PASS.

**Contrôle de non-régression indépendant** : diagnostic MegaROM existant compilé/réexécuté localement en ASCII8 et ASCII16, sparse32 + modifications réparties, stratégie G3 OUTI×8 : 694/694 contrôles S#2.VR positifs par mapper, PNT 0/1024 et G3 0/5760, SAT/couleurs conformes, résultats binaires identiques. Le nouveau scénario spécifique aux slots recyclés est validé au niveau C hôte ; **il n'est PAS encore injecté dans une ROM openMSX**. Prochaine étape : capture VRAM avant/après interruption de ROW à la frontière d'un slot physique (top 31→32), puis budgets PSG, collisions et IA Cameel.

**Règles** : GitHub main référence, DevLab local existant, commits de jalons testés autorisés. **Aucune GitHub Action**, cinq workflows doivent rester uniquement manuels. `OTIR` reste le repli ; `OUTI×8` est le défaut SCREEN4/G3 sans validation physique V9938. Pas de HUD dans Penguin Land.

---

# REPRISE — 2026-11-21 — PREUVE intermédiaire multi-lignes du ring PNT

**Complément au jalon sparse/32B** : voir le nouvel addendum dans `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`. Le scénario `SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1` injecte 17 modifications réparties entre les lignes WORLD 45–47 : bitmap de 3 slots, trois récupérations de 32 octets, 694 frames sur ASCII8 ET ASCII16, 694/694 VBlank positifs, deux exécutions reproductibles par mapper. Le test hôte vérifie aussi exactement trois lignes réécrites.

**Preuve discriminante** : `SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER=1` interrompt le diagnostic immédiatement après la troisième ligne reconstruite, avant éviction des lignes 45–47. `tools/mapper/verify_sparse_after_recovery.py` compare le PNT physique complet (1024/1024 octets exacts) et les trois lignes au WORLD de référence ; caméra top tile row 39, SHA256 snapshot `e8f4a1058ae0eb4b18b086edd3b9ba4832d4499ea35b11fbf771425d7a8c82e7`, ASCII8=ASCII16. Attention : la simple vérification VRAM à la fin de 688 pixels ne permet pas de vérifier ces lignes évincées.

**PROCHAINE PRIORITÉ** : injecter des modifications pendant le défilement et la réaffectation du même slot physique, puis intégrer son/IA/collisions pour connaître la marge CPU réelle. Les résultats actuels ne garantissent pas le rythme de VRAM sur V9938 physique. Reprise avec GitHub main et DevLab existant ; ne PAS lancer GitHub Actions (5 workflows manuels) ; committer les jalons vérifiés sur main. Aucun HUD dans Penguin Land.

---

# REPRISE PRIORITAIRE — 2026-11-21 — Récupération PNT sélective / ligne entière en VBlank

**HEAD de référence : main (voir dernier commit).** Rapport : `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`. Le moteur PNT propose désormais `PL_PNT_SPARSE_RECOVERY` (opt-in) : un bitmap de 32 slots physiques (4 octets) permet de ne reconstruire QUE les lignes touchées par les tuiles modifiées ou par une transaction interrompue. Sur le débordement synthétique de 17 modifications concentrées dans la ligne 45, une seule ligne est réécrite, et non les 32. La sauvegarde de WORLD et les mutations concurrentes restent cohérentes.

**Nouvelle option de diagnostic** : `SMS2MSX_MUTABLE_SAT_SPARSE=1 SMS2MSX_MUTABLE_SAT_RECOVERY32=1` : reconstruire chaque ligne touchée en une seule transaction de 32 octets pendant VBlank. Transferts réguliers de 8 octets = `OUTI×8` sur G3, récupération 32 octets = `OTIR` préparé ; le backend générique et SCREEN5 ne changent pas. Les alternatives historiques full-ring / recovery16 restent disponibles. La récupération sélective n'est PAS encore un défaut de production, faute de marge CPU mesurée avec son/IA/collisions et de validation V9938 physique.

**Preuves locales** : 49 tests hôte PASS, openMSX 22.0 + z88dk 2.5. Deux exécutions par mapper (ASCII8/ASCII16) SANS race : **692/692 VBlank positifs** et PNT/G3/SAT/couleurs exactes ; deux exécutions par mapper AVEC mutation interrompant une ligne ROW : **694/694 positifs**, mêmes lectures VRAM et sorties binaires reproductibles. L'ancien chemin full-ring recovery16 reste à 755/755 ; les variantes sparse16 donnent 693/693 et, avec deux races, 698/698. L'option de capture intermédiaire prouve qu'après 16 octets de la ligne 45, x16 vaut encore 0x03 au lieu de 0x70 ; **un état PNT mixte réel existe**. Le transfert complet 32 octets dans le même VBlank évite cette fenêtre entre deux frames dans le scénario étudié.

**Prochaine étape** : tests discriminants sur des modifications réparties sur plusieurs lignes et mutations en mouvement de caméra ; quantifier les VBlank avec charge audio, IA, collisions et sprites composites ; essai physique Panasonic A1-WSX avant toute généralisation. Puis gameplay pingouin/œuf/Cameel. Pas de HUD dans Penguin Land. Vérifier les cinq workflows en `workflow_dispatch` uniquement, ne lancer AUCUNE GitHub Action, committer les jalons testés sur `main`. Le dépôt GitHub est la référence ; ne jamais pousser l'ancien ZIP local en bloc.

---

# REPRISE — 2026-11-21 — SCREEN 4/G3 utilise OUTI×8 par défaut

**Nouveau jalon :** `docs/reports/SCREEN4_G3_OUTI8_DEFAULT_2026-11-21.md`. SCREEN 4/G3 inclut désormais `src/backend/msx2/screen4_g3_transfer_policy.h`, qui choisit `OUTI×8` par défaut pour les transferts PNT fixes de huit octets. Repli explicite par `-DSMS2MSX_VDP_TRANSFER8_STRATEGY=0`; la politique générique MSX2/S5 demeure `OTIR`. Le runner accepte `g3default` (absence d'override), `otir`, `outi8`, et exécute `g3default otir` par défaut. Ne pas confondre l'option 16 octets de récupération (toujours opt-in) avec ce changement.

**Validation locale avec récupération 16 octets :** deux MegaROM 128 Kio, ASCII8 et ASCII16. `g3default` : 755/755 contrôles VBlank positifs sans races et 852/852 avec deux mutations concurrentes ; PNT 0/1024, G3 0/5760, SAT/couleurs exactes. Repli `otir` : 754/755 (ASCII8), 753/755 (ASCII16), mais VRAM conforme. 48 tests locaux PASS, dont trois nouveaux tests du défaut G3. V9938 physique NON testé avec `OUTI×8` : conserver le repli OTIR pour essais matériels.

**Priorité suite :** capture VRAM intermédiaire en cours de récupération, puis suppression/masquage des 64 frames de gel sans incohérence visible ; développer ensuite déplacements/collisions/œuf/Cameel/PSG et remesurer le budget. SOUND/IA non comptabilisés dans nos diagnostics. Toujours committer les résultats testés sur `main`, ne déclencher AUCUNE Action GitHub ; vérifier systématiquement les cinq workflows manuels. Pas de HUD dans Penguin Land.

---

# REPRISE — 2026-11-21 — Récupération PNT 16 octets expérimentale

**Nouveau jalon** : `docs/reports/PNT_RECOVERY_16BYTE_VBLANK_2026-11-21.md`. Le fractionneur PNT propose désormais une taille de bloc de 8 ou 16 octets. L'option `SMS2MSX_MUTABLE_SAT_RECOVERY16=1` applique 16 octets seulement aux lignes de récupération ; streaming normal 8 octets et `OTIR` par défaut inchangés. Tests ASCII8/ASCII16 et `OTIR`/`OUTI×8` en émulation : intégrité VRAM PNT/G3/SAT/couleurs conforme avec et sans modifications WORLD concurrentes. 820→755 frames sans race et 1012→852 frames avec deux races ; le gel complet de 32 lignes passe de 128 à 64 transactions VBlank. `OUTI×8` obtient 755/755 et 852/852 contrôles VBlank, `OTIR` présente 1–2 contrôles négatifs, sans corruption détectée. 45 tests locaux PASS.

**Règle de validation** : distinguer erreur de VRAM et contrôle de budget S#2.VR négatif. Le runner dispose du mode strict `SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1`. Les valeurs de budget sont mesurées dans un diagnostic synthétique, sans coût PSG/IA/collisions ni validation sur V9938 physique.

**Prochaine priorité** : capturer la VRAM au milieu de la récupération, puis supprimer/masquer le gel (64 frames restent trop longs) par ordonnanceur non bloquant ou reconstruction sûre hors zone visible ; préserver le scheduler mutable, la gestion de révision et les tests. Tous les workflows GitHub manuels uniquement ; committer normalement les résultats validés sur `main`.

---

# REPRISE — 2026-11-21 — Races WORLD/PNT et recovery sécurisé

**Dernier travail validé :** voir `docs/reports/PNT_PARTIAL_REVISION_ABORT_RECOVERY_2026-11-21.md`. Une modification WORLD peut désormais interrompre un transfert PNT fractionné sans valider des octets périmés. `pl_pnt_frame_abort_partial()` invalide la transaction, force `needs_resync=1`, conserve les modifications du monde et redémarre une récupération complète avec caméra figée. Les deux injections diagnostiques surviennent après 8/32 octets : une ligne streamée, puis une ligne en récupération.

**Validation locale :** 8 exécutions openMSX 22.0 de MegaROM ASCII8/ASCII16 et `OTIR`/`OUTI×8` (4 avec deux races, 4 sans races), toutes PASS. RACE=1 : 1012 frames, 80 lignes de recovery, 23 edits, 1012/1012 contrôles VBlank positifs, zéro différence PNT 1024B / G3 5760B / SAT / couleurs. RACE=0 : 820 frames, zéro erreur. Host suite 45 PASS ; objet z88dk 2.5 PASS ; doctor PASS avec les bibliothèques SDL3 déjà présentes dans `LD_LIBRARY_PATH`. Aucune GitHub Action déclenchée.

**Priorité suivante :** réduire ou masquer la récupération de 128 frames sans exposer de rangée PNT partiellement reconstruite. Faire une capture VRAM *intermédiaire* après récupération, car les deux tuiles modifiées pendant les races ne sont plus dans le ring final. Ne pas confondre cohérence finale et absence d'artefacts pendant le gameplay. Continuer ensuite vers collisions/œuf/Cameel et mesurer le budget CPU du son et de l'IA.

**GitHub :** dépôt `erebos007/sms2msx-` sur `main`. Tous les cinq workflows doivent rester `workflow_dispatch` uniquement : ne PAS déclencher d'Actions ; committer normalement les jalons validés sur `main`. Aucune sauvegarde du workspace ancien ne doit écraser `main`.

---

# REPRISE PRIORITAIRE — 2026-11-21 — MegaROM mutable + SAT/G3 intégrés et validés

**Dernier jalon :** `docs/reports/MEGAROM_MUTABLE_SAT_CHUNKED_2026-11-21.md`. L'intégration des modules PNT mutables (dirty queue, overflow, récupération) avec trois sprites SAT mobiles synthétiques et les ressources G3 du niveau 1 a été validée localement avec z88dk 2.5 / openMSX 22.0 sur ASCII8 et ASCII16, deux exécutions indépendantes pour chaque stratégie `OTIR` et `OUTI×8` (huit tests). **820 frames**, 688 px, 86 remplacements de lignes, 32 lignes récupérées en 128 transferts de 8 octets, 3 transferts dirty, 21 éditions synthétiques, 9 exclusions D8h. Vérification indépendante : 0 erreur sur 1024 octets PNT, 5760 octets G3, SAT et couleurs. Contrôles VBlank : ASCII8 OTIR 818/820, ASCII8 OUTI×8 820/820, ASCII16 OTIR 820/820, ASCII16 OUTI×8 820/820. Les contrôles négatifs ne sont pas des images perdues prouvées.

**Architecture :** composants PNT mutables optionnellement en banque 4 via `PL_MUTABLE_BANKED`, appels hors transactions VDP critiques ; ajout d'une synchronisation S#0/R#15 avant le premier chargement G3 qui corrige les 16 octets initiaux corrompus. Le code de jeu reste synthétique, le son/IA/collisions ne sont pas comptabilisés et `OUTI×8` n'a pas de preuve de sûreté sur V9938 physique.

**Prochaine priorité :** réduire la récupération de 128 frames (gel trop long pour jouer), tester une édition WORLD pendant les quatre blocs d'un transfert PNT et mettre en œuvre une reprise sûre sur révision obsolète. Conserver la régression originale MegaROM mutable de 720 frames et les deux backends SCREEN4/SCREEN5. Puis passer aux mouvements/collisions/œuf/Cameel authentiques. Ne pas ajouter de HUD à Penguin Land. Ne déclencher aucune GitHub Action ; committer normalement les jalons testés sur `main`.

---

# 2026-11-21 — PNT mutable: fractionnement en 8 octets (étape de préparation validée)

Le dépôt `main` contient désormais `games/PenguinLand/runtime/pnt_chunk_upload.{h,c}` et `tests/test_pnt_chunk_upload.py`. Ce composant indépendant découpe une transaction PNT de 32 octets en quatre blocs acquittés successivement et protège l'invariant « pas de `pl_pnt_frame_commit` avant la fin ». Test hôte PASS, 44/44 tests du DevLab PASS, compilation objet z88dk 2.5 PASS. **Attention : la ROM MegaROM mutable 720 frames + SAT n'est PAS encore intégrée ni validée.** Le document de référence est `docs/reports/PNT_MUTABLE_CHUNKED_INTEGRATION_PLAN_2026-11-21.md`.

**Prochain objectif prioritaire** : récupérer depuis `main` les sources et dépendances exactes du scheduler mutable 720 frames (elles ne figurent pas dans l'ancien ZIP local), connecter l'acquittement de blocs au `pl_pnt_frame_commit` uniquement après quatre transferts, tester les mutations concurrentes de WORLD (révision obsolète), la récupération des 32 lignes et le scrolling, puis mesurer avec SAT/couleurs sur ASCII8/ASCII16. Ne pas supposer 720 frames si la récupération étalée en exige davantage. Compter les ressources futures de son/IA. Ne pas déclencher GitHub Actions ; committer les jalons testés sur `main`.

---

# REPRISE — 2026-11-21 — SAT multi-acteurs et benchmark OUTI×8 publiés sur main

**Nouveau jalon (source publiée) :** voir `docs/reports/V9938_OUTI8_VBLANK_HEADROOM_2026-11-21.md`. Le framework MSX2 possède désormais `sprite_sat_writer.{c,h}`, `vdp_burst.{c,h}` et une sélection à la compilation de `OTIR` (défaut) ou `OUTI×8` (expérimental, sans validation matérielle). Le diagnostic `tests/vdp/screen4_g3_banked_sat_budget_probe.c`, son runner et le test hôte sont suivis dans le dépôt. Ressources, ROM et captures binaires demeurent dans l'archive locale de reprise.

**Validation historique reproductible en openMSX 22.0 / z88dk 2.5 :** 691 contrôles S#2.VR, 688 pixels, 86 remplacements PNT, trois sprites synthétiques, neuf exclusions D8h, vérifications PNT/SAT/couleurs et G3 sans erreur. Comparaison CPU synthétique à +2178 T : négatifs OTIR/OUTI = ASCII8 1/0, ASCII16 2/0. À +2586 T : ASCII8 7/3, ASCII16 6/4. Ne pas confondre ces compteurs avec des frames perdues ni considérer le coût réel du son/IA comme déjà comptabilisé.

**IMPORTANT :** ce diagnostic 691 frames ne remplace PAS le `main` MegaROM mutable de 720 frames (dirty queue, 32 recovery rows). Prochaine étape : intégration dans ce scheduler existant, tests ASCII8/ASCII16 avec contrôles VRAM indépendants, puis gameplay authentique (pingouin/œuf/Cameel). Pas de HUD dans Penguin Land. Maintenir les trois workflows uniquement en `workflow_dispatch`, ne lancer aucune GitHub Action sans accord explicite ; **les commits sur main sont autorisés et attendus**.

---

# REPRISE PRIORITAIRE APRÈS INTERRUPTION — 2026-11-20

Lire immédiatement `docs/reports/SESSION_INTERRUPTION_HANDOFF_2026-11-20.md` pour la vérification des deux archives de reprise, leurs empreintes SHA-256, la connectivité GitHub et les critères de poursuite. Le dernier commit distant vérifié avant cette note était `5cfa9f3c07b6d9f0349f0075cb8ccf2c4f35423b`.

**Point capital :** les archives sont des instantanés du workspace sans `.git`, parfois différents de `main`; le dépôt distant est la source du code. Ne jamais écraser `main` avec une archive sans comparaison. Le DevLab complet est inclus dans l'archive hors ligne et son empreinte a été vérifiée.

**Dernier contrôle local réel :** `sh devlab/validate-local.sh` PASS 39/39. ROM final streamer + sprite SHA-256 `48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237`, signature `A5 5A 00 00 56 B0 FF FF 00 00 00 78 27`. Priorité suivante : budget VBlank, acteur mobile, collisions et Cameel/œuf. Une seule validation matérielle ciblée sur Panasonic A1-WSX une fois stabilisé.

---

# CURRENT HANDOFF — 2026-11-20 — G3 world streamer + Sprite Mode 2 actor

Latest confirmed remote commit before this handoff update: caeb624ff99e25c0a8165a19e1d6dccba6d9d9ce; branch main.

## Validated state

- Sprite Mode 2 probe and four-offset R#23 sweep pass in openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM. Pattern A000h uses R#6=14h; color table A800h; SAT AA00h. Readback signature A5 5A 00 00 00 14.
- 32×110 world PNT (3,520 bytes) streams through a 32×32 ring. 688 per-frame R#23 steps and 86 row replacements pass; final 1,024-byte ring readback has zero mismatches.
- Row replacement order: at tile-row transition k, advance R#23 first, then replace world row k+31 in slot (k+31)&31. Rows 110..117 are blank.
- One 16×16 Sprite Mode 2 actor at world Y=40 (SAT Y=39) remains fixed in world coordinates during the scroll. At R#23=176 it appears at screen Y=120. R#23 scrolls the hardware sprite plane too; do not subtract R#23 from world-space SAT coordinates each frame. Screen-fixed overlays require inverse compensation.
- VDP control-port transactions are protected with DI/EI; VBlank polling masks interrupts so the BIOS ISR cannot consume the status flag.
- Final streamer+actor signature: A5 5A 00 00 56 B0 FF FF 00 00 00 78 27.
- ROM SHA-256: 48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237.
- Screenshot SHA-256: 0ad385615a87e6473840f8ccc229f45b8fe2d0bf2c9124d56f2b79e5e6a2ca6d.
- Local validation: 39 tests; DevLab doctor; toolchain validation including both Sprite Mode 2 and streamer ROM2 builds.
- Reports: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md and docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.
- POC architecture note updated in games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md.

## Next work

1. Targeted physical test of the streamer+actor ROM on Panasonic A1-WSX (no broad MSX2 campaign).
2. Measure VBlank budget and upload timing; production code should not perform readback.
3. Implement real actor movement and collision/gameplay. Keep actor SAT coordinates in world space; only compensate for R#23 for screen-fixed overlays.
4. Then implement Cameel/egg gameplay behavior.

Do not repeat emulator row-streaming or static Sprite Mode 2 tests unless their code changes.
# CURRENT HANDOFF — 2026-11-20 — 32×110 G3 streamer + world-space actor

Latest confirmed remote commit before this handoff update: 6de938b438e262ab29e22539d3d38e0deabde163; branch main.

## Validated state

- Sprite Mode 2 probe and four-offset R#23 sweep pass in openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM. Pattern A000h uses R#6=14h; color table A800h; SAT AA00h. Readback signature A5 5A 00 00 00 14.
- 32×110 world PNT (3,520 bytes) streams through a 32×32 ring. 688 per-frame R#23 steps and 86 row replacements pass; final 1,024-byte ring readback has zero mismatches.
- Row replacement order: at tile-row transition k, advance R#23 first, then replace world row k+31 in slot (k+31)&31. Rows 110..117 are blank.
- One 16×16 Sprite Mode 2 actor at world Y=40 (SAT Y=39) remains fixed in world coordinates during the scroll. At R#23=176 it appears at screen Y=120. R#23 scrolls the hardware sprite plane too; do not subtract R#23 from world-space SAT coordinates each frame. Screen-fixed overlays require inverse compensation.
- VDP control-port transactions are protected by DI/EI; VBlank polling masks interrupts so the BIOS ISR cannot consume the status flag.
- Final streamer+actor signature: A5 5A 00 00 56 B0 FF FF 00 00 00 78 27.
- ROM SHA-256: 48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237.
- Screenshot SHA-256: d5f562d2e897325fe44d0e1ea5f5c5b112b38d3f1e95cebca8cb4e74dc763cb4.
- Local validation: 39 tests; DevLab doctor; toolchain validation including both Sprite Mode 2 and streamer ROM2 builds.
- Reports: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md and docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.

## Next work

1. Targeted physical test of the streamer+actor ROM on Panasonic A1-WSX (no broad MSX2 campaign).
2. Measure VBlank budget and upload timing; production code should not perform readback.
3. Implement real actor movement and collision/gameplay. Keep actor SAT coordinates in world space; only compensate for R#23 for screen-fixed overlays.
4. Then implement Cameel/egg gameplay behavior.

Do not repeat emulator row-streaming or static Sprite Mode 2 tests unless code changes.
# CURRENT HANDOFF — 2026-11-20 — 32×110 G3 row streamer

Latest confirmed remote commit before this handoff update: 08a8b1ccb4536e5050107e56f2351c9135c880ac; branch main.

## Validated state

- Sprite Mode 2 probe and four-offset R#23 sweep pass in openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM. Pattern A000h uses R#6=14h; color table A800h; SAT AA00h. Readback signature: A5 5A 00 00 00 14.
- Sprite screen Y follows (world_y-R#23) modulo 256; tested offsets 0, 8, 64, 192.
- Packer now emits 32×110 world PNT (3,520 bytes), in addition to the 32×32 initial ring.
- Row streamer passed 688 one-pixel VBlank scroll steps and 86 row replacements. At each tile-row transition k, advance R#23 first, then replace world row k+31 in slot (k+31)&31. Rows 110..117 are blank.
- Final 1,024-byte PNT ring readback has zero mismatches. Signature: A5 5A 00 00 56 B0 FF FF 00 00 00.
- VDP control-port transactions must be protected with DI/EI against BIOS VBlank interrupt interleaving. VBlank polling masks interrupts to prevent the BIOS ISR consuming the status flag.
- Local validation: 39 tests, DevLab doctor, and toolchain validation including both new ROM2 probes pass.
- Reports: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md and docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.

## Next work

1. Targeted physical test of the row-streamer ROM on the Panasonic A1-WSX (no broad MSX2 campaign).
2. Measure VBlank budget and upload timing; production code should not perform readback.
3. Integrate actor world coordinates using screen_y=(world_y-scroll_pixel) modulo 256 and clip to 0..191.
4. Then implement Cameel/egg gameplay behavior.

Do not repeat the emulator row-streaming or static Sprite Mode 2 tests unless their code changes.
# CURRENT HANDOFF — 2026-11-20 — Sprite Mode 2 and R#23 validation

Latest validated state: Sprite Mode 2 compiles and runs in the restored DevLab. Do not repeat the baseline probe or four-offset sweep unless code changes.

- Latest confirmed remote commit: 0a5da224ab3e6b47e4c48bda964c8630762274ab; branch main.
- Report: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md.
- Reproduction: tools/run-screen4-g3-sprite-mode2-probe.sh and tools/run-screen4-g3-sprite-r23-sweep.sh.
- Every tested offset returned A5 5A 00 00 00 14. This confirms bytewise readback of sprite pattern A000h, color table A800h and SAT AA00h; R#6=14h.
- Differential captures against no-sprite ROMs prove that the 16×16 checkerboard sprite is rendered. Screen Y positions: R#23=0→80, 8→72, 64→16, 192→144. Relation: screen_y=(world_y-R#23) mod 256. At R#23=192 the sprite wraps to Y=144; it is not missing.
- Local checks: devlab/doctor.sh PASS; devlab/validate-local.sh PASS (37 Python tests, 50 JSON files, 13 active scenario bounds); tools/validate-toolchain.sh PASS.
- z88dk 2.5 was built from the existing DevLab source bundle. Bundled bison/flex/Modern::Perl were used; the large generated z80asm action source required -O0. Target compiler, assembler and ROM2 builds now work. No GitHub Actions were triggered.
- Source files for the SCREEN4 G3 packer, CRAM converter, Sprite Mode 2 probe, capture Tcl, layout tests and scripts have been committed. Palette source is represented by level01_sms_cram.bin.b64 plus its manifest; scripts materialize the 16-byte binary locally.
- The four-section G3 ring remains experimental and has not yet been tested on the Panasonic A1-WSX. No broad model campaign.

## Next work

1. Implement the 32×110 world-row streamer using the validated 32×32 PNT ring.
2. Add a minimal actor update path. Convert world Y to screen Y using the measured R#23 relationship and clip against the 192-line viewport.
3. Add a controlled per-frame R#23 update test with one actor and compare screenshots/readback. Only then add Cameel/egg gameplay logic.
4. Keep palette fidelity and dynamic SMS palette behavior separate; current CRAM conversion is a bounded Round 01 background palette.
5. One targeted physical validation on the Panasonic A1-WSX is sufficient after emulator behavior is stable.

## Current artifact hashes

- Sprite ROM (R#23=0): c6ceeb777c544350d2775ddd9c5ccd25ebc972dcaea165bd40826bc59aa7bd25.
- Sprite screenshot (R#23=0): 829151afed6bd4e79ae573d05cab05396472e522a34633ede65a9060e3529ec7.
- R#23 screenshots: 0 829151afed6bd4e79ae573d05cab05396472e522a34633ede65a9060e3529ec7; 8 c93f91af795d5c8b6b6e8419d9272632fb02580757139d3ef92dd40e54fd0616; 64 f7485668fe16840026208254d8da270b7c00b45253b151af30a8a3d61c118346; 192 d678749c21b0b941a4408273105fad90e800130c2bfd83ac46e0f0b76f728d75.

---

# SESSION HANDOFF — 2026-11-20 — SCREEN4/G3 Sprite Mode 2 audit

- Latest source archive (complete changed/new files): SHA-256 `f137c5e5634671d3df4ceb1748e0de65545c327e0cd71a67b2b552b974ccdda5`; patch SHA-256 `c1d81beecd94a75596bf7cf734b2e7083f03b0485672de41ec87488925b88732`. The archive was supplied to the user. **The code changes are not yet in remote main**; do not assume the paths exist in this checkout.
- The archive patch base is remote main `91f501f17db8d4571c0b77a41b1b6b6960b16182`.
- Four-section G3 ring previously passed openMSX 22.0 at R#23=0,8,64,192 with result `A5 5A 00 00` and 5,760 pattern/color bytes read back. It remains an experimental V9938 extension, not yet physically validated.
- Corrected sprite-pattern base register: R#6=`14h` selects A000h. Previous R#6=`17h` selects B800h, not A000h. SAT AA00h is R#5=`54h` + R#11=`01h`; Sprite Mode 2 color table is SAT−512=A800h.
- New Sprite Mode 2 probe source is in the archive. Its expected result is `A5 5A 00 00 00 14`. Local Python tests: 13/13 PASS; AST/JSON/shell syntax and host C syntax PASS (z88dk assembly blocks stripped; not a target build). Emulator compile/run and screenshot inspection NOT RUN because DevLab/z88dk/openMSX are not mounted.
- Detailed recovery report: `docs/reports/SCREEN4_G3_SESSION_RECOVERY_2026-11-20.md` (now committed remotely).
- GitHub Actions workflow inspection: existing `rom-build.yml` and `toolchain-ci.yml` use `contents: read`; the available GitHub connector has no workflow-dispatch action. Actions are not currently a viable archive-upload bridge.
- Next: restore the pinned DevLab, run the sprite probe and inspect its screenshot; then test R#23 wrap with the sprite visible; then implement the 32×110 PNT row streamer. One targeted Panasonic A1-WSX validation after emulator pass; no broad MSX2 campaign.

---

# IMMEDIATE HANDOFF — 2026-11-20 — R#19 chain/workload investigation

## User direction (priority)
Do not pursue validation across all MSX2 models. The accepted validation baseline is openMSX 22.0 / C-BIOS MSX2 plus the user's successful physical test on a Panasonic A1-WSX. Continue engineering work; do not ask for broad compatibility campaigns or repeat those tests without a concrete regression or technical reason.

## Current project state
- GitHub repository: `erebos007/sms2msx-`, branch `main`.
- Latest confirmed commit at handoff preparation: `49d73bd35224de293bd72fa3bc3d614859cc1c37` (Panasonic A1-WSX validation recorded).
- Read these in order at session start: this file, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, `devlab/README.md`.
- Current workspace mounted for this interrupted session is NOT a repository checkout. It contains only generated PNG captures under `build/`; no `.git`, source tree, z88dk, openMSX or DevLab executables are present here. Do not mistake this workspace for a reconstructed development environment or start reinstalling tools blindly.
- Existing known-good DevLab contract and package instructions remain in `devlab/README.md`. Reuse the existing pinned z88dk 2.5, openMSX 22.0 and Gearsystem 3.9.25 package; SDL3 Debian libraries were previously extracted to `.tools/runtime-debs` and exposed through `LD_LIBRARY_PATH`. Use `tools/env.sh` from a real repository checkout. No GitHub Actions were needed for the R#19 work so far.

## R#19 baseline — accepted
- Diagnostic ROM: 16 KiB ROM2, SHA-256 `775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0`.
- openMSX 22.0 / C-BIOS MSX2: PASS. Fixed 24-active-line HUD, scrolling lower playfield; H.KEYI distinguishes S#1.FH from VBlank and restores R#15=0; H.TIMI resets R#23, sets R#19=24 and rearms IE1.
- User reports physical Panasonic A1-WSX: PASS. Treat this as sufficient real-hardware validation for the current engineering milestone.
- Do not generalize beyond evidence, but equally do not turn this into a cross-model certification project.
- Diagnostic implementation currently overwrites H.KEYI/H.TIMI hook slots. It does NOT chain prior handlers. Production work must preserve the previous hook target and invoke it correctly, but keep the implementation scoped to the established target baseline.

## Interrupted work in the previous response
The user saw an “Error in input stream”. The assistant's attempted tool orchestration was interrupted; do not assume that any proposed source changes, test source files or GitHub commits were completed. The last known repository commit remains the one above unless independently checked.

Two local PNGs were produced and inspected:
- `build/screen4-r19-hook-chain.png`, 320x240, SHA-256 `9cbf74147af22325ccf1dc40b13587697b71082e9e731337b67660a27b39e8bb`. It shows horizontal color bands only. This is a capture artifact, NOT evidence of successful hook chaining or a complete HUD split.
- `build/screen4-split-workload.png`, 320x240, SHA-256 `93a2c27674915571c0981c299f0afa6e9820fed751ba0e254c4d39b516e6132c`. It shows a dense patterned region with apparent raster/graphics corruption. Treat as an unsuccessful or inconclusive workload capture; do not claim stress-test PASS.
These PNGs exist only in the interrupted workspace and have not been committed to the repository. They are not reproducible artifacts until the corresponding source, build command, emulator script and result data are recovered/recreated.

## Important implementation facts from the original R#19 probe
Source: `tests/vdp/screen4_r19_irq_probe.c`.
- H.KEYI hook address slot: `FD9Ah`; H.TIMI: `FD9Fh`.
- Hook installer writes a JP (`C3 lo hi`) into each hook slot.
- H.KEYI saves AF/BC/HL, reads S#1 by selecting R#15=1, tests FH bit 0, increments FH counter, writes playfield offset to R#23, clears R#0.IE1, then restores R#15=0 before returning. It returns with RET.
- H.TIMI saves AF/BC/HL, advances scroll offset, sets R#23=0, R#19=24, enables IE1, then RET.
- The test initializes SCREEN 4/G3, pattern generator at 0000h, color table at 2000h, PNT at 4000h; it uses 128 KiB VRAM.
- Existing probe overwrites default C-BIOS hook contents. It must not be used as a production hook-chain implementation.
- C-BIOS source investigation: H.KEYI is called before BIOS S#0 qualification; H.TIMI follows only VBlank. H.KEYI must acknowledge S#1.FH and restore R#15=0. Exact details are C-BIOS-specific.

## Next engineering objective — proceed without user checkpoint
Implement a minimal, deterministic hook-chain diagnostic, then use the same openMSX profile and existing hardware baseline only if useful:
1. Read and preserve the original three-byte contents of H.KEYI and H.TIMI before patching. Determine whether each slot is a JP, RET, or another valid hook form; reject unsupported forms rather than guessing.
2. Install wrapper hooks. Each wrapper must preserve all registers/flags it or the underlying handler contract requires. Perform R#19 work at the correct point relative to the prior hook; document ordering. Chain to the saved target via an explicit JP/call trampoline, not by assuming the slot was RET.
3. Avoid clobbering the original handler's scratch state, stack assumptions, R#15 selection, or VDP two-byte register-write sequence. In particular, preserve/restore R#15=0 before returning to the BIOS S#0 read.
4. Build a controlled diagnostic with separate counters/signatures proving (a) wrapper executed, (b) prior KEYI/TIMI handler executed, (c) FH and VBlank classification remains correct, and (d) return path remains stable. Seed test hook targets with known harmless test handlers first; do not rely on unknown real resident hooks for the unit test.
5. Run a short openMSX test first, then the established 1300-frame regression only if short test passes. Verify screenshot, RAM counters and VDP registers. Do not repeat the Panasonic A1-WSX test unless the code change creates a meaningful new hardware risk.
6. Once chaining is proven, combine it with a bounded tile/PNT/sprite update workload. The previous workload capture is inconclusive; isolate the source of corruption by enabling one workload class at a time. Record per-frame command counts, missed FH/VBlank counts and any display artifacts.
7. Keep full-screen R#23 scrolling as a fallback. Do not integrate the split into the production SCREEN4 backend until the chain and bounded workload are stable.

## Stop conditions / don't repeat
- Do not repeat the already-passed baseline ROM on openMSX or Panasonic A1-WSX without a regression.
- Do not launch GitHub Actions when local openMSX is available.
- Do not start a campaign across all MSX2 vendors/models.
- Do not claim the two new PNG captures are test passes.
- Do not invent source files, hashes or run IDs. Commit only after a source file and its build/test results have been verified.

# CURRENT HANDOFF — 2026-11-19 — SCREEN 4 R#19 HUD split

**Latest result:** `docs/reports/SCREEN4_R19_HUD_SPLIT_DIAGNOSTIC_2026-11-19.md`.

- R#19/FH handling is validated in openMSX 22.0 on `C-BIOS_MSX2`, using H.KEYI (`FD9Ah`) to inspect S#1.FH and restore R#15=0 before the BIOS reads S#0. H.TIMI (`FD9Fh`) is called by the inspected C-BIOS implementation only after S#0 bit 7 identifies VBlank.
- Synthetic SCREEN 4/G3 diagnostic implements a fixed 24-line HUD and a playfield whose R#23 offset increments one pixel per frame. H.TIMI resets R#23=0, programs R#19=24 and rearms IE1; FH switches R#23 to the current playfield offset and disables IE1 until the next VBlank.
- Final ROM SHA-256: `775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0` (16 KiB ROM2).
- Final capture SHA-256: `63593c1be1eee7de584a259293d15b98dacaf8e2a5b8a266737584ab39ceddba`; split boundary y=48 in 320×240 capture, i.e. 24 active lines.
- Counters: H.KEYI=2634, FH=1316, H.TIMI=1318; H.KEYI equals FH+H.TIMI exactly. Two-event phase difference is startup/capture-related but not conclusively attributed. A fixed-offset run independently produced 1301 FH, 1301 VBlank and 2602 H.KEYI calls.
- Installed C-BIOS ROM SHA-256: `625a740ba093e2987acc6c995825724feaba6200b2ecc845820cd8bd5447515a`. C-BIOS source inspected at commit `ce3094bddd38b169ab0bfab998cb192bb627e11e`.
- The diagnostic replaces default C-BIOS hook slots and does not chain pre-existing hooks. Production use must preserve and chain existing H.KEYI/H.TIMI handlers and be checked against the user's vendor BIOS.
- Validation: openMSX 22.0 / C-BIOS MSX2 PASS; user reports physical test on a Panasonic A1-WSX PASS (2026-11-19). The user supplied no further observations, timing, duration or configuration details.
- Hook chaining and game-workload stress remain pending. The diagnostic still replaces the default C-BIOS hooks and is not proof of compatibility with arbitrary vendor BIOS/resident software.

**Next:** implement a hook-chain test that preserves pre-existing H.KEYI/H.TIMI handlers, then stress the split with PNT streaming/sprites. Retain full-screen R#23 scrolling as fallback until hook chaining and workload stress pass. Do not repeat the 1300-frame emulator baseline or the already-passed Panasonic A1-WSX test.

---

## Chat image display rule (mandatory for successor sessions)

When showing a generated or captured image to the user, embed the verified file directly in the chat using Markdown image syntax, e.g. `![Capture openMSX](sandbox:/mnt/data/<verified-existing-file>.png)`. Verify the exact path exists in the current runtime first. Do not use an empty `<AsyncImage query="">`, do not provide only a download link, and do not merely mention a screenshot filename. A sandbox download link is not an inline image. If the image is not available, say so explicitly instead of pretending it was displayed.

For the SCREEN 4 smoke test, the actual openMSX capture was verified at `build/screen4-vram-bank-smoke.png`; the expected reference is `build/screen4-msx2-test-pack/EXPECTED_SCREEN.png`. The user explicitly complained that previous replies linked artifacts but did not render the images; always display inline when asked.

---

## Session update — 2026-11-19: SCREEN 4 diagnostic and historical ROM comparison

- Rebuilt the five PenguinLand 55-band/scrolling ROMs with z88dk 2.5; all five binaries are byte-identical to the user's 2026-11-17 ROM archive.
- Executed the real-assets 55-band ROM in openMSX 22.0 on a C-BIOS MSX2 profile (64 KiB RAM, V9938, 128 KiB VRAM): 3,520 HMMM commands, 112,640 bytes compared, zero mismatches, 880 frames, max four commands/frame, zero VBlank overruns.
- Added `tests/vdp/screen4_vram_bank_smoke.c`, its capture Tcl and `tools/build-screen4-vram-bank-smoke.sh`. The ROM uses BIOS CHGMOD(4), builds the three G3 pattern/colour sections, and checks distinct VRAM bank 0/2 signatures through R#14. openMSX result PASS; ROM SHA-256 `ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.
- Important divergence: current `main` still has only the SCREEN 5 VDP mode initializer and no SCREEN 4 PenguinLand renderer. The new ROM is a hardware diagnostic, not the port. Keep SCREEN 4 and SCREEN 5 as per-game backend choices in the framework.
- The four Chimera projects were parsed and compiled into frame-indexed scenarios plus analog sidecars; none has been replayed. No matching MP4s are present, so gameplay-event correlation remains pending.
- Detailed reuse assessment: `docs/reports/SCREEN4_AND_HISTORICAL_ROM_REUSE_2026-11-19.md`.

Next: reconcile the SCREEN 4 direction with the missing renderer implementation in `main`; the SCREEN 4 VRAM-bank diagnostic is now validated on the user's physical MSX2. Obtain the four matching START01–START04 MP4s before visual Chimera correlation. Do not repeat the already-passed SCREEN 5 build/runtime test or the physical SCREEN 4 smoke test.

---

## Physical MSX2 validation — 2026-11-19

The user reports that the SCREEN 4 VRAM-bank smoke ROM was tested on their physical MSX2 and works correctly. This is a successful real-hardware validation, independent of the earlier openMSX result. Hardware model/configuration, test duration and observed result details beyond “works correctly” were not specified; do not invent them. The ROM remains a diagnostic only, not the PenguinLand SCREEN 4 renderer/port. ROM SHA-256: `ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.

## DEVLAB MULTIPART PACKAGE — 2026-11-19 (uploaded by user)

The portable DevLab archive is now present on GitHub main as three binary parts under `devlab/package/`:
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.001` — Git blob b0ded5c40a5b75d4cc4fc61bcbc1726613e48d6b
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.002` — Git blob 86f6c986db274e2f44a3a8782cee78873a7e13e3
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.003` — Git blob 59b3e4947b3caaca3dcebf2d897b876f6d36bcd2

The GitHub file fetch endpoint confirms all three paths exist, but returns no decoded content for binary blobs. Do not treat an empty text response as an empty file. Reconstruct by downloading the three raw files in lexical order and concatenating their bytes (no separators), then verify the resulting archive SHA-256 against `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565` and expected size 69,616,072 bytes before extraction. The single-file archive name in the original installer is obsolete; use the multipart-aware installer. If a raw download fails (DNS/network or HTTP), ask the user for the three parts or a joined archive; do not rebuild toolchains manually.

After reconstruction: run `python3 devlab/package/install_devkit.py --workspace .`, source `.tools/sms2msx-env.sh`, then run `sh devlab/doctor.sh` and `sh devlab/validate-local.sh`. Record exact outcome; do not claim success until checks pass. Preserve the three uploaded source parts. Any package update must replace all three parts consistently and update hashes/manifest/docs.

---

## Newly supplied Chimera projects — 2026-11-19

The user attached START01–START04 archives; all four were opened successfully as ZIP containers and their project metadata/input rows inspected. All use Gearsystem core commit `fbd5a45f9737955bfceb209f56d8d33408698a18`, core SHA-1 `C1FEB5574E52DA9BF575CBE461D4F05D9CA78650`, SMS system, and ROM SHA-1 `8762239C339A084DFB8443CC38515301476BDE28`.

| Capture | SHA-256 | Input rows |
|---|---|---:|
| START01 | `b8b3853efa04e4a172cb6e17f3fd62f1e54d79df53df31c79715f6d98d23ab92` | 1,497 |
| START02 | `02e0c08cc2073b2d740e67216032ef406114d223f9df83c73ece5dca2e08eac1` | 8,843 |
| START03 | `f1802cecce30e530d878d876c823cf71b108db1d0a2f13acee64d3a5f35c4a94` | 4,219 |
| START04 | `88a9b7d8433774740faab89d82d5c619e7c7801f4518f12ab5c60a5cda92b327` | 4,471 |

The four original archives remain user-provided conversation attachments, not repository assets. **Request the matching MP4 recordings for START01, START02, START03 and START04** before attempting visual/frame correlation or inferring what the inputs did in-game. Do not ask for new captures until these existing pairs have been reviewed and a concrete information gap remains.

---

 

## USER GAMEPLAY-CAPTURE COLLABORATION PROTOCOL

The user can provide **Chimera project archives** containing gameplay input sequences and their frame counter/indexing, plus the **MP4 recording corresponding to the same gameplay sequence**. Treat the Chimera project as the authoritative source for frame-indexed inputs and the MP4 as the visual reference for correlating game events, animation, timing and outcomes.

Successors are explicitly allowed and encouraged to **ask the user to record a precise, targeted gameplay sequence whenever it would materially help an investigation** (for example, a controlled movement, button press/hold, idle interval, collision, enemy interaction, death/respawn or a specific state transition). Do not restrict requests to the four existing START captures. State the exact scenario to reproduce, the desired starting state, controls and durations, and the event/state to capture. Ask the user to send both:
- the resulting Chimera project archive, preserving its input/frame data;
- the MP4 recorded for that exact sequence.

On receipt: preserve originals, calculate SHA-256 hashes, inspect project metadata/core identity and input rows, decode controls only against the matching Chimera core schema, and correlate frame indices with the associated MP4. Do not infer control meanings from column names alone. Reuse the existing Chimera inspection/conversion tools and tests; do not recreate them. Record any frame offset/alignment assumptions and validate them against visible events before drawing gameplay conclusions.

This is an ongoing collaboration capability, not a one-time request: if a hypothesis needs a discriminating input sequence, ask the user for that sequence rather than relying only on speculative emulator control or passive captures.

---

## CURRENT HANDOFF — 2026-11-19 (DD01h gameplay watchpoint)

- After deterministic Round 01 startup, RAM area 7 offset 1D00h reads DD00..DD03 = 01 00 80 00. RAM area 7 maps C000h–FFFFh; DD00h is offset 1D00h (offset 1A00h is DA00h and was an earlier exploratory addressing mistake).
- DD01h write watchpoint installed only after active gameplay; no hit in 900 idle frames or six controlled windows (Right/Left/Up/Down/Button 1/Button 2, each 60 pressed + 60 released). FE execution breakpoint 569Ah also not hit.
- A pre-boot DD01 watchpoint stopped at PC=007Ah during BIOS RAM clear; this is excluded as a game-level writer.
- F8h/F9h execute breakpoints at 5818h/5833h did not hit during a separate 900-frame active Round 01 idle window. Static handler interpretation remains unverified dynamically.
- Report: [DD01h gameplay write-watchpoint](games/PenguinLand/reverse-engineering/DD01_WRITE_WATCHPOINT_GAMEPLAY_2026-11-19.md).
- A multi-segment asynchronous frame experiment did not provide synchronized completion/readback and is excluded from evidence. No Actions, RAM writes or ROM patches.
- Next: retain DD01h write and 569Ah execute breakpoints through the known first Cameel egg-loss/respawn transition. Do not repeat title startup, 900-frame idle baseline, or the six-input sweep.


## CURRENT HANDOFF — 2026-11-19 (event-stream VM control flow and checkout validation)

- F6h–F9h are control-flow opcodes in the event dispatcher: F6h = absolute stream jump (5733h), F7h = counted loop (5846h), F8h = stream call (5818h), F9h = stream return (5833h). F7h branch and exit paths were both single-stepped in Gearsystem; see [control-flow report](games/PenguinLand/reverse-engineering/PENGUINLAND_EVENT_STREAM_CONTROL_FLOW_F6_F9_2026-11-19.md).
- Runtime F7h at DD2Dh: command F7 00 03 F2 4D, selected counter DD43h initialized to 03h, decremented to 02h, then branched to 4DF2h. Runtime F7h at DDADh: selected counter DDC3h entered at 01h, decremented to zero and fell through.
- The active DD00!=0 pool snapshot had records DD0D/DD2D/DD4D/DD6D/DD8D/DDAD active. DD00..DD03 = 01 00 80 00; DD01h was zero. FEh handler breakpoint 569Ah was not reached during a 900-frame active-gameplay observation. Do not infer FEh from unrelated ROM bytes.
- The stream uses per-record loop counters and a return stack (F8h/F9h static handler interpretation). Linear byte scanning is insufficient; follow F6h jumps, F7h loops and F8h/F9h calls/returns.
- The supplied checkout ZIP SHA-256 is 4edfece3a1e85be40a4d541008d44efd101cace97d57cd752f821a2a9fe021fa; it has no .git directory but matches remote main HEAD b7011565325ed593dc673002fb3445c29f9b31fd.
- Local validation: devlab/validate-local.sh PASS (27 Python, 48 JSON, 13 active Gearsystem scenarios, 24 unit tests); tools/validate-toolchain.sh PASS; devlab/doctor.sh PASS when existing tool roots and the temporary SDL3 library prefix are supplied. Gearsystem is not installed system-wide. No Actions run.
- Next: map F6–F9 targets and return-stack evolution across the active DD0Dh pool; identify DD01h's indexed/computed writer and the scenario that enables it; then retain the 569Ah breakpoint to catch an actual FEh dispatch. Do not repeat DDAD initialization, the stride test, or the 900-frame idle baseline.


---

## SUPERSEDED HANDOFF — 2026-11-19 (pre-runtime DDAD stride hypothesis)

This snapshot predates the live trace; its 0x21-byte stride interpretation was disproven. The actual copy/service stride is 0x20.

- Gearsystem 3.9.25 now runs in this sandbox using user-supplied SDL3 Debian packages extracted to a temporary prefix and `LD_LIBRARY_PATH`. No system-wide dpkg install was performed; APT remains unavailable. Headless MCP `initialize` and `tools/list` pass; ROM load succeeds. No .mcpb is required for this local path.
- Original ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- **Runtime DDAD activation confirmed:** observed startup has `DD00=01`, `DD02=81`; template `5CCDh` (count 6) is copied to the pool beginning at `DD0Dh`. Its sixth record at `5CFBh` is copied to `DDADh`, setting `DDAD=80h` and cursor `DDAD+03/+04=7F 5B` (`5B7Fh`).
- At PC `536Bh`, LDIR had just copied the first byte from `5CFBh` to `DDADh`: `IX=5CFB`, `HL=5CFC`, `DE=DDAE`, `BC=0008`. After the remaining eight bytes, `DDAD..DDB5 = 80 00 02 7F 5B 00 00 00 0F`.
- Trailer `20 01 00 00 00` is written at `DDB6..DDBA`. The pointer arithmetic at `537B..5382` leaves `DE=DDCD`, proving a net record stride of `20h`.
- The static simulator was wrong: `de += 0x21` is corrected to `de += 0x20`. Both selector-81 families now place their final template record at DDAD, active with cursor 5B7F. This removes the supposed 21h/20h overlay discrepancy.
- Runtime service path: `50FB BIT 7,(IX+0)` with `IX=DDAD`, then `50FF CALL NZ,5396`; parser `53BE/53C1` loads `DE=5B7F`. The first stream byte at 5B7F is `F3h`, read at `53C4h`; it branches to `53E2h`. No FE marker has yet been observed.
- Detailed evidence, protocol, package hashes and corrected model: [DDAD runtime initialization report](games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md).
- DevLab remains partial: z88dk and openMSX pass; Gearsystem passes only with the temporary SDL3 library prefix. No local Git checkout; `devlab/validate-local.sh` not run. No Actions run.

**Next:** continue the live parser from `53E2h`, following DE from `5B7Fh` through F3 and later stream bytes. Establish whether an FE marker occurs, whether DD01h enables its gate, and which selector is stored in DD02h. Do not repeat the DDAD initialization trace or the static 21h-stride analysis.

---

## CURRENT HANDOFF — 2026-11-19 (DDAD cursor overlay and DevLab partial recovery)

- Added [DDAD cursor initialization report](games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md) and portable simulator `tools/analyze_ddad_cursor_layout.py`.
- ROM SHA-256 remains `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. FE verifier: 17 byte signatures + 3 structural checks + ROM hash = 21/21.
- Selector-81 static simulation: family A copies template 5D04h to DD4D at 21h stride; DDAD+03/+04 (DDB0/DDB1) becomes E080h, while DDAD+00 bit 7 remains clear. Family B copies 5CCDh to DD0D; DDB0/DDB1 fall in a zero-filled gap and remain 0000h. These are conditional simulations, not live RAM captures.
- DD00h is set by the hardware probe at 01C6h. The actual live selector and alternate-AF setup condition were not captured.
- Only IX-indexed writes to event-record +03/+04 found are 55DFh/55E2h; parsers read these at 58CDh and 53BEh. DDAD's active-bit writer and whether it becomes active remain unresolved.
- DevLab recovery is partial: z88dk 2.5 compiles a smoke ROM; openMSX 22.0 starts C-BIOS_MSX2 with a test ROM under Xvfb. Gearsystem 3.9.25 cannot start because libSDL3.so.0 is missing.
- Fixed two DevLab defects: doctor.sh now checks zcc target configuration, z80asm, Gearsystem shared-library resolution and actual CLI startup; install-gearsystem.sh now preserves the complete release payload and diagnoses missing SDL3. devlab/README.md documents the runtime requirement and upstream headless MCP options.
- No local Git checkout; full devlab/validate-local.sh was not run. No GitHub Actions/emulator run was performed.
- User mentioned having a Gearsystem .mcpb bundle; it has not yet been supplied. Inspect it for a Linux x64 headless MCP path before deciding whether SDL3 installation or another runtime route is needed.

**Next:** inspect the supplied Gearsystem MCPB if available. If it provides a usable Linux headless runtime, load the ROM and capture DD00/DD02/DD03, DDAD..DDB5, IX/DE and writes at DDAD/DDB0/DDB1. Otherwise resolve libSDL3.so.0. First determine whether DDAD bit 7 ever becomes set; do not assume the FE parser is live until observed. No Actions until the local/MCP runtime path is exhausted.

## CURRENT HANDOFF — 2026-11-19 (FE event stream cursor provenance)

- Added [FE event dispatch caller report](games/PenguinLand/reverse-engineering/FE_EVENT_DISPATCH_CALLER_2026-11-19.md) and `tools/verify_fe_dispatch_chain.py`.
- Verified ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; local verifier passes 21/21 checks.
- Corrected service-loop interpretation: DD00=0 uses six records from DD4D and a B=3 special branch to 58A4; DD00!=0 uses nine records from DD0D and a B=4 special branch to 5396. Both special positions resolve to the same absolute record DDAD. The 58A4 call is not a second full pass.
- Both parser paths load DE from the special record's IX+03h/+04h stream cursor. They read the event byte, increment DE, and dispatch values >=E0h. FEh maps through slot 14 at 567Fh to 569Ah.
- 569Ah tests DD01h. If nonzero, it reads the byte immediately after FEh from (DE), writes it to DD02h and jumps to selector 51D2h. DD01h is proven to be an enable gate; its owner/semantic meaning and indirect writers remain unresolved.
- Selector 96h maps to special routine 51FFh in both DD00 families. It sets DD0A=05h, DD0B=1Eh, clears DDADh, outputs FFh to port 7Fh, then resets DD02h to 80h. Whether a live FE event actually supplies 96h is not yet established.
- Corrected template 5D04h record 3 cursor: 5B7Fh, not 4D81h. Record 2 +07/+08 are 05h/04h; record 3 +05..+08 are zero. The event-template report now carries the correction.
- No emulator or Actions run. The DevLab is still not reconstructed locally; the ROM-only static verifier ran successfully.
- **Next (bounded):** trace the initializer/writer of the live DDADh record, specifically +03h/+04h, and reconcile the 21h template-copy versus 20h service-loop stride. Only then follow the actual cursor for FEh. A raw FE byte at 806Eh was rejected as an asset-data false lead; the apparent F7 at 5CDCh is a template-record field, not a stream command. If the live cursor cannot be resolved statically, design one targeted emulator trace after DevLab recovery.

---

## CURRENT HANDOFF — 2026-11-19 (runtime event selector caller traced)

- Added selector caller analysis to [event-template selection report](games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md).
- Runtime gate begins at 569Ah; 56A3h is its final JP. Event dispatcher 5649h routes event FEh through table slot 14 at 567Fh to this gate. It checks DD01h; if nonzero, it reads (DE), stores the byte in DD02h and jumps to selector 51D2h. No absolute DD01h writer was found; indirect/indexed writes remain possible. The gate does not advance DE.
- Main initialization path at 50D5h also calls 51D2h after calls to 5129h, 5142h and 5170h.
- Selector table corrections remain: accepted DD02h range 81h..96h; paired setup table base is family +2Ah.
- Template copy stride is 21h; service pools remain 20h stride. Helpers 54E3h/5A4Ch do not modify DE. This discrepancy is unresolved; do not assume template records are the service records.
- **Next (bounded):** inspect the FE event's dispatch caller to establish what DE points to and whether DD01h is a mode gate; then inspect only the selected setup routine after 51D2h. Stop if this requires a broad indirect-write hunt. No emulator/Actions run.
 
## CURRENT HANDOFF — 2026-11-19 (event template stride and selector corrections)

- Corrected selector entry: code begins at 51D2h, not 51D0h (51D0..51D1 are D9 C9). DD02h is accepted in 81h..96h; 97h is the exclusive upper bound.
- Corrected paired-table offset: setup pointer table begins at family base + 2Ah, not +2Bh. The first pointer is read at base+2i; after INC HL and reading its high byte, adding 0029h yields base+2Ah+2i.
- Exact setup mappings are in the technical report. The selector maps both a template pointer and a setup-routine pointer.
- Exact copy loop at 535Fh: LDIR copies 9 bytes; five additional bytes are written; DE then advances by 12h plus a final INC DE. Net per-template destination stride is 21h bytes.
- Helpers 54E3h and 5A4Ch do not modify DE. 54E3h reads IX+01/+07/+08 and writes ports F0/F1; 5A4Ch reads IX+08/+01 and writes port 7F.
- **Important unresolved discrepancy:** template-copy starts at the selected DE base (e.g. DD4D) and subsequent records are at +21h, while the event service loops use +20h across DD4D/DD6D/DD8D/DDAD/DDCD/DDED and DD0D-based records. The template loop is not yet proven to initialize those service arrays. Do not conflate the two structures.
- ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Static local byte analysis only; no emulator/Actions run.
- **Next:** trace the exact purpose of the 535Fh destination structure and identify all readers/writers of its +00..+14 fields. Cross-reference all direct references to DD4D/DD0D and the 0x20-stride service arrays. Then trace setup routines 52D6h/52EBh/52F4h/530Bh and the two stream helpers. Only after identifying the structures should stream pointers be assigned to the DD4D service records.

## CURRENT HANDOFF — 2026-11-19 (event template selection decoded)

- Added [event-template selection report](games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md).
- Selector at 51D0h reads DD02h (accepted range 81h..97h), subtracts 81h, and uses DD00h to choose one of two paired pointer-table families: 522Ah or 5280h. Each index selects both a ROM template pointer (loaded into BC) and a setup-routine pointer from the parallel table at family base + 2Bh (jumped through HL).
- Shared copy entry 535Fh reads a count byte at the selected template pointer and copies nine bytes per record with LDIR. Template 5D04h has count 04h and four nine-byte records; +03/+04 initial cursors are 4BB3h, 4C49h, 4CE5h, 4D81h; +01 selectors are 80h/A0h/C0h/E0h. Template 5CCDh has count 06h and six nine-byte records (same width, different fields).
- The paired setup routine chooses destination base/pool and flags. Do not infer destination from the template pointer alone. Helpers 54E3h/5A4Ch run inside the copy loop and may alter registers; final record stride and +0Eh/+0Fh initialization remain open.
- ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Static local byte analysis only; no emulator/Actions run.
- **Next:** trace the selected setup routines (52D6h, 52EBh, 52F4h, 530Bh and other table targets), then helpers 54E3h/5A4Ch. Establish exact DE destination progression, +0Eh/+0Fh initialization, and the mapping from +01 selectors to VDP ports. Then decode the selected stream bytes at 4BB3h/4C49h/4CE5h/4D81h and their 5CCDh-family equivalents. Do not launch emulator until these paths are statically exhausted.

# Next-session handoff

## CURRENT HANDOFF — 2026-11-19 (event-record service chain traced)

- Added [event-record service-chain report](games/PenguinLand/reverse-engineering/EVENT_RECORD_SERVICE_CHAIN_2026-11-19.md).
- The DD4D-based pool contains six records at 0x20 stride. The main service loop at 5104h calls 5946h for active records; a B=3 special-case branch in the same loop calls 58A4h for DDADh (not a second full pass). The separate DD0D-based pool has nine records and is serviced by 53ECh.
- 5946h increments +0Bh, handles the +0Ah threshold, and updates +0Eh using +12h direction/sign and +0Fh overflow compensation. Thus DD7B/DD9B are live per-frame address state, not static ROM lookup values.
- 58A4h is the special per-frame handler for DDADh in the DD00=0 loop, not a second full pass. 58CDh consumes a mutable byte-stream pointer in +03h/+04h, interprets at least E0h/80h markers, reloads +0Ah from +15h and transfers to the common transition path at 55CFh. That path updates +0A/+0B/+0C/+0D/+13/+14/+15 and the stream pointer.
- No emulator or Actions run. Findings are local ROM byte analysis only; ROM SHA-256 remains 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
- **Next:** decode initialization at 51A0h–5390h and recover the six DD4D record templates and their initial +01/+03/+04/+0E values. Then parse the event stream and trace VDP helpers 550Bh/5A14h/59FFh. Do not run the emulator until these static data paths are exhausted.


## CURRENT HANDOFF — 2026-11-19 (event record fields and F2 VDP path refined)

- Corrected the IX+23 response analysis: DD7B/DD9B are **RAM VDP-address high-byte fields**, not ROM table pointers; DD6E/DD8E are the associated address selectors. They are +0Eh/+01h in event records based at DD6Dh/DD8Dh.
- The F2 handler at 5757h reads actor IX+23 as the low byte of the VDP address, combines it with the relevant high byte and selector, and calls 59FFh to program the VDP write address.
- Event-service loop at 5104h iterates six 0x20-byte records from DD4Dh and calls 5946h for active records; 5946h updates record +0Eh (therefore DD7B/DD9B when IX points at DD6D/DD8D). The B=3 special-case branch calls 58A4h for DDADh. Exact record templates, selector values and resulting VRAM patterns remain open.
- Dispatch table slot 2 at 5667h points to 5757h; input event F2h selects this handler. Conditional dispatch jump is at 5579h. Both signatures pass local ROM checks.
- **Next:** decode record initialization/update chain around 50C0h, 53ECh, 5946h, 58A4h and 58CDh; identify the active record types and values of +01/+0E; then map the VDP destination bytes/patterns selected by IX+23. Do not launch emulator work until the static table/data path is exhausted.



## CURRENT HANDOFF — 2026-11-19 (F2 dispatch to IX+23 response handler)

- The indirect event table at `5663h` was decoded far enough to identify the `5757h` handler: table slot 2 at `5667h` contains `5757h`, so event code `F2h` selects it (dispatcher subtracts F0h and doubles the index).
- The dispatch is reached through the conditional jump at `5579h` to `5649h`. The previous F3/slot-3 interpretation was an off-by-one table alignment error and is withdrawn.
- The two IX+23 readers are at `5787h` and `57B1h`; they use per-channel fields DD7B/DD9B and DD6E/DD8E before calling `59FFh` to program the VDP address.
- Static verifier includes the F2 pointer and dispatch jump. Both new signatures were checked locally and pass.
- **Next:** inspect event-service records based at DD4Dh (notably DD6Dh and DD8Dh, whose +0Eh fields are VDP address high bytes DD7B/DD9B and +01h selectors DD6E/DD8E). Trace routines `5946h` and `58A4h`, then identify actual VRAM destinations/pattern data used by F2.



## CURRENT HANDOFF — 2026-11-19 (0C37 point test and IX+23 VDP readers)

- Added [0C37/IX+23 response report](games/PenguinLand/reverse-engineering/ACTOR_INTERACTION_RESPONSE_0C37_IX23_2026-11-19.md).
- `0C37h` is a point-in-rectangle test: caller `1069h` sets IX=C580h and candidate point (X=IY+8, Y=IY+6−16); it checks that point against IX's vertical and horizontal intervals. Carry branches to `10AAh`; otherwise the path continues to `078Eh`.
- IX+23 has two downstream readers, at `5787h` and `57B1h`. Both use it as an index/low byte in a table-derived VDP address, then call `59FFh` to program the VDP address. This supports a subtype-dependent visual update associated with the interaction result; the exact visible effect and table contents remain unresolved.
- Corrected the first reader address from 5788h to 5787h after exact byte-offset verification.
- Added verifier signatures for `0C37h`, its `1060h` caller sequence, both IX+23 readers and `59FFh`. All five new signatures pass against the local ROM.
- No new emulator/Actions run.
- **Next:** inspect the dispatch table at `5663h`, determine the exact event code selecting handler `5757h`, and decode the lookup structures at `DD7Bh/DD9Bh` plus their initialization. This should establish the actual VDP tile/pattern response and whether it is driven by the IX+22 interaction flag or another event source.



## CURRENT HANDOFF — 2026-11-19 (0BEE pair test and actor animation phase)

- Extended [0BEE/C28C report](games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md): `0BEEh` checks the IY actor's vertical point against the IX actor's vertical interval, then checks horizontal interval overlap. `0C88h` implements the overlap relation; both axes must pass before IX+22 is set and IX+23 receives IY+0. This is a separate geometric interaction test, not the `07CBh` movement/range gate.
- `C28Ch/C28Dh` is a fixed-point horizontal anchor initialized from the actor's fractional X and integer X−8; `17DEh` advances it by horizontal velocity.
- New finding: `17DEh` derives actor field +20 from `((C28Dh+2)&1Ch)>>2 + 1`. Animation service `3E56h` increments +20, wraps at 12, and uses it to select a frame pair from table `3EEEh`, writing pattern bytes to `C646h/C648h`. Thus +20 is an animation phase/frame index, seeded from horizontal position in state 13. The reason for this positional phase seeding remains open.
- Static verifier now checks `0BEEh`, `0C88h`, `0C9Dh`, `0CA9h`, `17DEh` and `3E56h`. The newly added signatures were checked against the local ROM; all pass. No emulator/Actions run.
- Corrected formatting/syntax in the C15A lifecycle report and corrected the 078Eh reachability statement.
- **Next:** inspect the two readers of IX+23 at ROM offsets `5787h` and `57B1h`, identify the consumer of the pair-interaction result and how the subtype selects a response. Also trace `0C37h` at `1069h`. Do not assume the IX+22/23 effect is a collision response until downstream use is established.



## CURRENT HANDOFF — 2026-11-19 (pair interaction and C28C tracking decoded)

- Added [actor-pair interaction report](games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md).
- `0BEEh` is distinct from the coarse `07CBh` movement/range gate. It performs two axis tests between the current actor (IY) and the counterpart (IX): a vertical point-in-interval test using the IY Y anchor plus offsets +11/+12 against the IX vertical interval; then a horizontal interval-overlap test using offsets +13/+14 on both actors. The comparison helper `0C88h` returns carry for interval overlap. Both tests must pass before it sets `(IX+22h)=1` and copies `(IY+0)` to `(IX+23h)`; otherwise it clears IX+22.
- Both C400 state 04 and C440 state 13 invoke this pair interaction with IX set to the other actor. This separates movement limiting from actual actor-pair interaction.
- C28Ch is a 16-bit horizontal fixed-point anchor: C440 state13 initializes it from the actor fractional X byte and integer X−8; `17DEh` adds the actor horizontal velocity word to it. The updater also derives actor field +20 from C28Dh; its visual/gameplay meaning remains open.
- Added exact verifier signatures for `0BEEh`, `0C88h`, `0C9Dh`, `0CA9h`, and `17DEh`. The 11 newly added/affected signatures (078E prefix/call, actor state caller paths, pair helpers and C28C updater plus 21A0) were independently checked against the local ROM; all pass. ROM SHA-256 unchanged.
- Corrected malformed code block and notation in the C15A lifecycle report. Updated the coordinate caller report to remove the stale 078Ch reachability question.
- No new emulator/Actions run. Existing artifacts remain sufficient for these static findings.
- **Next:** trace downstream consumers of `IX+22h/IX+23h` and the `0C37h` test at `1069h`; establish whether the pair-interaction flag drives egg/player state transitions and identify the exact meaning of C28Dh-derived actor field +20. Only use Gearsystem if a concrete runtime ambiguity remains.



## CURRENT HANDOFF — 2026-11-19 (actor-specific coordinate gates and 078E entry)

- Added [state-context report for 1234h/162Bh](games/PenguinLand/reverse-engineering/COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md). The two calls are in different actor handlers: `1234h` is C400/player state `04h` handler `122Ch`; `162Bh` is C440/secondary-object state `13h` handler `162Bh`.
- C400 state 04 tests only `C281 AND E0h` (direction-dependent X candidate) before clearing its horizontal velocity; it then integrates movement and calls the pair interaction with IX=C440.
- C440 state 13 tests `(C281 OR C282) AND E0h` (X candidate OR Y−13 candidate), then clears horizontal velocity; it performs additional bookkeeping at `17DEh` (adds horizontal velocity to C28Ch), integrates movement, and calls the pair interaction with IX=C400.
- Added [078Eh callable-prefix report](games/PenguinLand/reverse-engineering/COORDINATE_HELPER_ENTRY_078E_AND_CALLER_106E_2026-11-19.md). Correction: prefix entry is `078Eh`, not `078Ch`; direct `CALL 078Eh` exists at `106Eh`. It rejects Y>=C0h through the `07C3h` scratch-clear return; otherwise it conditionally subtracts 16 from Y when vertical velocity sign bit is set, then falls through into `07A6h`. The earlier no-caller statement was wrong and is withdrawn.
- Static verifier now includes signatures for `078Eh` and its caller, and machine-readable state context for `1234h/162Bh`.
- No new emulator/Actions run. All conclusions derive from ROM bytes and existing run #15/#24 evidence. Exact gameplay design semantics of the distinct range predicates remain open.
- **Next:** trace the pair-interaction helper `0BEEh` and its subordinate `0C88h/0C9Dh/0CA9h` routines, including carry semantics, to establish what the actor pair call actually tests. Then determine what C28Ch represents in C440 state 13. Avoid repeating the existing actor-pool sampling.



## CURRENT HANDOFF — 2026-11-19 (C15A lifecycle and lookup-table correction)

- Added [C15A/C15D lifecycle report](games/PenguinLand/reverse-engineering/C15A_SCROLL_FLAG_LIFECYCLE_2026-11-19.md). The active initializer clear is at `21A0h` (tail of `2178h`); camera-follow stop clears at `2310h`. The `216Ah` cleanup block is probably orphaned: dispatcher has unconditional `JP 21AAh` at `2167h`, and no absolute/relative branch target to `216Ah` was found. Computed control flow is not ruled out.
- Corrected the `0828h` lookup alignment: first three bytes are `FAh`, `F7h`, `3Eh` (signed offsets −6, −9, +62), not the previously misaligned +3/+50/−1. Table bytes span `0828h..082Fh`; code begins at `0830h`. Dynamic run #15 actor records C400/C440/C480 have subtype indices 0/1/2, matching these entries.
- Corrected the initializer-clear instruction address: `XOR A` at `219Fh`, `LD (C15A),A` at `21A0h`, then clears C15B at 21A3 and C15D at 21A6.
- Static verifier includes the corrected table signature, C15A clear signatures and dispatcher jump. Independent local ROM signature checks pass: 19/19 tested; ROM SHA-256 remains `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- No new emulator/Actions execution. Existing run #15 and #24 artifacts were reused.
- **Next:** trace the two conditional callers that clear horizontal velocity (`1234h`, `162Bh`) in full state context; establish why one selects C281 alone and the other C281 OR C282. Then investigate the `078Ch` prefix reachability. Do not repeat broad RAM sampling.



## CURRENT HANDOFF — 2026-11-19 (07CB callers mapped to velocity stop)

- Added [coordinate caller analysis](games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_CALLERS_2026-11-19.md).
- All six direct `07CBh` callers were identified: `0D6Ch`, `112Bh`, `1234h`, `12A7h`, `156Bh`, and `162Bh`.
- Helper output is call-site-dependent: `C281=clamp(X ± subtype offset)`, `C282=clamp(Y−13)`; callers use either `C281` alone or `C281 OR C282`, then `AND E0h`.
- Decoded `0AD9h`: XOR A; clear `(IY+0Fh)` and `(IY+10h)`; RET. It is a horizontal-velocity stop helper. Callers `1234h` and `162Bh` invoke it when their selected range predicate is nonzero. This strongly supports movement/range gating, but does not yet establish a precise geometric/collision contract.
- Static verifier now checks all six 07CB call sites and the 0AD9 velocity-stop routine. No new emulator run or Actions execution.
- **Next:** trace the complete state-specific branches at `1234h` and `162Bh`, and map C15A/C15D clear paths at `216Ch` and `2310h`. Do not repeat existing run #15/#24 sampling.



## CURRENT HANDOFF — 2026-11-19 (07A6 and 0828 coordinate helpers decoded)

- Added [07A6 helper analysis](games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07A6_2026-11-19.md) and [0828 lookup analysis](games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_LOOKUP_0828_2026-11-19.md).
- `07A6h` direct callers are `0D44h`, `11D2h`, and `152Ch`. With B=X and C=Y, the helper returns B=X+5, leaves C unchanged, stores `clamp_C0(Y)` into both `C281h` and `C282h`, and returns that value in A. Its caller's `AND E0h` is true exactly for Y=`20h..BFh`. This is not an X/Y rectangle.
- `07CBh` indexes the byte table at `0828h` with `(IY+0)`. The first three entries are `FAh`, `F7h`, `3Eh` (−6, −9, +62 signed). Existing run #15 actor-pool snapshots show C400+0=0, C440+0=1 and C480+0=2, corroborating those first three indices. The helper selects offset sign from the sign bit of `IY+10h`, adds it to X, and separately computes Y−13.
- Existing run #15 artifact was read locally and its ZIP SHA-256 recomputed: `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`. No new Actions run or emulator execution was performed.
- Static verifier now checks the 07A6 body, three direct call sites, and lookup bytes at 0828h. Local ROM hash and all six new/related signatures pass independent reproduction.
- The `07CBh/07E5h/07A6h` helpers reuse C281/C282 with call-path-specific meanings. Never assign fixed coordinate semantics to these scratch bytes.
- **Next:** resolve whether the sign-dependent subtype offset is a collision anchor or visibility/bounds probe by tracing its six 07CB callers and the consumers around `0AD9h`, `0D6Ch`, `112Bh`, `1234h`, `12A7h`, `156Bh`, and `162Bh`. In parallel close C15A/C15D clear paths at `216Ch` and `2310h`. Do not repeat run #15 or #24 sampling; existing artifacts suffice unless a specific missing state is identified.



## CURRENT HANDOFF — 2026-11-19 (coordinate helper 07CB/07E5 decoded)

- Added `games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md` (commit `febbe6f`): byte-level decode of the shared coordinate helper and the interior entry at `07E5h`.
- Corrected interpretation: `07CBh` is the full helper; `07E5h` enters at `DEC C`, reusing the clamp/store/OR tail. It overwrites both `C281h` and `C282h`; the stale-`C281h` hypothesis for the `1408h` call is withdrawn.
- `0744h` clamps an unsigned byte: return C when C < `C0h`, else return zero. Full entry `07CBh` computes an X/type-offset value and a Y−13 value. The `1408h` path enters at `07E5h` with C=(IY+6), IY=C440, and computes clamp(Y−1) plus clamp(Y−13).
- Exhaustive 256-value arithmetic: the `1408h` caller's `(C281 OR C282) AND E0h` is nonzero exactly for Y=`21h..CCh`. This is a coordinate-range predicate, not a collision bitfield. Game-level meaning remains unproven.
- The `1400h` caller computes a value into B before the `07E5h` call, but the called suffix and remaining caller path do not consume B. Its purpose is unknown; do not assign semantics.
- Added exact byte-signature checks and a machine-readable `coordinate_gate` section to `tools/analyze_cameel_timer_static.py`. ROM hash remains `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- No emulator run or GitHub Actions run was needed. The ROM signatures and exhaustive arithmetic were checked locally. Full DevLab is still unavailable in this runtime; no DevLab validation is claimed.
- **Next:** inspect `07A6h` and its callers (`0D44h`, `11D2h`, `152Ch`) and map the table at `0828h); then correlate the Y-range with state-12/state-13 behavior and C15A/C15D transitions. Only use Gearsystem if a concrete semantic ambiguity remains after static tracing.



Last updated: 2026-11-18 (Cameel intervention run #14 analyzed; successor handoff refreshed)
Repository: https://github.com/erebos007/sms2msx-
Authoritative branch: main


## CURRENT HANDOFF — 2026-11-19 (Gearsystem run #24: startup gate resolved)

- Latest verified source work is documented in `games/PenguinLand/reverse-engineering/CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md`.
- Run #24 scenario `penguinland-cameel-startup-timer-frame-probe-v1`, version 1, completed: 675 emulated frames, 77 tool calls, 40 sequential one-frame RAM snapshots; `gameplay_validation=not_evaluated`.
- Artifact ID `14478543883`; artifact ZIP SHA-256 `af2f68a0b5fdabeeeb636da2c1f68153e8f3e1e748609bcefb5acb810648ac63`; report.json SHA-256 `9c0c6fab3f832b483c369218898a32bcac11bf19a45ad9e8d0b79c1780066641`.
- ROM SHA-256 remains `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- **New finding:** `026Ah` tests `C15A` before calling actor dispatch `0B1Ch` and timer `29E7h`. If `C15A != 0`, it jumps to `214Fh`, the alternate scroll-mode path, and skips the timer call. Run #24 observes `C15A=C15D=1` on frames 2–14, both zero on frame 15, and the first timer decrement on frame 16. Startup code at `2017h–2024h` initializes `C15D=1`, `C15A=1`, and `C110=1`, then calls timer reload `2A7Ah`.
- This supersedes the earlier hypothesis that the two-frame hold was solely caused by the initial `004Eh` egg velocity. The velocity is already zero from frame 2; the outer game-loop gate explains the later start.
- Static verifier `tools/analyze_cameel_timer_static.py` was extended to assert the `026Ah` gate and `2017h` startup initializer. It separates the timer's internal velocity/Cameel conditions from the outer `C15A` invocation gate.
- No new Actions run was launched in this continuation. The local ROM hash and four relevant byte signatures (`026Ah`, `2017h`, `214Fh`, `29E7h`) were verified. The full DevLab is still not mounted locally; do not claim its doctor/validation scripts were run.
- **Next:** statically close the `C15A/C15D` writer and transition lifecycle (`0163h`, `16ACh`, `1711h`, `2021h`, `216Bh`, `2310h`), then decode helper `07E5h` and the `AND E0h` branch in `1400h`. Do not repeat run #24's 40-frame sample. Only run another emulator experiment if the static trace leaves a concrete unresolved branch.


## CURRENT HANDOFF — 2026-11-18 (after Gearsystem run #14)

**Read this section before continuing the chronological notes below.**

- User supplied the full repository snapshot `sms2msx--main.zip`; it is extracted locally in the current working sandbox at `/mnt/data/sms2msx_successor_work/sms2msx--main`. The snapshot contains scenario v3, matching the run #14 source commit. It has no `.git` metadata; GitHub `main` remains authoritative.
- Run #14 completed successfully: [GitHub Actions #14](https://github.com/erebos007/sms2msx-/actions/runs/44311786150), commit `7b5610a41da56e7d645f7a9ab3a390e6be89601f`, artifact ID `14430778419`, ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- The Right/60-frame intervention **did move the egg**: C440h X=184 →203 immediately, then ≈217.8125 by +20 s. It remained there through +40 s. Overbite simultaneously moved X=136→188, so player/egg effects are confounded.
- C740h/C780h were inactive at +30 s after release, populated at +35/+40 s, then inactive after the round restarted at +45 s (`EGG 02`). Static ROM analysis resolves the timing: routine 29E7h decrements C181:C182 only while C44F:C450 is zero and C741 is zero; otherwise it reloads 0800h. At zero it initializes C740/C780. The apparent 61–66 s vs 80–85 s discrepancy is expected for a resettable horizontal-inactivity timer, not a fixed round-age threshold.
- C44F:C450 is the egg horizontal velocity/push word (offsets +0Fh/+10h); the separate vertical velocity (+0Dh/+0Eh) is not tested by this timer. It was nonzero immediately after the push and zero by +20 s. Counter arithmetic implies the horizontal-motion gate cleared about 0.6 s after release (conditional on the observed one-count/frame cadence); the exact last coordinate-change frame is not directly sampled. Dispatch table 1BC4h maps C740 type 34h to handler 2A81h (Cameel) and C780 type 35h to handler 2AB9h (dropped brick). Handler 2A81h sets C7B0h to trigger the drop; 2AB9h applies vertical motion and checks collision against egg C440h.
- Full analysis: `games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md`; current decision tree: `games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_DECISION_TREE_2026-11-18.md`.
- **No new GitHub Actions run should be launched yet.** First inspect the local repository, existing ROM symbols/traces and all downloaded artifacts; map all writers/consumers of C44F:C450, and inspect secondary states in handlers 2A81h/2AB9h. Locally validate JSON/scripts first, then batch any necessary emulator experiment into one Actions run. Keep each `debug_step_frame` request <=900 frames.
- Artifact `14430778419` was reported to expire on 2026-12-18. Retrieve/preserve its report/screenshots before expiry; do not rely on sandbox paths across sessions.


## DevLab — mandatory local-first workflow (2026-11-18)

Read `devlab/README.md`. Each session has a disposable sandbox; reconstruct it from tracked installers. Run `sh devlab/doctor.sh` and `sh devlab/validate-local.sh` before emulator work. Bootstrap pinned z88dk 2.5, openMSX 22.0 and Gearsystem 3.9.25 with `sh devlab/bootstrap.sh` (OS dependencies separately via sudo). Installs/caches stay in ignored `.tools/`; generated files in ignored `build/`; ROMs/BIOS/private dumps/user media are never committed. Local validation checks Python, JSON, active scenario frame limits (<=900), and emulator-independent unit tests. Actions only for hosted emulator/private-ROM requirements; batch observations and never use Actions to debug scripts. Historical enemy-timer-long-idle-probe-v1 is obsolete. Current sandbox validation: 25 Python files, 43 JSON files, 8 active scenarios and 24 unit tests passed; no emulator binaries were installed, so no local emulator build is claimed. Update NEXT_SESSION, SESSION_STATE, PROJECT_STATUS and technical reports at every closeout.

## Project architecture — authoritative

SMS2MSX is a reusable Master System-to-MSX2 conversion framework. The repository and Library root are the shared entry points. Penguin Land is the engineering pilot: we use its concrete porting needs and measurements to discover, design and validate shared framework capabilities incrementally. It is a game-specific module, but not merely a downstream consumer. Avoid speculative abstractions; promote code to the shared core/backend when its game-independent behavior is demonstrated. Do not compromise performance or fidelity to force generalization.

Shared at project root:
- z88dk toolchain and build dependencies.
- openMSX binary, machine profiles and shared MSX BIOS/ROM sets.
- Reusable SMS2MSX core and MSX2/V9938 backend.
- Generic CPU, memory, VDP tests and cross-game research.
- Generic tools, build scripts and environment manifests.

Per game under games/<GameName>/ in GitHub and /SMS2MSX/<GameName>/ in Library:
- Game ROM analysis/disassembly and research journals.
- Game adapter and game-specific code.
- Extracted graphics/audio/data, maps, atlases and conversion configuration.
- Level-specific rendering/transfer tests, captures and checkpoints.

Do not move or duplicate shared openMSX/z88dk/BIOS/dependency assets into PenguinLand.

## Normative hardware target and emulator matrix — 2026-11-14

The user has fixed the minimum target class:
- MSX2 CPU/platform.
- 64 KiB main RAM.
- Yamaha V9938.
- 128 KiB VRAM.

The generic profile is normative; Sony HB-F1 is secondary compatibility coverage. The stock openMSX `C-BIOS_MSX2` machine is **not** a suitable target profile because it has 512 KiB RAM (despite its correct MSX2/V9938/128 KiB VRAM configuration). A project-owned profile derived from the upstream openMSX 22.0 C-BIOS MSX2 XML now exists at `tests/openmsx/machines/C-BIOS_MSX2_64K.xml`, with the MemoryMapper limited to 64 KiB.

Initial CI gate added:
- `tools/run-msx2-reference-profile.sh` checks the profile declarations and boots a ROM2 image under openMSX 22.0 without proprietary BIOS files.
- `.github/workflows/openmsx-diagnostics.yml` adds a generic-profile job alongside the existing Sony HB-F1 compatibility job.
- The generic gate is currently a profile/configuration and cartridge-boot check, **not yet** a functional VDP/HMMM or 55-band test. Do not claim those tests pass on the generic profile until they actually run there.

Next implementation steps:
1. Confirm the new generic-profile workflow job completes and inspect its full logs/artifact.
2. Run SCREEN 5 coordinate/HMMM, VDP bank isolation, atlas upload and band0 HMMM functional probes on `C-BIOS_MSX2_64K`.
3. Refactor memory diagnostics to detect/map the actual RAM slot using standard BIOS slot tables rather than hardcoding Sony primary 3, secondary 3.
4. Port the 55-band runtime validation to the generic profile first; retain Sony as a second matrix leg.
5. Ensure CI tests the same generic functional suite on both profiles where machine-specific setup permits; isolate Sony-only slot diagnostics explicitly.

## Read first

1. README.md — project model and architecture.
2. docs/REPOSITORY_MAP.md — shared/per-game boundary and directory contract.
3. docs/SESSION_STATE.md — exact technical recovery point.
4. docs/PROJECT_STATUS.md — verified implementation/test status.
5. docs/DEVELOPMENT_ENVIRONMENT.md — pinned toolchain setup.
6. games/PenguinLand/README.md — game-specific scope and research pointers.
7. This file — latest handoff and next actions.

## Library state — corrected organization

Canonical root: /SMS2MSX/

Shared locations:
- /SMS2MSX/Runtime/openMSX/openMSX_21.0/ — official openMSX 21.0 archive and Sony_HB-F1 profile data.
- /SMS2MSX/Reference_ROMs/ — shared MSX system ROM archive and Sony HB-F1 BIOS files.
- /SMS2MSX/Dependencies/ — shared dependency package directory (currently empty).
- /SMS2MSX/Toolchain/z88dk/ — intended z88dk source/build location (currently empty).
- /SMS2MSX/Hardware_Tests/ — generic VDP/VRAM captures and reports.
- /SMS2MSX/Archives/ — general archive holding area.

Game-specific:
- /SMS2MSX/PenguinLand/ — Penguin Land journals, checkpoints, game-specific test assets and ROM analysis.
- Its Runtime/ subfolder contains game-specific runtime/test bundles; the shared openMSX binary and machine BIOS were moved out.

Some shared files remain directly at /SMS2MSX/ because the current Library interface refuses individual file moves:
- z88dk-src-2.5.tgz (58,950,343 bytes).
- bison_3.8.2+dfsg-1+b2_amd64.deb (1,169,636 bytes).
- flex_2.6.4-8.2+b4_amd64.deb (423,136 bytes).
- libmodern-perl-perl_1.20241001-1_all.deb (11,896 bytes).
- msxsyssrc20260412.zip (4,038,257 bytes; contents not yet identified).
- generic VDP/VRAM reports, screenshots, captures and test archives.

These are shared assets despite remaining at the root. Do not move them into PenguinLand. The folder-level moves completed:
- /Projects/SMS2MSX_PenguinLand -> /SMS2MSX/PenguinLand.
- PenguinLand/Reference_ROMs -> /SMS2MSX/Reference_ROMs.
- PenguinLand/Runtime/openMSX_21.0 -> /SMS2MSX/Runtime/openMSX/openMSX_21.0.
- Runtime/Dependencies -> /SMS2MSX/Dependencies.

The empty /SMS2MSX/Runtime/z88dk-source directory is a leftover from the initial mistaken layout; remove it only after checking it remains empty. /SMS2MSX/Toolchain/z88dk/ is currently an empty placeholder. No files were deleted during the moves.

## z88dk and dependency recovery — GitHub Release established

The user uploaded the pinned development assets to the public GitHub Release [environment-2026.11.13](https://github.com/erebos007/sms2msx-/releases/tag/environment-2026.11.13). The Release API was inspected and confirmed all six assets are uploaded. z88dk (58,950,343 bytes) and openMSX (10,061,071 bytes) have the expected SHA-256 digests; four Debian packages (Bison, Flex, libmodern-perl-perl and m4) are also present.

The repository bootstrap was updated on main:
- environment/manifest.json now records Release URLs and SHA-256 values for all six assets.
- environment/install-z88dk.sh downloads the pinned archive automatically when it is not cached, then verifies SHA-256 before extraction/build.
- environment/install-openmsx.sh uses the project Release mirror first, official upstream as fallback, and verifies SHA-256.
- docs/DEVELOPMENT_ENVIRONMENT.md documents the Release-based recovery path.

Important: this confirms the Release metadata and published asset digests, not a fresh download/build in this session. The system dependency installer still uses Debian/Ubuntu APT for the complete dependency closure; the four uploaded .deb files are retained as pinned recovery assets. BIOS/system ROMs remain user-provided and are not in the Release.

## GitHub organization completed in this pass

- Added games/README.md and games/PenguinLand/README.md.
- Rewrote docs/REPOSITORY_MAP.md to specify the shared/per-game boundary.
- Updated README.md and README.fr.md to describe SMS2MSX as a multi-game framework.
- Moved game-specific band0 and Level 1 research from docs/research/ into games/PenguinLand/research/:
  - BAND0_HMMM_VALIDATION_v2.md
  - LEVEL01_55_BAND_COMMAND_AUDIT.md
  - LEVEL01_RUNTIME_HMMM_BAND_GENERATION.md
  - band0_hmmm_validation_v2.json
- Updated SESSION_STATE and PROJECT_STATUS links.
- Updated DEVELOPMENT_ENVIRONMENT and environment/manifest.json with shared Library paths and the corrected z88dk availability state.

## Automated CI added — 2026-11-13

- Added `.github/workflows/toolchain-ci.yml`: Ubuntu 22.04 x86-64 runner installs dependencies, downloads and SHA-256 verifies pinned z88dk 2.5 and openMSX 21.0 assets from the project Release, verifies installation, compiles Z80/MSX2/V9938 smoke-test ROMs, and uploads logs/ROMs as a 30-day artifact.
- Workflow supports push-to-main path filters and manual dispatch from GitHub Actions.
- Added explicit `m4` to `environment/install-dependencies.sh`.
- `tools/validate-toolchain.sh` now runs the openMSX boot stage only when `SMS2MSX_RUN_OPENMSX=1`. CI sets it to 0 because the proprietary/user-provided BIOS archive is intentionally not part of GitHub. Emulator boot remains a separate validation requirement.
- The workflow has been committed but **has not yet been observed running**. Next action: GitHub repository → Actions → SMS2MSX Toolchain CI → Run workflow on `main`; inspect job result and download its artifact. Do not report CI as passing until an actual run succeeds.
- Current limitations: the workflow validates the Linux x86-64 toolchain and compilation, not physical hardware or BIOS-dependent emulator startup.

## Current technical baseline

- Primary target: MSX2 with V9938 and 128 KiB VRAM, Sony HB-F1 reference.
- z88dk 2.5 / **openMSX 22.0** are the pinned baseline. Earlier 21.0 references in historical reports describe experiments performed before the 22.0 migration; do not use 21.0 for new normative tests.
- V9938 SCREEN 5 configuration uses R#8=08h for the Sony HB-F1 128 KiB VRAM organization.
- The SCREEN 5 coordinate/HMMM probe, C-backend R#14 bank 0/2 isolation and full 64-command band0 byte comparison have previously passed in openMSX 21.0 / Sony_HB-F1.
- No physical hardware validation is claimed.
- The 55-band runtime stream is not yet fully validated. A prior experimental ROM capture was invalid due to page-3 RAM slot mapping; do not interpret its FF captures as VDP results.
- Philips NMS 8250 mapper probe is implemented but not yet built/run.

## Ordered next actions

1. **Validate Release-based bootstrap.** Run environment/install-dependencies.sh, then install-z88dk.sh and install-openmsx.sh from a clean checkout/cache. Confirm downloaded SHA-256 values and inspect build logs.
2. Inspect the four retained .deb packages and compare their package versions with the installed APT versions; determine whether an explicit offline dependency path is worthwhile.
3. Restore the pinned toolchain under checkout-local .tools/ and run sh tools/validate-toolchain.sh.
4. Run the generic VDP tests and the Philips mapper probe; preserve raw logs, ROM hashes and captures.
5. Resume Penguin Land-specific work in games/PenguinLand: resolve page-3 RAM mapping, validate the 55-band runtime HMMM stream and measure command scheduling.
6. Continue the ROM control/input trace from research journal v28; do not infer variable semantics without tracing writers and consumers.
7. Update SESSION_STATE, PROJECT_STATUS, relevant research and this handoff at each session closeout.


## Gearsystem — shared SMS dynamic-analysis environment (2026-11-15)

**Mandatory for every successor:** Gearsystem is the common reference SMS emulator for the entire SMS2MSX multi-game project, not just Penguin Land. Static and dynamic reverse engineering must be interleaved in a closed loop. Read `docs/GEARSYSTEM_INTEGRATION.md` and `docs/research/GEARSYSTEM_CI_BOOTSTRAP_2026-11-15.md` before designing SMS investigation work.

- Pinned Gearsystem 3.9.25 official Ubuntu 24.04 x86-64 release artifact.
- Installer: `environment/install-gearsystem.sh`; executable: `.tools/gearsystem-3.9.25/gearsystem`.
- SHA-256: `a9c28d2d556c94d653fff5adb289268490595e623f3fb6dd1b2b991fb885afe6`.
- Gearsystem installation/cache/version verification has been added to Toolchain CI, ROM Build and both openMSX Diagnostics jobs.
- Use Gearsystem's embedded MCP interface as the canonical automation boundary. Player input must be scripted as ordered controller macros with explicit emulated frame counts (`tap`, `press`, `release`, `wait`); use synchronous frame stepping for dependent observations.
- Shared code owns installation, MCP process/transport, input scheduling, frame control, evidence collection and reproducibility metadata. Each game owns its ROM hash, symbols, RAM map, probes, breakpoints and scenario expectations.
- Required observations include memory, Z80 state, sprite list/images, VDP state, traces and screenshots as relevant.
- Each result must record ROM SHA-256, Gearsystem version, initial state, exact input sequence/frame counts, instrumentation and outputs.
- No original SMS ROM is committed to the repository. Do not silently add copyrighted ROMs to CI; use an explicitly authorized secret or user-provided test input for game execution.
- **Evidence boundary:** installation/version check is not a gameplay test. Do not claim controller injection or live debugging works until an MCP session has actually loaded an authorized ROM and executed a macro.
- The initial integration commit adds the pinned installer and CI provisioning. The first Actions run still needs to be inspected before marking the VM setup validated.

## Session protocol

- Read this handoff before doing work.
- Inspect current main and the Library inventory; do not assume paths or container state persist.
- Commit directly to main unless the user explicitly requests branches/PRs.
- Code, comments, filenames, technical docs and commit messages are English.
- Record exact commands, measured outcomes, checksums and raw artifact locations.
- Distinguish emulator evidence from physical hardware evidence.
- Never claim an archive was restored, a test passed or a migration completed without checking it.


## Latest environment recovery closeout

- User published the pinned z88dk/openMSX archives and four dependency .deb files in Release environment-2026.11.13. Release metadata and asset SHA-256 digests were checked against the expected values.
- Updated manifest and z88dk/openMSX installers to retrieve assets automatically from the Release with checksum validation; openMSX retains upstream fallback.
- Updated development environment documentation. No fresh download, dependency installation, z88dk compilation or emulator regression test has yet been run after these changes.
- Latest commits from this recovery pass: manifest `0bfb9e1`, z88dk installer `7631ea1`, openMSX installer `987f820`, environment docs `df5e070`.

## Latest organization pass closeout

- Confirmed the intended development model with the user: SMS2MSX root is the general multi-game framework; PenguinLand is a game-specific subdirectory and the engineering pilot from which reusable framework components are derived. Shared toolchain/runtime/dependencies/BIOS/backend/tests remain common. Generalize incrementally from proven PenguinLand requirements, not speculatively.
- Library folder moves completed: shared openMSX archive/profile data now live at /SMS2MSX/Runtime/openMSX/openMSX_21.0/; shared system ROMs at /SMS2MSX/Reference_ROMs/; the prior Dependencies folder at /SMS2MSX/Dependencies/. The former /Projects/SMS2MSX_PenguinLand/ is /SMS2MSX/PenguinLand/.
- GitHub structure added: games/README.md and games/PenguinLand/README.md. Four game-specific research files moved under games/PenguinLand/research/. Shared backend research remains under docs/research/.
- README.md and README.fr.md now describe the multi-game framework. docs/REPOSITORY_MAP.md defines the scope boundary. docs/SESSION_STATE.md and docs/PROJECT_STATUS.md reflect the organization.
- Latest verified GitHub main HEAD at closeout: 74c82d01a18d17405b64421ad8ecfe20c20b2876.
- No source code or build scripts were changed in this pass; no build or emulator test was run.
- Remaining Library limitation: individual source archive and Debian package files cannot currently be moved or materialized through the Files interface. They remain at /SMS2MSX/ root as shared resources, which is semantically correct; the Toolchain/z88dk/ and Dependencies/ folders are organizational placeholders until the files can be moved.


## Latest page-3 RAM mapping work — 2026-11-13

The standalone Sony HB-F1 page-3 RAM diagnostic is now **PASS in openMSX 22.0**. The earlier assumption that page 2 was safe RAM was wrong: the BIOS slot shadow showed FCC7h=00h (primary slot 0) while FCC8h=F0h (primary slot 3). The original code moved SP to BFF0h without mapping page 2, so the BIOS ENASLT RET consumed FFFFh and the capture was invalid.

Corrected sequence in `tests/memory/page3_slot_probe.c`:
1. While the original stack remains in page-3 RAM, call ENASLT (A=8Fh, HL=8000h) to map page 2 to expanded slot 3.3.
2. Move SP to BFF0h in page 2.
3. Call ENASLT again (A=8Fh, HL=C000h) to map page 3 to slot 3.3.
4. Verify complementary patterns in page-3 RAM and publish the 21-byte result block.

Verified evidence:
- ROM Build #15, run ID `43617937989`: PASS.
- openMSX Diagnostics #16, run ID `43618023233`: PASS.
- Source commit for the test: `00a5b5289b7e4e642af79d72af9fa5e5162af82c`.
- Result block: `a55af4f013273b4d5f617589ecd8c4b2a09e8a765a`.
- Result SHA-256: `434240033d0572cbd7ed0274710dd88a570ff2d7f403de726767cd8128317f4c`.
- RSLREG after remap: F4h; SLTTBL[3] shadow FCC8h: F0h.
- Actions artifact `sms2msx-openmsx-diagnostic-16`, artifact ID `14123300344`, contains the raw binary, JSON report, openMSX log, and instruction trace.
- Technical report: `docs/research/SONY_HB_F1_PAGE3_SLOT_REMAP.md`.

The probe validates page-3 RAM mapping and CPU read/write access in the Sony HB-F1 openMSX model. It does **not** validate the 55-band HMMM stream or physical hardware.


## Handoff — CI/toolchain workflow refactor — 2026-11-14

### Objective and design decision

The immediate engineering task was to stop rebuilding z88dk for every openMSX diagnostic iteration. The intended pipeline is now split into three independent responsibilities:

1. **Toolchain CI**: install/cache and verify the pinned z88dk/openMSX environment.
2. **ROM Build**: compile smoke-test and diagnostic ROMs, then publish them as a run-specific Actions artifact.
3. **openMSX Diagnostics**: download the ROM artifact from the successful ROM Build run and execute it; it must not install/build z88dk or compile the diagnostic C source.

This separation is specifically intended to shorten the edit → run → capture → analyze loop. Keep build, execution, instrumentation and analysis independently runnable. Do not reintroduce z88dk installation into the diagnostic workflow.

### Files changed on main

- `.github/workflows/toolchain-ci.yml`
  - Reduced to environment installation/cache and verification.
  - Uses separate `actions/cache@v4` entries for `.tools/z88dk-2.5` and `.tools/openmsx-22.0`.
  - Removed the invalid `zcc +msx -version` invocation after run #35 showed that zcc interprets it as usage/help and exits non-zero. Replaced with executable presence check.
- `.github/workflows/rom-build.yml` (new)
  - Installs dependencies, restores/builds the two toolchains from independent caches, verifies environment and runs `tools/validate-toolchain.sh`.
  - Publishes build outputs as `sms2msx-rom-build-<run_number>`.
  - Trigger paths include source/tests/tools/environment and, since commit `eee3176`, `.github/workflows/openmsx-diagnostics.yml` as well.
- `.github/workflows/openmsx-diagnostics.yml`
  - Triggered by successful `SMS2MSX ROM Build` completion (or manual dispatch).
  - Checks out the source commit from the triggering build, restores only the openMSX cache, installs the private Sony HB-F1 BIOS secrets and verifies all five SHA-1 hashes.
  - Downloads the ROM Build artifact using `gh run download`, then calls the probe script with an explicit prebuilt ROM path.
  - No z88dk install/build and no C compilation in this workflow.
- `tools/run-page3-slot-probe.sh`
  - Now accepts an optional ROM path (default remains the local build path).
  - Fails clearly if the supplied ROM is missing/empty; runs openMSX and validates the 21-byte result block.
- `tools/validate-toolchain.sh` still compiles the page3 probe into `build/toolchain-smoke/page3-slot-probe.rom` (because it changes directory to `build/toolchain-smoke` before invoking zcc). This actual output location is important when examining the artifact/download path.

### Commits relevant to this refactor

- `1376d7a` — refactor Toolchain CI.
- `09ea254` — add ROM Build workflow.
- `30c8baf` — first decoupled openMSX Diagnostics workflow.
- `04e1303` — make page3 script accept a prebuilt ROM.
- `9edb30c` — first attempted ROM artifact path correction (still wrong).
- `e06996c` — changed diagnostic input to `build/page3-slot-probe/page3-slot-probe.rom`; this was based on an incorrect assumption about artifact layout and must be re-evaluated from run #4 logs/artifact.
- `faeb711` — remove invalid zcc version option from Toolchain CI.
- `eee3176` — make ROM Build trigger when the diagnostic workflow changes.

### Verified GitHub Actions evidence

- ROM Build run #2, ID `43608480334`, commit `04e1303`: **success**. Its log confirms all four ROM builds, including the page3 probe, completed and the artifact `sms2msx-rom-build-2` was uploaded (artifact ID `14119019713`). The log shows the page3 build output is under `build/toolchain-smoke/page3-slot-probe.rom`.
- Toolchain CI run #35, ID `43608471038`, commit `1376d7a`: **failure**, specifically because `zcc +msx -version` is not a valid version flag; it printed usage and returned 1. This was fixed in `faeb711`.
- Toolchain CI run #36, ID `43611181217`, commit `faeb711`: **success**. It verified the pinned tool paths and machine profiles. Independent z88dk and openMSX caches were saved successfully (z88dk ~130 MB; openMSX ~10 MB).
- Diagnostics run #3, ID `43610586943`, commit `9edb30c`: **failure**. It restored openMSX cache, downloaded the ROM artifact, installed the BIOS and passed all five SHA-1 checks, then failed with:
  `Missing or empty diagnostic ROM: build/toolchain-smoke/page3-slot-probe.rom`.
  At that run's workflow revision, the script was passed the wrong location. This failure occurred before openMSX execution; it says nothing about page3 mapping.
- ROM Build run #3, ID `43611196905`, commit `eee3176`: **success**. It is the source build expected to trigger Diagnostics run #4.
- Diagnostics run #4, ID `43611276938`, commit `eee3176`: last observed **in progress** at handoff; job ID `132496645926`. Inspect its job logs/steps before changing anything. This run is intended to test the latest artifact path correction. Do not assume it passed.

### Next actions — do these in order

1. Inspect Diagnostics run #4 (`43611276938`, job `132496645926`) using GitHub Actions job logs/step summaries. Determine exactly where `gh run download --dir build` extracts the artifact.
   - The ROM Build artifact is uploaded with paths including `build/toolchain-smoke/*.rom`. Since the upload log reported the workspace as the artifact root, do not guess whether download creates `build/toolchain-smoke` or `build/build/toolchain-smoke`; inspect the artifact listing or add a deterministic listing step (`find build -maxdepth 4 -type f -print`) before the probe.
   - The true ROM filename from the compile log is `page3-slot-probe.rom`, not `page3_slot_probe.rom`.
2. Correct the diagnostic workflow's supplied path based on observed extraction layout. Prefer simplifying artifact layout to avoid nesting ambiguity:
   - In ROM Build, upload with `if-no-files-found: error`, but use explicit artifact staging: copy the required ROM into a dedicated directory such as `ci-artifacts/page3-slot-probe.rom`, then upload that directory under a known artifact root.
   - In Diagnostics, download to a dedicated directory and pass that exact path to the script.
   - Alternatively use `actions/download-artifact@v4` with `run-id` and `github-token` to make cross-run artifact extraction explicit; ensure the artifact name matches the build run number.
3. Once the correct ROM is found, run Diagnostics until openMSX executes and the Python result parser runs. Preserve `openmsx.log`, raw 21-byte result block, text hex dump and JSON report even on failure.
4. The current Tcl capture is still time-based (`after realtime 10`) and is not deterministic. It previously yielded a 21-byte all-zero block, which caused `bad marker: 00`. Do not infer that the slot mapping is wrong from this. After confirming ROM execution, replace the arbitrary delay with deterministic debugger instrumentation:
   - breakpoint at main entry PC `406Dh`;
   - capture initial PC/registers/slot state;
   - breakpoint at return from BIOS `ENASLT` (expected PC `4079h`);
   - capture registers and slot state;
   - observe writes to `C000h` and the result block.
   Use Tcl/openMSX debugger commands supported by the installed openMSX 22.0; validate command syntax rather than guessing.
5. Only after a nonzero, correctly marked 21-byte block is captured should the probe be considered successful. Then interpret RSLREG and SLTTBL[3] shadow and compare expected slot mapping. A CI green build is not proof that the RAM mapping itself is correct.

### Operational details / constraints

- Repository: `erebos007/sms2msx-`, branch `main`.
- Use GitHub connector functions for repo operations and workflow logs; do not use web search for private repo data.
- Pinned tools: z88dk 2.5, openMSX 22.0; runner Ubuntu 24.04.
- `tools/env.sh` defines tool roots under `.tools/`.
- BIOS secrets: `HB_F1_BASIC_BIOS2_B64`, `HB_F1_MSX2SUB_B64`, `HB_F1_FIRMWARE1_B64`, `HB_F1_FIRMWARE2_B64`, `HB_F1_FIRMWARE3_B64`. Never write BIOS ROMs into Git or upload them as artifacts.
- Expected BIOS SHA-1 values are already embedded in the diagnostic workflow and documented above in project context; keep verifying them.
- User explicitly expects this handoff document to be maintained so a successor can continue without re-investigating. Update this section with the final status of run #4 and any subsequent commits before ending the session.


### Follow-up after inspecting Diagnostics run #4

- Diagnostics run #4 (`43611276938`, commit `eee3176`) also **failed before openMSX execution**. The updated argument `build/page3-slot-probe/page3-slot-probe.rom` did not exist.
- The ROM Build #3 log confirms the ROM is actually generated as `build/toolchain-smoke/page3-slot-probe.rom`. The artifact download step used `gh run download ... --dir build`, but the downloaded path still did not match either assumed path. The prior path changes were therefore guesses, not verified. Do not repeat that approach.
- Corrective design now committed:
  - `723f3f8`: ROM Build stages the compiled ROM files into a flat `ci-artifacts/` directory and uploads that directory only. This gives the artifact a predictable, non-nested layout.
  - `e9dfa47`: Diagnostics downloads that artifact directly into `build/page3-slot-probe` and passes `build/page3-slot-probe/page3-slot-probe.rom` to the runner.
- These two commits caused two ROM Build runs to queue (`43611381757` and `43611384635`) because each workflow-file update matches its own push path filter. Concurrency should cancel the older run; inspect both before proceeding.
- Last observed run state at this update:
  - Toolchain CI #36 (`43611181217`): **success**.
  - ROM Build #3 (`43611196905`): **success**.
  - Diagnostics #4 (`43611276938`): **failure**, path not found before emulator start.
  - ROM Build runs #4/#5 (`43611381757` / `43611384635`): queued immediately after the flat-staging fix; not yet validated.
- Next successor must inspect the newest successful ROM Build artifact and Diagnostics run triggered from that exact run. If the staged flat artifact still doesn't extract as expected, add `find build -maxdepth 4 -type f -print` immediately after download and inspect the log; do not infer extraction paths.
- Current objective remains **unvalidated**: no CI run has yet started openMSX for this page3 probe since the workflow split. Once the path is fixed, the next likely blocker is the time-based Tcl capture (`after realtime 10`) that previously yielded an all-zero 21-byte block. Instrument deterministic breakpoints only after confirming that the ROM is present and emulator starts.


## Latest verified page-3 RAM mapping closeout — 2026-11-14

- The page-3 diagnostic is now valid and passing. The failure was a bad stack placement, not evidence of an ENASLT defect: page 2 initially mapped to primary slot 0, not RAM.
- Fixed CPU instruction tracing in `tests/memory/capture_page3_slot_probe.tcl`: use the documented `cpu_trace` Tcl procedure and `debug trace list`, not `set cputrace on` as the only capture mechanism.
- Added logging for slot shadows FCC7h/FCC8h and the stack bytes around BFEEh.
- Applied the two-stage ENASLT mapping in the diagnostic C source; the ROM Build and openMSX Diagnostics workflows both pass.
- Follow-up commits:
  - `9177f47` — capture BIOS ENASLT instruction trace.
  - `c8f4e36` — log page-2 slot and return-address stack bytes.
  - `00a5b52` — map page-2 RAM before moving the diagnostic stack.
  - `d9052bb` — document verified page-3 remap result.
  - `e2fe1e1` — update session recovery point.
  - `3980009` — update project status.
- Workflow architecture remains split: ROM Build produces the diagnostic ROM artifact; openMSX Diagnostics downloads and runs it without z88dk installation or compilation.
- Next engineering action: apply the proven page-2/page-3 mapping sequence to the 55-band runtime diagnostic, then rerun CPU-port VRAM capture and compare the full output against the host-generated reference. Only after byte-exact validation should HMMM scheduling/timing be assessed.
- Keep the distinction explicit: current evidence is openMSX 22.0 / Sony_HB-F1 only; no physical hardware validation.


## Handoff — generic MSX2 reference and Sony HB-F1 validation passed — 2026-11-14

### Verified state

Tested source commit: `3770283794c15fba5d023492d10a63923ae61822`.

- ROM Build #23 (`43621816768`): **success**.
- openMSX Diagnostics #24 (`43622335641`): **success**.
- Generic profile job (`132530566229`): **success**.
- Sony HB-F1 page-3 job (`132530566007`): **success**.
- Generic artifact `sms2msx-msx2-reference-profile-24`, ID `14124343156`.
- Sony artifact `sms2msx-openmsx-diagnostic-24`, ID `14123829855`.

The generic C-BIOS profile declares 64 KiB main RAM, V9938 and 128 KiB VRAM. CI verifies all C-BIOS ROM hashes, boots the ROM2 cartridge, then passes:
- SCREEN 5 CPU readback: `31425364758697a8`.
- SCREEN 5 HMMM destination readback: `31425364758697a8`.
- VRAM bank 0 signature: `1011121314151617`.
- VRAM bank 2 signature: `8081828384858687`.

Sony HB-F1 page-3 remap passes in the same Diagnostics run: RSLREG=F4h, FCC8h=F0h, page 3 mapped to primary 3 / secondary 3, patterns exact.

Detailed method, run IDs and SHA-256 values: `docs/research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md`.

### Important scope boundary

This is emulator validation under openMSX 22.0, not physical hardware validation. The generic profile is normative; Sony HB-F1 is a secondary OEM compatibility profile. The Philips NMS 8250 is a possible third compatibility target but is **not immediate work**.

### Next action

Resume Penguin Land runtime validation. Apply the verified two-stage ENASLT page-2/page-3 mapping sequence to the 55-band runtime diagnostic, execute the HMMM stream under openMSX, capture VRAM via the validated CPU-port readback path, and compare byte-for-byte against the host-generated reference. Then measure HMMM wait cost and assess the 8-commands-per-frame budget. Do not broaden the machine matrix before this path is stable.


## Latest memory-mapping diagnostic — 2026-11-14

Generic page-3 RAM detection has passed on `C-BIOS_MSX2_64K` (openMSX 22.0), Diagnostics #26 `43622923232`, job `132532359094`.

The probe derives the current page-3 RAM slot from RSLREG/EXPTBL/SLTTBL, detected `8Bh` (primary 3 / secondary 2), remapped page 2 from `01h` to `8Bh` via ENASLT, and moved SP to `BFF0h`. Pattern checks passed. Artifact ID `14125101904`; result SHA-256 `ec7cd6164198e15bff53c1598e04489f86f4c145c1cf613adf4aaeccad2ee738`.

A cross-profile attempt against Sony HB-F1 in Diagnostics #28 failed at the result marker (00h); no valid slot inference is available from that capture. The generic probe has been removed from Sony CI. Sony remains covered by its dedicated OEM page-3 remap diagnostic. The generic probe uses BIOS-selected page-3 RAM as its candidate and does not scan arbitrary slots. If common runtime support for different initial mappings is required, implement a reversible RDSLT/WRSLT RAM search as a separate validated step before integration.

After the cross-profile check, return to the Penguin Land 55-band HMMM runtime path. The original archives have now been located in the Library (see the 2026-11-14 inventory below). Do not claim runtime execution until the VDP-side capture is performed.


## Current green CI state — 2026-11-14

ROM Build #28 `43623508863` and Diagnostics #29 `43623575079` both passed. Generic reference job `132534387431` passed boot, SCREEN 5/HMMM, VRAM bank isolation and generic page-3 RAM candidate detection. Sony HB-F1 job `132534387189` passed the dedicated OEM page-3 remap test. Artifacts: generic `14125013522`, Sony `14125103075`.

The failed experimental attempt to run the generic probe on Sony (Diagnostics #28) is documented; that step was removed. Current supported CI matrix is green.

### Next

Resume 55-band Penguin Land HMMM runtime validation. The exact archives `BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip` and `SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` are present in the Library, but Files currently refuses raw-byte materialization for those two Project files. Do not describe them as missing. The accessible `CHECKPOINT_v10_2026-11-12.zip`, `Level1_V9938_runtime_assets_v1.zip`, and `HMMM_atlas_command_plan_v2.zip` already provide the atlas, compact tilemap, 90 patterns and complete 55-band command stream needed to begin the runtime path.


## HMMM generator host regression — 2026-11-14

ROM Build #29 `43623779765` passed the new 5-test Python suite for `generate-hmmm-command-band.py` (55 bands, 3,520 records, 52,800 bytes, exact ring-slot coverage, atlas bounds, metadata masking, invalid input handling). Diagnostics #30 `43623875367` passed on both generic MSX2 reference and Sony HB-F1 dedicated OEM profiles.

This test uses a synthetic tilemap and is not V9938 runtime evidence. Next: implement/execute the real 55-band HMMM runtime against the archived Penguin Land data, compare VRAM byte-for-byte with the host reference, then measure HMMM wait cost and the 8-commands/frame budget.

Library inputs located on 2026-11-14:
- `/SMS2MSX/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` (31,062,358 bytes) — found, but raw-byte materialization currently denied by Files.
- `/SMS2MSX/BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip` (10,059 bytes) — found, but raw-byte materialization currently denied by Files.
- `/SMS2MSX/PenguinLand/CHECKPOINT_v10_2026-11-12.zip` (12,310,633 bytes) — raw bytes available and materialized in the current session.
- `/SMS2MSX/PenguinLand/Level1_V9938_runtime_assets_v1.zip` (3,543 bytes) — raw bytes available.
- `/SMS2MSX/PenguinLand/HMMM_atlas_command_plan_v2.zip` (15,232 bytes) — raw bytes available.

The accessible v10 checkpoint contains the exact atlas and the nested 55-band command plan. Full stream SHA-256 `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`; regeneration from the archived 32×110 tilemap reproduces all 52,800 bytes exactly. Its first 960-byte band SHA-256 is `a2f39457c7cf0e89a94d4101a5299eb38f276457d5df9ab84037d3f067dd04da`.

GitHub contains the generator, host tests and validation reports, but no Penguin Land binary assets/ROMs in the repository tree or release assets. Proceed with the accessible v10 assets for 55-band runtime implementation. The exact v15 and band0 archives are only needed if reproducing the existing `run-band0-validation.sh` workflow unchanged; ask for those archives as conversation attachments if their raw bytes remain inaccessible. Do not replace real assets with synthetic data for final byte-equivalence checks.


## Penguin Land asset discovery — Library/GitHub audit — 2026-11-14

### Library inventory

Found under `/SMS2MSX/PenguinLand` and `/SMS2MSX`:
- `SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` — 31,062,358 bytes (exact requested checkpoint).
- `BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip` — 10,059 bytes (exact requested band0 archive).
- `CHECKPOINT_v10_2026-11-12.zip` — 12,310,633 bytes.
- `Level1_V9938_runtime_assets_v1.zip` — 3,543 bytes.
- `HMMM_atlas_command_plan_v2.zip` — 15,232 bytes.
- `PenguinLand_MSX2_HMMM_atlas_test_v5.zip` and `PenguinLand_HB-F1_openMSX_validation_v1.zip`.
- Research journals through v28 and handoff v15.

Raw materialization of the exact v15 checkpoint and band0 zip was denied by Files ("no authorized raw-byte materialization path"). This is an access/materialization limitation, not a missing Library item. The v10 checkpoint, runtime-assets zip and command-plan zip were successfully materialized.

### Verified content from accessible checkpoint v10

- Atlas `level01_hmmm_atlas_page1.bin`: 6,144 bytes, SHA-256 `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.
- Compact tilemap: 7,040 bytes, SHA-256 `d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7`.
- Packed patterns: 2,880 bytes, SHA-256 `1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b`.
- 55-band command stream: 52,800 bytes, SHA-256 `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`.
- Re-generating all records from the compact tilemap reproduces the 52,800-byte stream exactly; band 0 (960 bytes) SHA-256 `a2f39457c7cf0e89a94d4101a5299eb38f276457d5df9ab84037d3f067dd04da`.

The archived plan manifest has stale ring preload/update fields (0..14 and 14+n). The executable reference model and the repo audit agree on the corrected 16-band rule: preload 0..15; at step n>=1 load band 15+n into slot (15+n)&15. Keep the corrected rule.

### Band0 status cross-check

- Library `BAND0_DIRECT_UPLOAD_VALIDATION_v1.md` describes v1 as **FAIL**: 184 bytes mismatch, commands 30–33 and 62–63.
- GitHub `games/PenguinLand/research/BAND0_HMMM_VALIDATION_v2.md` documents the corrected R#8=08h test as **PASS**, 64/64 commands and 2,048/2,048 bytes exact, with expected/actual SHA-256 `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2`.
- Handoff v15 predates that correction and still describes the earlier atlas-origin discrepancy; treat the v2 validation report as the later band0 result.

### GitHub inventory

The repository tree contains only the Penguin Land README, three research reports, one JSON validation report, and the HMMM generator/test tooling. It contains no .ROM/.SMS/.BIN/.ZIP game assets. The only GitHub release found is the development-environment release (toolchain/openMSX dependencies), not a game-data release.

### Next action

Use the accessible v10 atlas/tilemap/55-band stream to implement the actual Z80 runtime diagnostic and execute it on the generic MSX2 profile. The exact v15 and band0 zip are already identified, but if the existing band0 reproduction script is to be run unchanged and raw materialization remains denied, ask the user to attach those two archives directly to the conversation.


## Latest handoff — 2026-11-14: 55-band runtime PASS

The previous next-session notes saying that the real 55-band runtime was still outstanding are superseded.

### Completed

- Preserved the exact 3,543-byte Library Level1_V9938_runtime_assets_v1.zip byte-for-byte as games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64 in the private repository.
- Updated the asset-header generator and host model to accept ZIP or base64 ZIP input.
- Built a ROM2 runtime probe using the actual 90-pattern bank and 32×110 compact tilemap.
- Bootstrapped RAM generically using RSLREG/EXPTBL/SLTTBL, ENASLT page-2 mapping and SP=BFF0h before entering the C runtime.
- Used the proven S#2 CE polling path and executed all 3,520 HMMM commands.
- Read back and compared 112,640 destination bytes via the VDP CPU port.

### Latest CI evidence

ROM Build #64: run 43629993472 — PASS.
openMSX Diagnostics #65: run 43630083948 — PASS.
Source commit: 622fb0f862febc689f751ee0092f02c9446fefb4.

Generic profile: C-BIOS_MSX2_64K, openMSX 22.0.
- 3,520 / 3,520 HMMM commands.
- 112,640 bytes compared.
- 0 mismatches.
- ROM SHA-256: 2b5ae096aef12d6b79fd651c323051e40d37aed86ba61bb2c5207dea2fc02b0c.
- Result block: A5 5A C0 0D 00 00 FF FF FF FF.
- Result-block SHA-256: 10113c91d2c30b53bc8ec6ff7a9f7ea38eae153b956211f3b8dc2330053991e9.

The generic SCREEN 5/HMMM and VRAM-bank regressions passed. Generic page-3 RAM discovery passed. The Sony HB-F1 dedicated OEM page-3 remap job also passed. Artifacts: generic ID 14127208988, Sony ID 14127577285.

Detailed report: games/PenguinLand/research/LEVEL01_55_BAND_RUNTIME_PROBE.md.

### Next engineering tasks

1. Integrate the verified atlas upload and HMMM band-copy path into the actual Penguin Land scrolling runtime.
2. Implement the corrected ring schedule: preload bands 0..15; at scroll step n>=1, load band 15+n into physical slot (15+n)&15.
3. Validate that the runtime updates the correct slot at each scroll transition; the current probe executes bands sequentially but does not exercise the live scrolling scheduler.
4. Measure HMMM command completion time and validate the 8-commands/frame budget under the intended display/interrupt cadence.
5. Add sprites, palette and gameplay integration tests only after the tile/ring path is stable.
6. Keep generic C-BIOS_MSX2_64K as the normative CI profile and Sony HB-F1 as the secondary OEM compatibility profile.
7. Physical MSX2 validation remains outstanding; openMSX evidence must not be presented as hardware validation.

Do not spend time trying to materialize the v15 checkpoint or historical band0 ZIP unless an unchanged legacy reproduction workflow specifically requires them; the accessible v10/runtime asset pack has been sufficient for the completed 55-band test.


## Latest handoff — 2026-11-14: corrected 55-band streaming scheduler PASS

The previous 55-band runtime report was superseded after finding a verifier bug: its tilemap byte offset omitted the two-byte entry stride for bands after band 0. Do not use the earlier zero-mismatch result as evidence of correct 55-band mapping.

### Current implementation

- Scheduler module: games/PenguinLand/runtime/level01_stream.c and .h.
- API and integration contract: games/PenguinLand/runtime/README.md.
- Corrected runtime report: games/PenguinLand/research/LEVEL01_55_BAND_RUNTIME_PROBE.md.
- Actual Level 1 asset archive preserved as games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64.

The module queues initial bands 0..15, then accepts sequential scroll steps 1..39 and loads band 15+n into ring slot (15+n)&15. The corrected verifier uses the full two-byte tilemap-entry stride.

### Latest CI evidence

ROM Build #89: run 43632385213 — PASS.
openMSX Diagnostics #90: run 43632484155 — PASS.
Source commit tested: ff03b1412c9436a2496637bff21433b7456a44f4.

Generic profile C-BIOS_MSX2_64K / openMSX 22.0:
- 55 bands / 3,520 HMMM commands.
- 112,640 destination bytes read back and compared.
- 0 mismatches.
- Initial preload 16 bands.
- Four HMMM commands per VBlank-synchronized pump call.
- 880 scheduler pump invocations.
- 0 HMMM-batch VBlank overruns.
- ROM SHA-256: 9b38e5e69caeed7fb527debe986d2db3bd8383aea1673a52f42390692a35b4c5.
- Result block SHA-256: e39969b7d42d521dda614628c91beeb32733d54f00cb3196e190669c72c4a55c.

An eight-command budget caused 184 VBlank overruns in 440 pump calls. Four is the measured safe baseline; do not reinstate eight without a new deadline test.

The result block is at E000h:
A5 5A C0 0D 00 00 FF FF 10 70 03 04 00

The 880 value counts pump invocations, not total elapsed frames, because diagnostic VRAM readback can consume additional frames between calls. The overrun check isolates the HMMM batch itself.

The same diagnostics run passed SCREEN 5/HMMM, VRAM bank isolation, generic page-3 RAM discovery and the dedicated Sony HB-F1 OEM page-3 remap. Artifacts: generic ID 14129076365; Sony ID 14128886524.

### Next engineering tasks

1. Integrate the streaming module with the actual scroll-position state machine; the repository still lacks a complete game engine/scroll renderer.
2. Measure intended game scroll speed and calculate prefetch lead distance. At four commands/frame, one 64-command band takes 16 pump calls.
3. Validate slot handoff during real scroll transitions, not only sequential requests.
4. Add timing instrumentation for HMMM batches on physical hardware when available.
5. Integrate sprites, palette and gameplay after the tile/ring handoff is stable.
6. Keep C-BIOS_MSX2_64K as the normative generic CI profile and Sony HB-F1 as the secondary OEM profile.
7. Physical MSX2 validation remains outstanding.


---

## Latest handoff — 2026-11-15: live scrolling benchmark PASS

**Current source commit:** `8de506abdcfdb662eec5b84b5f4a69d040bc8a9d`

The independent vertical-scroll benchmark is complete. It exercises
`games/PenguinLand/runtime/level01_stream.c` without changing the scheduler,
using the real Level 1 assets and V9938 R#23 scrolling.

### Latest CI

- ROM Build #95: run 43653750454 — SUCCESS.
- openMSX Diagnostics #96: run 43653821646 — SUCCESS.
- Generic `C-BIOS_MSX2_64K`: PASS.
- Sony `Sony_HB-F1`: PASS.
- Artifacts: generic 14137850831; Sony 14137870401.

### Measured conclusion

With 64 HMMM commands per 16-pixel band and a four-command-per-frame
VBlank budget, the sustained ceiling is **1 pixel/frame**.

- 0.5 px/frame: sustainable, 21 px minimum deadline slack.
- 1.0 px/frame: sustainable, 13 px minimum deadline slack.
- 1.25 px/frame: first exposed band 19.
- 1.5 px/frame: first exposed band 17.
- 2.0 px/frame: first exposed band 16.
- All scenarios: 3,520 commands, 15 minimum ready slots, zero VBlank overruns.

The 256-pixel ring is 44 pixels taller than the 212-line viewport, but the
usable lead from slot release to replacement visibility is 29 pixels:
band 0 leaves at scroll Y=16 and band 16 first appears at Y=45. This absorbs
latency but does not change the 1 px/frame throughput limit.

Full measurements and metric definitions:
`docs/research/PENGUINLAND_VERTICAL_SCROLL_BENCHMARK_2026-11-15.md`.

### Next engineering actions

1. Analyze the original Penguin Land ROM/disassembly to determine the actual
   vertical scroll speed and cadence in pixels/frame.
2. Compare that speed with the measured 1 px/frame ceiling.
3. If it is faster, optimize the 64-HMMM-per-band transfer plan. Do not simply
   raise the pump budget to eight: the previous test measured 184 VBlank
   overruns in 440 calls at eight commands.
4. Integrate the unchanged scheduler into the real scroll-position state
   machine only after the required speed and transfer budget are reconciled.
5. Plan HMMM arbitration for sprites/palette; at 1 px/frame all four commands
   are already consumed by tile streaming.
6. Keep generic MSX2 as the normative profile and HB-F1 as the secondary OEM
   profile. Physical hardware validation remains outstanding.


## Session handoff — 2026-11-15 — VDP timing / active-display CPU streaming

### Normative hardware model (user correction)

Treat the target as **MSX2 standard hardware**, not as per-machine VDP/timing profiles:
- The Z80 CPU architecture and instruction timings are common to MSX2 machines; do not create separate scrolling timing models per manufacturer.
- MSX2 machines using the V9938 with 128 KiB VRAM share the VDP register set and VDP timing behavior. The scrolling/transfer benchmark is therefore one common V9938 benchmark.
- Differences such as primary/secondary slots, page-3 RAM mapping, BIOS hooks, RAM size and OEM firmware belong to the machine-adaptation/slot layer. Keep OEM-specific probes only for these differences.
- Normative target remains MSX2, 64 KiB main RAM, V9938, 128 KiB VRAM. HB-F1 is a secondary slot/BIOS compatibility check, not a distinct performance target. NMS 8250 remains deferred.
- User reference: https://www.msx.org/wiki/Category:MSX2_Computers (MSX Wiki model table distinguishes RAM, chipset, VDP, expansion and firmware; many distinct models list V9938).

### Important benchmark correction: 212-line SCREEN 5

Commit `20d10d3c329bf4ee5c2725cd0cb80111971ba299` is current HEAD at handoff. It contains:
- SCREEN 5 R#9.LN=1 (212-line mode) in `src/backend/msx2/vdp.c`, preserving the BIOS native NT bit from mirror `FFE8h`.
- A CPU scanline streaming experiment in `tests/vdp/penguinland_scroll_cpu_stream_bench.c`.
- The stream synthesizes 128 packed bytes per scanline and sends them via Z80 `OTIR` to VDP data port `98h`, writing only rows outside the 212-line viewport in the 256-line ring. Streaming is triggered after the 44-pixel initial lead is consumed. R#23 is updated at the frame boundary; the off-screen row transfer is attempted during active display.
- Frame synchronization was changed from S#0.F polling to S#2.VR level transitions because the F flag polling path proved unreliable in the diagnostic. The benchmark explicitly waits for active display and checks whether S#2.VR rises again before the upload completes.

### Latest diagnostic result — run #108 (43670381575), 2026-11-15

The run completed with failure on both generic C-BIOS_MSX2_64K and Sony_HB-F1. The failure is in the **new CPU-stream benchmark's top-level completion marker**, not in the preceding standard scroll benchmark:
- Standard HMMM scheduler benchmark completed on both profiles and reproduced its prior result: 0.5 and 1 px/frame sustainable; 1.25/1.5/2 px/frame unsustainable. Generic and Sony traces are equivalent, as expected for common V9938 timing.
- CPU-stream result block captured identically on both profiles:
  `A5 E3 02 80 02 01 00 01 4E 01 00 00 FF FF FF FF 04 01 00 01 A7 00 00 00 FF FF FF FF`
- Decoded per-scenario records appear internally successful:
  - 2 px/frame: pass=1, deadline misses=0, deadline_clear=1, frames=0x014E=334, pixel mismatches=0.
  - 4 px/frame stress case: pass=1, deadline misses=0, deadline_clear=1, frames=0x00A7=167, pixel mismatches=0.
- But result header byte 1 is `E3` (failure) instead of `5A`, so the runner correctly fails. This is an unresolved inconsistency between the per-scenario records and `target_pass` calculation in `runtime_main()`. Do **not** claim this experiment as PASS until the marker logic is fixed and the entire CI run passes.
- ROM SHA-256: `c38fabdc5d78d1bbe64fcca4ef511ba043a644e581729a0b9fb5fe5d9320c9f5`.
- Generic artifact ID `14143714236`; Sony artifact ID `14143304956`.

### Next actions — in order

1. Fix the CPU-stream result marker. Inspect why `target_pass` in `runtime_main()` evaluates false despite the first scenario record containing `02 01 00 01 4E 01 00 00`. Prefer explicit local reads of the scenario record and/or simplify the marker logic; keep the Python runner's independent checks of the 2 px/frame record (334 frames, zero deadline misses, zero pixel mismatches).
2. Rebuild and rerun both profiles. Expected per-record 2 px/frame result is the current captured one; 4 px/frame remains a stress case, not a target requirement. Verify complete result block and artifacts.
3. Once validated, update the benchmark report and project status. Keep the standard scheduler/HMMM benchmark separate from CPU streaming; don't conflate their budgets or measurements.
4. Revisit whether the CPU stream is a viable production path: it currently sends 128 bytes/scanline with OTIR and depends on V9938 allowing writes to off-screen VRAM during active display. Check data sheet timing and openMSX implementation; physical V9938 validation is still needed.
5. Only after the streaming method is genuinely validated, compare the original Penguin Land SMS scrolling cadence against 2 px/frame (or determine actual cadence from original ROM/disassembly). Original SMS ROM binary is still not confirmed present in Library; checkpoint v10 only had extracted assets.
6. Keep one common V9938/Z80 timing model. Add machine-specific tests only for slot/page mapping, BIOS services and RAM discovery. Do not create a separate Sony timing profile.

### Important caution

The earlier 1 px/frame ceiling applies to the **four-HMMM-per-frame scheduler path** (64 HMMM commands per 16-pixel band). It is not a fundamental V9938 limit and must not be carried over as the limit of the CPU-stream experiment. The CPU-stream path has a different transfer mechanism and its captured records suggest it may sustain 2 px/frame, but the marker inconsistency means this is not yet accepted evidence.

### Source state

- Current HEAD: `20d10d3c329bf4ee5c2725cd0cb80111971ba299` — “Use VDP S#2.VR level for frame synchronization”.
- The 212-line + active-display CPU stream implementation is in this commit and its ancestors.
- Latest diagnostics run #108: `43670381575`, conclusion FAILURE only because CPU-stream marker check failed on both profiles.

## Latest handoff — CPU-stream renderer extraction — 2026-11-15

### Baseline test completed

openMSX Diagnostics #110 (run `43673946366`) completed successfully on both `C-BIOS_MSX2_64K` and `Sony_HB-F1`. The pre-extraction CPU-stream benchmark measured:
- 2 px/frame: 334 frames, 256 bytes/frame, zero deadline misses, zero overruns, zero final-ring byte mismatches.
- 4 px/frame: 167 frames, 512 bytes/frame, zero deadline misses, zero overruns, zero final-ring byte mismatches.
- Identical result-block SHA-256 on both profiles: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`.
- Completion-marker predicate mask: `0x7F`.

Source commit for the measured standalone implementation: `75a3b360f3cb4d10d9fcb3c808e220b4fb07f2ea`.

### Runtime extraction committed

The CPU scanline builder, OTIR routine, ring prefill, VBlank synchronization, R#23 update and active-display line upload are now in:
- `games/PenguinLand/runtime/level01_cpu_stream.h`
- `games/PenguinLand/runtime/level01_cpu_stream.c`

The benchmark now calls the extracted runtime module, the ROM build script links it, and the runner requires both the 2 and 4 px/frame scenarios to pass. See:
- `games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md`
- `games/PenguinLand/runtime/README.md`
- `docs/PROJECT_STATUS.md`
- `docs/SESSION_STATE.md`

### Immediate next actions — do these before more implementation

1. Inspect GitHub Actions for the ROM Build triggered by the latest main commit. Confirm the extracted module and refactored benchmark compile to a 16 KiB ROM2 image.
2. Inspect the dependent openMSX Diagnostics run. Require both profiles to pass both speeds; compare result-block hashes and the detailed JSON records.
3. If compilation or diagnostics fail, fix the runtime module/runner and rerun. Do not treat the original #110 benchmark as proof of the extracted module.
4. Once post-extraction CI passes, update the CPU-stream report and status docs with the new run IDs, source commit, ROM SHA-256 and result-block SHA-256.
5. Only then connect the synchronous CPU-stream step API to a camera/game-loop policy. Keep HMMM `level01_stream.c` intact as an alternative until end-to-end game requirements and measurements justify choosing one path.

### Integration constraints

- CPU-stream API: init(tilemap, patterns, level_height), preload(), step(speed), stop(), and state/fault accessors.
- `step()` owns the VDP timing window (wait VBlank, update R#23, wait active display, upload off-screen rows with OTIR). The caller must not run concurrent VDP operations or a VDP-using ISR during this call.
- Target data: compact 32x110 tilemap, 90 packed 8x8 patterns, SCREEN 5, 212-line viewport, 256-line page-0 ring, 128 bytes per line.
- Measured speeds: 2 and 4 px/frame in openMSX only. No physical MSX2 timing validation.
- The module is a renderer, not a complete playable game engine. Camera/player policy, collision, sprites, PSG/audio and gameplay are still outstanding.


---

## Latest handoff — 2026-11-15 — CPU-stream extraction validated

The pending-validation instructions in earlier sections are superseded.

### Completed

- ROM Build #123 (`43702747030`) passed for source commit `45e64120943d2b61013ae9e3333f6a1f4a632cf0`.
- openMSX Diagnostics #124 (`43702828951`) passed on generic `C-BIOS_MSX2_64K` and Sony `HB-F1`.
- CPU-stream ROM SHA-256 on both profiles: `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869`.
- Identical 40-byte result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`.
- 2 px/frame: 334 frames, 256 bytes/frame, zero overruns/deadline misses/pixel mismatches.
- 4 px/frame: 167 frames, 512 bytes/frame, zero overruns/deadline misses/pixel mismatches.
- HMMM scrolling benchmark also passed on both profiles.
- Validation report updated: `games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md`.
- Runtime README and `docs/PROJECT_STATUS.md` / `docs/SESSION_STATE.md` updated.

### CI hardening

- `.github/workflows/openmsx-diagnostics.yml` now runs workflow_run diagnostics only if the upstream ROM Build concluded `success` (manual Sony diagnostic dispatch remains allowed).
- Sony diagnostic artifact now includes CPU-stream `.log`, `.bin`, `.txt` and `.json` outputs.
- Diagnostics #123's earlier failure was due to ROM Build #122 being cancelled before artifact publication; it was not a renderer regression.

### Current technical boundary

There is no complete playable Penguin Land game loop/player/camera implementation in the repository. The HMMM scheduler and CPU-stream renderer are independent rendering components. The CPU-stream runtime is validated in openMSX, but not integrated into gameplay and not validated on physical MSX2 hardware.

### Next action

Recover and inspect the original SMS ROM/disassembly and the latest available Penguin Land research journal for:
1. main-loop/frame cadence and VBlank ownership;
2. input state and player update path;
3. camera/vertical-scroll state, scroll trigger and speed in pixels/frame;
4. level transition and map-boundary behavior;
5. sprite and PSG/audio update ordering.

Then define a real MSX2 game-loop/player/camera adapter and explicit VDP ownership around `penguinland_level01_cpu_stream_step()`. Start with 2 px/frame only as a benchmarked candidate, not as a claim about original-game cadence. Preserve `level01_stream.c` as the HMMM alternative. Do not fabricate gameplay state or treat benchmark harness code as the game engine.

Physical MSX2 timing remains a separate validation requirement.


### Original SMS scroll-control facts recovered for integration planning

The original ROM is present in Library and was materialized for analysis:
- File: `Penguin Land (USA, Europe).sms`, 131,072 bytes.
- Recomputed SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310` (matches the prior journal value).

The v20 research journal's §16 and §26 findings are supported by the ROM bytes inspected in this session:
- Main frame IRQ service at `01F0h` reads `C15Bh` and writes it to SMS VDP R9, then calls `025Ah`, `05F1h`, `06EFh`, `2B96h` and conditional services. The main loop waits on software handshake `C112h`; the IRQ clears it after the frame-service batch.
- `C15Bh` is the fine vertical scroll value; it wraps at `E0h` (224 pixels). `C15Ch` tracks the 16-pixel streaming band index.
- Code at `2237h` first tests `(C113h & 02h)`. If set, it increments `C15Bh` by 1, wraps at `E0h`, and schedules a band when the low nibble becomes zero.
- The path beginning around `22B9h` checks state at `C446h`, calls `2317h`, then its continuation at `22C3h` increments `C15Bh` by 2 and applies the same wrap / 16-pixel band scheduling.
- The cadence and conditions selecting these two paths are **not yet established**. Do not infer that the original game scrolls at a constant 2 px/frame from the second path alone.
- The dispatcher at `2289h` performs the deferred map-band transfer (`C160h=1` compressed record or `2` raw terminal block); the precise relationship between that work and the frame IRQ budget still needs measurement.

Next reverse-engineering task: map all incoming control-flow references and callers around `21AAh–2237h` and `22B9h–22C3h`, classify the `C113h` input bit and `C446h` state predicate, and establish how often each path runs relative to the `C112h` frame handshake. Only then choose the production scroll cadence and camera policy for the MSX2 runtime.


## Latest original SMS scroll-control trace — 2026-11-15

This section supersedes the earlier "cadence and conditions not yet established" notes above.

Detailed report: `games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md`.

Verified from the ROM at SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`:

- Main loop `00CFh` sets `C112h`, waits for the frame ISR to clear it, then calls `0131h` and dispatches game mode through `026Ah`. The scroll update therefore runs once per main-loop frame, not inside the IRQ.
- `026Ah` enters the scroll dispatcher `214Fh/215Ch` only while `C15Ah != 0`.
- `C15Dh` selects three distinct states: 0 -> `22B9h` normal camera-follow; 1 -> `2178h` scroll-window initialization; 2/other -> `21AAh` input-driven streaming.
- Normal camera-follow (`22B9h`) checks `C446h >= 51h`, calls `2317h` to shift active object Y integer bytes upward by 2, then increments `C15Bh` by 2. This is **2 px per main-loop frame** while the gate remains active.
- `C446h` is the Y integer/high byte at offset +6 of the object record based at `C440h`. The `C440h` record is a distinct secondary actor; the state-13 handler checks collision against `C400h`. The camera tracks its Y coordinate at `C446h`; exact identity is unproven.
- `C113h` is the current active-high controller state. The input routine reads port `DCh`, ORs `C0h`, then complements it. Bit 1 is the SMS Down input.
- The alternate `2237h` path advances `C15Bh` by **1 px per frame only while Down is held**. It is reached through state 2 after `0131h` finds the first four records at `C186h` empty and sets `C15Ah=1/C15Dh=2`. Other routines insert and service five 4-byte records through `C196h`; `3581h` is called from the frame ISR and services timed VRAM/tile-animation records: it advances an animation tag, selects a four-byte pattern row through the `0A30h` lookup table and writes it via `238Dh`. Why the transition gate ignores the fifth, IRQ-serviced slot is unresolved. Do not yet label this definitively as level completion.
- The ISR writes `C15Bh` to SMS VDP R9 before the main-loop scroll update, so the newly advanced software value is applied by the next frame ISR (one-frame pipeline offset).

### Updated integration decision

Use 2 px/frame as the original gameplay camera-follow reference for the MSX2 game adapter. Preserve the separate 1 px/frame Down-controlled transition path; do not collapse it into a generic speed selector. The 2 px/frame match with the validated CPU-stream benchmark is encouraging but is not end-to-end gameplay validation.

Next ROM work: identify the exact gameplay object represented by the `C440h` secondary actor; `C400h` is the stronger player/input candidate, trace the conditions that set `C15Ah` at `16ACh/1711h`, and decode the five-slot `C186h` timed VRAM-animation queue, its `0A30h` pattern lookup and the reason the transition gate excludes slot five, then explain why `0131h` tests only its first four entries. Then build an emulator frame trace to correlate static analysis with live gameplay.


## Automated investigation pipeline — 2026-11-15 (latest handoff)

Use `games/PenguinLand/research/INVESTIGATION_PIPELINE_2026-11-15.md` as the execution contract. Each stage has explicit PASS / FAIL / INCONCLUSIVE / BLOCKED routing. The local validator is `tools/validate_penguinland_sms.py`; run it against the external original ROM with:

```sh
python3 tools/validate_penguinland_sms.py "/path/to/Penguin Land (USA, Europe).sms" --json build/penguinland_sms_static_validation.json
```

### Latest corrected actor model

A first run of the new validator caught a manual actor-state dispatch indexing error. Correct mapping from the table at `1B5Ch` (index = state × 2):
- `C400h`: state `01h` -> `0CC0h`; state `02h` -> `0D05h` (controller/input handler; player candidate).
- `C440h`: state `11h` -> `1491h`; `12h` -> `14F0h`; `13h` -> `162Bh`; `14h` -> `1734h`.
- State `13h` checks collision against `C400h`; `C440h` is a distinct secondary object, not the player record. The camera reads its Y coordinate at `C446h`. Exact object identity remains unproven.
- `16ACh` sets `C15Ah=1/C298h=1`; `1711h` sets `C15Ah=1/C298h=0`; `16FFh` sets the actor state back to `12h`.

Local ROM validation: **61 PASS / 0 FAIL**. Deliberate mutation test: **59 PASS / 2 FAIL**, exit code 1. The failed first attempt (59 PASS / 2 FAIL) correctly exposed the table-indexing mistake; it was corrected before finalizing the validator.

Latest completed CI evidence is Diagnostics #143 (43728466652): generic and Sony profiles PASS, CPU-stream at 2/4 px/frame with zero VBlank misses and zero pixel-byte mismatches. Diagnostics #144 (43729212325) is in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac; do not report it as PASS until it completes. This does not replace an SMS emulator trace.

### Next action

Stage D is BLOCKED pending a scriptable SMS emulator. Find a suitable emulator/debugger, then automate frame capture of PC, scroll state, input bytes, both actor records and all five animation queue entries. Do not integrate gameplay until the C440 object identity and scroll activation conditions are understood.


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **61 PASS / 0 FAIL** on the original ROM; mutation at `2237h` gives `59 PASS / 2 FAIL`, exit code 1; truncated ROM gives `38 PASS / 23 FAIL`, exit code 1, without an exception.

Corrected actor model: `C400h` is the player/input candidate (initial Y/X `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial Y/X `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. The most likely identity is the movable egg objective pushed by the Penguin; high-confidence hypothesis pending visual/runtime confirmation.

Queue/ISR: tile collision at `1550h` queues VRAM animation via `C2A2h/C2A3h`; main-loop service `3528h` inserts it. When `C15Ah` is active, ISR takes `0242h -> 2289h -> 022Eh`, skipping `3581h`; the five-slot animation queue freezes. Transition gate `0131h` checks only four entries. Fifth-slot-only behavior needs dynamic validation.

Diagnostics #135 (`43717347199`) passed on generic MSX2 and Sony HB-F1. CPU-stream 2/4 px/frame passed both with zero VBlank misses and pixel mismatches. Generic 55-band test compared 112,640 bytes with zero mismatches. Artifacts: generic `14163107687`, Sony `14163560103`.

Gearsystem is the selected SMS runtime instrument; symbol file `games/PenguinLand/research/penguinland_sms.sym`. The current container has no Gearsystem binary and no outbound DNS; no live SMS trace is claimed. Keep the ROM outside Git.


Next action: run the original SMS ROM in Gearsystem with the symbol file, capture the frame-level actor/scroll/queue trace, and specifically test a fifth-slot-only tile animation. Do not integrate the game loop until the C440 object role and camera contract are established.


### SMS emulator selected — Gearsystem 3.9.25

The preferred runtime debugger is now identified: Gearsystem (https://github.com/drhelius/Gearsystem), release 3.9.25. It has a headless mode and MCP debugger (Z80 registers, breakpoints, memory reads, disassembly, trace logger, controller input and frame stepping). See the upstream MCP setup documentation (https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md).

The current analysis container cannot download external release binaries (DNS/network unavailable), and Gearsystem's MCP tools are not directly connected to this assistant session. Stage D is therefore BLOCKED on execution/connection, not on emulator selection. Do not substitute openMSX for SMS execution. Next step: arrange a Gearsystem runtime in an environment that can run its MCP server and load the exact 128 KiB ROM, then capture per-frame PC, actor RAM, scroll state, input and all five queue slots.


## Parallel investigation update — 2026-11-15

- Static ROM check: independent 61/61 PASS; mutation at 0x2237 detected by SHA and the Down-scroll signature. The fetched validator source was executed locally from a byte-for-byte working copy: 61/61 PASS.
- CI: Diagnostics #143 (43728466652) PASS on generic MSX2 and Sony HB-F1. Diagnostics #144 (43729212325) is in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac.
- Queue: records are [tag,timer,destination low,destination high]; insertion and ISR service traverse five slots, transition gating only four. Active-scroll ISR bypasses queue service. Fifth-slot semantics remain INCONCLUSIVE.
- Gearsystem 3.9.25 MCP has HTTP/STDIO and headless operation; use its load_media, frame stepping, breakpoints, memory and trace tools once connected. Runtime trace remains BLOCKED pending execution/connection.


## Functional actor interpretation — 2026-11-15

Current working model: `C400h` is the player-controlled Penguin; `C440h` is very likely the movable egg objective pushed through the level. Evidence: same initial X (`50h`) and a 48-pixel Y separation (`88h` vs `B8h`), C440 state-13 collision check against C400, and camera tracking C440 Y at `C446h`. Confidence is high, but visual confirmation by mapping actor descriptor/pattern data or Gearsystem sprite inspection is still required. Do not silently promote the hypothesis to a proven fact.

Diagnostics #142 (`43723347273`) completed PASS on both generic MSX2 and Sony HB-F1. CPU-stream 2 px/frame (334 frames) and 4 px/frame (167 frames): zero VBlank deadline misses and zero pixel-byte mismatches on both. HMMM/VRAM, page-3 RAM/stack and vertical-scroll tests also passed. This is openMSX only.


## Coordinate-axis correction — 2026-11-15

Do not use the earlier X/Y labels: the render/VDP path proves IY+6=Y and IY+8=X. C300h is copied to VDP 3F00h (sprite Y table); C360h is copied to 3F80h (sprite X/pattern table). Initial origins: Penguin C400h Y/X=50h/88h; probable egg C440h Y/X=50h/B8h — same Y, egg 48 px to the right. Camera anchor C446h is therefore the egg's Y coordinate. C400h first-frame descriptor has 8 sprites; C440h first-frame descriptor has 4. High-confidence egg hypothesis; visual pattern confirmation still pending.


## Current validator and CI checkpoint — 2026-11-15

- Validator revision from main: **61 PASS / 0 FAIL**, exit 0 on the external original ROM (SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310).
- Mutation at 0x2237: **59 PASS / 2 FAIL**, exit 1 (SHA and Down-scroll signature).
- Truncated ROM: **38 PASS / 23 FAIL**, exit 1, no exception. word_at now returns OUT_OF_RANGE for missing bytes.
- Axis mapping: IY+6=Y, IY+8=X, proven by renderer and SAT upload. Penguin C400 Y/X=50h/88h; probable egg C440 Y/X=50h/B8h; same Y, egg 48 px right. C446 is egg Y and camera anchor.
- C400 descriptor 1452h first frame count 8; C440 descriptor 1843h first frame count 4.
- Diagnostics #143 (43728466652) PASS on generic MSX2 and Sony HB-F1; CPU-stream 2/4 px/frame zero VBlank misses and zero pixel mismatches. Artifacts: 14167921249 generic, 14167786425 Sony. ROM Build #143 (43729126430) PASS. Diagnostics #144 (43729212325) is in progress on c7b0737477b101e42f10be13c52dcdfd4092e7ac.
- Next: extract/identify sprite pattern data for descriptor bases 1452h/1843h; then Gearsystem runtime trace when available. Do not treat openMSX as SMS runtime evidence.


## Sprite descriptor decode — 2026-11-15

Run tools/dump_penguinland_sprite_descriptors.py against the external ROM. Report: games/PenguinLand/research/SPRITE_DESCRIPTOR_ANALYSIS_2026-11-15.md.

Initial frame-0 OAM output: Penguin C400h = 8 sprites, bounds X=140..154/Y=56..80; egg candidate C440h = 4 sprites, bounds X=196..207/Y=63..79. Same actor-origin Y=50h, egg 48 px to the right. The C440h camera anchor is its Y coordinate C446h. This is high-confidence egg identification; exact pixels still require Gearsystem. No SMS runtime trace has yet been captured.


## Final validator qualification — 2026-11-15

- Validator: **61 PASS / 0 FAIL**, exit 0 on exact original ROM SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
- Mutation at 2237h: **59 PASS / 2 FAIL**, exit 1 (rom_sha256 and down_scroll_increment).
- Truncated at 1B66h: **38 PASS / 23 FAIL**, exit 1; no exception, missing dispatch words reported OUT_OF_RANGE.
- R1=E0h at 00C4h confirms 8x8 unzoomed sprites. OAM bounds: Penguin [140,155) × [56,80); egg candidate [196,207) × [63,79).


## C440h alternate sprite-state evidence — 2026-11-15

C440h state transitions select multiple sprite sets: initial 1843h (4 sprites), state20 -> 1858h (2 sprites), states22/24 -> 1AE4h (4 sprites). ROM sites: 179Eh, 186Ah, 196Ah. This supports a multi-state egg/objective actor; exact semantics of later forms are not yet proven.

Validator: 61/61 PASS; mutation 59 PASS / 2 FAIL; truncated ROM 38 PASS / 23 FAIL, no exception.


## New visual evidence from user clip — 2026-11-15

User clip VID_20261115_163533.mp4 (15.47 s, ~30 fps) visually shows three separate elements: (1) cyan Penguin, (2) pale round egg moving/falling independently, and (3) a thin pale blinking horizontal marker well below the egg, aligned to its X coordinate and near a lower platform. The marker is consistent with a vertical fall projection / predicted landing position. Do not conflate it with the egg sprite or assume it is a RAM actor. Its implementation (sprite vs tile/VDP overlay vs transient effect) is unresolved.

The Penguin and egg can be at different heights/positions; their coordinates must be tracked independently. This strengthens C400=Penguin and C440=egg hypothesis, but visual identity still needs sprite-pattern/runtime correlation. Next: trace marker graphics and locate code deriving landing Y from egg X/physics/collision map; inspect SAT and tile/VDP writes during falling. Keep marker as separate rendering subsystem until proven otherwise.

## Second user clip — projection bar behavior (2026-11-15)

The second clip `VID_20261115_164756.mp4` (8.60 s, ~30 fps) plus the user's clarification gives the key behavioral contract:
- During normal egg movement, vertical egg-to-bar separation remains approximately constant.
- During egg fall, this separation changes.
- On landing, the bar moves vertically to restore the usual separation.

This is stronger than the first clip's “marker near a lower surface” observation. Model the bar as a distinct visual subsystem with state-dependent vertical positioning/animation. Do not assume fixed offset at all times, a static world-space landing coordinate, or a separate RAM actor. Implementation is unresolved.

Next: measure egg and bar Y frame-by-frame through fall and impact; calculate separation and return velocity; check X tracking/blink timing; inspect SAT and tile/VDP writes in Gearsystem against egg state/landing.

## Framework-level objective (standing instruction)

SMS2MSX is a reusable SMS-to-MSX2 porting framework, not just the Penguin Land port. Every investigation should yield (a) a precise game-specific contract for the Penguin Land adapter and (b) a separate assessment of reusable framework capabilities. Keep game adapter, shared SMS2MSX core and MSX2/V9938 backend boundaries explicit. Do not encode Penguin Land actor IDs, RAM addresses, state numbers or assumptions in shared code. Read [docs/FRAMEWORK_ARCHITECTURE.md](docs/FRAMEWORK_ARCHITECTURE.md) before making architecture decisions.

For the projection bar: determine its exact game-specific state/motion/rendering behavior, then decide whether the implementation points to a reusable generic primitive. Do not assume the framework needs a feature called “landing projection”; that is only the visible Penguin Land behavior so far.

## Mandatory continuity and engineering-discipline rule

The next assistant/researcher is responsible for maintaining the project's established direction and coherence without requiring the project owner to repeat it. This is not a new objective: from the beginning, SMS2MSX has had the dual purpose of delivering game ports and extracting a reusable SMS-to-MSX2 framework, with Penguin Land as the pilot. Read the existing project state and handoff before proposing a new direction; preserve validated findings and existing conventions.

Avoid documentation or abstraction churn. Do not create another architecture document, duplicate an existing journal/status/handoff entry, or introduce a generic abstraction merely to make visible progress. Add documentation only when it records a concrete finding, decision, test result, or necessary handoff not already captured. Promote an abstraction only when it demonstrably reduces complexity or supports reuse, with a clear boundary and validation. Prefer measured results, working code and reproducible tests over speculative architecture. The project owner should not have to remind future sessions of these rules.

## Current continuation checkpoint — 2026-11-15 17:10 CET

- Re-opened the latest user clip `VID_20261115_164756.mp4`: 1280×720, 30.002 fps, 258 frames (8.599 s). The user's explicit behavioral clarification is authoritative: normal movement keeps egg/bar vertical separation approximately constant; during egg fall it varies; after landing the bar moves vertically to restore the usual separation. Keep the bar implementation unresolved; do not assume a fixed-offset sprite, world-space landing coordinate, or separate actor.
- Re-ran the repository's current `tools/validate_penguinland_sms.py` against the mounted original ROM (SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`): **61 PASS / 0 FAIL**, exit 0. This is a fresh local execution, not merely a previous-session claim.
- Latest GitHub Actions on the then-current main head `1b6f6f412b662e5cc02f51041c2199f855b35f15`: ROM Build #156 success; openMSX Diagnostics #157 success for both Sony HB-F1 and generic MSX2 reference profile (64 KiB RAM / 128 KiB VRAM). Artifacts: ROM build 14168383635; diagnostics 14168754648 and 14169347545. These are emulator/build results, not SMS runtime or physical MSX2 validation.
- Gearsystem live tracing remains **BLOCKED** because no Gearsystem binary/session is available in the execution environment. Do not report live original-SMS runtime evidence until it is actually captured.

### Immediate next technical work

1. Continue static ROM analysis of the C440h egg state handlers and all graphics output paths that could render the projection bar. Track writes to the SMS sprite SAT staging buffers (C300h/C360h) and any tile/VRAM update paths, but do not infer the bar is a sprite from appearance alone.
2. Use the second clip to identify repeatable phases (normal egg movement, fall onset, falling, impact, bar return). If frame-level coordinates can be extracted reliably despite the camera/TV perspective, calculate (d=Y_{bar}-Y_{egg}), its per-frame delta, and blink cadence. Do not report approximate pixel values without a reproducible coordinate calibration.
3. Once a candidate ROM routine or data path is identified, add narrowly scoped validator assertions only for facts proven from ROM bytes. Preserve the current 61-check baseline.
4. Keep the two deliverables separate: exact Penguin Land behavior contract, and any justified reusable SMS2MSX capability. No speculative generic “landing projection” feature.

## Framework-wide SMS static/dynamic investigation method — 2026-11-15

User clarified that Gearsystem is to be the shared dynamic reference laboratory for **all SMS2MSX game ports**, not a Penguin Land-only tool. Static and dynamic reverse engineering must be interleaved in a closed loop:
1. Static analysis proposes routines, variables, dispatch paths and hypotheses.
2. A discriminating, deterministic input scenario is designed.
3. Gearsystem executes it with frame stepping, controller macros, memory/sprite/VDP inspection, breakpoints and traces.
4. Runtime observations are correlated back to ROM addresses and static control/data flow.
5. Static analysis is refined; the behavior contract is updated.
6. The scenario becomes a repeatable regression test and is replayed against the MSX2 port.

Gearsystem is the preferred reference SMS execution/debugging environment for the framework. Keep the integration game-independent; game-specific symbols, RAM maps, probes and scenario expectations live under each game module. Shared orchestration/capture/normalization tools may be promoted to root only when reuse is demonstrated. Record ROM hash, Gearsystem version, initial state, exact input macro/frame timing, instrumentation and outputs for every dynamic result. Do not substitute openMSX for SMS execution. Gearsystem execution remains blocked until an instance is installed and connected to the assistant's tool environment.

Normative method is documented in `docs/FRAMEWORK_ARCHITECTURE.md`, section "Static and dynamic reverse engineering — framework-wide method".

## Gearsystem boot-flow and visual-analysis clarification — 2026-11-15

The user clarified a mandatory scenario-design rule: **each SMS game has its own startup path before player-controlled gameplay begins.** Loading/resetting a ROM does not imply gameplay readiness. A title may require Start, menu navigation, New Game selection, level/difficulty selection and confirmation; the exact flow is game-specific.

Required architecture:
- Shared harness: generic frame stepping, controller macros, screenshots/video, internal inspection, phase timeout and evidence logging.
- Per-game module: boot/menu state machine, button sequence, screen/state predicates, gameplay-ready detection and title-specific timing.
- Model startup as observe → classify → act → observe. Do not use blind fixed input sequences as the sole proof of transitions.
- Verify each transition before continuing. If uncertain or timed out, stop and preserve the last screenshot/state instead of issuing arbitrary inputs.
- Record actions and observations against emulated frame numbers.

Visual analysis is supported: Gearsystem's MCP `get_screenshot` returns PNG image content, and its MCP documentation lists AVI video recording. A vision-capable assistant can inspect returned screenshot images; preserve original PNG/video artifacts and metadata rather than reducing them to text. Screenshot interpretation must carry a confidence level and should be correlated with memory, CPU, sprites or VDP observations where possible. A button command being accepted is not evidence that the game changed screens or entered gameplay.

Recommended generic phases: reset → boot → title/attract → menu_navigation → new_game_setup → gameplay_ready → gameplay. Each game may omit or extend phases. Keep all menu semantics and screen predicates in that game's module.

Before claiming this workflow is operational, validate that the actual Gearsystem MCP screenshot image payload can be retrieved, saved and presented to the assistant in the chosen execution environment, then run at least one complete game-specific boot sequence through gameplay-ready.



## Gearsystem execution policy — GitHub Actions only (2026-11-15)

The user explicitly selected GitHub Actions as the Gearsystem execution environment to avoid dependence on per-session local process/MCP availability.

- Canonical workflow: `.github/workflows/gearsystem-mcp-lab.yml`.
- MCP harness: `tools/gearsystem-mcp-smoke.py`.
- Session bootstrap and operating model: `docs/research/GEARSYSTEM_MCP_SESSION_BOOTSTRAP_2026-11-15.md`.
- Local VS Code MCP config and local setup script were removed; do not reintroduce them as the primary path.
- Gearsystem is launched inside the CI job and controlled over its embedded stdio MCP interface. The job must run the experiment and upload evidence; do not try to expose an ephemeral runner as a permanent remote MCP service.
- First smoke stage checks MCP initialize, tools/list, synchronous frame step and screenshot PNG extraction without loading a ROM.
- Next: inspect the first workflow run, fix any MCP protocol issues, verify the PNG artifact, then implement a generic scenario runner and authorized homebrew ROM gameplay smoke test.

Remember the project hierarchy: Penguin Land MSX2 port is the primary deliverable; reverse engineering is the engineering means; reusable SMS2MSX engine/framework is the long-term capitalized result; Gearsystem/Actions is supporting infrastructure only.


## Gearsystem Actions bootstrap — live CI checkpoint 2026-11-15

User explicitly redirected the implementation: use GitHub Actions for Gearsystem, not local per-session MCP deployment. All emulator execution should occur in Actions. The runner launches the Gearsystem stdio MCP server as a child process; the harness executes a complete batch scenario and uploads evidence. The runner is ephemeral, so do not attempt to expose it as a persistent remote MCP endpoint. Continuity is via checked-in scenario definitions plus artifacts.

New files:
- .github/workflows/gearsystem-mcp-lab.yml — manual and push-triggered Gearsystem MCP lab.
- tools/gearsystem-mcp-smoke.py — initializes MCP, lists tools, performs one synchronous frame step, calls screenshot, extracts PNG and writes report.
- docs/research/GEARSYSTEM_MCP_SESSION_BOOTSTRAP_2026-11-15.md — Actions-only operating model and next steps.

Local MCP config and local setup script were removed after the user clarified Actions-only preference.

Live CI findings:
- Runs 43745868027, 43745908023, 43745954201 failed at the Gearsystem installation step; no MCP test ran.
- Exact cause from run 43745954201 logs: download succeeded and SHA-256 matched, but installer printed Gearsystem executable not found in archive.
- Installer environment/install-gearsystem.sh now searches by case-insensitive filename instead of relying on ZIP executable mode bits and then chmods the copied binary.
- Corrected run 43746005341 was queued at last check. Poll it, inspect job logs and artifact, and fix any subsequent protocol/screenshot issue. Do not claim success until the run completes and a valid PNG is in the artifact.

The project objective hierarchy is explicit: Penguin Land MSX2 port first; reverse engineering as the means; reusable SMS2MSX porting engine/framework as the longer-term result; Gearsystem CI is only enabling infrastructure.


## SDL3 prerequisite discovered in Gearsystem Actions (2026-11-15)

The Gearsystem binary now extracts correctly, but the first run after the ZIP discovery fix failed at runtime with: libSDL3.so.0: cannot open shared object file. Gearsystem 3.9.25 dynamically links SDL3. Ubuntu 24.04 (Noble) does not ship libsdl3-0 in its standard package set; Gearsystem upstream itself builds SDL3 from source on Ubuntu 24.04.

Added:
- environment/install-sdl3.sh — builds SDL3 3.4.20.
- SDL source tag release-3.4.20 pinned to commit f00dc919ca35b9756316e86c4777392de442f9b2.
- .github/actions/setup-gearsystem/action.yml — common composite setup: SDL3 build dependencies, SDL3 cache/build, LD_LIBRARY_PATH, Gearsystem cache/install/version check.
- All Gearsystem-enabled workflows now use the shared action.

The first run using the composite setup was 43746135615 (commit e4de09e); it was still building the runtime at the last poll. Subsequent run 43746217017 was queued; later run(s) include the SDL3 commit pin and harness stderr/error handling. Poll latest Gearsystem MCP Lab run and inspect actual logs/artifacts. Do not claim successful MCP handshake or PNG delivery until observed.


## Latest Gearsystem Actions proof — 2026-11-15

Verified run 43746135615:
- SDL3 3.4.20 built successfully on Ubuntu 24.04.
- Gearsystem 3.9.25 launched and --version passed.
- MCP initialize and tools/list passed; 77 tools advertised.
- The test then failed because no ROM was loaded; both debug_step_frame and get_screenshot returned MCP isError with "No media loaded". This is a test-sequence defect, not an MCP transport failure.

Artifact 14174825654 was downloaded and inspected. screenshot-response.json confirmed the No media loaded error; no PNG was produced.

To fix the test, added tests/gearsystem/generate_smoke_rom.py, which creates an original 32 KiB SMS test ROM (Z80 loop reads controller port $DC and stores at RAM $C000). The smoke harness now loads it, resets, steps frames, sends a deterministic player macro, then requests and decodes the screenshot. ROM SHA-256 is checked before load.

Current latest run at the time of this handoff: 43746455565 (commit 61b83647), still provisioning SDL3/Gearsystem; its next steps will exercise the synthetic-ROM scenario. The shared composite action now has save-always cache settings for SDL3 and Gearsystem so the cache persists even if a later smoke assertion fails. Poll this run, inspect logs and artifact, and fix the next concrete issue.


### Last harness correction — 2026-11-15

Gearsystem MCP's load_media schema requires an absolute ROM path. The smoke harness now resolves its artifact/output directory to an absolute path before generating and loading the synthetic ROM. This correction is in commit fbff16e925fb115684bf87983377cae6c3077e64. The Gearsystem Lab path filter no longer runs for documentation-only changes (commit 5019a96b69f489b4ba68e2d70952a0d2df153cc3).

At the latest poll:
- Run 43746455565 (older harness revision, commit 61b83647) was still provisioning SDL3/Gearsystem; it does not include the absolute-path correction.
- Run 43746641197 (latest harness + workflow revision, commit 5019a96) was queued.
- The latest run must be allowed to complete, then inspect MCP logs and artifact. The full synthetic-ROM MCP path is not yet verified.


## Handoff — emulator ROM injection and visual evidence — 2026-11-15

- Located the Library archive `Penguin Land (USA_ Europe).zip`, materialized it for analysis and extracted `Penguin Land (USA, Europe).sms` (131072 bytes). Verified SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; Sega header `TMR SEGA` at 0x7FF0. Do not commit the commercial ROM or include it in workflow artifacts.
- Gearsystem MCP Lab now supports the authorized ROM through two GitHub repository secrets: `PENGUINLAND_ROM_GZ_B64_1` and `PENGUINLAND_ROM_GZ_B64_2`. The workflow concatenates/decompresses them to runner-temp, verifies the pinned SHA-256, exports `GEARSYSTEM_TEST_ROM`, runs the MCP harness, then deletes the temporary ROM. Without both secrets, the synthetic redistributable smoke ROM remains the fallback.
- The MCP harness loads the provided absolute ROM path when configured, otherwise the synthetic ROM. It records screenshots after reset, after 180 emulated frames and after the exploratory controller macro. This is not yet a game-specific boot-flow state machine and must not be reported as a gameplay test.
- To configure the two secrets, extract the SMS file from the Library archive locally, gzip it deterministically, base64 encode without line wrapping, split the output into 38234-character chunks, and add the first two chunks as the two named repository secrets in GitHub Settings → Secrets and variables → Actions. Example pipeline: `unzip -p 'Penguin Land (USA_ Europe).zip' 'Penguin Land (USA, Europe).sms' | gzip -n -9 | base64 -w0 | fold -w 38234`. The two output lines are secret values; do not paste them into chat, commits, issues or logs. Both are below GitHub's 48 KiB per-secret limit.
- openMSX generic-profile boot and Penguin Land scroll benchmark TCL scripts request raw PNG screenshots under `build/screenshots/`; `.github/workflows/openmsx-diagnostics.yml` now includes that directory in both generic-profile and Sony artifact uploads.
- The Library ROM itself was verified in the working container; GitHub Actions execution with the secret is not yet verified. Do not claim real-ROM MCP load or PNG artifact success until the next Actions run is inspected.


### Secret chunking correction

The gzip/base64 payload is 76,468 characters for the verified Library ROM. Split it into exactly two chunks of 38,234 characters each (not 38,000): `base64 -w0 | fold -w 38234`. Both chunks fit below GitHub's 48 KiB secret limit and are concatenated by the workflow before decoding. Verified locally by round-trip SHA-256 and 131072-byte size.

## Final implementation state for this handoff

- Updated `.github/workflows/gearsystem-mcp-lab.yml`, `tools/gearsystem-mcp-smoke.py`, `.github/workflows/openmsx-diagnostics.yml`, `tools/run-msx2-reference-profile.sh`, both Penguin Land scroll benchmark capture TCL scripts, and `docs/GEARSYSTEM_INTEGRATION.md`.
- Gearsystem workflow path filters include the changed harness/workflow, so a push to main triggers the updated smoke job. The real-ROM path remains optional until both repository secrets are configured; otherwise the synthetic ROM is used.
- openMSX artifacts now include `build/screenshots/` for both diagnostic jobs.
- These changes have been committed to main, but the resulting Actions run and PNG artifacts have not yet been inspected. The next session must check actual run logs/artifacts before marking ROM injection or PNG capture as validated.

## Gearsystem multi-game ROM staging — implementation checkpoint (2026-11-15)

The first migration away from Penguin Land-specific ROM secrets has been committed to `main`.

### Implemented

- Added `tests/gearsystem/rom_manifest.json` as the central ROM registry.
  - `synthetic`: original redistributable 32 KiB fixture generated by the versioned test script.
  - `penguinland`: USA/Europe ROM metadata (131072 bytes; SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`), configured as a private Release asset.
- Added `tools/stage_gearsystem_rom.py`.
  - Stages a selected registry entry into the ephemeral runner.
  - Generates the synthetic fixture or downloads a registered private Release asset using `GH_TOKEN`.
  - Verifies exact size and SHA-256 and writes a metadata sidecar.
  - Does not place the copyrighted ROM in the repository or Actions artifacts.
- Updated `.github/workflows/gearsystem-mcp-lab.yml`.
  - Manual `workflow_dispatch` now accepts `game_id` (`synthetic` or `penguinland`).
  - The push-triggered default remains the synthetic fixture.
  - The shared Gearsystem MCP runtime setup is unchanged.
- Removed the Penguin Land SHA-256 and game identity assumptions from `tools/gearsystem-mcp-smoke.py`.
  - The harness consumes the staged ROM and metadata.
  - The exploratory controller macro runs only against the synthetic fixture. Real games are not sent arbitrary Start/directional input; they require a game-specific scenario.
- Updated `docs/GEARSYSTEM_INTEGRATION.md` with the multi-game registry and private Release contract.

### Private Release asset still required

Create a private repository Release tagged `sms-roms` and upload the authorized ROM as `penguinland-us-europe.sms`. The registry currently marks this asset as `asset_pending`; selecting `game_id=penguinland` will fail clearly until the asset is published. The expected byte size and SHA-256 are recorded in the manifest. Do not restore the old Base64 Actions secrets.

### Validation status — do not overstate

The code and workflow changes are committed, but no post-migration Gearsystem Actions run has yet been inspected at this checkpoint. The next session must:
1. Inspect the Actions run triggered by these commits; confirm the workflow parses and the staging step succeeds for `synthetic`.
2. Inspect the MCP job logs and artifact: Gearsystem version, MCP initialize/tools/list, synthetic ROM load, reset, 180-frame step, controller macro, screenshot PNG extraction and report.
3. Correct any runtime/schema issues from actual logs; do not infer success from workflow YAML or a successful installer step.
4. After the synthetic path passes, publish the authorized ROM asset to the private `sms-roms` Release and run `game_id=penguinland`. Verify only the intended metadata/evidence is uploaded and the ROM is removed from the runner.
5. Remove the obsolete `PENGUINLAND_ROM_GZ_B64_1` and `PENGUINLAND_ROM_GZ_B64_2` repository secrets after the Release path has been validated.

### Scenario Engine contract to preserve

The current MCP smoke harness is not yet the reusable gameplay Scenario Engine. Its next evolution must separate:
- Shared MCP transport/process lifecycle, frame stepping, controller macro scheduling, observations and evidence collection.
- Per-game profiles: boot phases, button semantics, symbols, RAM maps, predicates, breakpoints and scenario definitions.

Normative transition loop: `observe → classify → act → observe → verify`. An input action alone never proves a state transition. Capture before/after screenshots and relevant memory/CPU/VDP observations; advance in small emulated-frame increments; verify the target predicate and stability window. A timeout means `not_confirmed`/inconclusive, not automatically that the game failed to transition. Preserve the exact inputs, frame numbers and evidence. Never put Penguin Land addresses or menu assumptions in the shared Core.

Gearsystem remains the common SMS runtime for every game in SMS2MSX. Static and dynamic analysis must continue as an interleaved loop. openMSX remains the separate MSX2/V9938 target emulator.


## Penguin Land MSX2 porting guide review — 2026-11-15

The user-provided `penguin_land_sms_to_msx2_porting_guide.md` (666 lines) was reviewed in detail. The full technical audit is committed at `docs/research/PENGUIN_LAND_PORTING_GUIDE_REVIEW_2026-11-15.md`.

Conclusion: useful as a subsystem checklist and as a proposal for a Graphic 3 / SCREEN 4 tile renderer, but not an executable or verified guide. Two embedded Python programs fail compilation; the ROM setup script compiles but fails at runtime due to argument-path and checksum handling. The guide has no actual ROM asset offsets, playable build, or regression scenarios. It contributes little novel architecture beyond what SMS2MSX already has.

Important findings:
- The guide selects Graphic 3 / BASIC SCREEN 4, whereas the current backend is Graphic 4 / BASIC SCREEN 5 with HMMM and CPU-stream. Keep SCREEN 5 primary; only prototype G3 if real asset statistics and benchmarks justify it.
- V9938 initialization errors: R#0=$04 does not select G3 (M3 is R#0 bit 1); R#8=$0A sets SPD=1 and disables sprites; R#1 bit 5 IE0 is line-interrupt enable, not VBlank IE0.
- The VRAM address helper hardwires R#14=0 and cannot address the full 128 KiB.
- The graphics and sprite converters are syntactically/semantically incomplete, omit tilemap handling and report no meaningful fidelity metrics.
- SMS mapper/page-0/vector/RAM mirror constraints, ASCII16 bank-switch safety, and mapper-specific SRAM need an explicit game memory contract.
- SN76489-to-AY audio path is a stub; MSX-MUSIC/YM2413 is optional and must be detected.
- H.TIMI handling must preserve A and account for the existing five-byte hook; pause NMI semantics need inspection.
- Mode 2 has 32 active sprites (8 per line), versus 64 SMS entries; overlay expansion needs a budget.

Recommended next work: finish the shared Gearsystem harness's memory/input verification; publish the private Penguin Land Release asset when available; then use Gearsystem traces to build the game memory/banking contract and extract actual assets. Use the guide as a checklist, not as code to integrate.


## Gearsystem controller-to-RAM verification — 2026-11-15

The strengthened Gearsystem harness passed on run `43754177930` (commit `65d7ba7b`). It now verifies player input effects, not just MCP command acceptance:

- The synthetic ROM polls SMS port `$DC` and stores its latest value at `$C000`.
- Gearsystem `list_memory_areas` is used to discover the RAM area; the harness reads offset `0000`, corresponding to `$C000` for this fixture.
- Player 1 Right held for 5 frames: input state reports `right`; trace reads `$F7`; RAM sample is `$F7`.
- Right released: RAM sample returns to `$FF`.
- Button 1 held for 5 frames: input state reports `1`; trace reads `$EF`; RAM sample is `$EF`.
- Button 1 released: RAM sample returns to `$FF`.
- Both held-state traces contain 100 reads with the expected active-low values. Assertions are part of the CI harness.
- Z80 status, VDP registers, memory area listing, traces and PNG capture are retained in the artifact.

This validates the full automation chain: frame-based macro → effective controller state → Z80 port read → WRAM mutation → MCP observation. It is the first confirmed input-to-memory test, using the synthetic fixture only.

The synthetic ROM does not initialize the VDP. The captured PNG proves screenshot transport and extraction, not meaningful visual output. Penguin Land still needs its private Release asset and game-specific boot/gameplay scenarios.

The generic workflow's `workflow_dispatch.game_id` is now a string rather than a fixed choice list; the manifest is the authority for accepted IDs. The Toolchain CI workflow also stages the synthetic fixture before calling the shared harness.


## Follow-up validation and openMSX profile issue — 2026-11-15

- Gearsystem MCP Lab run `43754177930` passed after adding explicit input-to-RAM assertions.
- Toolchain CI run `43754178109` passed, including SDL3/Gearsystem provisioning, synthetic ROM staging, MCP smoke, z88dk/openMSX version checks.
- The toolchain workflow now stages `synthetic` before invoking the shared MCP harness. The first attempt exposed a shell continuation escaping error; this was corrected and the subsequent run passed.
- Gearsystem dispatch `game_id` is now a string, validated by the manifest, rather than a hardcoded choice list. This allows new registered game IDs without editing the workflow input options.
- Synthetic test evidence proves the controller-to-RAM path: Right held gives `$F7` at SMS port `$DC` and WRAM `$C000`; released gives `$FF`; Button 1 held gives `$EF`; released gives `$FF`. `get_input_state` and `get_trace_log` corroborate the observations. The smoke test asserts these values.
- The synthetic fixture does not initialize the VDP; its PNG is a valid transport/extraction test only, not a visual rendering test.

### Generic openMSX reference-profile boot failure

A separate openMSX Diagnostics run `43754058685` failed in `tools/run-msx2-reference-profile.sh` after 20 seconds. Its log shows C-BIOS ROM hashes verified, then the delayed Tcl command failed with:
`invalid command name "screenshot -raw build/screenshots/msx2-reference-boot.png; exit"`.
The issue is the combined screenshot+exit script passed as one delayed command, not a V9938/ROM boot assertion. The script has been changed to schedule screenshot and exit as two separate delayed commands and sets `SDL_AUDIODRIVER=dummy`. This fix is committed in `338528f177e46c259be94f9df8dd78f33859b17a`, but must be validated by the next ROM Build → openMSX Diagnostics run. Do not claim generic profile boot passes until that run is inspected.

Additional guide finding: its palette converter processes 32 SMS CRAM entries and emits 64 bytes, but V9938 has only 16 palette registers and the supplied loader writes 32 bytes. The guide does not specify how the SMS background/sprite palettes (32 colours total) are merged, quantized or swapped into the V9938's 16 colours. See the guide audit for details.

 
## Final validation update — 2026-11-15

Run [`43754496509`](https://github.com/erebos007/sms2msx-/actions/runs/43754496509) completed with success for both diagnostic jobs:
- Generic MSX2 64 KiB RAM / 128 KiB VRAM: boot, SCREEN 5 HMMM and VRAM-bank regressions, page-3 RAM slot/stack test, vertical scrolling benchmark, CPU-stream scrolling benchmark, evidence publication.
- Sony HB-F1: BIOS setup, page-3 probe, vertical scrolling benchmark, CPU-stream scrolling benchmark, evidence publication.
- Artifacts: `sms2msx-openmsx-diagnostic-193` and `sms2msx-msx2-reference-profile-193`.

This closes the immediate regression caused by the boot-script fix. The next step should inspect the actual benchmark reports/artifacts for numerical results and compare the generic profile with HB-F1, rather than relying only on job success. Then resume Gearsystem MCP capability inventory and build the reusable Scenario Engine before starting game-specific Penguin Land scenarios.

The guide audit is durable at `docs/research/PENGUIN_LAND_PORTING_GUIDE_REVIEW_2026-11-15.md`; its key decisions are preserved above. No code from the guide should be integrated wholesale.


## Handoff — Gearsystem scenario runner and Penguin Land menu probe (2026-11-16)

### Continuity requirements — mandatory for every successor

This file, `docs/FRAMEWORK_ARCHITECTURE.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, and `docs/GEARSYSTEM_INTEGRATION.md` are durable project state, not optional background reading. At the start of a resumed session:

1. Read this handoff first, then the architecture, session state, project status and Gearsystem integration documents.
2. Inspect the current `main` head and relevant GitHub Actions runs, logs and artifacts. Treat repository state and retained evidence as authoritative; do not trust an old handoff status when newer commits/runs exist.
3. Continue from the exact next action below. Do not repeat completed static analysis or infrastructure work unless new evidence invalidates it.
4. Before ending a work session, update this handoff and the relevant status/integration documents with commits, run IDs, exact outcomes, artifacts, unresolved questions and next commands/actions.
5. Never describe a workflow PASS as proof of gameplay. Record separately: infrastructure/protocol pass, scenario execution pass, and game-behavior predicate pass.
6. Keep the static ↔ dynamic investigation loop mandatory: every significant hypothesis should have a discriminating Gearsystem scenario; every important dynamic observation should be correlated back to ROM/RAM/control flow and preserved as a regression scenario.

### Canonical test architecture

- Gearsystem 3.9.25 is the shared SMS runtime/debug laboratory for **all** SMS2MSX game ports.
- openMSX is the MSX2/V9938 target laboratory.
- GitHub Actions is the canonical Gearsystem execution environment; do not make the workflow depend on a developer-local emulator or a session-local MCP server.
- Shared runner/MCP transport/frame/input/capture/evidence mechanisms stay game-independent. Game boot flow, menu semantics, symbols, RAM maps and predicates stay under `games/<GameName>/`.
- Normative loop: `observe → classify → act → observe → verify`. Record exact ROM SHA-256, emulator version, initial/reset state, input sequence, frame numbers, instrumentation and raw evidence.
- A timeout or unclassified screen is inconclusive (`not_confirmed`), not proof that a game failed. Never send further blind inputs after an uncertain transition.

### Verified Gearsystem results

**Run #43 — real Penguin Land exploratory input probe**
- Run ID: `43782660974`; job ID: `133023153061`; commit: `feea225c17d4cad3c9d2ef3eb3fd34b5b2be8566`.
- Gearsystem 3.9.25 MCP scenario executed against the registered 131072-byte ROM; SHA-256 verified as `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Artifact `gearsystem-mcp-43782660974-1`, artifact ID `14189440289`, inspected locally.
- Visual comparison: before input, `GAME START` is selected; after a single Button 1 tap and 90-frame wait, the menu selection is `ROUND SELECT 01`. This is evidence that Button 1 changed menu state, **not** evidence that gameplay started.
- Post-input Z80 observation included PC `00D4`, IY `C400`; sprite Y coordinates changed from 133 to 165. Treat these as observations only, not a gameplay-state classification.
- `get_trace_log` returned disabled/empty (count 0); do not claim input trace evidence for this real-ROM scenario.
- Scenario report status `passed` means MCP actions/captures completed; it contains no gameplay-ready assertion.

**Run #44 — cache migration**
- Run ID: `43782996491`; job ID: `133024230364`; commit: `7d06f3a7d0c241a63283a89b9b07b87430e7b6a5`.
- PASS. SDL3 and Gearsystem caches both restored successfully.
- No `save-always` warning remains. Node.js 20 deprecation warning and Node dependency warnings (`punycode`, `url.parse`) remain; these are separate maintenance items.

### New scenario runner and isolated input map probe

- `tools/gearsystem-mcp-scenario.py` now supports a `reset` step (commit `bd35ddac4517260296b3d9b4e4d43adc7774af98`). This is a shared primitive, not Penguin Land logic.
- `games/PenguinLand/scenarios/title-start-probe.json` was changed to scenario ID `penguinland-title-input-map-probe`, version 2 (commit `bc043780c1150cef57bdd6689775640c6616488d`).
- It captures a baseline title screen and tests each of seven inputs (up, down, left, right, 1, 2, start) independently. Each probe performs reset, waits 180 frames for title boot, taps exactly one input, waits 3 frames, then captures. The scenario makes no gameplay assertions.
- The Gearsystem workflow originally filtered pushes only for shared tools and `tests/gearsystem/**`; a scenario-only edit under `games/**` would not trigger it. Fixed in commit `bd5a31a262d8c0a6d587b60e42d7456641d053db` by adding `games/**/scenarios/**` and `games/**/profile*` to the push path filters.
- The new input-map scenario has **not yet been validated by a completed CI run** at the time of this handoff. Inspect the run triggered by commit `bd5a31a...`, then download and visually inspect all eight captures and the JSON report.

### Immediate next actions

1. Find the Gearsystem MCP Lab run triggered by commit `bd5a31a262d8c0a6d587b60e42d7456641d053db`; inspect job steps and complete logs.
2. Confirm the runner executes all reset/boot/input/capture cycles and uploads baseline + seven distinct checkpoint PNGs. Inspect every image; correlate the menu selection/highlight after each input.
3. If reset does not restore a consistent title state, fix the reset/boot phase and rerun. Do not infer button semantics from an unverified capture.
4. Determine navigation versus confirmation semantics from the isolated matrix. Then create a separate game-specific menu state machine using observe/classify/act/observe/verify and explicit transition predicates.
5. Once gameplay-ready is established, build the first deterministic gameplay scenario. Capture visual state plus relevant Z80/RAM/VDP/sprite observations; enable and configure traces deliberately rather than calling an empty trace log.
6. Update this handoff and `docs/GEARSYSTEM_INTEGRATION.md` with actual run IDs, evidence and verified button semantics before moving on.

### Current limitations / avoid repeating mistakes

- The scenario runner currently has a simple sequential executor and supports `wait_frames`, `macro`, `capture`, `observe`, and now `reset`. It does **not** yet implement a general `classify` phase, predicate engine, branching, bounded state-machine transitions or automatic `not_confirmed` verdicts.
- The scenario's `version: 2` currently describes the game-specific input matrix; it does not imply that the runner implements a v2 state-machine engine.
- The runner's current `observe` step applies one argument map per observation block. Avoid assuming it supports per-tool argument schemas beyond what the code actually implements.
- Keep ROM private and ephemeral. Upload only the intended report, PNGs, traces and metadata; never upload the commercial ROM.
- Do not add Penguin Land-specific button/menu/RAM assumptions to shared runner or Core.

## Chimera / Gearsystem TAS capture — 2026-11-16

The user has successfully installed Chimera Nightly 2026-11-15 and the Gearsystem core, loaded Penguin Land (USA, Europe), and resolved the apparent read-only playback issue: **TAStudio's “Mode enregistrement” must be enabled** to accept live keyboard input while a project/movie is open. The controller mapping was already configured for keyboard arrows and X/Z; the failure was not the key mapping. Chimera's hotkeys continued to work while gameplay input was blocked.

First user capture received:
- Project: `penguin-land-usa-europe_START01.chimeraProject`
- Video: `Penguin Land (USA, Europe).mp4`
- Project contains `project.json` and `input.input`; no ROM payload is embedded. It pins Gearsystem core version/commit `fbd5a45f9737955bfceb209f56d8d33408698a18`, system SMS, BIOS disabled, and a cartridge file named `penguin-land-usa-europe.sms` by SHA-1 `8762239C339A084DFB8443CC38515301476BDE28`.
- Project archive SHA-256: `b8b3853efa04e4a172cb6e17f3fd62f1f54d79df53df31c79715f6d98d23ab92`.
- MP4 SHA-256: `56897e502b18d36302cd064b3b3ef58c2841ccd7beefcf81b97edaf725b4a087`.
- Video: 256×192, 59.9227 fps, 1496 frames, 24.965 s.
- TAS input file: 1497 rows. Three 12-frame pulses appear in one player-1 button field at input frames 686–697, 809–820, and 1165–1172 (last pulse 8 frames); confirm exact semantic button identity against Chimera's input-column ordering before using it as an authoritative Button 1/2 mapping.
- Visual checkpoints: title/menu visible by video frame 135; transition/status screen around frame 951; gameplay screen visible by frame 1223 and persists through frame 1495.
- This is an initial startup probe, not yet a complete behavioral validation. The attached MP4 and project have been inspected; the ROM itself is not embedded in the project.
- Detailed findings: `games/PenguinLand/research/CHIMERA_TAS_START01_2026-11-16.md`.

Next: decode `input.input` column semantics against Chimera's Gearsystem input declaration, then convert this TAS movie into a deterministic Gearsystem CI scenario. Keep the next captures short and isolated: movement/jump, digging, egg physics, enemy interaction, level completion.

## Handoff — Chimera input format decoded; converter next (2026-11-16)

- Chimera \`input.input\`: one row per zero-based movie frame. Axes are signed decimal fields terminated by commas; buttons are one-byte fields. \`.\` is released, any other byte pressed. Axes precede buttons. Mnemonics are display-only.
- Exact core package: \`ToolAssisted-run/chimera-core-gearsystem\` commit \`fbd5a45f9737955bfceb209f56d8d33408698a18\`; upstream Gearsystem submodule \`40b8eebab53007c976eb29755b1ef7925140c37f\`.
- START01 records P1 Button 1 at 686–697, 809–820, 1165–1172. Adapter maps Button 1 → \`Key_1\`/SMS bit \`0x10\`; Button 2 → \`Key_2\`/\`0x20\`.
- Project \`port1=pad\`, \`port2=pad\`: analog axes are present but device-inactive; preserve raw values, never reinterpret as movement.
- Input rows 0..1496 (1,497); MP4 frames 0..1495 (1,496). Same-index correlation is supported at the first two transitions; row 1496 is unmatched.
- Known conflict: prior notes assigned Round Select to Button 2; START01 records Button 1. Resolve with isolated A/B testing; don't rewrite the movie semantics.

Parser added: \`tools/chimera_input_inspect.py\`; tests: \`tests/test_chimera_input_inspect.py\` (4 passing). Run:
\`python3 -m unittest discover -s tests -p 'test_chimera_input_inspect.py' -v\`
\`python3 tools/chimera_input_inspect.py movie.chimeraProject --core-config path/to/waterbox.config --events-only\`

Next actions:
1. Extend this into a generic Chimera → Gearsystem Scenario Engine converter using the exact core schema; preserve all frames, concurrent inputs, axes and the terminal row.
2. Convert held intervals to press/wait/release with explicit frame counts.
3. Perform Button 1/Button 2 A/B on the pinned core.
4. Replay START01 in Gearsystem MCP Lab with authorized ROM input and record checkpoints.
5. Distinguish runner PASS, actual scenario execution and gameplay assertions.

The shared Gearsystem role for all SMS2MSX games, static ROM analysis and openMSX MSX2/V9938 validation remain unchanged. No CI change was required or made in this pass.

## Handoff — Chimera compiler implemented; CI replay is next (2026-11-16)

- Generic converter: \`tools/chimera_to_gearsystem.py\`.
- Tests: \`tests/test_chimera_to_gearsystem.py\`; run all Chimera tests with \`python3 -m unittest discover -s tests -p 'test_chimera*.py' -v\`.
- The compiler requires the exact matching core \`waterbox.config\`, emits a Gearsystem scenario plus an analog sidecar, and refuses active analog devices or console-level controls that \`controller_macro\` cannot encode.
- START01 compiled to \`games/PenguinLand/scenarios/start01-chimera-replay.json\`: 20 steps, 1,497 emulated frames, captures before/after each input interval and after the final frame.
- Manifest now registers this replay profile. The private ROM Release asset is present with the expected size/hash.
- Scenario runner statuses are now \`execution_completed\` / \`execution_failed\`; \`gameplay_validation\` is explicitly \`not_evaluated\`. Runner completion is not behavioral validation.
- Reset/frame-zero alignment remains to be confirmed from actual Gearsystem frame counter and screenshot comparison.

Next: inspect the Gearsystem MCP Lab run triggered by this commit; compare its seven PNG checkpoints with Chimera frames; verify frame alignment; then run isolated Button 1 and Button 2 probes and resolve the earlier control mapping discrepancy. Do not claim gameplay PASS from runner completion alone.

## Handoff — START01 replay completed in Gearsystem CI (2026-11-16)

- Commit \`7e7894905ce1d27c560008b620bfda86fdb6a19e\` contains the converter and registered START01 replay.
- CI run [43874542797](https://github.com/erebos007/sms2msx-/actions/runs/43874542797) succeeded end-to-end: Gearsystem 3.9.25, private ROM hash verified, MCP smoke, 20-step replay, seven screenshots, artifact upload and cleanup.
- Report: \`execution_completed\`, 1,497 frames, \`gameplay_validation=not_evaluated\`, no gameplay assertions.
- Visual review supports boundary N showing MP4 frame N-1: boundaries 686/698/809/821/1165/1173 match MP4 frames 685/697/808/820/1164/1172. Terminal boundary1497 has no video counterpart.
- Artifact ID \`14228544429\`. Screenshot hashes were missing due to a runner set/list bug; the follow-up fix uses set.add and records frame metadata.

Next: verify the next CI run's seven hashes; perform isolated Button 1/Button 2 A/B; inspect runtime state to establish first controllable gameplay frame; then capture separate movement/jump, digging, egg, enemy and completion probes. Do not claim gameplay PASS from runner completion.

## Handoff — START01 replay and artifact integrity verified (2026-11-16)

- Converter and START01 replay are committed; see \`tools/chimera_to_gearsystem.py\` and \`games/PenguinLand/scenarios/start01-chimera-replay.json\`.
- Final Gearsystem MCP Lab run [43875730113](https://github.com/erebos007/sms2msx-/actions/runs/43875730113) succeeded end-to-end.
- Artifact ID \`14229636683\`, \`gearsystem-mcp-43875730113-1\`: 1,497 frames, 20 steps, seven screenshots. All seven reported SHA-256 values match the downloaded PNGs. One duplicate hash is expected because frames at boundaries 698 and 809 show the same Round Select screen.
- Report: \`execution_completed\`, \`gameplay_validation=not_evaluated\`, no gameplay assertions.
- Frame-boundary mapping verified visually: 686→MP4 685, 698→697, 809→808, 821→820, 1165→1164, 1173→1172; terminal boundary1497 has no MP4 counterpart.

Next: run the isolated Button 1/Button 2 A/B probe in the Round Select state; then use internal Z80/RAM/VDP evidence to establish first controllable gameplay frame. After that, capture isolated movement/jump, digging, egg physics, enemy and level-completion movies. Keep infrastructure, scenario execution and gameplay validation as distinct verdicts.

## Handoff — multi-scenario Gearsystem CI

Penguin Land's manifest now declares two scenarios under \`scenario_profiles[]\`: the START01 Chimera replay and the isolated Round Select input matrix. The shared workflow iterates all registered scenario paths, validates that they remain under \`games/*/scenarios/*.json\`, and writes each run to its own artifact subdirectory. The singular \`scenario_profile\` remains a backward-compatible fallback.

Next: inspect the Gearsystem run triggered by the multi-profile workflow change. Review the Button 1 and Button 2 captures in \`round-select-input-probe\`, compare them with the Round Select baseline, and record only what the screenshots and internal observations establish. Then inspect Z80/RAM/VDP state to establish the first controllable gameplay frame.



## 2026-11-16 — Gearsystem scenario registry fix and Penguin Land asset inventory

- Fixed `tools/stage_gearsystem_rom.py` to propagate both the legacy singular `scenario_profile` and the current `scenario_profiles[]` list into staged ROM metadata. Commit: `b30e3b4526800228f19c6f367140fa7db50e90ef`.
- Root cause: the workflow loop already supported multiple scenario paths, but the staging script dropped the plural field. The earlier successful run `43876356247` therefore executed START01 only; its artifact contains no Round Select probe directory. Do not report the A/B probe as executed.
- A new push-triggered run after `b30e3b4` must be inspected. Confirm both `start01-chimera-replay` and `round-select-input-probe` artifact directories and reports. If it does not trigger, dispatch Gearsystem MCP Lab manually with `game_id=penguinland`.
- Added `games/PenguinLand/ASSET_INVENTORY.md`, a provenance-oriented inventory of the historic source-ROM extractions, CRAM tables/mutations, initial boot graphics, gameplay tiles, level data and current V9938 derivatives. Linked it from `games/PenguinLand/README.md`. Commits: `0340e4a` and `99a300d`.
- Historical Library checkpoint v11 manifest lists 165 files. It includes the source ROM, initial graphics extraction archives, game-tile extraction archive, level-data archive, CRAM inventories, decoded sheets and multiple V9938 prototypes. It is not assumed to be the latest checkpoint; recover and verify the newest checkpoint before migrating any binary.
- Established initial boot transfer map in `ASSET_INVENTORY.md`: bank 6 source 80DCh → VRAM 2000h (1560h bytes), bank 6 source 963Ch → VRAM 3800h (0600h bytes), bank 7 source A290h → VRAM 0000h (1800h bytes). Six 32-byte CRAM palette tables and dynamic CRAM paths are also recorded from the historical journal.
- Resolved layout distinction: the 2,880-byte compact source is tile-major; the 6,144-byte HMMM atlas is a 128-byte-stride SCREEN 5 scanline slab. Repacking/extracting the 90 tiles with that stride is byte-exact. The right half and six unused tile slots are zero-filled.
- Next asset work: recover the newest checkpoint binaries, verify them against manifests, reproduce the ROM→VRAM/CRAM extraction from the pinned ROM, then trace dynamic VRAM/CRAM writes and enumerate gameplay sprite/audio assets.
- No new asset extraction binary or extractor has been created in this pass. The inventory document is a map of existing evidence and gaps, not a completed extraction pipeline.

## Handoff update — 2026-11-16 late session

### Work completed in this continuation

- Re-read the current `main` branch state and verified the registry, ROM
  staging script, Gearsystem workflow and both Penguin Land scenario JSON files.
- Confirmed that `tests/gearsystem/rom_manifest.json` registers both
  `start01-chimera-replay.json` and `round-select-input-probe.json`.
- Confirmed that `tools/stage_gearsystem_rom.py` emits both
  `scenario_profile` and `scenario_profiles` into metadata.
- Confirmed that the workflow iterates over `scenario_profiles[]`, validates
  scenario paths and creates one artifact subdirectory per scenario.
- Added `games/PenguinLand/scenarios/README.md` describing the profiles and
  the evidence boundary (commit `a9d88c0fa4abbaa80b653d3cad873e1cbefe46f6`).

### Gearsystem: unresolved post-fix CI evidence

Do not mark multi-scenario CI as validated yet.

- The previously inspected run `43876356247` predates the staging fix and
  contained only START01.
- The staging fix is commit
  `b30e3b4526800228f19c6f367140fa7db50e90ef`.
- The scenario README push is covered by the workflow's `games/**` path
  filter, so it should cause a fresh Gearsystem MCP Lab run.
- The GitHub connector available to this session does not expose a
  push-triggered workflow-run listing action. Its PR-associated lookup returned
  no run records for the fix and follow-up commits; combined commit status
  also returned an empty status list. This does not establish success or
  failure.

**Next action:** inspect the Actions run triggered by commit
`a9d88c0fa4abbaa80b653d3cad873e1cbefe46f6`. Download its
`gearsystem-mcp-<run>-1` artifact and verify that it contains both:
- `gearsystem-scenario/start01-chimera-replay/report.json`
- `gearsystem-scenario/round-select-input-probe/report.json`

Then inspect all eight Round Select captures. Do not turn the observed image
differences into button semantics without correlating them with the ROM's
controller reads/state transitions. The two reports are exploratory and have
no gameplay assertions.

### Asset audit state

- `games/PenguinLand/ASSET_INVENTORY.md` is the canonical GitHub inventory
  created in this work session.
- The initial ROM-to-VRAM transfer table and palette mutation evidence are
  documented; unresolved CPU-address-to-physical-offset mappings remain
  unresolved.
- The 6,144-byte HMMM atlas and 2,880-byte compact CPU-stream pack are now byte-exact alternate layouts of the same 90 patterns; see `games/PenguinLand/assets/level01_hmmm_atlas_layout_manifest.json`.
- The checkpoint v11 manifest and research journal v15 are historical
  evidence only. Recover the newer checkpoint (previously identified as v15)
  and latest journal (previously identified as v28) from the Library; verify
  file hashes before using them as current source of truth.
- No new binary extractor or ROM-derived asset was created in this continuation.

### Recommended next engineering sequence

1. Verify the post-fix Gearsystem Actions artifact and inspect Round Select
   captures.
2. Recover and hash-check the newest Library checkpoint and journal.
3. Keep the exact atlas/compact layout packer covered by unit tests; validate the archived HMMM test cartridge at runtime before treating its command setup as hardware/emulator PASS.
4. Build deterministic ROM-slice extraction with mapper-bank, CPU-window,
   physical-offset, length, command and SHA-256 provenance.
5. Trace Gearsystem VDP/CRAM uploads and correlate frame, mapper state,
   source ROM offset and destination.
6. Continue level-record, sprite-animation and PSG driver analysis only after
   locating the authoritative current journal and relevant source assets.

## Handoff update — 2026-11-16 initial ROM extraction

The latest Library inventory was checked directly. The authoritative research
journal available there is `SMS2MSX_PenguinLand_Research_Journal_v28_2026-11-13.md`
(151,326 bytes; 2,607 lines). The v15 checkpoint archive exists at
`/SMS2MSX/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` (31,062,358 bytes),
but raw-byte materialization is not authorized in the current Project context.
Do not confuse the v11 manifest with the latest journal/checkpoint.

The original ROM itself was materialized from
`/SMS2MSX/PenguinLand/Penguin Land (USA, Europe).sms` and verified:
131,072 bytes, SHA-256
`4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

### New reproducible extractor

- Source: `tools/extract/penguinland_initial_vdp.py`.
- Tests: `tests/test_penguinland_initial_vdp.py` (5 tests).
- Expected provenance/hashes:
  `games/PenguinLand/assets/initial_vdp_extraction_manifest.json`.
- The extractor validates source size/hash and distinguishes banked CPU
  windows 4000h–7FFFh and 8000h–BFFFh. Fixed bank-0 addresses are handled
  directly. This window distinction was corrected during the first validation.
- Local test suite: 5/5 PASS.
- Full extraction from the pinned ROM: PASS; all block sizes and expected
  name-table statistics match the journal v28.
- Generated partial VRAM SHA-256:
  `7409420efbe56ab219e50eecf2ac62074f14eb0d35c64aaaa29c30ffe38fd95d`.

The original ROM and extracted binary payloads are not committed. The partial
VRAM file is a reconstruction of only the traced blocks plus the SAT
terminator; unpopulated bytes are zero-filled placeholders.

### Next asset-audit steps

1. Materialize/recover the checkpoint v15 archive by another authorized path;
   current raw materialization was denied. Preserve its original hash before
   unpacking.
2. Compare the extracted initial patterns and name table against checkpoint
   v15 assets and the historical extraction archives; verify every manifest
   digest.
3. Recover the gameplay tile/level extraction archive and its exact scripts.
4. Resolve physical offsets for the remaining CRAM source tables using
   call-site mapper state; do not assume they reside in the current bank.
5. Build a Gearsystem trace scenario for all initial and subsequent VRAM/CRAM
   uploads, recording frame, mapper state, source CPU address, physical ROM
   offset and VDP destination.
6. Continue runtime validation of the HMMM test v2 cartridge and trace VDP uploads in Gearsystem; the static atlas layout mapping is already byte-exact.

### Initial VDP extraction CI gate

The Gearsystem MCP Lab workflow now runs the initial VDP extractor against
the staged, hash-verified private Penguin Land ROM and compares the output
against `games/PenguinLand/assets/initial_vdp_extraction_manifest.json`.
It retains only `ci-artifacts/gearsystem-mcp/initial-vdp-extraction/manifest.json`;
the ROM and extracted binary slices are not uploaded. The toolchain validation
also runs nine host-side tests: five initial-VDP extractor tests and four HMMM atlas packer tests.

This integration is committed but not yet CI-verified. Inspect the Actions run
triggered by the workflow change and confirm:
1. the extractor prints `PASS: extracted assets match the expected provenance manifest`;
2. the uploaded artifact contains `initial-vdp-extraction/manifest.json`;
3. the Gearsystem scenario artifact still contains both scenario report
   directories.

### CRAM table mapping update

The journal-v28 six-table inventory was checked against the ROM bytes. Five
source tables are now physically resolved and hashed:
- 0492h from CALL 05C8h at 031Eh, bank-0 fixed window;
- 1CB0h from call 1C83h, bank-0 fixed window;
- 1E6Eh from call 1E4Bh, bank-0 fixed window;
- 209Ah from call 2075h, bank-0 fixed window;
- 3B67h from call 3B52h, bank-0 fixed window.

All are 32-byte CRAM uploads beginning at index 0. The table at BCC0h remains
a separate 96-byte indexed triplet table that updates CRAM[0], CRAM[10] and
CRAM[16]. The sixth 32-byte source, 45E2h at call site 4573h, is mapped to physical
045E2h in bank 1. Gearsystem mapper traces now dynamically confirm that
the 4000h–7FFFh CPU window remains on 8 KiB segments 002/003 (Sega 16 KiB
bank 1) through the observed startup, Round Select, level-entry and idle
sequence. However, the exact call at 4573h and the upload of palette_45E2.bin
have not yet been observed. Do not describe the bank mapping itself as
unconfirmed; distinguish mapping confirmation from call/upload confirmation.

The extractor/manifest now record ten resolved blocks, six CRAM upload
sources, the BCC0h triplet table and the static mapping note for 45E2h. Re-run
the five initial-VDP tests, four atlas-packer tests and expected-manifest verification after any changes.

### HMMM atlas layout discrepancy resolved

Historical Library archives were materialized and compared. The 2,880-byte
compact pattern pack and 6,144-byte HMMM atlas contain the same 90 patterns:
extracting each tile from the atlas with 128-byte SCREEN 5 scanline stride
reproduces the compact pack byte-for-byte. The atlas is a 256×48-pixel slab,
16×6 tile slots on the left half, with 90 used patterns, six zero slots and
a zero-filled right half. The reverse packer is now in
`tools/extract/pack_level01_hmmm_atlas.py`.

Pinned layout/hash record:
`games/PenguinLand/assets/level01_hmmm_atlas_layout_manifest.json`.
The HMMM test v2 ROM embeds the same atlas at offset 188; palette and command
payload hashes also match its manifest. Its R#17 setup is corrected to 20h
(AII=0), but the archive README explicitly says the ROM was not runtime-tested.

Next:
1. Run `PenguinLand_MSX2_HMMM_atlas_test_v2.rom` in openMSX on Sony_HB-F1
   and a C-BIOS MSX2 profile; verify all 90 tiles render and inspect HMMM
   completion polling.
2. Keep the 5 initial-VDP tests and 4 atlas-packer tests in toolchain CI.
3. Do not treat static payload equivalence or a successful assembly as
   runtime V9938 validation.

### Pending CI evidence after this continuation

The changes under `tools/**`, `tests/**`, `games/**` and the Gearsystem
workflow should trigger both:
- **ROM Build**: verify `toolchain-validation.log` shows all nine host-side
  tests passing (five initial-VDP + four atlas-packer).
- **Gearsystem MCP Lab**: verify the pinned initial-VDP extraction manifest
  check passes and the artifact contains both START01 and Round Select scenario
  reports, each in its own directory.

Push-triggered Actions runs are now retrievable through the generic GitHub REST
workflow-runs endpoint. Use that endpoint when the specialized
`fetch_commit_workflow_runs` wrapper returns no runs; inspect run jobs and
artifacts before claiming PASS.

The 90 HMMM test v2 command records were independently decoded: source and
destination coordinates match the 16×6 pattern grid, NX=NY=8, R#45=00h and
R#46=D0h for every descriptor. Their table hash and embedded ROM payload
hash match the archive manifest. This is static validation only; next step
remains to run the 32 KiB test ROM in openMSX and inspect the rendered 90 tiles.

### CI runs now retrieved and verified

The earlier uncertainty about push-triggered workflow visibility is resolved:
generic GitHub REST listing via the GitHub connector works, even though the
specialized `fetch_commit_workflow_runs` wrapper only returns PR-triggered
runs.

For commit `7aa600b2`:
- ROM Build [43969833438](https://github.com/erebos007/sms2msx-/actions/runs/43969833438): SUCCESS. Five initial-VDP tests + four atlas packer tests + five HMMM-band tests all passed. Toolchain validation and ROM diagnostic builds passed.
- Gearsystem MCP Lab [43969833433](https://github.com/erebos007/sms2msx-/actions/runs/43969833433): SUCCESS. ROM SHA verified, initial VDP extraction manifest generated, START01 and Round Select scenario reports both present.

Artifact `gearsystem-mcp-43969833433-1` confirms START01 1,497 frames / 20 steps / 7 captures and Round Select 2,196 frames / 38 steps / 8 captures. Both reports explicitly remain `gameplay_validation=not_evaluated`, `assertions=[]`. Gearsystem run success is execution/infrastructure PASS only.

Round Select and gameplay findings have now been expanded by the confirmation and gameplay-control probes. Up advances 01→02; Down wraps 01→30; Left/Right and Start show no visible Round Select change. Button 1 and Button 2 both validate the selected round and both can start gameplay after the presentation sequence. The active gameplay mapping is Button 1 = jump and Button 2 = dig; this corrects the previous working note. See the latest scenario evidence and report IDs in `games/PenguinLand/scenarios/README.md`.

### openMSX runtime results now retrieved

[Diagnostics run #262](https://github.com/erebos007/sms2msx-/actions/runs/43970079267)
completed successfully on openMSX 22.0 for both Sony HB-F1 and generic
`C-BIOS_MSX2_64K` (64 KiB main RAM / 128 KiB VRAM).

Sony HB-F1:
- Page-3 slot detection PASS.
- HMMM 55-band real-asset ring benchmark PASS: 3,520 commands. 0.5 and
  1.0 px/frame sustainable with zero unloaded-band exposure and zero VBlank
  overrun. 1.25/1.5/2.0 px/frame correctly classified unsustainable; zero
  VBlank overrun.
- CPU-stream real-asset benchmark PASS: 2 px/frame for 334 frames and
  4 px/frame for 167 frames; zero VBlank deadline misses and zero pixel-byte
  mismatches.

Generic C-BIOS MSX2 profile independently passed boot, SCREEN 5 HMMM/VRAM
bank regressions, page-3 RAM slot probe and both scrolling benchmark suites.

Important scope: these are runtime tests of the benchmark ROMs in openMSX,
not execution of the separate HMMM atlas test v2 ROM. Do not generalize the
benchmark PASS into Penguin Land gameplay validation. Next: retrieve and
inspect the delayed Round Select confirmation probe artifact, then run the
standalone HMMM atlas test v2 ROM in the openMSX diagnostics workflow.


### Latest CI evidence and next work — 2026-11-16

Verified:
- ROM Build [43976743959](https://github.com/erebos007/sms2msx-/actions/runs/43976743959) SUCCESS. Nineteen unit tests passed: 5 HMMM-band, 5 initial-VDP, 4 atlas-packer and 5 Gearsystem trace-analyzer tests. The preceding failure [43975587232](https://github.com/erebos007/sms2msx-/actions/runs/43975587232) was a stale confidence-string assertion; fixed and rerun successfully.
- Gearsystem MCP Lab [43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057) SUCCESS, with all six separate scenario reports and artifacts. All are execution-only; no gameplay assertions yet.
- openMSX Diagnostics [43970079267](https://github.com/erebos007/sms2msx-/actions/runs/43970079267) SUCCESS on Sony HB-F1 and generic C-BIOS MSX2 (64 KiB main RAM / 128 KiB VRAM), including HMMM and CPU-stream scrolling benchmarks.

Dynamic palette findings:
- Four of six CRAM tables matched by exact SHA-256 in Gearsystem traces: 0492h, 1CB0h, 1E6Eh and 209Ah. 3B67h and 45E2h remain unobserved.
- Gearsystem mapper traces show 8 KiB segments 002/003 remain mapped in CPU window 4000h–7FFFh while the 8000h–BFFFh window changes. This confirms the runtime bank mapping for Sega 16 KiB bank 1 during observed startup/level entry, but the exact call at 4573h and upload of palette_45E2.bin remain unobserved.
- `tools/analyze_gearsystem_palette_trace.py` parses CRAM upload hashes and mapper windows; five unit tests are included in ROM Build. The Gearsystem workflow now runs this parser automatically after the palette trace scenario and writes `palette-trace-analysis.json`; inspect the first run after the analyzer step was added.

Next:
1. The direction probe has now run in Gearsystem [43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057): Left and Right both move Penguin, with a small post-release drift. The movement evidence remains visual; add cycle-exact position assertions only after confirming repeatability.
2. Use the palette trace probe to identify the remaining 3B67h and 45E2h uploads, and determine how/when the 4573h call is reached. Do not equate stable bank mapping with proof that this call executed.
3. Add explicit gameplay assertions only after movement, jump and dig predicates are stable.
4. Execute the standalone 32 KiB HMMM atlas test v2 ROM in openMSX on Sony HB-F1 and generic C-BIOS MSX2; inspect all 90 rendered tiles and HMMM completion polling.
5. Keep static asset provenance, Gearsystem dynamic traces, openMSX V9938 runtime and gameplay validation as separate evidence categories.


### Latest gameplay direction result

Run [43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057)
executed the six registered scenarios. The direction probe captures show:
- baseline Penguin center near x=136;
- after 30-frame Left hold, center near x=112; after 30-frame release, near x=106;
- after 30-frame Right hold, center near x=160; after 30-frame release, near x=167.

This indicates bidirectional movement and residual horizontal momentum. These are approximate sprite-center measurements from screenshots; do not yet encode exact values as gameplay assertions.


---

## HANDOFF UPDATE — 2026-11-17 00:15 CET

This section supersedes older "pending CI" statements above where they
conflict. Read this section first when resuming.

### Repository state and latest commits

Repository: `erebos007/sms2msx-`, branch `main`.

Latest known commit at handoff: `6356e551ab` (created 2026-11-16
23:15:47 UTC). It registers version-2 Gearsystem scenarios with explicit
sprite-list observations and follows the CI path-filter adjustments.

Recent relevant commits:
- `d0d5735d7bcf4c16b00bf0f91d2013794f2d6a69`: consolidated Gearsystem
  findings and updated project/scenario documentation.
- `ca3b8e037e248313a4e3aa22577fc9fde5d698aa`: narrowed emulator/build
  workflow path filters to executable/data inputs rather than all game files.
- `51c9c94f74ea467d11a12899c60b2cf784bbd55c`: scenario v2 changes adding
  `list_sprites` observations at gameplay-control and direction-probe
  boundaries. These should allow exact sprite/OAM coordinate inspection
  rather than estimating centers from screenshots.
- `6356e551ab`: latest observed HEAD when this handoff was written; workflow
  runs for this commit are still pending/in progress (see below).

### Latest Actions status — do not claim these are green yet

Latest workflow listing showed:
- ROM Build run [43977731125](https://github.com/erebos007/sms2msx-/actions/runs/43977731125): `in_progress`, commit `6356e551ab`.
- Toolchain CI run [43977730955](https://github.com/erebos007/sms2msx-/actions/runs/43977730955): `in_progress`, commit `6356e551ab`.
- Gearsystem MCP Lab run [43977730961](https://github.com/erebos007/sms2msx-/actions/runs/43977730961): `pending`, commit `6356e551ab`.
- openMSX Diagnostics run [43977748486](https://github.com/erebos007/sms2msx-/actions/runs/43977748486): `queued`, commit `6356e551ab`.
- openMSX Diagnostics [43977665422](https://github.com/erebos007/sms2msx-/actions/runs/43977665422), commit `51c9c94f74`: `in_progress`.
- Gearsystem MCP Lab [43977483739](https://github.com/erebos007/sms2msx-/actions/runs/43977483739), commit `51c9c94f74`: `in_progress`.
- ROM Build [43977483803](https://github.com/erebos007/sms2msx-/actions/runs/43977483803), commit `51c9c94f74`: SUCCESS.
- Earlier runs were cancelled as newer commits arrived. Cancellation is expected from rapid pushes/concurrency; it is not a test failure. Inspect the newest completed run for each workflow and its artifacts before making claims.

The Gearsystem post-scenario trace analyzer was added to
`.github/workflows/gearsystem-mcp-lab.yml`. The first run using this step
must be inspected to verify that `palette-trace-analysis.json` is actually
present and correctly populated. A workflow green status alone does not prove
the post-analysis file exists.

### Confirmed dynamic findings — current evidence level

**Scenario execution infrastructure**
- Gearsystem MCP Lab [43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057)
  completed successfully with six scenario directories in artifact
  `gearsystem-mcp-43976353057-1`.
- All six reports say `execution_completed`,
  `gameplay_validation=not_evaluated`, and `assertions=[]`.
- This is infrastructure/scenario execution PASS, not gameplay PASS.

**Round Select**
- Up advances 01→02.
- Down wraps 01→30.
- Left/Right and Start show no visible Round Select selection change.
- Button 1 and Button 2 both confirm Round 01 and can start the level after
  the presentation interval.
- The 30-frame gameplay-entry captures for third Button 1 and third Button 2
  are pixel-identical.

**Active gameplay controls**
- Button 1 = jump.
- Button 2 = dig.
- This corrects the earlier working note that had these assignments reversed.
- Left and Right both move Penguin in the expected direction.
- Previous screenshot-only estimates: baseline center x≈136; after 30-frame
  Left hold x≈112 and after release x≈106; after 30-frame Right hold x≈160
  and after release x≈167. This suggests horizontal momentum/coasting, but
  these are approximate visual measurements, not exact OAM assertions.
- Scenario v2 now calls `list_sprites` at baseline and after each action.
  Inspect the new artifact before using the approximate pixel estimates.

**CRAM and mapper**
- Four of six 32-byte CRAM tables match extracted source data by SHA-256:
  0492h (observed twice), 1CB0h, 1E6Eh and 209Ah.
- 3B67h and 45E2h uploads remain unobserved.
- Gearsystem mapper traces show 8 KiB segments 002/003 in CPU window
  4000h–7FFFh remain constant while mapper writes to FFFFh alter the
  8000h–BFFFh window. This confirms bank-1 mapping during the observed
  execution interval.
- It does NOT prove that the exact call at 4573h executed or that
  palette_45E2.bin was uploaded.
- Trace run [43974637675](https://github.com/erebos007/sms2msx-/actions/runs/43974637675)
  is the source evidence. Analyzer:
  `tools/analyze_gearsystem_palette_trace.py`.

### Next actions — recommended order

1. Poll runs 43977731125, 43977730955, 43977730961 and 43977748486.
   Inspect run jobs, artifacts and logs. Prefer the latest non-cancelled run
   per workflow. Confirm that the Gearsystem artifact contains all six
   scenario directories and that the palette report contains
   `palette-trace-analysis.json`.
2. Inspect sprite-list observations from scenario v2:
   - `round-select-gameplay-controls-probe.json`
   - `gameplay-direction-probe.json`
   Compare sprite coordinates and state at baseline, after 4/30 frames,
   and after directional hold/release. Determine whether `list_sprites`
   exposes stable OAM positions or only a rendered-sprite summary.
3. If the sprite-list data is stable, create explicit gameplay assertions:
   - Button 1 changes Penguin vertical position/airborne state.
   - Button 2 changes the tile in front/under Penguin (dig event).
   - Left decreases x; Right increases x.
   - Direction release produces measured residual drift if repeatable.
   Avoid hard-coding screenshot pixels until sprite origin/coordinate
   conventions and frame timing are understood.
4. Inspect generated `palette-trace-analysis.json`; verify the four known
   CRAM matches and identify whether additional uploads occur in the
   extended-idle trace. Then design a targeted scenario for 3B67h and
   45E2h; do not assume the extended idle will naturally trigger them.
5. Keep exact 4573h call execution as a separate target. Use Gearsystem
   instruction trace/disassembly or a targeted breakpoint if supported;
   stable mapper mapping is not a substitute.
6. Run the standalone HMMM atlas test v2 ROM in openMSX (Sony HB-F1 and
   generic C-BIOS MSX2) and verify all 90 patterns render plus HMMM
   completion polling. Existing HMMM scrolling benchmarks do not validate
   this separate test ROM.
7. After verified progress, update `NEXT_SESSION.md`,
   `docs/PROJECT_STATUS.md`, `docs/GEARSYSTEM_INTEGRATION.md` and
   `games/PenguinLand/scenarios/README.md` consistently.

### CI path-filter note

The path filters were narrowed because broad `games/**` matching caused
documentation-only commits to trigger expensive ROM/emulator jobs and rapid
pushes cancelled earlier runs. The latest workflow definitions should be
inspected before changing them again. Ensure scenario JSON, relevant asset
JSON/bin/b64, runtime C/H/ASM/bin/json and tool/test changes still trigger
the required workflows. Do not assume a glob pattern behaves as intended
without checking the Actions run list after a representative change.


---

## HANDOFF UPDATE — 2026-11-17 01:50 CET

This update supersedes the earlier pending HMMM-v2 and Gearsystem-v2 call-site
notes where they conflict. Repository HEAD at the latest handoff revision:
`4f503af15137dfc376734602eb26850e735b2d13`, branch `main`.

### Actions state

- ROM Build #295, run [43990039136](https://github.com/erebos007/sms2msx-/actions/runs/43990039136): SUCCESS.
- Toolchain CI, run [43990039192](https://github.com/erebos007/sms2msx-/actions/runs/43990039192): SUCCESS.
  The gameplay sprite analyzer's three unit tests passed in ROM Build validation.
- Gearsystem MCP Lab, run [43990053156](https://github.com/erebos007/sms2msx-/actions/runs/43990053156): SUCCESS. The v3 asynchronous breakpoint probe did not reach 4573h during its 12-second Round 01 gameplay window; it ended paused at PC=00D8h after timeout.
- Gearsystem MCP Lab [43990771808](https://github.com/erebos007/sms2msx-/actions/runs/43990771808): SUCCESS. Artifact `gearsystem-mcp-43990771808-1` is available. The 4573h target was not reached during the 12-second Round 01 gameplay window; the known 00D8h control breakpoint was hit on the first poll.
- Gearsystem MCP Lab [43990784891](https://github.com/erebos007/sms2msx-/actions/runs/43990784891): SUCCESS. Artifact `gearsystem-mcp-43990784891-1` contains the dedicated call-site analysis output.
- Gearsystem MCP Lab [43991799130](https://github.com/erebos007/sms2msx-/actions/runs/43991799130): IN PROGRESS on commit `fd9e48e`, which adds optional controller press/release while the breakpoint polling loop is running.
- ROM Build [43991799127](https://github.com/erebos007/sms2msx-/actions/runs/43991799127): IN PROGRESS on the same runner change.
- `cancel-in-progress` has been restored to `false` in the Gearsystem workflow.

### Gearsystem evidence from run 43989412754

Artifact: `gearsystem-mcp-43989412754-1`.

- All seven registered scenarios completed and the artifact contains their reports.
- The post-scenario gameplay analyzer produced `gameplay-sprite-analysis.json` with overall status `partial`.
- Six assertions pass: stable eight-sprite player signature, Button 1 vertical response, Left/Right movement, and continued movement after releasing either direction.
- Button 2 terrain mutation remains `not_evaluated`; the current scenario records sprite observations but not the affected VRAM/name-table cell.
- The current CRAM trace window contains four complete transfers: one unmatched transfer, `palette_0492.bin`, `initial_cram.bin` (source 1E6Eh), and `palette_209A.bin`. This run did not observe 1CB0h, 3B67h or 45E2h. Earlier run 43974637675 independently matched 0492h, 1CB0h, 1E6Eh and 209Ah; these trace windows differ.

### 45E2h call-site probe correction

Do not treat either earlier experiment as proof that 4573h executed:

- The original frame-step probe installed a breakpoint but then used `debug_step_frame`; it did not establish a breakpoint hit.
- The v2 `debug_run_to_cursor` tool returned success, but the subsequent debugger status was `paused=false`, `at_breakpoint=false`, PC=053Ah. It did not prove that the CPU stopped at 4573h.

The registered scenario is now
`games/PenguinLand/scenarios/palette-45e2-callsite-breakpoint-probe-v4.json`.
Run 43990053156 proved that the breakpoint was installed and the asynchronous
polling ran, but the target was not hit during the tested Round 01 gameplay
window. The v4 scenario adds a second breakpoint at known VBlank-loop address
00D8h as a control. This should establish whether the breakpoint mechanism
itself is working while the 4573h target remains unobserved.

The palette analyzer prefers `post_step_observations` when present. Run
43990784891 produced:
- mapper probe: four complete transfers, three manifest matches
  (`initial_cram.bin`, `palette_0492.bin`, `palette_209A.bin`) plus one
  unmatched transfer; 126 mapper events; 8 KiB segments 002/003 stable;
- 4573h call-site probe: 1,000 trace lines, zero complete CRAM uploads and
  zero mapper events in that observation window.

The 45E2h asset remains unobserved. Do not claim execution unless a report
shows PC=4573h, HL=45E2h, a successful step-over and the matching 32-byte CRAM
hash.

### New static gate analysis for 45E2h

Research note:
`games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md`.

The call at 4573h is guarded by:
- `C10Eh != 0` (otherwise JP Z to 4594h);
- `C1B2h == 0` (otherwise JR NZ to 457Fh).

Before the upload, code sets `C1B2h=1` and `C1B3h=80h`. The 457Fh path
decrements C1B3h only when `C114h & 30h == 0`, and clears the latch/counter
when it reaches zero. The routine at 0181h initializes C10Eh=1, samples port
DDh under two writes to port 3Fh, and clears C10Eh only if both tests pass.

**Static facts:** these are the exact branch predicates and writes.
**Hypotheses:** C10Eh may be a hardware/port-detection gate; C1B2h/C1B3h behave
like a latch/countdown. Their gameplay semantics and runtime values are not
yet established. This could explain why 4573h was not hit in the Round 01
window, but it is not yet proven.

Next: use `list_memory_areas` to identify the Gearsystem CPU memory area, then
read C10Eh/C1B2h/C1B3h after reset, Round Select and level entry. Also keep the
4573h breakpoint active during continuous startup execution; frame-stepped
startup may pass the call before the continuous polling window begins. Do not
write these variables artificially.

### Gameplay assertion implementation

- Added `tools/analyze_gearsystem_gameplay.py`.
- Added `tests/gearsystem/test_gameplay_analysis.py` (3/3 unit tests PASS).
- Gearsystem workflow now publishes `gameplay-sprite-analysis.json`.
- Player sprite cluster: indices 0–7, patterns 4–11, 24×24 px.
- Button 1: bbox Y=57 → 51 at 4 and 30 frames.
- Left: X=124 → 102 after 30 held → 94 after 30 released.
- Right: X=124 → 145 after 30 held → 154 after 30 released.
- Button 2 still needs a terrain/VRAM mutation assertion. Next, add
  `list_memory_areas` observations to the gameplay-control scenario, identify
  the VRAM memory-area ID, then capture the relevant name-table/VRAM bytes
  before and after Button 2. Do not infer a dig PASS from sprite animation
  alone.

### HMMM atlas runtime validation — 2026-11-17

Report:
`games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`.

- HMMM test v2 was executed under Sony HB-F1 but did not complete: only 16
  HMMM commands were traced and display remained disabled.
- HMMM test v5 passed under openMSX 21.0 on both `C-BIOS_MSX2_64K` and
  `Sony_HB-F1`: 90/90 HMMM commands, C200h=0Ah, remaining count=0000h,
  R#1=40h and S#2 CE=0.
- Physical VRAM page 0 and page 1 readbacks (6,144 bytes each) match the
  source atlas byte-for-byte on both profiles:
  `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.
- The Sony run runtime-validates the alternative LDIRVM branch in this
  specific context: FCAFh=05h, FAFCh=04h, FAF6h=00h, R#14=02h; page-1
  readback matches the atlas. The FAF6h-nonzero path remains untested.
- Evidence bundle in Library:
  `/SMS2MSX/PenguinLand/Runtime/HMMM_atlas_runtime_validation_2026-11-17.zip`.
- This is openMSX 21.0 evidence, not physical hardware or openMSX 22.0 CI
  validation. The isolated atlas test does not validate the 55-band streaming
  scheduler.

### Next actions

1. Verify Gearsystem run 43991799130 and ROM Build 43991799127 after the
   runner's new controller press/release support.
2. Add a continuous-startup scenario using `continue_until_breakpoint` with
   `press_button` / `release_button_after_seconds` so the 4573h breakpoint
   remains active while navigating boot, Round Select and level entry. Do not
   use frame-stepped startup for this probe.
3. Add `list_memory_areas`, identify the CPU `rom_ram` area ID, then read
   C10Eh/C1B2h/C1B3h after reset, Round Select and level entry.
4. Identify the entry/caller/dispatch path for the routine at 454Ah and the
   condition that makes C10Eh nonzero.
5. Add VRAM/name-table evidence for Button 2 terrain mutation.
6. Keep the full 55-band runtime/scrolling validation separate from the
   isolated HMMM atlas PASS.


---

## HANDOFF UPDATE — 2026-11-17 (Gearsystem runner #303)

Repository HEAD before this handoff update: `ea2752228c969f684fbf7bae4cd930c50d76b992`, branch `main`.

### Verified latest CI state

- Gearsystem MCP Lab [#43991799130](https://github.com/erebos007/sms2msx-/actions/runs/43991799130): **SUCCESS**, commit `fd9e48eb9f60c5b4bbbbc7a99e94079962050c37`, artifact `gearsystem-mcp-43991799130-1`.
- ROM Build [#43991799127](https://github.com/erebos007/sms2msx-/actions/runs/43991799127): **SUCCESS**, same commit, artifact `sms2msx-rom-build-303`.
- Gameplay sprite analysis remains **partial**: six assertions PASS; Button 2 terrain mutation remains `not_evaluated`.
- The v4 45E2h probe remains negative: 4573h not reached after 118 polls; the known 00D8h control breakpoint was reached on poll 1. Call-site analysis: 1,000 trace lines, zero complete CRAM uploads and zero mapper events.
- The runner now supports controller press/release during asynchronous breakpoint polling, but the scenario has not yet been converted to continuous-startup input. Do not describe the call-site investigation as complete.

### Static gate analysis

See `games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md`.

Static predicates around 4573h:
- `C10Eh != 0` is required to pass the first gate (otherwise JP Z to 4594h).
- `C1B2h == 0` is required to pass the second gate (otherwise JR NZ to 457Fh).
- The upload path sets `C1B2h=1` and `C1B3h=80h`.
- The 457Fh path decrements C1B3h only when `C114h & 30h == 0`, clearing latch/counter at zero.
- Routine 0181h initializes C10Eh=1, samples port DDh under two writes to port 3Fh, and clears C10Eh only if both tests pass.

These are static code facts. The meaning of C10Eh and gameplay semantics of C1B2h/C1B3h remain hypotheses. Do not patch RAM to force the call. Read the variables at runtime.

### Immediate next steps

1. Inspect the new runner API for controller press/release during `continue_until_breakpoint`.
2. Build a continuous-startup scenario: install breakpoint 4573h before reset, continue execution while driving boot → Round Select → Round 01 using timed controller press/release, and poll asynchronously throughout. Do not frame-step startup for this experiment.
3. Add `list_memory_areas`; identify the CPU `rom_ram` area and read C10Eh, C1B2h, C1B3h after reset, Round Select and level entry.
4. Use runtime values to discriminate the static gate hypotheses; preserve read-only observations.
5. Add a terrain/name-table/VRAM before/after assertion for Button 2.
6. Keep the isolated HMMM atlas PASS distinct from full 55-band renderer/scrolling validation.

### Tracking-channel audit

GitHub is the code/CI source of truth. `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, `docs/GEARSYSTEM_INTEGRATION.md`, `games/PenguinLand/ASSET_INVENTORY.md` and scenario/research notes are complementary records. The personal Library research journal (last known consolidated version v28, dated 2026-11-13) has **not** been advanced in this session. Do not claim every tracking channel is current until it is reconciled from this handoff.


## Authoritative handoff correction — 2026-11-17 (read first)

### Emulator version — important

The project's pinned openMSX version is **22.0**. The migration was committed on 2026-11-14:
- `1479b3d`: pin official prebuilt openMSX 22.0 archive;
- `8793cee`: default `OPENMSX_HOME` to `.tools/openmsx-22.0`;
- `236e7bc`: pin 22.0 and SHA-256 in `environment/manifest.json`;
- `e468f06`: document Ubuntu 24.04 / openMSX 22.0;
- `d9246d9`: run page-3 probe with pinned 22.0;
- `e8aa897`: record successful openMSX 22.0 runtime validation on generic MSX2 and Sony HB-F1.

Current source of truth:
- `environment/manifest.json`: version 22.0; asset `openmsx-22.0-linux-x86_64-bin.zip`; SHA-256 `25b3ac129a98dc522537100b188f4cea6d494195ce40c9b4321636458e36c26e`.
- `environment/install-openmsx.sh`: official upstream RELEASE_22_0 download, SHA-256 verification.
- `tools/env.sh`: `OPENMSX_HOME=.tools/openmsx-22.0`.
- `.github/workflows/toolchain-ci.yml` and `.github/workflows/openmsx-diagnostics.yml`: cache/install openMSX 22.0.
- Successful openMSX Diagnostics #262 (run 43970079267) validated generic `C-BIOS_MSX2_64K` and Sony HB-F1 profiles on 22.0.

**Do not use openMSX 21.0 for new reference tests.** The isolated HMMM atlas v5 experiment on 2026-11-17 was accidentally run with 21.0. Its result remains useful exploratory evidence but must be repeated on 22.0 on both profiles before parity is claimed. See `games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`.

### Gearsystem runner / Penguin Land state

Read `docs/GEARSYSTEM_INTEGRATION.md` for the current shared runner contract. It now supports asynchronous `continue_until_breakpoint`, bounded status polling, PC/optional register validation, optional step-over, and timed controller press/release while the emulator continues running.

- Gearsystem MCP Lab #43991799130 and ROM Build #43991799127: PASS on commit `fd9e48eb9f60c5b4bbbbc7a99e94079962050c37`.
- Gameplay sprite analysis is partial: six assertions pass; Button 2 terrain mutation remains `not_evaluated` until VRAM/name-table bytes are compared.
- Palette call-site probe v4: target PC=4573h not reached in 118 polls / 12 s; known control PC=00D8h reached on poll 1. This validates breakpoint/polling mechanics for that run only; it does not prove 4573h globally unreachable.
- Static gates: C10Eh must be nonzero and C1B2h zero to pass the 4573h call-site gates. Semantics remain hypotheses; do not write/patch these variables.

Next actions, in order:
1. Rerun the isolated HMMM atlas v5 ROM with openMSX 22.0 on generic `C-BIOS_MSX2_64K` and Sony HB-F1. Preserve 90 HMMM trace records and both 6,144-byte page readbacks/hashes.
2. Run the palette call-site experiment continuously from reset with breakpoint 4573h installed before reset and timed controller press/release events during polling. Keep 00D8h as a control breakpoint.
3. Use Gearsystem `list_memory_areas` to identify the CPU `rom_ram` area, then read C10Eh/C1B2h/C1B3h after reset, Round Select and level entry. Never write them.
4. Evaluate Button 2 by enumerating VRAM memory areas and comparing the relevant name-table/VRAM bytes before and after the action; sprite animation alone is insufficient.

### Documentation synchronization performed 2026-11-17

- `docs/GEARSYSTEM_INTEGRATION.md`: asynchronous breakpoint and timed input contract added.
- `games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`: 21.0 qualification and mandatory 22.0 retest added.
- `docs/PROJECT_STATUS.md` and `docs/SESSION_STATE.md`: pinned-version correction and runner checkpoint added.
- Library journal synchronization: append-only supplement uploaded at `/SMS2MSX/PenguinLand/SMS2MSX_PenguinLand_Research_Journal_v29_ADDENDUM_2026-11-17.md`. It supplements v28 without replacing it; it is not a full rewrite of the 2,607-line base journal.


## Visual smoke and local toolchain update — 2026-11-17

Read `docs/research/OPENMSX_VISUAL_SMOKE_DIAGNOSIS_2026-11-17.md` before repeating the SCREEN 2 test. The black CI capture was taken at a fixed ten-second delay while the ROM was still generating pattern/color tables; by about 20 seconds the Z80 had reached its final loop, R#1 display-enable was set, and the name/sprite tables were populated. The ROM itself is valid and now renders under the project-owned `C-BIOS_MSX2_64K` profile (64 KiB RAM / V9938 / 128 KiB VRAM).

A state-based Tcl capture prototype has been tested locally. The repository's fixed-delay `tests/vdp/capture_msx2_tile_sprite_visual_smoke.tcl` still needs replacing with the state-based poll, but defer that commit until it can be integrated with the next meaningful test-harness update; changing `tests/**` triggers ROM Build and then Diagnostics workflows.

The user supplied WebMSX captures:
- SCREEN 2 tile/sprite smoke: rendered.
- grouped HMMM scroll: rendered; vertical scrolling reported smooth.
- CPU scanline/OTIR scroll: rendered; vertical scrolling reported uneven.
- SCREEN 5 probe: rendered.

Do not conclude that CPU-stream is objectively slower from a static screenshot. Its existing openMSX #317 result passes 2 and 4 px/frame with zero deadline misses and zero VRAM readback mismatches. Compare actual frame pacing in WebMSX separately. The grouped benchmark runner exists but is not yet invoked by the current Diagnostics workflow; run/review it locally before considering CI integration.

Local toolchain recovery: the uploaded z88dk archive and Bison/Flex packages passed SHA-256 checks. z88dk host tools and MSX target libraries were built in the sandbox; see the diagnosis report for the temporary Modern::Perl shim and generated CP/M Fcntl object-path workaround. No GitHub Actions were run.


## Grouped HMMM benchmark result — 2026-11-17

Read `docs/research/GROUPED_HMMM_RUNTIME_BENCHMARK_2026-11-17.md` before changing the grouped scheduler or its benchmark. The grouped benchmark ROM from ROM Build #316 (source SHA `7fe0fcbb91e0b3c1bcc92db0507b5116ce7a5276`) was run locally under openMSX 22.0 on `C-BIOS_MSX2_64K`. Result block SHA-256: `78503800d5e7d6a67e0a2fbdcbb3ed49cffdfaaf650c843d09647f5eaa9106b7`.

The ROM completed all 1,794 grouped HMMM commands with no scheduler fault. However, the strict benchmark result is FAIL (`A5 E3 05 04)): VBlank-overrun counts were saturated at 255 for nominal 1.0, 1.5 and 2.0 px/frame; 40 at 2.25 and 23 at 2.5. The first three had no visible band exposure, but they do not pass the VBlank timing contract. Do not call the grouped path validated at 2 px/frame.

The VBlank flag interpretation is supported by the Yamaha V9938 manual: S#0 bit 7 is cleared on read; S#2 bit 0 is CE. The benchmark clears/waits on S#0, runs the HMMM pump, then checks S#0 again. A new flag means another VBlank occurred during the pump. Since scroll_y advances once per logical frame_step, logical px/frame is not necessarily physical px/frame when the pump overruns. The user WebMSX visual observation (grouped demo looks smooth) remains separate evidence and is not contradicted by this timing test.

Next: instrument actual VBlank edges and per-pump command counts; test smaller budgets and 0.5 px/frame locally; isolate command-engine time versus register-write/poll overhead. Do not remove the overrun assertion just to make the test pass. No Actions were run.


### Follow-up — measured grouped-scroll cadence

The fresh `R#23` trace is recorded in `docs/research/GROUPED_HMMM_RUNTIME_BENCHMARK_2026-11-17.md`. It counts openMSX `after frame` callbacks while display-enable is set. The nominal 1.0 / 1.5 / 2.0 logical-step scenarios actually advance about 0.681 / 0.880 / 1.026 pixels per physical VDP frame respectively. At nominal 2.25 and 2.5, the run is blanked after the first exposed band at about 1.213 and 1.389 px/VDP frame. The trace result block is byte-identical to the earlier run.

This supports the interpretation that grouped HMMM remains near 1 px/VDP-frame throughput under this workload; the no-exposure result at nominal 2.0 is not proof of 2 px/frame because the logical frame loop is delayed by pump overruns. Next investigate command setup/CE wait cost and whether a 2D rectangle merge across the two tile rows can reduce command count further. Preserve the user's positive WebMSX visual observation as separate evidence.


## Grouped HMMM atlas-layout experiment — 2026-11-17

Read `docs/research/GROUPED_HMMM_ATLAS_REORDER_EXPERIMENT_2026-11-17.md`. A host-side weighted path-cover reordering of the 45 patterns used by Level 1 reduces grouped HMMM commands from 1,794 to 1,524 (−15.05%). The 55-band host render is pixel-identical (SHA-256 `41ecf7d2344b389972b4f8f15abda835b9de62adde5f5fcb6c3eae82047537d3`).

An exploratory ROM patched from ROM Build #316, SHA `75f2137340fc29dab08b0f1b82696c419425ec92c9a9e9ec7a1a41a1716d17b6`, improves band-deadline behavior: no exposure through nominal 2.25 (baseline exposed band20), and the first 2.5 exposure moves from band18 to band23. VBlank overruns still saturate through 2.25, so this is not a 2 px/physical-frame PASS. The experiment ZIP is available in the current conversation as `SMS2MSX_grouped_HMMM_atlas_optimization_experiment_v1.zip`; it is not committed as a production ROM.

Next: integrate the permutation in the asset generator, rebuild from source, profile HMMM CE wait/register setup, then validate both C-BIOS and Sony HB-F1 locally. No Actions were run.


## Penguin Land first playable POC — 2026-11-18

Current HEAD: `c62868f804efacc29604dea918f3b8c8a5d670ec` (`poc: add focused Penguin Land gameplay behavior probe`). Added `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`, a focused original-SMS Gearsystem scenario at `.github/poc/penguinland-player-physics-probe-v1.json`, and an isolated workflow `.github/workflows/penguinland-gameplay-probe.yml`. The workflow is intentionally outside the broad Gearsystem MCP Lab and ROM Build path filters; only the targeted probe should run.

Run #1 `44200099356` was queued at commit `c62868f`. It records C400h–C47Fh actor RAM, OAM, player response to Right/coasting and Button 1, Button 2 name-table changes, plus a matched no-input name-table control. It does not force RAM or claim terrain removal. Inspect the run artifact before coding movement/physics; use it to derive the fixed-point movement and collision contract. `C400h` is player; `C440h` is the separate probable egg/objective actor. Keep its identity qualified until dynamic sprite/state correlation.

POC target: direct boot to Level 1, real player/object logic, tile collision, Button 2 terrain interaction once validated, independent secondary actor physics, camera scroll and deterministic reset. Keep game simulation decoupled from CPU-stream/HMMM rendering. Palette remains provisional. Do not call the POC playable until the acceptance gates in the POC contract pass on C-BIOS MSX2 and Sony HB-F1.

## Gameplay model clarification — 2026-11-18

Manual cross-check added to `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. Penguin Land is an egg-delivery physics/puzzle game, not a conventional platformer. The egg is a first-class simulated actor with fall safety, wobble/rolling and break conditions. Overbite is the terrain-manipulation actor. Gangow is the slow/unintelligent polar-bear brute; Cameel is a separate anti-idle hazard triggered by leaving the egg stationary. Hidden block bonuses include score, clock, temporary egg shield, spring and control-reversing ghost. The level clock and Cameel egg-idle timer must be modelled separately. Manual confirms time bonus = remaining time × 50 and clock pickups; a secondary walkthrough says ~99 seconds, but exact start value and zero-time consequence are not yet confirmed from ROM.

Enemy AI and timer semantics are not yet reconstructed from disassembly/runtime. The POC contract now has explicit capture tasks for Gangow, Cameel, timer, clock pickup and bonus durations. Do not code enemy behavior from the manual's short prose alone.

SCREEN 5 is the current backend, not a final architecture decision. It was chosen for the existing 256x212 4bpp bitmap/HMMM/R#23 ring work. SCREEN 4 (G3, 256x192 pattern mode with sprite mode 2) remains a serious candidate because the level is cell-based. Keep the game model renderer-neutral and prototype/benchmark the same slice in both modes before locking.

Gameplay probe run #44200099356 failed before emulator execution: the workflow YAML had literal backslashes before GitHub expression markers, so GH_TOKEN and GITHUB_REPOSITORY were passed as invalid strings; GitHub CLI returned HTTP 401. This is an orchestration bug, not a ROM or Gearsystem failure. Fixed in commit `5d23bc1e0d35f4a2a24d794f40f20fc6c47a84f2`; corrected rerun #44201233877 is in progress. Inspect its artifact before deriving movement/physics.

## Original SMS gameplay evidence update — 2026-11-18

Successful Gearsystem runs:
- #44201233877: first player/egg/terrain probe. Player C400h coordinates are 8.8 fixed-point; Right 30 frames moves X 8850h→9E80h; 30-frame release coasts to A600h. Button 1 jump trace: Y 5000h→4940h at 4 frames→4C80h at 30→5000h at 60. Button 2 changes state C401h 02h→04h and persistently mutates a 2×2 name-table footprint; matched no-input control is byte-identical. Four word positions at offsets 668–671 and 732–735 in VRAM name-table snapshot change. This supports terrain interaction, but exact tile semantics/targeting remain to verify.
- #44201706657: 30-second idle probe. C440h egg remains stationary; global RAM word C11C:C11Dh candidate changes from 63E4h to55D4h. TIME display visible value changes from 99 to85. No Cameel event by30s.
- #44202557132: 60-second idle probe and complete 1,536-byte actor pool C400h–C9FFh. C600h slot08 has a 24×24 pale bear-like sprite group (patterns128h–135h) and moves X120→140→142 while player remains X136 and egg X184. Strong candidate Gangow (medium-high confidence); verify by player-proximity attack test. C580h slot06 is a moving 16×16 dark-gold object X224→188→168, likely a moving rock. C5C0h slot07 is a vertical gold block X120, Y158→137→130, consistent with moving stone. Cameel not observed by60s.
- TIME display: 99 baseline, 85 at30s, 94 at60s. C11Dh matches these values (63h,55h,5Eh), so C11Dh is strongly correlated with displayed remaining time. The upward 85→94 change suggests a clock/time-extension or another timer adjustment; cause unresolved. Do not assume a monotonic countdown or fixed seconds conversion. C11Ch is a subcounter candidate, but exact timer semantics still need code trace.

A third long-idle run #44202308734 failed only because a single wait_frames(1800) exceeded the runner limit; v2 chunked it into 900-frame waits and passed. No gameplay evidence is drawn from the failed v1 run.

Current next diagnostic: Gearsystem run #44203051667, write watchpoint on C11Dh to identify the ROM routine updating the displayed timer. Then test Gangow response with Overbite moved near/far while egg stays fixed, and extend Cameel idle test beyond60s.

### Timer routine trace — 2026-11-18

Run #44203051667 passed with a write watchpoint on C11Dh. The writer is the 2B96h routine; trace confirms:
- reads/decrements C110h as a per-frame gate;
- tests C8C2h;
- reads C11Ch:C11Dh, returns if zero;
- subtracts 2 (DE=FFFEh) and writes the 16-bit word back to C11Ch.
The watchpoint stops at PC=2BB2h after the store at 2BAFh. Thus the timer is a 16-bit countdown accumulator, 2 counts/update, and the displayed high byte represents 256-count units (128 updates per displayed unit). It is not a 99-second countdown. At 60Hz, 99 units nominally correspond to ~211s before clock extensions; verify machine region/frame rate. Zero handling still unresolved: disassemble 2BE5h and trace timer expiry. The 85→94 rise between30 and60 seconds means there is another writer/time extension; identify it before implementation.

Queued next: Gangow targeting comparison run #44203154946; timer routine static disassembly run #44203266457.

Gangow horizontal-targeting control #44203154946 completed. With Overbite at X=156 (right trial) and X=116 (left trial), the C600h pale bear-like actor moved from X=120 to X=118.5 in both 15-second intervals; egg stayed X=184. It does not continuously track Overbite's horizontal position at long range. Treat as patrol/periodic state machine until a close-proximity test proves the attack behavior. The sprite/record correlation remains a strong Gangow candidate, but close-range knockdown and egg attack are not yet observed.

Current HEAD verified: `3bcdb6c2eee0aa65cf2ee6ad641db0e958329029`. Pending focused Gearsystem runs: #44203266457 (static disassembly of timer routine 2B90h–2C30h, currently in progress) and #44203677497 (Cameel idle trigger to 120 seconds, queued). Inspect both artifacts before claiming timer expiry or Cameel threshold.


## Chimera user-captured gameplay evidence — 2026-11-18

The user has **Chimera installed** and can perform controlled experiments on the original Master System game, then provide:
- MP4 gameplay recordings;
- frame-indexed annotations identifying the relevant frames;
- the corresponding controller inputs/actions (including frame ranges and durations);
- the native `.chimeraProject` file when its input/TAS data is useful.

This is a first-class reverse-engineering evidence source, complementary to Gearsystem MCP:
- Use Chimera captures for visible gameplay events, timing, enemy behavior, egg physics, collision outcomes, transitions and other scenarios that are awkward or expensive to reproduce in CI.
- Correlate annotated video frames and exact input intervals with Gearsystem RAM/OAM/VRAM snapshots, breakpoints and Z80 traces.
- Ask the user for one controlled scenario at a time, with a clear initial state and explicit input/no-input interval. Keep the original, unedited MP4 and native project where possible.
- Record the ROM identity, emulator/core, frame rate or timing basis, starting round/state, frame numbers, input sequence and observed outcomes. Distinguish video/frame observations from internal-state evidence.
- Do not spend GitHub Actions minutes reproducing a behavior that the user can capture directly, unless internal instrumentation or a repeatable regression is specifically required.

### First Chimera observation: Cameel destroys the stationary egg

The user supplied an MP4 named `Penguin Land (USA, Europe)_CRUSHED_.mp4` and its `.chimeraProject` file for the USA/Europe ROM. In Round 01, leaving the egg stationary allows Cameel to fly overhead and drop a brick onto it. The egg breaks, the attempt is lost, and the game restarts the round; the visible EGG count decreases from 03 to 02. The visible TIME value was still around 82 at the event, so this is not the level countdown reaching zero.

This is direct gameplay evidence that Cameel's anti-idle egg attack is a distinct failure mechanism from level-time expiry. The exact stationary threshold, timer reset semantics, and whether any movement resets the threshold remain unmeasured. Do not infer them from this single recording.

Next controlled capture: compare (A) a fully stationary egg with (B) periodic small egg movements, keeping the round and recording conditions consistent. Annotate Cameel's first appearance, brick release, impact, egg break and round restart. The purpose is to determine whether the trigger is elapsed time since round start or elapsed time since the egg last moved. Then correlate the measured frame interval with the Cameel actor/timer state in Gearsystem.


## Gearsystem timer/Cameel follow-up — runs #44203266457 and #44203677497

Both previously pending probes have now been inspected; both GitHub Actions runs completed successfully and their artifacts are retained (30-day workflow-artifact retention at upload time):
- Timer disassembly: run #44203266457, artifact `penguinland-gameplay-probe-8`, artifact ID 14382308074, 5,079 bytes.
- Extended stationary-egg probe: run #44203677497, artifact `penguinland-gameplay-probe-9`, artifact ID 14382378333, 40,446 bytes. Gearsystem 3.9.25; 7,865 emulated frames total.

### Cameel appearance window

The extended probe begins active Round 01 with Overbite and the egg stationary, then advances in 900-frame (15-second at the scenario's nominal 60 Hz) chunks. It captures screenshots and RAM/OAM at baseline, 60, 90 and 120 seconds of active idle time.

- Baseline and 60-second screenshot: no obvious Cameel bird; actor records C740h and C780h remain inactive/zero apart from their slot IDs.
- 90-second screenshot: a bird-like flying sprite is visibly present in the upper part of the level. The 90-second actor-pool snapshot shows two newly populated records, slots 0Dh (C740h) and 0Eh (C780h), absent from the baseline/60-second snapshots. These are **Cameel/associated-object candidates**, not yet semantically proven by code tracing.
- 120-second screenshot: the same bird is not obvious in the captured frame; C740h/C780h are inactive again in the 120-second actor-pool snapshot. This may represent a completed flight/attack cycle, despawn, or another transient state; one snapshot cannot distinguish these.
- Therefore the first observed Cameel-like event is bounded by the 60- and 90-second captures in this run. The exact trigger frame is unknown because no intermediate captures were taken. Do not claim a precise 90-second threshold.
- The visible TIME at the 90-second screenshot is approximately 81, while the level timer accumulator C11C:C11D is 51F2h (high byte 51h = 81). The bird event is not level-time expiry. At 120 seconds TIME is approximately 88 (C11D=58h), again showing a timer extension/adjustment during the idle scenario; the writer/source of this increase remains unidentified.

The probe's status is `execution_completed`, but `gameplay_validation` is `not_evaluated` and assertions are empty. Treat the screenshot/RAM observations as exploratory evidence, not an assertion-backed pass. Screenshots are included in artifact 14382378333; their hashes are in report.json.

### Timer disassembly qualification

Run #44203266457 disassembles 2B90h–2C30h. The normal countdown path at 2B96h–2BAFh subtracts 2 from C11Ch:C11Dh when the C110h gate expires and C8C2h is nonzero. If the 16-bit timer word is already zero, the code returns at 2BA7h. The branch at 2BE5h is reached when **C8C2h is zero**, not when the timer word reaches zero; it initializes/rearms actor-related records/pointers and writes 6400h to C11Ch:C11Dh. Do not describe 2BE5h as the timer-expiry/game-over handler. The actual zero-time consequence remains unresolved and must be traced through other readers/consumers or observed in Chimera.

### Next controlled experiment

Use Chimera to compare a stationary egg against an egg moved periodically while keeping Overbite's position and all other inputs controlled. Capture exact frame ranges for each movement and annotate Cameel's first appearance, any brick release, impact and egg destruction. This distinguishes a timer measured from round start from a timer reset by egg movement. If practical, use a movement schedule that changes only the egg position by a small amount and returns it to a comparable resting position; do not move Overbite or trigger other hazards. Then design a Gearsystem watchpoint/probe around the newly active C740h/C780h records and their writers/consumers.


## Cameel idle-window refinement — Gearsystem run #44298059623 (2026-11-18)

The v2 stationary-egg probe completed successfully on Gearsystem 3.9.25. Commit: `c014a7c857782664d030aee53778d75d9e9c9713`. Artifact: `penguinland-gameplay-probe-10`, ID `14425122208` (83,667 bytes). ROM SHA-256 was verified against the expected USA/Europe image. Scenario report: `execution_completed`, `gameplay_validation=not_evaluated`, `assertions=[]`.

The probe added 5-second checkpoints between 60 and 90 seconds while leaving Overbite and the egg untouched:
- At 80 seconds, screenshot 6 shows no Cameel-like bird; actor slots C740h/C780h are inactive (slot IDs only).
- At 85 seconds, screenshot 7 visibly shows the bird-like flying sprite in the upper part of the level. The complete actor-pool snapshot now has populated records at C740h (slot 0Dh) and C780h (slot 0Eh), whereas both were inactive at 80 seconds.
- At 90 seconds, screenshot 8 still shows the flying bird and both records remain populated, with some fields changed from the 85-second snapshot.
- At 120 seconds, screenshot 9 and the actor-pool snapshot show the transient records inactive again.

**Updated bound:** in this exact deterministic Gearsystem run, the first sampled Cameel-like visual/actor activity is absent at 80 seconds and present at 85 seconds. This narrows the sampled appearance interval to (80 s, 85 s], nominally 300 frames. It does not identify the exact creation frame or prove that C740h/C780h are exclusively Cameel rather than Cameel plus a dropped-brick/associated actor. The screenshots and snapshots are exploratory evidence, not assertion-backed gameplay validation.

This still does not establish whether the trigger is measured from round start or since the egg last moved: the experiment kept the egg stationary throughout. Next discriminate those hypotheses with a matched Chimera capture in which the egg is moved slightly at a controlled time while Overbite remains otherwise stationary; annotate first bird appearance, brick release, impact and egg loss. Then use the newly bounded 80–85-second window to capture a denser Gearsystem trace or watchpoint on the writers of C740h/C780h.

- Local source validation: all 42 JSON files parsed; scenario v3 frame cap <=900 verified; Python compilation passed. Fixed two literal `\\n` syntax errors in `tools/chimera_to_gearsystem.py`; targeted suite passed (15 tests). Static ROM verifier passed all six byte-range checks. No Actions run was triggered by these local checks.


## 2026-11-18 continuation — Cameel first attack and egg-loss cycle resolved

**ROM:** `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

**Local environment caveat:** the current runtime did not contain a local Git checkout or DevLab. Materializing the Library repository ZIP was denied by the Files backend, and `git clone` could not resolve GitHub from the container. The original ROM and Gearsystem run artifacts were recovered locally and verified. Dynamic tests ran on the existing GitHub Gearsystem workflow. Do not claim the local DevLab was reconstructed.

### Completed work

- Recovered and hash-verified the original 128 KiB ROM.
- Re-extracted and re-analysed run 10 and run 14 artifacts.
- Reproduced the direct absolute `C44F/C450` reference scan locally. It found exactly seven `C44F` operand occurrences and one `C450` occurrence.
- Direct absolute writers: `1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`.
- Direct readers: `15C9h`, `29EAh` (`C450`), `29EEh` (`C44F`). The generic horizontal integrator at `1B07h` reads `IY+0F/+10`.
- Important qualification: the five absolute stores are not the complete writer inventory. Indexed stores through `IX/IY+0F/+10` also exist; some confirmed egg-record paths are documented in `CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`. Pointer-flow closure remains open.
- Static analysis confirms the anti-idle gate at `29E7h`: nonzero egg horizontal velocity `C44F:C450` OR nonzero Cameel dispatch/type byte `C741` reloads `C181:C182` to `0800h`; otherwise the counter decrements. Vertical velocity and direct controller input are not tested.
- The brick handler at `2AB9h` tests collision with egg actor `C440` and writes `80h` to `C110` at `2AFDh`.

### Run 15 — first cycle directly observed

- Scenario: `.github/poc/penguinland-cameel-first-cycle-probe-v1.json`.
- Workflow run: `44406865257`, run number 15.
- Artifact: `14476771681`; SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`.
- Completed successfully: 100 scenario steps, 77 tool calls, 3965 emulated frames, 14 screenshots.

Measured sequence:
1. At 33 s, counter is `0035h`; between 33 and 34 s it expires.
2. At 34 s, Cameel type `34h` (`C741`) and brick type `35h` (`C781`) are active; timer is held at `0800h`.
3. Between 38 and 39 s, `C110` becomes `80h`: brick/egg collision path.
4. At 43 s, actors are cleared, `C119` changes 3 -> 2, and `C110=02h`; the loss/transition sequence is underway.
5. At 44–47 s the score/transition screen is visible. At 48 s gameplay state and timer are reinitialized; the egg actor is recreated by 49 s and gameplay is active by 50 s.

This directly confirms the first Cameel attack and egg-loss cycle. The ~48.3 s spawn-to-spawn interval in run 10 is the attack + loss transition + respawn (~14.15 s), followed by a fresh ~34.13 s idle countdown. Run 10's second event is corroborated by Cameel at 85/90 s, `C110=80h` at 90 s, and the second `C119` decrement by 120 s.

Run 14 independently confirms that the timer gate is based on egg horizontal velocity: after a 60-frame Right push, `C44F:C450=00D0h`; the egg drifts from fixed-point X `B800h` to `CB00h`, then `D9D0h`, and stops. The counter starts decrementing after the velocity tail ends.

### Next objective — close the indexed writer map

Do not repeat the long-idle or first-cycle baseline probe. The next experiment should install a write watchpoint on `C44F` (optionally also `C450`) with CPU instruction trace enabled. Capture PC/instruction traces during egg initialization, controlled Right/Left pushes, and collision/restart paths. This is needed to distinguish actual writes to `C440+0F/+10` from generic indexed stores where `IX/IY` points at another actor.

Full evidence and timing tables: `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.


### Timing refinement pending watchpoint confirmation

Run 15 shows `C181:C182=0800h` at 48 s and `07C6h` at 49 s: 58 decrements across 60 frames, i.e. two frames were gated. ROM code at `31F8h` initializes `IY=C440h` and writes `4Eh` to `IY+0F` at `321Bh`. This nonzero initial egg velocity is a plausible explanation for the two-frame hold. It predicts the next expiry at `48 + 2/60 + 2048/60 = 82.1667 s`, matching run 10's independently inferred second spawn at ~82.17 s. Treat the cause as medium-confidence until the C44F write-watchpoint trace confirms the initialization/zeroing sequence.


### Run 16 — write-watchpoint result and revised next step

Run 16 completed successfully: workflow run `44409786751`, artifact `14477630644`, SHA-256 `f41019d818d0895f2f34a62aa1d914423dfe4374594b122271e0ac8f16875d2c`. The write-only watchpoint on `C44F` was effective and captured:

- `1B3Fh: LD (HL),A`, with `IY=C440h` and `HL=C44Fh`: bulk zero-fill of the egg actor record through `1B38h`.
- `14C6h: LD (IY+0F),A`, with `IY=C440h` and `A=00h`: state-11 initialization clears horizontal velocity.
- `183Fh: LD (IY+0F),L`, with `IY=C440h`, `IX=C400h`, `DE=0000h`, `HL=0000h`: generic per-frame velocity update writes the unchanged zero value back.

The last instruction is executed repeatedly even when velocity is unchanged, so the memory watchpoint stops before the intended Right/Left interaction can occur. Those input attempts are inconclusive; do not infer that controller movement cannot move the egg. The memory watchpoint should not be repeated as-is.

### Next objective — execute breakpoints on direct writer PCs

Use Gearsystem execution breakpoints (not C44F memory-write watchpoints) at the five direct absolute writer instructions: `1052h`, `1102h`, `1122h`, `166Bh`, and `18E2h`. Gearsystem MCP supports multiple execution breakpoints, `list_breakpoints`, and `remove_breakpoint`; verify that the intended breakpoints are installed. Reproduce the run-14 Right push and test Left separately. At each hit capture PC, Z80 registers, instruction trace, and the `C440` actor record. This should bypass the noisy per-frame `183Fh` write.


### Run 17 — targeted execution-breakpoint probe queued

Scenario `.github/poc/penguinland-c44f-execute-breakpoints-v1.json` is committed. Workflow run `44412047347` (run number 17) is queued. It saves the 30-second Round 01 baseline in Gearsystem save-state slot 1, then tests the five direct writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) one at a time with execution breakpoints, restoring the same baseline between tests. This avoids the repeated no-op store at `183Fh` that made the memory watchpoint unusable for controlled input. At each hit, capture Z80 registers, trace and actor pool.


### Run 17 — harness validation failure; corrected in version 2

Run 17 (`44412047347`) failed before the emulator experiment: Gearsystem MCP rejects `debug_step_frame.frames > 1000`. The scenario requested one 1800-frame wait to reach the 30-second baseline. No breakpoint or gameplay result was produced. The scenario is now version 2 and splits that wait into 1000 + 800 frames, preserving the exact total. Run 18 (`44412268557`) is in progress. This is a harness-limit correction, not a ROM/game failure.


### Run 18 — direct writer breakpoints did not execute

Run 18 completed successfully: workflow run `44412268557`, artifact `14478770276`, SHA-256 `70c0f85afe337f7677e3800dead42cdd1024e282276cce91db9ae200d3d1f251`. The five direct absolute writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) were installed and verified, but none was reached in its test window. This is not evidence that Right/Left do not move the egg: the Right tests moved the C440/C480 actor X coordinates from `B800h` (184.0 px) to `D880h` (216.5 px), while the Left test left them at `B800h`. Velocity was zero by the end of the multi-second observation window. Cameel and brick actor records were active in the no-input windows.

The trace slices were captured too late (after multi-second windows) and did not retain the initial push; the 1M-entry trace ring had advanced. The direct absolute stores are therefore not the observed path for this movement. The likely path is an indexed update, with `183Fh` already confirmed as a per-frame writer.

### Run 19 — frame-sampled Right-push trace

Scenario `.github/poc/penguinland-c44f-right-push-trace-sampling-v1.json` has been added. Workflow run `44413018815` (run number 19) is queued. It reproduces an exact 60-emulated-frame Right hold from the run-14 baseline, samples the actor records and last 1000 CPU instructions every 10 frames, then releases Right and advances the 36-frame coast. Inspect `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`; the value of DE should reveal the acceleration applied to the egg velocity.


### Run 19 — frame-sampled Right push reproduced

Run 19 completed successfully: workflow run `44413018815`, artifact `14478396210`, SHA-256 `e67f9a4979148a12518fee9c9d6e25d2356f2bb0db82f2911fb3f9ee2ddbe002`. An exact 60-frame Right hold reproduced the run-14 displacement: X=184 px through frame 40, X=193 px / VX=+1.0625 at frame 50, X=203 px / VX=+0.8125 at frame 60, then X=217.875 px / VX=-0.0625 after the 36-frame coast. The motion profile is consistent with the earlier run 14 to within one 8.8 fixed-point LSB.

The last 1000 trace entries at each sample contained only the VBlank/interrupt polling loop at `00D4h–00D9h`; about 66,000 instructions are logged per 10 frames, so the game update is earlier in the trace window. Actor measurements are valid, but the instruction trace window was too short/late.

### Run 20 — retrieve earlier trace chunks

The next scenario should repeat the deterministic Right push and, at frames 50 and 60, fetch 1000-instruction chunks covering the preceding 10,000 instructions (`start=-10000` through `-1000`). Search for `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`, and record DE. This should reveal the acceleration input and its caller without another memory watchpoint.


### Run 20/21 — scenario publication correction

The first attempt to publish the expanded trace-sampling scenario produced an incomplete 155-byte file; run 20 (`44413619704`) is consequently an invalid harness run and must not be treated as game evidence. The complete version-2 scenario was immediately restored in commit `e966f2af2c55a9fd3f200acca563480a40884485`; run 21 (`44413681880`) is queued behind run 20. The corrected scenario contains 21 trace chunks (1000 entries each) at frames 50, 60 and after the coast.


## Current state — after run 21 (2026-11-18)

The principal egg horizontal-velocity path is now mapped; the earlier instruction to continue searching the five direct absolute writer PCs is superseded.

### Confirmed runtime path

- **Collision-conditioned writer:** `1400h–142Ch`. It calls `07E5h`, tests `A & E0h), and, on the copy branch, transfers player velocity `C40F:C410` to egg `C44F:C450` through `1429h` (high byte) and `142Ch` (low byte), with `IY=C440h). On the alternate branch it clears both velocity pairs.
- **Position consumer:** `0A6Eh–0A81h` adds the egg's 8.8 velocity to X.
- **Friction:** `1802h–181Bh` reduces velocity magnitude by `0010h` (1/16) per update; it has no zero clamp, explaining the observed `FFF0h` residual.
- **Phase correction:** `181Ch–1842h` adds one of `0000h`, `FFE0h` (−1/8), or `0020h` (+1/8), selected from `((C28D+2) & 0Fh)).
- **Movement/animation accumulator:** `17E1h–17F8h` adds velocity to `C28C:C28D`; `C28D` also drives animation and the phase-correction selection. It is not the Cameel idle timer.

Run 21 evidence: workflow `44413681880`, artifact `14479186204`, SHA-256 `b6126387a7077c06d55f6e4aa9f341484327a8f0b364fb8040dff07766da31b1`. Full analysis is in `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.

### Startup velocity

The initialization sequence `31D0h–321Fh` writes `4Eh` to `+0Fh` for both player (`IY=C400h`) and egg (`IY=C440h`). Assuming the high bytes are cleared, this is `004Eh` (0.3046875 px/frame). It is a concrete candidate for the two-frame startup delay in the Cameel timer, but causality is not yet proven.

### Next work — no repeated baselines

1. Measure the first 10–12 emulated frames after active gameplay begins, sampling `C181:C182` and `C44F:C450) each frame. Establish exactly when the idle timer starts decrementing and whether the initial `004Eh` velocity explains the two gated frames.
2. Decode `07E5h`'s collision-query return value and the meaning of the `AND E0h` branch.
3. Keep the active Gearsystem scenario frame bound at 900 frames per request. Both modified scenarios are version 3 and use `900 + 900` for the 1800-frame baseline. The full local `devlab/validate-local.sh` could not be run because this container has no private-repository checkout or mounted local DevLab; no tools were reinstalled. The modified scenario JSON and frame bounds were checked, and the required .gitignore entries are present.

Do not repeat the long-idle/first-cycle baseline, the five direct absolute writer tests, or the noisy C44F memory watchpoint.


2026-11-20: User correction — PenguinLand has no HUD. The fixed 24-line HUD in the R#19 test ROM is only a synthetic VDP diagnostic, not a game feature or renderer requirement. Do not reserve HUD rows or design a permanent split around it. R#19/FH remains an optional technical capability; evaluate it only if actual gameplay requirements justify it. The production objective is full-screen PenguinLand rendering and scrolling.


## Continuation 2026-11-20 — isolated actor kernel committed

- Read `docs/reports/ACTOR_KERNEL_AND_VBLANK_BUDGET_2026-11-20.md`. A conservative 8.8 actor/egg collision kernel plus native GCC test was committed to `main`; its test passes, but this is not yet original SMS gameplay or a target-ROM pass.
- Verified both user ZIP and pinned DevLab archive SHA-256. ZIP differs from `main` on streamer and reports: do not overwrite remote with old snapshots. The prior 688-frame/86-row ROM test was not repeated.
- Pinned DevLab installer started z88dk build but execution timeout interrupted it; openMSX and toolchain validation NOT RUN this continuation. Baseline asset `games/PenguinLand/assets/level01_sms_cram.bin` is absent in the ZIP and `main`; restore only with verified hash.
- **Next**: instrument real VBlank timing of 32-byte PNT transfer + SAT write, then connect moving actor/egg to the renderer; recover original collision/timer semantics before Cameel. No Actions or all-model MSX2 campaign.


## 2026-11-20 — SCREEN 4 DevLab fix merged and tested

PR #1 (`fix/screen4-devlab`) was squash-merged into `main` at `23ed48167e1b9c6ca55fce03bf0191307b14cd63`. Four paths changed: `src/backend/msx2/vdp.c`, `src/backend/msx2/vdp.h`, `tools/validate-toolchain.sh`, and `tests/vdp/screen4_penguinland_tile_preview.c`. Targeted local openMSX 22.0 tests passed: SCREEN 4 ROM2 compile + 5,088 VRAM bytes read back with result `A5 5A 00 00`; VDP palette 32/32 bytes exact; SCREEN 5 ROM2 compile + 26-byte HMMM/readback signature exact on C-BIOS MSX2. The historical Sony HB-F1 test profile could not run because its proprietary BIOS is absent. The full z88dk DevLab build remains incomplete, though the targeted compiles succeeded. No Actions launched, and no repeated 688-frame streamer test. Full evidence and SHA-256: `docs/reports/SCREEN4_DEVLAB_FIX_VALIDATION_2026-11-20.md`. Next: instrument VBlank row-upload budget and integrate dynamic actors; retain one targeted hardware validation when ready.


## 2026-11-20 — continued SCREEN4/G3 engineering: VR budget, moving SAT, actor/collision scaffolding

**Confirmed local diagnostic (openMSX 22.0, C-BIOS MSX2, V9938, 128 KiB VRAM):** New separate `tests/vdp/screen4_g3_vblank_budget_probe.c` and build/run/Tcl scripts measure S#2 VR retention in a 688-frame run, with 86 32-byte PNT row replacements and moving Sprite Mode 2 X updates every frame. Discriminating tests: (1) building row inside VBlank with C upload, (2) building inside with OTIR, (3) prebuilding outside VBlank with C upload all lose VR on 86/86 row frames; (4) **prebuild outside VBlank + OTIR inside** retains VR on 86/86 row frames and 688/688 SAT updates. Complete 1,024-byte final ring and SAT X/Y readback exact; final actor X=112. IMPORTANT: VR status bit is a vertical border/blank indicator, not an exact T-state clock. Do not report an absolute measured transfer duration. ROM SHA-256 `bca5129761cf0095641ac9d6f89a505130831f0a755cbe699bb215e596b7f2ff`; 24-byte result SHA-256 `f85ab59c9fa496bc0ce995f2c1d99858c7982059d93f3d93220e88749be3a69f`. Report: `docs/reports/SCREEN4_G3_VBLANK_BUDGET_2026-11-20.md`. Existing streamer source is unchanged.

**Game-state modules added:** `games/PenguinLand/runtime/cameel_timer.{c,h}` encodes the ROM-confirmed `29E7h` egg horizontal idle reload/2048-frame timer and the `C15A` startup call gate, emits a one-shot spawn request (idempotence latch is adaptation, not an SMS instruction). `world_collision.{c,h}` uses the 32x110 WORLD map and an *externally supplied* 256-entry solidity lookup, not visual tile IDs or the 32x32 ring. Includes safe tile mutation for later dirty-PNT events. The PNT does **not** contain a proven SMS solidity classification; do not fabricate one. Both modules tested through native-C harnesses. Reports: `docs/reports/CAMEEL_TIMER_KERNEL_2026-11-20.md`, `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`.

**Validation:** `sh devlab/validate-local.sh` PASS **42 tests** (with decoded `level01_sms_cram.bin` present). Original 688-frame base regression not needlessly rerun, no Github Actions, no new physical validation. These are **scaffolding/diagnostics**, not a playable Penguin Land ROM.

**Next decision:** Reconcile tile-solid rules with SMS evidence first; then integrate actor, egg, Cameel state machines into deterministic C frame simulation. Combine the proven precompute/OTIR scheduler with actual production G3 renderer, and instrument cycle-level headroom. Only after emulator gameplay passes, do one targeted Panasonic A1-WSX test; do not create an all-MSx2 hardware campaign.


### Additional target-code integration validation — 2026-11-20
The new `tools/run-penguinland-runtime-kernel-smoke.sh` compiles and links `actor_sim.c`, `world_collision.c`, and `cameel_timer.c` together with z88dk 2.5 into a **16 KiB ROM2**, then executes that ROM on openMSX 22.0 C-BIOS MSX2. Result block `11 01 00 FF 07` is exact (player Y=17, egg push accepted, Cameel idle timer decremented to 07FFh, no spawn). ROM SHA-256 `a4f170a902c9dc2741fc9ac24de23920bed5351a6bcf922d4d84926f3e6fdd76`; result SHA-256 `e0f3d6dabffde9422edb85c82647b2116e27cbbd79ebf84fce85a2cf03a766bd`. See appended test section in `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`. This is a target code integration smoke, not a playable loop. **Latest full local non-ROM suite: 42/42 PASS**. Never infer original SMS terrain collision flags from the graphics PNT; validate against ROM before gameplay fidelity claims.


## 2026-11-20 — source-derived SMS actor-pair interaction port

Continued from `main` HEAD `d846d80b3c856a0afdd2125060eb55a44a73fbc8`. Implemented `games/PenguinLand/runtime/actor_pair.{c,h}`: byte-accurate port of SMS Z80 routines 0BEEh, 0C88h and 0C37h documented in existing reverse engineering. It reproduces point-versus-interval vertical collision, interval-versus-interval horizontal interaction, wrapping 8-bit arithmetic, IX+22 collision flag and IX+23 subtype retention on miss; it does NOT claim a solid/diggable tile definition or final semantics for actor offsets/extent fields. Added `tests/test_penguinland_actor_pair.py` and extended ROM2 runtime smoke to link the fourth module. **Local validation 43/43 PASS.** z88dk 2.5 ROM2 16,384 bytes + openMSX 22.0 C-BIOS MSX2: exact eight-byte result `11 01 00 FF 07 01 01 35`. ROM SHA-256 `35ae09a21f01c70f16eb2ef17a92db1f14a94cbf620cad908f6dee2df6ae20c2`; result SHA-256 `70ff8b0a05dde75557816d00c9fd377f1271ed82c56faaf04292e8f894a9c10f`. Details, exact test commands and source file hashes in `docs/reports/SMS_ACTOR_PAIR_COLLISION_PORT_2026-11-20.md`. No Actions or unnecessary 688-frame streamer rerun. **Next**: obtain or extract verified SMS collision/tile-behavior data, decode live actor record fields and couple ROM-derived pair interactions to the frame simulation; then visual dirty-tile updates. Keep existing SCREEN4/G3 VBlank precompute + OTIR discipline.


### 2026-11-20 — resident ring mapping for dirty world tiles

Extended `world_collision.{c,h}` with `pl_world_ring_pnt_address(x,y,scroll_row,&addr)` so a gameplay tile mutation is mapped to VRAM only if its WORLD row is currently in the **resident 32-row ring**; nonresident edits stay in the 32x110 source map for later row streaming. Address = `0x8000+((y&31)*32)+x`. No immediate VDP writes and no claim that graphics tile IDs encode SMS collision solidity. Native test exhaustively checked 306,240 coordinate/scroll combinations plus bounds/wrap alias; **43/43 local tests PASS**. z88dk 2.5/openMSX ROM2 now links all four runtime modules and checks PNT address `0x82DF` and nonresident rejection, result **`11 01 00 FF 07 01 01 35 DF 82 00`** (11/11 PASS). ROM SHA-256 `50bfd3dade81660c7dd357149a235e5fe001389dcd140110d1aae67e594537ba`; result SHA-256 `f0b67bb7ebafa72d5988e3530e9f15b7c79a02c3cf13ce418e33d6c928fd96db`. OpenMSX Tcl capture increased from 4s to 8s after a 4s capture returned zeros (late startup, not demonstrated code failure). See `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`. This mapping has not yet been wired into a VBlank dirty-tile queue. Next: coalesce resident tile edits with row upload budget; derive source-confirmed SMS terrain behavior before gameplay claims.


## 2026-11-20 — staged dirty-PNT queue + SCREEN4/G3 ROM verification

Main HEAD at start: `5a8a2f3ecd2d5b5fb2002a48d9261aa78ca34cb0`. Added `games/PenguinLand/runtime/pnt_dirty_queue.{c,h}` (16-entry bounded queue: coalescing by WORLD coordinate, stale ring-row rejection, nonresident edits retained in authoritative 32x110 world data, streamed-row precedence). Overflow is **explicitly latched** as `needs_resync`; full-ring rebuild is **NOT IMPLEMENTED YET** and is mandatory before clearing that latch. Never lose edits silently. Added native-C test and separate `tests/vdp/screen4_g3_dirty_pnt_probe.c` plus build/run/Tcl harness; existing validated ring streamer and VBlank benchmark probe remain untouched.

**Experimental decision:** Queue draining and world-to-VRAM address calculation in VBlank yielded correct VRAM but S#2 VR high after SAT only **687/688**. Deferring one-cell upload to a non-row frame still failed. Moving dirty queue preparation/staging **before** VBlank, reserving row-replacement frames for 32-byte OTIR and allowing max one prepared dirty byte on other frames, passed **688/688 SAT, 86/86 OTIR row checks, 1024/1024 final ring VRAM bytes, 4/4 edits, 1 actual dirty upload**, no queue entries or resync flag remaining. VDP S#2 VR is a boundary test, not a measured exact T-state margin. Result: `a55a000056b0ffff0000007827b002b002560056b00270c70104000001` (29 bytes). ROM SHA-256 `e6498a6107f7da5324330557c3ca92352aedc653c65b48364c9d0ce91e888566`; result SHA-256 `44547d78694bd2636ea92ecc21cdcdd37db68dd8d529e148faa17db9ce2aee87`.

**Other validation:** `sh devlab/validate-local.sh` **44/44 PASS**. Extended Z80 ROM2 runtime integration smoke **18/18 bytes PASS**, ROM SHA-256 `d5f7f688f43887c7df98d2c0aaed3de9b5169d8c0106cde6fa0e1667056967a4`, result SHA-256 `3c158d72cb450a0791aba577d6dbcae6501ccb1bcca8c46b5e523e2d443785c4`. No Actions and no repeated static 688-frame baseline regression. Report: `docs/reports/SCREEN4_G3_DIRTY_PNT_STAGING_2026-11-20.md`.

**Next:** Implement and test the explicit overflow recovery/reload protocol, then integrate actual SMS-derived destructible tile semantics into deterministic gameplay and dirty-event scheduling. Collision lookup table is still unknown (do not infer from graphics). OpenMSX tested; a single targeted Panasonic A1-WSX ROM check after a stable interactive prototype suffices.


## 2026-11-20 — full ring overflow recovery validated

The preceding SCREEN4/G3 dirty-PNT staging and 16-entry overflow latch are preserved. New `games/PenguinLand/runtime/pnt_ring_recovery.{c,h}` implements bounded recovery of the **entire 32x32 PNT ring**: prepare one 32-byte row outside VBlank and commit one row after a successful `OTIR` transfer each frame. Requires **32 consecutive valid row commits** at constant scroll/mutation revision; any WORLD edit or scroll change restarts at row zero. `pnt_dirty_queue` tracks a 16-bit WORLD mutation revision (including edits after overflow) to detect invalidated preparation. The recovery clears overflow only after full 1024-byte ring reconstruction. Caller must freeze gameplay/camera for guaranteed convergence and may need to hide partially reconstructed display. This is a helper and tested diagnostic, **not yet wired to the production frame scheduler**.

Validation (2026-11-20): `sh devlab/validate-local.sh` **45/45 PASS**; host recovery test checks overflow, complete transfer, world edit restart, camera scroll change, stale commit rejection, bottom blank rows. z88dk 2.5 + openMSX 22.0 / C-BIOS MSX2/V9938/128KiB: 32/32 row transfers retained S#2 VR after OTIR and SAT update; full 1024-byte VRAM readback **0 mismatches**, overflow flag cleared only after last row. Exact 13-byte result `a55a00002001000020208300c8`; ROM SHA-256 `61bfb20b40375abcc68ea53f707b6f0aa87aa2d7c73e5f098ca389fae9de58d6`; result SHA-256 `da9f89248e3cbfac2ae091e88ea14e3a2e1bc6cea32116fb1b724c5878221cc2`. Previous 18-byte runtime-kernel smoke continues PASS, ROM SHA-256 `dbb0640a992c454f2fac449b41edbf72972c213dfef32fa4d26f642c8ed8f67e`. Full report, commands and file SHA-256: `docs/reports/SCREEN4_G3_RING_OVERFLOW_RECOVERY_2026-11-20.md`. Remote source blobs matched local files exactly.

DevLab `doctor.sh` is not fully green in the current restored workspace because Gearsystem executable is absent; z88dk and openMSX checks passed. No Actions or broad MSX2 hardware campaign. **Next:** integrate ring-recovery state machine into actual frame scheduler, then source-derived terrain destruction/collision semantics and egg/Cameel game loop. Avoid claiming full gameplay fidelity from synthetic tile edits.


## 2026-11-20 — Unified SCREEN4/G3 per-frame PNT scheduler

Added `games/PenguinLand/runtime/pnt_frame_scheduler.{c,h}` and independent GCC/openMSX tests. It arbitrates one PNT operation per VBlank: recovery on queue overflow (freeze camera, complete 32 rows), otherwise one 32-byte row stream on camera tile-row transition, otherwise one resident dirty-cell write, otherwise no PNT transfer. Preparation runs outside VBlank; caller writes R#23 first on row transition, then PNT via OTIR/single byte and SAT within VBlank; queue and camera are acknowledged only after successful VRAM upload. WORLD revision mismatch prevents stale commit. Previous streamer baseline source remains unmodified.

**Validation:** `sh devlab/validate-local.sh` **46/46 PASS**. New 16,384-byte ROM2 under openMSX 22.0 C-BIOS MSX2: **35/35 VR checkpoints after PNT, 35/35 after SAT, 32 recovery lines, 1 stream row, 2 dirty tiles, 1,024-byte ring readback 0 mismatches**; camera frozen during recovery. ROM SHA-256 `3199c8885ed71b3bce101251aeb6dfff51276d2f97ee40cb60cdfb8a501840f1`; exact 18-byte result `a55a0000012002012323000086c900002055`, SHA-256 `11ac457e856a4a15925789d44b67776d5115f3084bc495653997badaf6dde32d`. Previously validated actor/Cameel smoke and ring-recovery smoke both retain their exact ROM SHA-256 signatures and pass. No Actions; no re-run of unchanged 688-frame streamer.

Detailed test protocol, constraints and reproduction: `docs/reports/SCREEN4_G3_UNIFIED_FRAME_SCHEDULER_2026-11-20.md`. **Not yet a playable ROM**: synthetic 35-frame test; production scroll/render loop and SMS-derived brick/egg physics remain next. Next: real 32x110 map + 688-frame scheduler integration, then terrain behavior reverse engineering and actor/egg/Cameel simulation; one eventual Panasonic A1-WSX test.


## 2026-11-20 — TRUE Level01 688-pixel scheduler + 32-frame recovery validated

Starting `main` was `bd81b700c364ba3ad7fe1d6f88abec9a125f42fc`. This session integrated actual converted Round 01 data into **one new** SCREEN4/G3 ROM2 diagnostic, leaving prior baseline engine and tests untouched. Source: `tests/vdp/screen4_g3_real_world_scheduler_probe.c`; host test: `tests/test_penguinland_real_level_scheduler.py`; openMSX Tcl and runner under `tests/vdp/capture_screen4_g3_real_world_scheduler_probe.tcl` and `tools/run-screen4-g3-real-world-scheduler-probe.sh`.

Real WORLD PNT 3520 bytes SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`. Pinned z88dk 2.5 ROM2 16384 bytes executed on openMSX 22.0 / C-BIOS MSX2 V9938 128KiB VRAM. **688 camera pixel advances in 720 physical frames** (32 frozen for deliberate dirty-queue overflow repair), **86 row replacements**, 3 resident dirty writes, 32 recovery rows, 21 synthetic edits, 720/720 VDP VR high after PNT and after SAT, final 1024-byte ring readback **zero mismatches**, queue empty; final camera top row 86 and SAT X 112. Exact result `a55a0000b002d00256032015d002d0025600000070cb0000`. ROM SHA-256 `dfb6ec68b83da15a599add93b5bdfde6c1015469b52ecff5ce0fe3092c38587d`; result SHA-256 `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb`. Host suite **46/46 PASS**. No Actions.

**Critical finding**: z88dk reports only **309 bytes free** in the single 16KiB ROM bank (RAM available excluding stack ~12654 bytes). This integrated test now fits, but future player/egg/Cameel code will probably require a deliberate larger ROM/memory layout (banking/asset relocation). This is the next **architecture decision**; do not blindly add code to this near-full ROM. The fully packaged DevLab bootstrap fails in broad native build when it attempts target `chatgpt-prod-5p4` from host configuration, but targeted z88dk and openMSX tests actually pass using the pinned source-tree binaries and unpacked runtime.

**Limitations**: edits are synthetic scheduler stress, not original SMS breakable-tile semantics; real egg/Cameel gameplay still unimplemented. VR sampling is not exact T-state headroom; four-sector G3 needs one targeted physical validation after integrated gameplay. Details and reproducible commands: `docs/reports/SCREEN4_G3_REAL_LEVEL_688_SCROLL_SCHEDULER_2026-11-20.md`.

**Next**: obtain ROM bank-layout headroom and define target memory map; reverse-engineer real SMS tile solidity/digging; connect player, egg and Cameel into the deterministic scheduler. Avoid unnecessary repeating baseline 688-frame tests unless engine code changes.


## 2026-11-20 — Mapper MegaROM architecture research (no code / no runtime test)

The ROM2 Level01 integrated renderer remains validated (688 scroll pixels in 720 frames, 46/46 host tests in preceding work) but has only **309 bytes free in its single 16KiB ROM bank**, so expansion needs a banked ROM design.

New permanent references:
- `docs/architecture/MSX_MEGAROM_MAPPER_REFERENCE.md`: canonical CPU windows and register write addresses for ASCII8, ASCII16, Konami4 and Konami5/SCC; separate ROM capacity from bank switching granularity; z88dk/MSXgl/openMSX support; SCC hardware caveats, interrupt/slot constraints, comparative table and test protocol.
- `docs/architecture/ADR_001_MAPPER_PROFILES_PER_GAME.md`: **proposed** architecture for choosing a mapper *per converted SMS game* and sharing a neutral mapper API. **128 KiB ASCII8 preferred for Penguin Land as first experiment**, 128 KiB ASCII16 as comparator. Konami4 compatibility and Konami5/SCC optional audio variant; audio deferred.

**Verified from documentation, not local runtime:** at 128 KiB, ASCII8 = 16 x 8KiB segments and ASCII16 = 8 x 16KiB; neither has an inherent capacity advantage. Konami4 has fixed 4000h–5FFFh; Konami5 SCC activation uses register at 9000h with bits 0..5 = 3Fh and SCC RAM/IO at 9800h–9FFFh, only if actual hardware emulates/provides SCC. Public z88dk classic CRT documents `MAPPER_ASCII8`, `MAPPER_ASCII16`, `MAPPER_KONAMI` (without SCC), logical fixed 4000h–7FFFh plus banked 8000h–BFFFh 16KiB model. MSXgl supports all four mappers, including Konami5. **Pinned z88dk 2.5 not yet locally verified for mapped build**; do not confuse `-subtype=rom` mapped ROM with our previously tested `-subtype=rom2` 16KiB. No mapper test ROM was built, no Actions run, no source engine modification.

**Next step:** compile two distinct, explicitly typed 128KiB MegaROM signature smokes (ASCII8 and ASCII16) with pinned toolchain, exercise registers under openMSX 22.0 with forced mapper selection, verify bank restore/ISR stability, compare fixed-bank headroom, then move existing actual Level01 renderer and assets to the chosen mapped layout. Only after this evidence finalize Penguin Land's mapper; size can increase to 256KiB independent of mapper choice.


## 2026-11-20 — Sources MSX2/VDP et pistes sprites (revue documentaire)

Documents fournis et inspectés localement : `V9938-programmers-guide insecure.pdf` (SHA-256 `9e2a16c70114c0f3522c6b00a3819d80b713a4349b717e5a8afebc30309a3d73`), `z80-documented.pdf` (SHA-256 `6413048f39c2e735373b1fb23102599133bc64ccd0ed63b16fbc1173643d7a9d`), `MSX2-Technical-Handbook.zip` (SHA-256 `9d9c84a76a4d7a3821c973f9cc8259a2204d76fb8533477feba1cd5d08c629f2`, chapitres 4a/4b et 5a/5b). Pages wiki `Develop_a_program_in_cartridge_ROM` et `The_OR_Color` étudiées. **Rapport vérifiable et décision :** `docs/research/MSX2_PRIMARY_REFERENCES_AND_SPRITE_SCROLL_REVIEW_2026-11-20.md`. Ne pas publier les sources PDF/Handbook dans GitHub.

Constats : R#23 modifie aussi la position verticale des sprites (important pour le HUD avec split R#19). En sprite mode 2, la valeur **brute** de Y dans SAT `D8h` (216) termine la liste et masque les suivants. La formule candidate `raw_sat_y=(world_y-camera_y+hud_height+R23_at_sprite_scanline-1)&255` est cohérente mais **NON VALIDÉE** pour le split HUD; elle doit faire l'objet d'une ROM balayage R#23/Y, notamment au wrap et au passage HUD. Ne pas supposer que `D9h` cache toujours un sprite; gérer explicitement SAT active compacte et sentinelle finale. CC bit 6 des couleurs de sprites mode 2 permet l'OR d'indices palette en superposant deux sprites (coût: 2 des 8 sprites disponibles par scanline), piste plus utile à court terme que la parallaxe. La parallaxe par réécriture de 8 octets de motif n'est pas une « seconde couche » automatique : elle touche toutes les occurrences du motif et n'est pas budgétée dans le VBlank. Les docs MSX cartridge/Handbook Ch5 §7 détaillent header AB/INIT, ENASLT, slots, pile et hooks; utiles au prototype ASCII8/ASCII16. `z80-documented.pdf` rappelle les particularités d'OTIR (flags/interruptions entre itérations). Aucune nouvelle ROM ni campagne de tests dans cette revue; conserver les tests moteur précédents. **Prochain jalon :** signature MegaROM 128K ASCII8/ASCII16 sur openMSX, puis probe R#23/SAT/HUD avant rendu multi-acteurs.


## 2026-11-20 — 128 KiB ASCII8 and ASCII16 real mapper probe PASS

Project decision ADR-001 remains: per-game mapper profiles, initially prefer ASCII8 for Penguin Land but defer final choice until banked C/layout analysis. **New reproducible target test now PASS** under openMSX 22.0 / C-BIOS MSX2 using pinned z88dk `z80asm` and BIOS slot bootstrap:

- `tools/mapper/build_mapper_smoke.py`, `tools/mapper/capture_mapper.tcl`, `tools/mapper/run_mapper_smoke.sh`. Run `sh tools/mapper/run_mapper_smoke.sh`; no Actions needed.
- Two **actual 131072-byte cart ROMs** with header AB at CPU 4000h / INIT 4010h; standard BIOS RSLREG+EXPTBL/SLTTBL+ENASLT maps page2; forced mapper types, no auto-detection.
- **ASCII8:** 16 logical bank selections, simultaneous independent windows 8000h and A000h via writes 7000h, 7800h. **32/32 unique 8KiB bank signatures PASS**, mismatch=0. ROM SHA256 `6b6650f3f5c824b60d4ddfda82303b87d174db0978494e5678b0d7abfd7828b5`; 38-byte RAM result SHA256 `92779d50cfe7cff71d85568a5bfc4587c1f42ef4fc4bf41e1bf27e5ea05d789c`.
- **ASCII16:** 8 logical 16KiB bank selections via 7000h, verifies both 8KiB halves. **16/16 signatures PASS**, mismatch=0. ROM SHA256 `ca04217b02fda768349041fc09c57a94e59faa84b788b59c809f7650ef55f06d`; result SHA256 `96f4d22feb0138bcd1660cf71d87de3458fc5952f74fbe987e76b0bbb2828e36`.
- First attempt found a **test-fixture error**, signature at offset 0100h was overwritten by bootstrap segment 0; moving signatures to offset 1000h fixed it. The passing tests are deterministic and re-executed from the finalized source tree. All three published sources matched tested local git blob SHA-1 exactly.

**Complete report:** `docs/reports/MEGAROM_128K_ASCII8_ASCII16_PROBE_2026-11-20.md`. **IMPORTANT boundary:** this proves bank hardware emulation and bootstrapping with z88dk **assembler**, not z88dk C banked linker or ISR/renderer integration. Original 16KiB Level01 ROM still has only 309 bytes free; map hot code to permanent ROM/RAM before banking. No SCC/audio or physical test. **Next:** minimal linked/banked C code smoke and fixed page occupancy, then asset streaming from ROM banks. Separately test R#23/SAT D8h/HUD split before multi-actor graphics. Avoid redundant rerun of unchanged Level01 streamer.


### Additional z88dk **C** MegaROM startup smoke PASS — 2026-11-20
Beyond Z80 assembler bank selection, `zcc +msx -subtype=rom -pragma-define:MAPPER_ASCII8` and `MAPPER_ASCII16` each generated a 16 KiB ROM containing the C CRT and `main()`; padded to 128KiB with FFh for this **bootstrap-only** test. Under forced openMSX mapper type, **both C programs executed and wrote A5 5A CC into RAM C000h..C002h (3/3 PASS)**. Permanent reproducible sources `tests/memory/megarom_c_bootstrap_probe.c`, `tools/mapper/capture_zcc_c_bootstrap.tcl`, `tools/mapper/run_zcc_c_bootstrap_smoke.sh`; run `sh tools/mapper/run_zcc_c_bootstrap_smoke.sh`. Results and hashes in the addendum of `docs/reports/MEGAROM_128K_ASCII8_ASCII16_PROBE_2026-11-20.md`. **C banked functions and relocation into other segments remain untested**; do not mistake 16KiB+padding for a fully linked 128KiB game. Next: test cross-bank C calls and resource mapping with actual Level01 files, then R#23 SAT Y=0xD8 HUD boundary experiment.


## 2026-11-20 — correction : NO HUD in Penguin Land; executable MegaROM banks proven

**User correction accepted:** Penguin Land has **NO HUD**, as already stated in `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. Its implementation uses full-screen SCREEN4/G3 and one R#23 scroll. R#19 split/HUD is an optional **framework** extension for future games, not a Penguin Land requirement. The prior report `docs/research/MSX2_PRIMARY_REFERENCES_AND_SPRITE_SCROLL_REVIEW_2026-11-20.md` and `docs/architecture/ADR_001_MAPPER_PROFILES_PER_GAME.md` are explicitly corrected. Do not add HUD code, reserve HUD rows, or apply split-specific SAT compensation in Penguin Land. Existing openMSX test showed world Y=40 SAT Y=39 maps to screen Y=120 after 688 scroll pixels; retain world-space SAT semantics. **D8h raw SAT terminator still matters** and should be tested in a separate full-screen R#23 sweep.

**New real MegaROM execution test:** `tools/mapper/build_crossbank_exec.py`, `capture_crossbank_exec.tcl`, `run_crossbank_exec_smoke.sh` create 128KiB ASCII8 and ASCII16 Z80 ROMs where fixed ROM code selects bank(s), CALLs a routine from 9000h and B000h and RETurns, then checks independently mapped data. openMSX 22.0 / C-BIOS MSX2, forced mapper types: **ASCII8 32/32 bank CALL/RET, ASCII16 16/16**, zero discrepancies; 32/32 and 16/16 additional readback checks. Original fixture mistake (zeroing banked callable routines when copying bootstrap) diagnosed and corrected; final images re-run in openMSX. ASCII8 ROM SHA-256 `d331a6d3e88f55bfa58577ea931a4743fdde335049bbb3d1c4a47706bf1dfc67`, result SHA-256 `94a06f84a2d9818ab9c2e0f4246b05da2e0eb6c7e8eb03ccbd00525e9924d21d`. ASCII16 ROM SHA-256 `ae97848ccd8e83b7bb395a0837a99a176d4cfe6c1ae00c68969bc80c7d17c42e`, result SHA-256 `8b219182ad63569d7dabaf2bc23fa3a993b4cd67f862f5019a074763c2c7e6d9`. Full report `docs/reports/MEGAROM_CROSSBANK_EXECUTION_2026-11-20.md`.

**Scope limit:** machine-code test verifies Z80 banked call/return, not **z88dk banked C linker** or VBlank ISR safety. Existing 688-pixel Level01 baseline remains unchanged (no redundant tests). **Next**: prove z88dk C interbank trampoline/sections, map permanent hot code and Level01 assets to banks; then validate renderer. Separate future sprite `D8h`/R#23 wrap test without R#19/HUD.


## 2026-11-20 — GENUINE 128KiB z88dk C MegaROM + bank-3 real Level01 resource PASS

**This supersedes the earlier “C banked linker not yet verified” blocker.** Detailed evidence and exact reproduction: `docs/reports/MEGAROM_C_BANKED_CALLS_AND_LEVEL01_ROM_DATA_2026-11-20.md`.

- Source: `tests/mapper/c_128k/{banks.h,main.c,bank1.c,...,bank7.c}`, `tools/mapper/run_banked_c_128k_smoke.sh`, `capture_banked_c_128k.tcl`. Both **ASCII8 and ASCII16**, pinned z88dk 2.5 `zcc +msx -subtype=rom -pragma-define:MAPPER_...` and `-m`, generate **actual linker-built 131072-byte ROMs, no padding**. Code in fixed bank0 invokes C `__banked` functions in banks 1–7, including nested **bank0→bank1→bank2→bank1→bank0**; **8/8 function-result checks PASS** for both under openMSX 22.0 C-BIOS MSX2, forced mapper. Result 12 bytes `a55a002a26292c2f32351900`, SHA-256 `d172409052befedeab70eda2551c012083d1888a56937fb61c0201107f3881ca`. ROM SHA-256 ASCII8 `986b102857632a72970befd9dcc66ce42125d3927e17e5c4b60cfc161b77e30c`, ASCII16 `702f8f39337cf00e9431cda7ecef8f976cf182fe3802dbdfaaea4aff3c1d8bb8`. Linker map shows `_sms_bank1=$18000`, ... `_sms_bank7=$78000` in CODE_1..CODE_7 (logical banked linker addresses).
- **Real game resource test:** `tools/mapper/generate_level01_banked_c.py` derives original Level01 SCREEN4/G3 **3520-byte PNT** from tracked Base64 asset (SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`) and generates a `#pragma bank 3` C source. `tests/mapper/level01_bank_128k/main.c` uses C `__banked` to call CRC routine co-located with the data; link map confirms `_level01_world` in **RODATA_3 at $3809E** and banked CRC function in **CODE_3 at $3800C**. CRC-16/CCITT-FALSE expected **EAD4h**. Both **real 128KiB ASCII8/ASCII16 ROMs PASS openMSX**, 14-byte output `a55a002a26292c2f32351900d4ea`, result SHA256 `771d883e37a28e83b3b7cd7141bd816721269e1ba839a332b383690c17dc45bf`. ROM SHA256 ASCII8 `ed0248ecf5d7278f99913af415dd31ef0bcaa68424da7a8e194987813d4cabb0`, ASCII16 `c40231378a61087fc64ba953aca93a7a6efefdc8b14872981418cc61fb44abac`. Reproduce with `sh tools/mapper/run_level01_banked_c_128k_smoke.sh`.
- Existing pinned DevLab source used. For host z80asm build, compilation of giant `src/z80asm/src/c/cpu_rules_action.c` with GCC -O3 repeatedly timed out; local `clang -O0` for **that one generated host source** then make worked. Offline `libmodern-perl-perl` was extracted and PERL5LIB set; no new downloads and **no GitHub Actions**. No full `devlab/validate-local.sh` rerun (earlier 46/46 applies to prior scope, not this new work); relevant two new ROM tests executed and passed.
- **Current limits:** Valid C banked calls and banked *read-only* PNT, but no banked production SCREEN4/G3 renderer/688-pixel test, IRQ safety or physical machine proof. For mutable bricks, choose a 3,520-byte RAM mirror initially (simple, compatible with existing dirty queue), or benchmark a sparse overlay later. R#19/HUD is *not* part of Penguin Land; full-screen R#23 only.
- **Next concrete objective:** bank3 Level01 row accessor preparing 32 RAM bytes outside VBlank, integrate with existing SCREEN4/G3 688-pixel scheduler, verify full ring and S#2 VR at VBlank checkpoints; then verify recoveries, sprite SAT D8h, and source-derived egg/Cameel collisions. One targeted Panasonic A1-WSX acceptance when representative game POC is stable.



## 2026-11-20 — Genuine 128 KiB banked Level01 PNT streaming: ASCII8 + ASCII16 PASS

**New validated boundary:** real 3,520-byte Round01 visual PNT stays in `#pragma bank 3` ROM and a C `__banked` row accessor prepares each 32-byte row in RAM **before VBlank**. The fixed SCREEN4/G3 driver performs R#23 pixel updates, 32-byte `z80_otir` once per eight pixels and SAT X writes. **Both** z88dk 2.5 linker-produced 128 KiB ASCII8 and ASCII16 ROMs passed under openMSX 22.0/C-BIOS MSX2/V9938/128KiB VRAM: **688/688** scroll pixels, **86/86** incoming row uploads, **688/688** S#2 VR checks after PNT and SAT, **zero mismatch** on final 1,024-byte ring VRAM compared against bank3 source, SAT X=116. Exact result **`a55a0000b00256b002b00274da`**; SHA256 `3d4bd8c254054656fa90aa5656b7591640058b851ad0c79615eba67c02a9f446`. ROM SHA256 ASCII8 `6ecc19dd7e016d9d350fd65e152a414560c75a3c7105d1e31287fb2cae7fab59`, ASCII16 `a7baff5b985a6432aef442bdc05c2f2694e19c18d8f753ad14707d9aae235f5b`. **No HUD, no R#19 split**, consistent with the Penguin Land game contract.

Permanent files (exact Git blob equality checked against locally compiled/executed files):
- `tests/vdp/screen4_g3_megarom_row_probe.c`
- `tools/mapper/generate_level01_row_bank.py` (asserts world 3,520-byte SHA256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`)
- `tests/vdp/capture_megarom_row_probe.tcl`
- `tools/mapper/run_level01_banked_row_stream.sh`; run `sh tools/mapper/run_level01_banked_row_stream.sh` with pinned DevLab available.

**Detailed report / limits / reproduction:** `docs/reports/MEGAROM_BANK3_LEVEL01_PNT_STREAM_2026-11-20.md`.

**Critical distinction:** This successful ROM tests banked PNT source staging, scrolling and SAT only; it does **NOT** contain the four-sector G3 pattern/color uploads, mutable terrain, the `pnt_frame_scheduler` and its overflow recovery or gameplay. A first monolithic attempt with the older complete renderer and scheduler linked but did **not** yield a valid finished result; its exact failure cause is unresolved. The reduced test proves bank3 streaming and VDP can coexist and is the new reliable stepping stone. Do not report the earlier 720-frame dirty/recovery ROM2 results as if reproduced inside MegaROM. The small mapped test reports ~14.2KiB free in its main bank; **not production headroom**.

**Next prioritized work:** incrementally restore four-section G3 patterns/color palette and exact screen readback to this working banked ROM, isolating any startup/BIOS slot/IRQ interaction; then add writable world state, existing per-frame dirty queue and overflow recovery, preserving 688/720 VBlank tests. Only then player/egg/Cameel; R#23 SAT D8h test before multi-actor rendering. No Actions; no physical test in this session.


## 2026-11-21 — Integrated 128KiB MegaROM G3 graphics + mutable 720-frame Level01 scheduler PASS

Starting remote `main`: `a89dcc03a971bd795b84805bcb1296d7e06c53d4`. No HUD, no R#19 split. Two genuinely z88dk 2.5 linker-built **128 KiB ASCII8 and ASCII16** ROM diagnostics now bring together source-derived full SCREEN4/G3 graphics, V9938 palette, 3520-byte Level01 world in **ROM bank3**, a **3520-byte writable RAM mirror** initialized by a C `__banked` function, the existing PNT ring, `world_collision`, dirty queue and 32-row overflow recovery scheduler. Bank switching/16-byte graphics staging occurs outside VBlank; the critical path retains R#23, prepared OTIR/byte writes and SAT.

**Stage 1, graphical banked ROM:** `tests/vdp/screen4_g3_megarom_gfx_probe.c`; generator `tools/mapper/generate_level01_g3_bank3.py`; Tcl/runner `tests/vdp/capture_megarom_gfx_probe.tcl`, `tools/mapper/run_level01_banked_g3_graphics.sh`. **ASCII8 and ASCII16 PASS openMSX 22.0**: 688/688 R#23 pixels, 86/86 PNT rows, 688/688 VR after PNT and SAT, 1024-byte final ring exact, **5760 G3 pattern/color VRAM bytes exact**. Both 21B capture hex `a55a0000b00256b002b00274da0000470000000000`; SHA256 `b191fc1ed966f87ab5cfd77de4cd6a642ffb2f167c340bb5fe015a920cbd44d6`; ROM SHA256 ASCII8 `34a6e0f717e80f7b571cea0bf194b1230443031e113d4f775aaab68662d8d909`, ASCII16 `575d9222e667d95074e8e268e1350b9b8a8f7c290d178c67bc7765fd3a69bfe1`.

**Stage 2, mutable/scheduler banked ROM:** `tools/mapper/generate_level01_g3_mutable_bank3.py`, `tests/vdp/screen4_g3_megarom_mutable_scheduler_probe.c`, `tests/vdp/capture_megarom_mutable_scheduler.tcl`, `tools/mapper/run_level01_banked_mutable_scheduler.sh`. **Both ASCII8 and ASCII16 PASS openMSX 22.0**: 688 scroll pixels over 720 physical frames (32 frozen), **86 PNT row streams, 3 dirty edits transferred, 32 recovery row uploads**, 21 synthetic tile changes, **720/720 S#2 VR after PNT and SAT**, 1024-byte ring VRAM **zero mismatches**, empty dirty queue and overflow latch cleared. Both 24B result `a55a0000b002d00256032015d002d0025600000070cb0000`, SHA256 `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb`; ROM SHA256 ASCII8 `fb4a44a2b92db0a69c92b626d58964599140be462c4cd7fdb7febae0fa6455d3`, ASCII16 `224e67ca4e0c0a546afb30924c3b101e63f0f6130f944feed612543de4c158f5`. A full automated rebuild of both mutable ROMs was attempted, but combined invocation hit the sandbox command timeout after ASCII8; ASCII16 was then executed separately successfully with the same ROM SHA256 and exact result. This is NOT a claimed uninterrupted two-ROM script run.

**Important negative observation:** an earlier non-instrumented G3 readback reported 15 bad bytes; the instrumented version and subsequent trials had 0. Cause unknown; do not conceal it. **Fixed bank headroom** in mutable ASCII8 diagnostic: ~9716 bytes; available RAM ignoring stack ~12513 bytes. Raw 2160-byte pattern blocks are 3x identical 720-byte sectors, same for colors; potentially eliminate 2880 duplicated bytes in a future tested optimization. No original SMS digging/collision classification has been inferred from visual indices.

Full tested source/blob checks, protocol, hashes, limitations and next decision tree: `docs/reports/MEGAROM_G3_GRAPHICS_AND_MUTABLE_SCHEDULER_2026-11-21.md`. Run `sh tools/mapper/run_level01_banked_g3_graphics.sh` then `sh tools/mapper/run_level01_banked_mutable_scheduler.sh` with existing pinned toolchain. DevLab snapshot lacked tracked `games/PenguinLand/assets/level01_sms_cram.bin.b64`; it was restored from GitHub blob `4d28b4f5ed9e43844e361b611280e5e354b427b1` before reproducible build. Do not assume every old snapshot contains all current `main` inputs.

**Next:** verify G3 VRAM readback after the full 720-frame mutable benchmark or capture visual; then the mandatory full-screen R#23 / SAT raw Y=D8h sweep before rendering multiple actors, followed by source-derived playable egg/Cameel/terrain. No GitHub Actions or hardware tests. The test ROMs contain synthetic mutations, not playable gameplay.


### Host DevLab regression verification (2026-11-21)
In the restored **local snapshot**, `sh devlab/validate-local.sh` initially failed because `actor_sim.c` and `actor_sim.h` were absent locally; both exist on GitHub `main`. Restored exact versions (blob IDs `3b4f56cb9bbd7a63895df30f12e24aded89937bb` and `34efca1f5568a802f22c21a9924b41ad1fcfde02`) and then obtained **45/45 PASS** (host suite in this snapshot). Validation log SHA256 `81623d9c1c3fb7fbbff0c51b35dfebd0307aeb5be31577997f6a009f052e7a23`. Do not misclassify missing snapshot inputs as runtime regressions; do not claim the 45 tests represent all possible remote tests. The two newly added MegaROM diagnostics remain distinct openMSX tests with exact results already recorded. 


## 2026-11-21 — URGENT GitHub Actions quota protection: manual-only workflows

The GitHub Actions quota was reported ~90% consumed after many sequential source commits. Investigation found that `.github/workflows/rom-build.yml` auto-triggered on `push` to `main` for `tests/**`, `tools/**`, game sources etc.; `.github/workflows/openmsx-diagnostics.yml` chained via `workflow_run` after successful ROM Build; `.github/workflows/toolchain-ci.yml` also had a push trigger. **Publishing one file per commit unintentionally caused excess CI activity.** Not triggering `workflow_dispatch` was insufficient to avoid quota use.

**Remediation COMMITTED and VERIFIED on remote `main`:**
- `.github/workflows/rom-build.yml` changed to **only `on: workflow_dispatch`**, commit `10b4a1943b206c47a56a5737818ecb104ca38d0f`.
- `.github/workflows/openmsx-diagnostics.yml` removed `workflow_run`, retaining **only `workflow_dispatch`**, commit `ce84fbf1d1ca7ffa1312160c9405419a9abba59f`.
- `.github/workflows/toolchain-ci.yml` removed `push`, retaining **only `workflow_dispatch`**, commit `d68d0f665eaf671d8412743ef706bdd05e7e42c2`.
- Fetched all three YAML files again from `main` and parsed their top-level trigger blocks: all three expose **exactly one event: `workflow_dispatch`**. No GitHub Actions were intentionally dispatched for this fix.

**Mandatory ongoing policy:** all routine builds, testing, and emulation are **LOCAL** in the existing pinned DevLab. Do not restore automatic `push`/`workflow_run`/schedule triggers. Remote CI is exceptional, must have a specific technical necessity and **explicit user agreement before any manual dispatch**, given quota exhaustion. Prepare and validate changes locally and publish in **one coherent commit/batch** when possible; never again commit individual files repeatedly without considering CI triggers. These manual-only YAML changes are a priority protection and must survive session handoff. The three affected workflows are now inert on ordinary pushes; other repository workflows (if any) require separate inspection.


## 2026-11-21 — G3 MegaROM graphics audit and SAT D8h full-screen regression completed

**New milestone, validated LOCALLY with pinned z88dk 2.5 / openMSX 22.0.** Starting remote `main`: `bcd22419dd16516746c245656779b945ad5b4bc7`. Detailed source, setup, evidence, SHA-256 and next decision tree: `docs/reports/MEGAROM_G3_ATOMIC_VDP_AND_SAT_D8_2026-11-21.md`.

### Full combined 720-frame MegaROM graphics regression
New test `tests/vdp/screen4_g3_megarom_mutable_gfx_readback_probe.c`, Tcl `tests/vdp/capture_megarom_mutable_gfx_readback.tcl`, runner `tools/mapper/run_level01_banked_mutable_gfx_readback.sh`. Both **128 KiB ASCII8 and ASCII16** were rebuilt and rerun **twice**, exact identical hashes. Includes bank3 immutable graphics and world, RAM mutable WORLD, actual 688 pixel scroll over 720 physical frames, 86 PNT row uploads, 3 dirty updates, 32 recovery rows, **720/720 S#2.VR after PNT and SAT**, final PNT ring 0/1024 mismatches, and **both target C and independent openMSX VRAM checks 0/5760 G3 pattern/color mismatches**. 29B result `a55a0000b002d00256032015d002d0025600000070cb0000000000007e` with last `7E` final capture-completion marker. ROM SHA256 ASCII8 `0c0794f36d5a5aff2f62fb8037d254e99d39418623e705a642fe10cb2a655d1d`, ASCII16 `677c462cd97e12e7a529488392c74ecf24826fafa787833baf20f6c4ed6b0f35`; result SHA256 `3d59ecd80b034ed6e47a38a0a3b2ed835f38db6d0393ddc260c86985f6c07e1f`.

**Negative control:** unguarded ASCII16 graphics uploader really left 16 VRAM bytes at **6170h–617Fh** equal to zero, producing 15 mismatches, independently observed using openMSX debugger VRAM. New uploader performs ROM bank-3-to-RAM staging **outside DI**, then VDP address programming + 16 data writes **inside DI/EI**; graphics verification reads are similarly guarded. After correction both mappers passed twice. Interrupted VDP transactions are the leading cause hypothesis; do NOT assert a traced IRQ root cause. Audit remaining VDP setup/ROM upload calls for atomicity.

### SAT D8h video proof and helper
`tests/vdp/screen4_sprite_sat_terminator_probe.c`, capture Tcl and `tools/run-screen4-sprite-sat-terminator-probe.sh`: 9 ROM2 16 KiB tests of first SAT sprite raw Y `D7h/D8h/D9h` × R#23 `0/192/255`. Screenshots show second sprite **visible** for D7h and D9h, **suppressed** for D8h (white RGB 255,255,255 vs background blue RGB 43,43,255), confirming raw SAT terminator behavior in full-screen Sprite Mode 2. **Penguin Land has NO HUD**; no R#19 involved.

`src/backend/msx2/sprite_sat.{h,c}` implements conservative exact `sms2msx_sat_fullscreen_world_y()`: `(world_y-1)&255`, reject 0xD8 and leave output unchanged; no silent ±1px approximation. World Y=217/473/729 are forbidden in 880-pixel level. Higher-level actor renderer must decide explicit clipping/approximation; compact active SAT and deliberate final `D8h` marker needed. `tests/test_msx2_sprite_sat.py`: 877 representable coordinates × all 256 R#23 values + 3 excluded positions; **local DevLab test suite 46/46 PASS**, log SHA256 `fe219fa6e76707c4985825ac22e043dfab7752e6242bb3296bf8ba40076e1f33`.

**Next objective**: reuse validated VDP transaction guard in rendering library and design player+egg+Cameel SAT writer (active list, visibility, D8 explicit policy), then derive authentic SMS terrain and actor rules before playable logic. No false assumption that synthetic tile edits are genuine SMS rules; no physical timing claims. Preserve all three workflows **manual-only**, NEVER trigger GitHub Actions without explicit approval because user already used ~90% of quota. **No Actions used for this work.**

## Jalon éditeur ASCII8

- Source du lot 38a432c. Profil Z80 SCREEN 5 blit, cadence auto, ASCII8
  seul et cartouche 256 Kio.
- ROM locale dans validation-locale/video-outputs-editor/screen5-blit/candidate/.
  SHA-256 ASCII8 474a1ed5a10a9a837d3ce3992bec9a8a16cb8700a7447c557c1cc0a48ea65987.
- openMSX a validé la peinture dans les deux volets, le compteur de gomme,
  le slot RAM, la collision en playtest, Échap et le rechargement. Le
  parcours du niveau 1 atteint le niveau 2 sans dépassement VBlank.
- La sauvegarde persistante et les 15 slots de la SMS restent à porter.
  La banque 15 reste libre. Le code fixe approche sa limite de construction.

## Jalon 15 emplacements éditeur

- Source 75d5835, SCREEN 5 blit, cadence auto, ASCII8 seul, 256 Kio.
- ROM locale dans validation-locale/video-outputs-editor-slots/screen5-blit/candidate/.
  SHA-256 09baeed3b2b5af7e3f5b003567ab51129cc3de9da7b2f590709015e26c1b1d58.
- Les slots 01 et 15 conservent deux cartes et deux compteurs de gomme
  distincts après une partie personnalisée et un passage en campagne.
  Le tableau d'attente utilise la page VRAM 3. La sauvegarde en VRAM
  est volatile et ne survit pas à un redémarrage.

## Jalon test sonore caché ASCII8

- Source 7f4219b, SCREEN 5 blit, cadence auto, ASCII8 seul, 256 Kio.
- ROM locale dans validation-locale/video-outputs-sound-test/screen5-blit/candidate/.
  SHA-256 4ca3981d9043086bb979858a690cb5788191b08eb16fbaf6c96c07bb5a4ad1ec.
- openMSX a validé le code d'origine au clavier, les quinze libellés, les
  quatorze demandes audio et le retour automatique au titre par EXIT.
  Le contrôle manette passe par le BIOS MSX. Les cinquante manches
  restent sélectionnables directement dans cette version de test.

## Analyse SMS de Ghouls ’n Ghosts v1.2

Base 18fe966. Depuis games/GhoulsNGhosts, suivre README.md pour générer les sources et ressources hors dépôt avec reproduce.py et la ROM privée. Le contrôle sur Python 3.12 confirme 262 144 octets identiques, 136 cas ciblés, 114 blocs et 4 224 sondages. Les 22 départs injectés sont distincts des trois parcours ordinaires. Voir PLAN.md et MOTEUR.md pour les limites. Aucun changement de cible MSX2. Le plugin générique est sous tools/sms-z80.

GNG14D: double tampon SAT réel validé sur deux routes (376 publications, 245 commencées CE actif), mais débit zone1 en baisse (14,151→12,537 SAT/s). Témoin GNG14B conservé. Suite: profilage de la validité des motifs/couleurs live et des poses par slot, éliminer les transferts redondants. [Rapport et outils reproductibles](games/GhoulsNGhosts/GNG-14C-TARGET-ARCHITECTURE.md).
