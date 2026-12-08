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
