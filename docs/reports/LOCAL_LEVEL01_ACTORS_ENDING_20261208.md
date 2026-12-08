# Acteurs et fin du niveau 1 sur MSX2

Le candidat `540f8a1940754856620bea5e1a2f3a8ee4674961` est construit avec z88dk 2.5. Le lot local `validation-locale/level01-final` contient les deux ROM, les maps, le manifeste SHA-256, l’archive source et les preuves openMSX 22.0. La ROM d’origine privée sert à générer les données et reste à son emplacement local.

| Mapper | SHA-256 de la ROM jouable | Fin du code fixe |
|---|---|---:|
| ASCII8 | `dd5dc6976dc484c53762c0dc7dd2a4c3bbac88e45a4c334eb4c13f16a317adda` | `5DA7h` |
| ASCII16 | `bef10cff9e8c2995a521a29f412c474daf50d1e7ec9175cd46684156699c288d` | `5D88h` |

Régler `SMS2MSX_ORIGINAL_SMS_ROM` sur la ROM d’origine et charger l’environnement du DevLab. Depuis le dépôt local, lancer la construction puis le parcours.

```sh
SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' SMS2MSX_B2_LIVE=1 \
  SMS2MSX_EGG_PLAYABLE=1 SMS2MSX_ONEGG_EXPERIMENT=1 \
  sh tools/mapper/build_level01_playable.sh
python3 tests/openmsx/validate_penguinland_level01_actors.py \
  --rom-dir build/penguinland-playable --output build/level01-replays \
  --cases route blocks cameel ending
```

## Code source SMS repris

- `Round_TimedSpawn`, `Cameel_Update` et `CameelBrick_Update` pilotent le délai de 2048 services, le vol et le projectile.
- `Gangow_Update`, `Rock_Update` et `Bomb_Update` sont raccordés aux objets de carte. L’affichage de Gangow utilise ses descripteurs de marche, d’attente, de demi-tour, de contact et d’impact.
- `Penguin_Dig` et `Gfx_FrameUpdates` alimentent les overlays 80/A0. `SlideBlock_Move` et `FallBlock_Fall` utilisent le pool partagé de trois blocs mobiles. Le scheduler VDP transporte les écritures de terrain.
- `Egg_Roll` fournit le contact C0, `BlockBreak_Register` fixe la capacité à cinq entrées et `BlockBreak_Animate` utilise le pas de 16 services. `BlockBreak_Finish` révèle les objets bonus 3Ah, identifiés depuis la table de la manche 1.
- `Ending_Run` fournit le décompte, le passage des trois personnages, la réaction de l’œuf et l’animation du panneau. En niveau 1, `Ending_Draw` ajoute 3 000 points au bonus de temps.

## Replays

| Contrôle | Type | Résultat |
|---|---|---|
| Niveau entier | Clavier depuis le démarrage à froid de la ROM normale | Quatre victoires au service 3 837, trois vies, 6 700 points, panneau de 110 tuiles, aucun dépassement VBlank et aucun échec de la file d’affichage. Le score de 200 avant la victoire reçoit 3 000 points de manche et 3 500 points pour 70 unités de temps. |
| Cameel et projectile | Déroulement normal depuis le démarrage à froid | Apparition après 2 048 services, largage et perte d’une vie si le projectile touche l’œuf. |
| H32 et Gangow | Placement de test, puis saut et poussée au clavier | Le roc glisse, enlève le bloc de terrain, tombe et écrase Gangow. Le score augmente de 200 points. |
| Séquence terminale | Position injectée, déroulement normal ensuite | Le panneau affiche les 110 tuiles attendues et la manche attribue 7 800 points pour un temps de 96. |
| H28 action, contrôle et OnEgg | Clavier depuis le démarrage du scénario H28 | Les traces attestent l’ouverture, la réception de l’œuf et l’entrée puis la sortie de l’état OnEgg. |
| Terrains 80h et A0h | Placement de test, puis Ctrl au clavier | Huit cas couvrent l’activation et la restauration des classes. L’œuf tombe de Y576 à Y624 sur 80h et le pingouin de Y560 à Y608 sur A0h. |

Le replay intégral contient les transitions de clavier et vérifie aussi quatre cellules éloignées de la carte. La fenêtre de télémétrie `D800h–D82Fh` recouvrait la carte de collision. Dans la nouvelle ROM, la plage réservée commence à `DC50h`. Les observateurs résolvent le symbole depuis la map de la ROM. L’architecture SMS2MSX conserve le [contrat de propriété des plages RAM](../FRAMEWORK_ARCHITECTURE.md#reusable-contracts-recovered-from-the-level-1-port).

Sous C-BIOS avec le candidat précédent en ASCII16, les données VRAM étaient correctes alors que les registres de table restaient à leurs valeurs BIOS. Le lot livré masque les interruptions pendant l’initialisation du VDP et valide les registres réels au démarrage et à la victoire. Les pixels RGB des quatre captures de fin sont identiques.

La reconstruction depuis l’archive du commit exact reproduit les deux empreintes jouables. Les builds sans options reproduisent aussi leurs empreintes historiques, `cffd773d…` en ASCII8 et `df926644…` en ASCII16. Les suites historiques Button2, H19/H23, H24 et C0 passent avec la télémétrie relogée. Dans la ROM jouable, la banque 4 emploie `394Ch` octets sur `4000h`.

## Limites de fidélité

Le port jouable est silencieux. L’animation du creusement et la cadence restent à rapprocher du SMS. À 3,58 MHz, la ROM ASCII8 sur C-BIOS MSX2 64K exécute 50 services sans déplacement en 5,88 secondes émulées, soit environ 8,5 services par seconde. La manche reste sur l’écran de victoire. La validation physique reste à faire.

## Comparaison des animations du pingouin avec le Z80 SMS

| État | Séquence SMS en orientation gauche | Port MSX2 au jalon de jouabilité |
|---|---|---|
| Repos | `1479h` sélectionne `01,03,05,03` tous les huit services. Le modificateur d’inversion porte le délai à douze. | Pose `01` fixe et équivalent orienté à droite. |
| Marche | `1471h` sélectionne `07,09,0B,09,07,0D,0F,0D` à partir des bits de la distance cumulée en 8.8. L’inversion sélectionne une autre pose. | Deux poses `07,09` alternent avec l’horloge globale, indépendamment de la distance parcourue. |
| Saut et chute | `Penguin_StartJump` et `Penguin_StartFall` amorcent un délai de quatre services. `Penguin_Air` utilise ensuite `11,13,15,13` par pas de six services. | Pose `11` fixe dans les airs, y compris pendant le contact sur l’œuf. |
| Creusement | L’état 4 aligne le joueur et utilise `1B,1D,1F,1D` deux fois, avec cinq services par étape, avant de rendre les commandes normales. | Le terrain réalise ses phases. L’état d’animation du joueur et son verrou de commandes restent à porter. |
| Contact et étourdissement | `Penguin_TurnLeft`, `Penguin_TurnRight` et les états suivants pilotent des poses dédiées. | Les réactions et le clignotement sont présents. Les poses du pingouin restent celles de la marche ou des airs. |

Les descripteurs de Gangow, Cameel, l’œuf roulant, les bombes et les acteurs de fin viennent des données SMS. Les tests de la manche attestent leur intégration et les collisions ciblées. Une comparaison image par image sur les transitions et les délais reste ouverte.

Avec la conversion actuelle en deux couches, les poses de repos, de marche, d’air et de creusement manquantes porteraient le catalogue ROM de 245 à 371 motifs distincts. Il faut donner plus de capacité aux identifiants de motifs en ROM. Le cache VRAM continue de gérer les 64 emplacements nécessaires aux deux SAT.

## Candidat de cadence `0535a3d`

Le lot local `validation-locale/level01-cadence` contient les ROM, leurs maps, l’archive source et les preuves. Les paramètres de compilation restent ceux du jalon ci-dessus. La reconstruction des deux ROM depuis le commit exact `0535a3dc5b905efea55b815135d737160ff1e2f5` est identique octet pour octet.

| Mesure en temps émulé | Jalon de jouabilité | Candidat de cadence |
|---|---:|---:|
| 50 services sans déplacement sur les quatre configurations | 8,46 à 8,61 services/s | 9,79 à 9,82 services/s |
| Parcours depuis le service 16 jusqu’à la victoire, C-BIOS ASCII8 | 418,34 s, soit 9,13 services/s | 367,59 s, soit 10,39 services/s |

Les quatre parcours complets passent avec trois vies, 6 700 points et zéro dépassement VBlank. Les quatre captures de fin ont les mêmes pixels que le jalon de jouabilité. La chronologie interne de certains ennemis varie avec le temps CPU. Le parcours et les assertions de victoire restent reproductibles. Les deux ROM sans options conservent leurs empreintes historiques.

## Préparation directe et animation de marche

L’écriture directe des bandes du pingouin évite de traverser la liste intermédiaire des couches du joueur. Sur 32 services au repos, la préparation des sprites passe de 32,37 à 29,65 ms. La sonde de terrain Z80 de Gangow conserve les bornes du WORLD et le masquage de la classe E0h. Le temps de son service passe de 11,38 à 10,90 ms. Avec les deux optimisations, le parcours de référence sous C-BIOS ASCII8 prend 307,45 s émulées contre 317,18 s.

La ROM d’animation reprend les huit phases de la marche normale dans les deux orientations. Leur sélection utilise la distance horizontale signée en 8.8, comme `C28Eh` dans le Z80 SMS. Le test `walk` vérifie les huit phases dans les deux sens et lit dans le SAT un motif dont l’identifiant ROM dépasse 255. Le cache conserve 64 emplacements physiques et efface le bit supplémentaire de l’identifiant avant l’envoi au matériel.

Le catalogue jouable de cette ROM contient 283 motifs et 223 palettes. Le coût médian de préparation des sprites, cache et couleurs compris, remonte à 31,39 ms au repos avec les identifiants élargis. Le service entier reste à 83,45 ms dans cette mesure. Le repos animé, les poses d’air et de contact et l’état complet de creusement restent ouverts.

Le lot `idle-phase` ajoute la séquence normale `01,03,05,03` tous les huit services. Le même test vérifie les quatre phases du repos et les huit phases de marche dans chaque sens sur ASCII8 et ASCII16, sous C-BIOS et Sony. Les quatre replays du niveau atteignent la victoire avec trois vies, 6 700 points et aucun dépassement VBlank. L’animation de repos porte le catalogue à 315 motifs et 247 palettes. La mesure au repos donne 83,45 ms par service à la médiane, pour 119,01 ms au maximum sur l’échantillon de 32 services. Ces mesures incluent les changements de poses. Il reste à porter les airs, le creusement complet, les poses de contact et les variantes liées aux bonus.
