## 18 décembre 2026 — GNG13I, propriété indépendante des sauvegardes

- Verrou global des sauvegardes entraînant de longs intervalles de publication en GNG13F. Deux pools bitmap, coordonnées immuables par bande et renouvellements vérifiés pendant un nettoyage suspendu; restauration tronquée corrigée par initialisation du descripteur. Critère de release: traces logiques et pages exactes, mutations et pause conformes, gain de cadence graphique et aucun nouveau long intervalle. Résultats graphiques encore insuffisants. Dossier [GNG13I](../games/GhoulsNGhosts/GNG-13I-BACKUP-OWNERSHIP.md).
- Suite: examiner les intersections de bandes avant effacement, puis mesurer les préfixes de descripteurs bitmap résidents. Intégrer au moteur une recette seulement après mesure et validation aux entrées réelles.

## 18 décembre 2026 — GNG13J, géométrie du défilement

- Sélection de sauvegardes à restaurer par intersection, préfixes sûrs vérifiés, réduction des HMMM en utilisant la page précédente propre. Invalidation conservative lors de la première mutation en zone0; 282496 octets HMMM économisés avant mutation. Aucun gain assez robuste pour remplacer le témoin. [Mesures et scripts GNG13J](../games/GhoulsNGhosts/GNG-13J-DIRTY-SCROLL.md).
- Pas de préfixe identique de génération acteur dans le corpus réel: écarter un cache de ce type et mesurer le regroupement horizontal des commandes bitmap.

## 18 décembre 2026 — GNG13K, regroupement des commandes bitmap

- Recette V9938: deux cellules 8x16 adjacentes, mêmes Y et progression contiguë de source/destination, autorisent une sauvegarde HMMM de l'union 18x16 et un LMMM 16x16 transparent. Le descripteur de restauration doit encoder la paire, consommer deux slots et garder l'ordre inverse; tester singles intercalés, chevauchement, bords et limite de slots. 188 paires vérifiées en parcours et fixture 16 cellules exacte. Gain zone1: 55.151 ticks/s et 13.460 publications SAT/s. Option du build `GNG_BITMAP_PAIR=1` et un candidat ASCII8 1 Mio GNG13K, reconstruction complète bit-identique, mutations, naturel, sorts et pilote audio validés. [Rapport](../games/GhoulsNGhosts/GNG-13K-BITMAP-PAIR.md).
- Intégration future au scheduler asynchrone: propriété immuable de l'union sauvegardée et de son masque pendant la préparation de page; adapter le clipping et la restauration des transactions avant toute promotion commune.

## 18 décembre 2026 — GNG13L, transactions des sauvegardes groupées

- Masque immuable des paires avec coordonnées dans VRAM, deux pools indépendants, restauration groupée ou coopérative vérifiée par oracles de commandes, bandes et pages. Deadline réelle échantillonnée en IRQ, invalidation mutation et pause validées sur deux profils. Aucun gain stable des publications par rapport à GNG13K. [GNG13L](../games/GhoulsNGhosts/GNG-13L-ASYNC-PAIRS.md).
- Prochain axe: copier principalement depuis la page cachée propre en place, avec une petite copie du front. Qualifier l'overlap DIX et protéger les régions encore source du HMMM contre les uploads CPU, avant intégration au jeu.

## 18 décembre 2026 — GNG14A, HMMM en place et fence des arêtes

- Fixture générique 50/60 Hz, DIX dans les deux sens, 65536 octets exacts sur routes protégées et 1536 incorrects par contrôle volontairement concurrent. Intégration expérimentale zone1: ancienne page propre et garde des lignes source validées; variante dirty+cache économise 100480 octets sur les copies en place mais cadence logique légèrement inférieure au témoin. [GNG14A](../games/GhoulsNGhosts/GNG-14A-INPLACE-SCROLL.md). Reprendre le profilage CPU/VDP avant nouvelle optimisation.

## 18 décembre 2026 — GNG14B, motifs de lance

- Réutiliser le masque vérifié de la moitié droite, lire la gauche dans 32 octets de scratch exclusifs et émettre les deux moitiés d'un sprite contigu en un OTIR. Évite lecture et remplissage redondants. Sept cas fixture, 295 sorties exactes, 77 octets de ROM modifiés. SAT moyenne zone1 −8.76%, naturel/plantes/sorts PASS. Option `GNG_LANCE_DIRECT=1`, candidat GNG14B. [Rapport](../games/GhoulsNGhosts/GNG-14B-LANCE-SAT.md).

## 17 décembre 2026 — GNG08C, compaction sans perte et budget SAT

[Qualification GNG08C](../games/GhoulsNGhosts/GNG-08C-VALIDATION.md) : lance 3 -> 2 slots, 336 -> 228 lignes potentiellement rejetées à source identique, 7 tests synthétiques PASS, référence Gearsystem et non-régression. Primitive hôte générique `tests/framework/sprite_scanline.py`, contrat de compaction et capture bancarisée dans [FRAMEWORK_SPRITE_PRESENTATION.md](FRAMEWORK_SPRITE_PRESENTATION.md). Fusion spécialisée, saturation simultanée et matériel réel encore ouverts.

## 17 décembre 2026 — GNG08B, contrat réutilisable des sprites

Charge : 46 variantes précalculées, aucune mutation de palette commune; preuves Gearsystem/openMSX, limites et reproduction dans [GNG08B](../games/GhoulsNGhosts/GNG-08B-VALIDATION.md). Le [contrat de présentation](FRAMEWORK_SPRITE_PRESENTATION.md) capitalise l'opacité source, la propriété des cellules, les clés de cache, l'animation de palette et les budgets SAT. Qualification partielle, pas de promotion de code spécifique au cœur. Piste de scrolling fin, sécurité R18/CE et masques dans [GNG10/11](../games/GhoulsNGhosts/GNG-10-SCROLL-R18-RESEARCH.md).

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

# Lots de consolidation SMS2MSX

Consigner les écarts et les optimisations dès leur découverte. Rassembler les changements liés avant de compiler le candidat de validation. Livrer une ROM par lot, au profil demandé. Une compilation isolée convient à un changement seul ou bloquant. Associer chaque entrée à une preuve et à un critère de validation.

| État | Sujet | Preuve et critère |
|---|---|---|
| Validé | Appui bref sur un VBlank sans tick | À 30 ticks sur un affichage 60 Hz, la démo retient l’appui sur N jusqu’au prochain tick après relâchement. Le replay confirme une seule livraison de l’appui. |
| Validé | Lecture commune du bouton 2 | Penguin Land partage la lecture de N et du second bouton des deux ports. Les replays vérifient le titre, les codes et l’éditeur. |
| Validé | Marge du code fixe de Penguin Land | Initialisation vidéo déplacée en banque 4. La fin du code fixe passe de $5EF8 à $5E38, soit 192 octets récupérés. Replays de la manche 1 et de la finale validés. |
| Validé | Chargement des bitmaps compressés | Le packer hôte et le décodeur V9938 partagés ont été vérifiés dans la démo autonome, sur deux adresses VRAM qui diffèrent par le bit 16. |
| À qualifier sur le prochain jeu | Cadence, graphique et son sur des actifs indépendants | Compiler le nouveau port depuis ses propres entrées, reproduire une scène SMS et comparer les événements, les ticks et la VRAM en MSX2. |

Référencer les commandes, les hashes et les résultats des lots livrés dans `NEXT_SESSION.md`.

## 2026-12-13 — Ghouls v1.2, MSX2 natif et régulation du rendu

Base e2b1d86, routines partagées 45fc2c2, SCREEN 4 ad83951, variantes adaptatives ab95f69. Protocole, commandes, carte mémoire et écarts dans [le rapport du portage](../games/GhoulsNGhosts/msx2/README.md).

- make framework-check passe pour les tuiles synthétiques, les entrées ROM2 et les quatre profils de démo à 50/60 Hz. Le jeu sélectionne 60 Hz. Les autres jeux historiques n’ont pas été rejoués dans cette campagne.
- Sur le témoin, 22 chargements injectés par mapper, 44 comparaisons de 2 336 octets sans différence. Les parcours naturels des variantes adaptatives couvrent démarrage, déplacement, saut, bouton 1 et pause. Quatre essais adaptatifs et 20 contrôles VRAM du mode bitmap réussis. Son contrôlé par registres AY. Pas de matériel réel.
- Correctifs du retour d’interruption, de la décompression RAM, des entrées au clavier, de R5 et de R8. Accélération de la copie de colonne, cache des lignes de couleur, saut adaptatif mesuré sur 1984. Les transitions du jeu complet, la divergence au 125e appel et le retard de la caméra en mode bitmap restent ouverts.

SHA-256 des fichiers locaux sous build/gng

```
51ccb0741038dec1c3e7171ad21606c1eb2115282da2df7a4671563b91b8c390  gng-ascii16-s4.rom
736d05d33559a11472446a71a28fbfa3ba3e1e84950d29f8acd501cdf5ff3495  gng-ascii16-s5.rom
8bf864ee4c983d6edd4e899a86d029d8ca4cf70b3b3cf45f946d5411c89f0cd4  gng-ascii16.rom
d64d880eac360e71fc702365ad5efe40276a215c65689da6743feb0dddad1273  gng-ascii8-s4.rom
991f525a21f5814bea2d70748aebf5b1c1af79758596992e91d53d06a8b60d83  gng-ascii8-s5.rom
04f9b93a5ec85cd8f34b9b95350e94608349ccbbbd610a6a51088fa7f6bd9c94  gng-ascii8.rom
```

## 2026-12-13 — Défilement prédictif SCREEN 5

Base 9b8f1a7. Rejouer build.py, cadence.py avec la référence SMS_WALK et verify.py -s5 selon games/GhoulsNGhosts/msx2/README.md. Sur les deux mappers, 298 appels contre 299 SMS, écart maximal avant R18 de 9 pixels contre 22, 20 pages vérifiées sans différence. Premier écart de simulation au 125e appel. Test limité au couloir initial. Captures optionnelles.

4ae1c5b5e025abbd561b5b4ec210f64dfb1c269a581ee1c39dfe70e968572461  gng-ascii16-s5.rom
6fa1131569a74dc0557d9947564d0a3915795b3ac6fdc4b78acfbf9383fe47f4  gng-ascii8-s5.rom
## 13 décembre 2026 — Synchronisation de la marche

L’écart au 125e appel est résolu. Base 6883037. Le test actors.py aligne le départ par C049 et les huit parcours de 300 appels passent après correction du transfert 29A1. Voir games/GhoulsNGhosts/msx2/README.md pour le protocole. Prolonger la comparaison aux actions et aux transitions. Les anciens diagnostics du 125e appel sont historiques.

Les quatre parcours verify.py passent avec les contrôles clavier et pause, dont 20 pages bitmap en SCREEN 5. SHA-256 des variantes adaptatives
    3492f62f0840fc3f59a6c89175a2a99746d8b1902b6862f97ca17124d325c0ee  gng-ascii16-s4.rom
    5b6c8430382aad921e79ae0aab12d1b6f7c74a4ed4b46b9f1eb8d2945daa75ed  gng-ascii16-s5.rom
    fa0e4c9552763cc6446841b193fb5485b720f11a124f9cd2ea4aa07728018cf6  gng-ascii8-s4.rom
    a0e2af6f331c1ea077b4aa6c8ccfcbc7cbdb508429121df332e2a224d349f30f  gng-ascii8-s5.rom
## 13 décembre 2026 — Préversion contrôlée

Tests a93a3cc sur les binaires inchangés de 6b7494d. Lancer preflight.sh selon games/GhoulsNGhosts/msx2/README.md. Les quatre variantes passent le parcours injecté de 600 mises à jour et le retour naturel au titre suivi d’une seconde partie. 88 contrôles de chargement et 100 contrôles du bitmap réussis. Les empreintes restent celles du lot synchronisé. Priorité suivante, valider le passage naturel de la zone 0 à la zone 1 et les boutiques. Aucune validation physique.


## 13 décembre 2026 — Deux couloirs SCREEN 5 et retour des boutiques

Passage 0 → 1 au clavier en 1 678 appels sur les quatre cartouches. Les 234 pages contrôlées sur ce trajet concordent. Les deux menus retrouvent le mode de jeu après le choix. Les entrées des boutiques, les huit zones de boss et la fin sont forcées dans les tests. Voir preflight.sh et le README MSX2. Suite à vérifier en partie continue, dont le passage au premier boss et les portes, puis sur matériel.

```
3492f62f0840fc3f59a6c89175a2a99746d8b1902b6862f97ca17124d325c0ee  gng-ascii16-s4.rom
4392e3b8155f81ce76df89a47429531545533612ef33df28c9afe34e3a242a34  gng-ascii16-s5.rom
fa0e4c9552763cc6446841b193fb5485b720f11a124f9cd2ea4aa07728018cf6  gng-ascii8-s4.rom
736a324e88e8d2501d6b664e2077a985754e378c5f366ff3d9bc6c2af29e1f98  gng-ascii8-s5.rom
```

## 13 décembre 2026 — Compactage depuis 57d2e77

Construction ASCII8 par défaut avec build.py et la SMS v1.2. Comparatif complet avec --all. SCREEN 5 passe de 1 024 à 640 Kio par déduplication sans perte de 1 440 blocs. SCREEN 4 inchangé. Voir README MSX2 pour la cadence, les contrôles audio et les limites matérielles.

```
fa0e4c9552763cc6446841b193fb5485b720f11a124f9cd2ea4aa07728018cf6  gng-ascii8-s4.rom
dc4ce70d0d2d68bcb94415d68fd9e6a811b239b2da7e0c85ea6108afe560f614  gng-ascii8-s5.rom
```

## 13 décembre 2026 — Depuis 305099d, compression et contacts

ROM hybride de 576 Kio. Les 1 440 blocs restent identiques. Le correctif de C800 rétablit les 4 341 résultats de 2F46 sur 1 800 appels joueur. Campagne preflight.sh complète réussie avec les deux mappers. Voir games/GhoulsNGhosts/msx2/README.md et docs/VDP_PROBE.md. Essais de palette, cache, sprites OR et changement de mode séparés du jeu. Raccord instable et validation physique en attente.

```
b6cb0e1fcd5348ccf91e2892458cc5be273bba31ef5ca691cef7b33af438895f  gng-ascii8-s4.rom
3f972cd1d7608be3bf5e60669ffbb6801ac3d8a17e88cd9bcdb5aec6330f7ba7  gng-ascii8-s5.rom
21ec07cd2863d6557022719462549c324c42186031a5a31fa52de063380ca2e9  gng-ascii16-s4.rom
6cb2dc4f23f8fee6306125ebc43d06b15b700076bd75767af671a039e0eef576  gng-ascii16-s5.rom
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

## 13 décembre 2026 — Hybride SCREEN 5 en 512 Kio après 4c26c0c

Construction avec build.py et --all sur GNG-v1.2.sms. Les six variantes sont construites et les quatre adaptatives sont reproductibles. Les 240 colonnes de décor et les références de cache sont identiques au lot 576 Kio. Les vues initiales utilisent les 335 mêmes tuiles que le défilement. En ASCII8, le premier appel en 1984 arrive 83,4 ms plus tard à départ identique (B7A9, C049 = 90). Ensuite, 299 appels et 179 présentations omises en cinq secondes, comme auparavant.

Contrôles réussis avec les références SMS existantes via actors.py (deux départs, --actions et --route), cadence.py, transition.py, lifecycle.py, shops.py, bosses.py, ending.py, video_features.py et verify.py -s5. Les 22 chargements de zone passent sur les deux mappers hybrides. audio_check.py passe en ASCII8 hybride. La comparaison de 1 800 mises à jour retrouve les 4 341 résultats de contact. Le jeu reste en SCREEN 4 au-delà des deux couloirs. Validation physique et parcours intégral encore ouverts.

```
21ec07cd2863d6557022719462549c324c42186031a5a31fa52de063380ca2e9  gng-ascii16-s4.rom
210f8e0abe0e37a7827d98854523a060fbe24286e1ca337e4184a8f99a9bb001  gng-ascii16-s5.rom
b6cb0e1fcd5348ccf91e2892458cc5be273bba31ef5ca691cef7b33af438895f  gng-ascii8-s4.rom
dbccac963eedc9cd4b5f9b3c77fccafef9ad99f599f169d74b02340054b2d84f  gng-ascii8-s5.rom
```

## 2026-12-13 — Affichage de Ghouls après aa30898

Le test logique en 1984 laissait passer une corruption du titre et des écarts de phase entre la page du décor et la table des sprites. Ajouter au contrôle des collisions un relevé de chaque rafraîchissement, y compris les présentations sautées. Le rejeu visual_replay.py utilise le clavier et lit la palette, le message de départ, R18 et les coordonnées des cœurs. Il ne modifie aucune donnée de jeu.

Le traitement des couleurs par ligne se fait à la construction. Le titre complet, la vue de départ et la copie de cache sont préparés avant affichage. Les essais ont isolé deux sauts résiduels de trois pixels lors des transferts de bord. Écrire R18 avant le transfert a supprimé ces deux sauts sur le rejeu. Recaler la table déjà envoyée avant chaque bascule de page a aussi évité trois sorties partielles des cœurs à droite. Le coût reste mesurable sur la cadence logique. Les détails et limites figurent dans games/GhoulsNGhosts/msx2/README.md.

## 2026-12-13 — Couleurs et poses après e93316e

Le défaut du texte venait de la réduction de couleurs après décodage. Le contrôle ROUND compare la VRAM et la palette actives au rendu des quatre plans de la capture SMS. La table de noms du jeu doit être complète avant conversion. Déclencher cette conversion sur le seul chargement de la police cassait le retour de pause et de boutique.

Le contrôle par descripteur doit couvrir la table entière. Le relevé à la mise à jour 170 a révélé une lecture de la pose A56A en banque 7, après six descripteurs de grandes poses en banque 10. Les 82 poses sont désormais préparées et contrôlées dans les deux orientations. Les objets des deux premiers couloirs utilisent les mêmes principes de couche additionnelle et de conservation de la silhouette quand le V9938 sature. Voir pose.py, details.asm et video_features.py.

Après accélération, divergence en C553 au 874e appel sur le trajet injecté. Le traitement de la file C800 à la fin des deux chemins du régulateur restaure les 4 341 résultats de contact. Vérifier la file de transferts et les états des acteurs à chaque optimisation, même si le nombre d’appels du joueur est satisfaisant.

## 13 décembre 2026 — Motifs dynamiques et débordement de la table

Distinguer un objet dessiné par écritures de noms d’un sprite matériel. Le coffre de Ghouls est émis par 5E7C. Une correction limitée à la table de sprites le laisse invisible. Contrôler les deux pages et les motifs complets après bascule. Sur le même trajet, la liste C200 contient jusqu’à 28 cellules. Le test synthétique de video_features.py demande de retrouver les vingt cellules hors joueur en quatre présentations avec huit cellules joueur préservées.

Le relevé des indices par bandes de 32 lignes sur les deux couloirs montre que 3 et 13 sont absents du décor. Le rouge 13 appartient au HUD. Le port argenté réutilise 3 pour le bleu sans interruption de ligne. Un changement de palette par bande ne corrigerait pas la position des pixels à l’intérieur d’une ligne de sprite. Aucun changement de mode ni tramage temporel des couleurs dans cette version.

## 13 décembre 2026 — Après 8a8d769, destruction des coffres et continuité des couleurs

Les séquences de 5E7C passent de AA–AD à AE–B1, puis à des motifs de terrain utilisant la palette de fond. Pour la zone 0, traiter les paires 00/00, 11/11 et 38/38 du flux C800 sur les deux pages. chest_check.py injecte les impacts dans le bit 6 de l’état en 559E et observe les pixels de la page active du premier coffre. La seconde restauration de terrain reste à contrôler en partie.

La conversion des objets statiques à partir du motif 60 optimise les seize lignes ensemble à la construction. Le coût pénalise les ruptures entre pixels verticalement voisins dont l’encre de référence est identique. Pour 2 502 voisinages de même encre visible après conversion de palette sur les deux couloirs, les ruptures artificielles passent de 446 à 35 avec couche de détail et de 1 023 à 117 sans elle. En contrepartie, les pixels de couleur différente de l’encre attendue avec détail passent de 1 363 à 1 468. Mesure des motifs hors composition, sans pondération par fréquence en jeu.

## GNG14K — Ordonnancement VRAM et files sources

Fractionnement des jobs immuables et contrôle des accès VRAM généralisés à 20 zones. Le budget 32 équilibre le rythme logique et les publications, les petits budgets ralentissent la publication du décor. Le replay clavier des zones avancées et le tirage `LD A,R` normalisé dans un oracle distinct permettent de localiser trois écarts de cadence. Les portes SMS CD3A/CA20 rappellent que les files sources exposent leur disponibilité à la logique des acteurs. Mesurer leur service original, puis reproduire sa cadence de manière indépendante du coût du renderer cible. Voir [rapport GNG14K](../games/GhoulsNGhosts/GNG-14K-WIDE-BUDGET.md).

## GNG14L — Service de transfert et logique

Les queues de transfert source CD3A/CA20/C800 et leur priorité 0684 sont observées par les acteurs SMS. Le renderer MSX2 fait varier les IRQ physiques et donc la disponibilité de ces queues. Le candidat général exécute le service source exactement une fois après chaque tick, dans le VBlank précédant la publication normale ou en fin de tick rattrapé. Les références sources alignées sur la phase et le registre R montrent 1 800 ticks d’acteurs exacts dans les trois zones qui divergeaient précédemment, et un flag CA20 transitoire au tick 438 de la zone 14, sans écart d’acteurs. Voir [rapport GNG14L](../games/GhoulsNGhosts/GNG-14L-SOURCE-QUEUE.md).
