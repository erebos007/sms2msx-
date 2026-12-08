# Acteurs et fin du niveau 1 sur MSX2

Le candidat `553d685` est construit avec `SMS2MSX_B2_LIVE=1`, `SMS2MSX_EGG_PLAYABLE=1`, `SMS2MSX_ONEGG_EXPERIMENT=1` et les deux mappers. `SMS2MSX_ORIGINAL_SMS_ROM` désigne la ROM privée vérifiée de Penguin Land. Les pièces de preuve locales restent sous `validation-locale`.

| Mapper | SHA-256 de la ROM jouable | Fin du code fixe |
|---|---|---:|
| ASCII8 | `7100975a1191096c9732fd967c5b822518134313a3a42a697285294cfbae211b` | `5DA2h` |
| ASCII16 | `1af112affa86b86bf32ebcc816e0b23990244f061cbd86c3b365e95b264a9cb3` | `5D83h` |

## Code source SMS repris

- `Round_TimedSpawn`, `Cameel_Update` et `CameelBrick_Update` pilotent le délai de 2048 services, le vol et le projectile.
- `Gangow_Update`, `Rock_Update` et `Bomb_Update` sont raccordés aux objets de carte. L’affichage de Gangow utilise ses descripteurs de marche, d’attente, de demi-tour, de contact et d’impact.
- `Penguin_Dig` et `Gfx_FrameUpdates` alimentent les overlays 80/A0. `SlideBlock_Move` et `FallBlock_Fall` utilisent le pool partagé de trois blocs mobiles. Le scheduler VDP transporte les écritures de terrain.
- `Egg_Roll` fournit le contact C0, `BlockBreak_Register` fixe la capacité à cinq entrées et `BlockBreak_Animate` utilise le pas de 16 services. `BlockBreak_Finish` révèle les objets bonus 3Ah, identifiés depuis la table de la manche 1.
- `Ending_Run` fournit le décompte, le passage des trois personnages, la réaction de l’œuf et l’animation du panneau. En niveau 1, `Ending_Draw` ajoute 3 000 points au bonus de temps.

## Replays

| Contrôle | Type | Résultat |
|---|---|---|
| H28 action·contrôle et OnEgg | Clavier depuis le boot du scénario H28 | Les douze replays passent sur C-BIOS MSX2 64K et Sony HB-F1, ASCII8 et ASCII16. Les traces sont sous `egg-supports`. |
| Fin du niveau 1 | Position terminale injectée, déroulement normal ensuite | Les quatre combinaisons affichent 110 tuiles de panneau et le score 007800 pour un temps entier de 96. Aucun dépassement VBlank n’est relevé. Les traces sont sous `ending/injected`. |
| H32 et Gangow | Placement de test, puis saut et poussée au clavier | ASCII8 sur C-BIOS. Le roc traverse les états 22h et 25h, retire le terrain initial, puis le Gangow disparaît et le score BCD monte de 000200. La trace est sous `moving-blocks`. |
| Début de la manche | Clavier depuis le boot de la ROM normale | Plusieurs chutes, poussées et creusements vérifiés jusqu’à Y224. Les essais suivants de route sont distincts et ne constituent pas une preuve de victoire depuis le départ. |

La campagne complète aux commandes seules reste ouverte. Les ROM et les preuves restent locales.
