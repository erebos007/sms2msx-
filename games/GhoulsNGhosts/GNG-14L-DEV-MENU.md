# GNG14L — ROM de développement et qualification de combat

ROM locale `GNG14L-dev.rom`, ASCII8 1 Mio SHA-256 `54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619`, issue de GNG14L. Au démarrage, saisir deux chiffres 00 à 21 (indices source des zones, y compris les boss et interludes). Le jeu revient à son écran titre habituel, puis Espace lance la zone choisie. Pour un autre choix, réinitialiser la machine. Le choix n'agit qu'au premier chargement, les transitions suivantes sont celles du jeu. Le menu texte V9938 autonome est visible sous openMSX/C-BIOS, sans dépendance au BASIC. Les 22 choix au clavier donnent la zone demandée et une sélection consommée (FF). GNG14L-test reste la référence de jeu sans menu.

## Combat et transition naturelle

Route `dev_boss_combat_route.tcl` (ZONE=2, FOLLOW=1). Le test lit les positions des ennemis pour orienter les seules touches de déplacement, saut et tir. Le boss 14 disparaît au tick 432, acteur 4B apparaît, puis le jeu change naturellement de zone 02→17 au tick 555 et 17→03 au tick 1027. Même résultat sur la ROM GNG14L-test avec BASE_ROM=1 (sélection unique au chargement). Aucune injection d'état de combat, de PV, de victoire ou de transition. Les autres boss 5/7/8/10/11/14/15 ont été combattus; les parcours automatiques ont fini par revenir au début du jeu (défaites). Ces sept victoires restent ouvertes. Reproduire et améliorer les stratégies selon les comportements SMS, sans modifier les règles.

## Rebuild et contrôles

DevEnv activé, depuis un répertoire de travail distinct, D chemin absolu de `games/GhoulsNGhosts` :

```sh
python3 "$D/msx2/tests/experiments/gng13f/build_dev_stage_menu.py" GNG14L-test.rom GNG14L-dev.rom
```

`dev_stage_menu_route.tcl` (ZONE=0..21, LOG requis), `dev_boss_combat_route.tcl` (ZONE=2/5/7/8/10/11/14/15, LOG requis, FOLLOW=1 pour 02→17→03, BASE_ROM=1 si ROM standard). Les options REACH et JUMP_PERIOD modulent la stratégie clavier. Exécuter avec `tests/framework/openmsx_session.py`. Aucun actif privé ou ROM commerciale dans Git.
