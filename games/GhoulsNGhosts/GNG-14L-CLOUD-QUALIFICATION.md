# GNG14L — reprise cloud : deuxième victoire, témoin standard restauré

Base `69f65f1f280093bf3d76cc8eb9b8f1a8556c7cb8`. Aucun changement de ROM ni de logique gameplay dans ce lot de qualification.

## Résultats effectivement reproduits

| ROM | Zone | REACH / JUMP_PERIOD | Acteur 4B | Transitions naturelles |
|---|---:|---|---:|---|
| DEV | 2 | 20 / 32 | 432 | 02→17 T555 ; 17→03 T1027 |
| DEV | 5 | 32 / 96 | 1461 | 05→18 T1558 ; 18→06 T2271 |
| standard | 5 | 40 / 80 | 1428 | 05→18 T1516 ; 18→06 T2095 |

Les tests ne contrôlent que le clavier après sélection initiale (menu DEV ou sélection unique RAM sur standard) ; le script lit les positions sans écrire PV, victoire, acteurs ou transitions. Les trois routes ont été rejouées avec `check_boss_victory.py` et verdict strict. Le même couple 32/96 échoue sur standard (retour 0 T1945), donc ne pas présumer que le menu DEV conserve la phase RNG. La cause exacte de cette différence reste non démontrée.

63 essais DEV (7 zones × 3 portées × 3 périodes) : une victoire zone5, trois fins à 3600 ticks zone10, deux timeouts internes zone15, 57 retours zone0. 40 essais standard zone5 : 11 transitions complètes vers zone6. Les zones 7/8/10/11/14/15 restent ouvertes. Un échec du pilote n'établit pas un bug du jeu.

## Récupération et reproduction

Entrées privées, SHA-256 : SMS `19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb`, DEV `54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619`, standard récupéré `5fe77bc36121caf344c4cb7f3b4fc2cd88823b06ee71ea2cf1878adbc57747d5`. `recover_standard_14l.py` inverse uniquement les modifications connues du menu, vérifie les trois empreintes. Reconstruction DEV à partir du standard récupéré : `cmp` identique à l'entrée DEV. Aucun ROM/asset dans Git.

Depuis un répertoire de travail distinct, DevEnv-v1.1 activé, D chemin absolu des scripts `games/GhoulsNGhosts/msx2/tests/experiments/gng13f` :

```sh
python3 "$D/recover_standard_14l.py" "$DEV" "$SMS" standard.rom
python3 "$D/build_dev_stage_menu.py" standard.rom dev-rebuilt.rom
cmp "$DEV" dev-rebuilt.rom
python3 "$D/check_boss_victory.py" "$DEV" 2 boss2.log
python3 "$D/check_boss_victory.py" "$DEV" 5 boss5-dev.log
python3 "$D/check_boss_victory.py" standard.rom 5 boss5-standard.log --standard
```

Cloud sans Xvfb : `SMS2MSX_OPENMSX_HEADLESS=1` opt-in pour scripts `renderer none`. Les trois ROM C-BIOS du profil suivi sont disponibles dans `DevEnv-v1.1/emulators/openmsx/share/machines` ; copier dans `$OPENMSX_USER_DATA/machines`. SHA-1 vérifiés conformes au XML du profil 64K. Xvfb reste défaut pour captures visuelles.

## Qualification DevEnv et oracle source

- Archive DevEnv-v1.1 fournie CRC PASS, SHA `fed9f9905ec46d7afb9459c017550460649cc406da162b6df0f46e87b2850571`. Assembleur z88dk-z80asm, openMSX 22.0 et Gearsystem 3.9.25 exécutés.
- `sh devlab/bootstrap.sh` échoue : token requis par install-z88dk. Multipart GitHub (même après concat locale) 68 693 168 octets, SHA `f5521f0d277cc5f5dad456d6143d23d6b9aae97a6d7372a2c5d005e6a841c75b`, différent du manifeste : rejeté. Archive PATHFIX récupérée en bibliothèque, SHA conforme `572620e176b3b0a356433791a99a1a70b89a29b34fb04820032f53fb4d94a0a0`, 9/9 archives internes vérifiées mais installation arrêtée sur absence de m4 pour Bison. Doctor partiel : 4 commandes PASS, zcc absent ; `make framework-check` convertisseur PASS puis zcc absent. `sh devlab/validate-local.sh` 79 tests PASS avant modifications.
- Oracle Gearsystem 3.9.25 zone14, phase75, RNG fixture, 600 ticks, mêmes entrées et benchmark `wide_gameplay_route.tcl` sur standard (FIXED_INPUT=1 RNG_FIXTURE=1 FLAGS_LOG=1). `audit_source_queue.py` : **600 ticks trace exacte ; 1 différence de files T438, zéro faute de nombre de services**. Le test retourne volontairement 1 à cause de cette différence. Résultat reproduit avec autre version Gearsystem que celle du rapport L ; pas de correction.

## Arbre de décision

1. Rejouer chaque preuve de victoire avec vérification 4B + transitions. Si divergence seulement de contrôle, comparer trajectoires ; conserver ROM témoin.
2. Pour les six combats ouverts, instrumenter entrées/position/phase des acteurs et observer l'oracle SMS. Si l'échec apparaît sur les deux cibles, adapter le pilote clavier. Si première divergence logique identifiée, isoler la routine Z80 avant toute modification.
3. Après preuve de causalité, corriger par lot et comparer au témoin standard. Mesurer séparément ticks/s, publications SAT/décor et files sources. Ne pas traiter absence de victoire comme preuve d'un renderer défectueux.
4. Ne pas déclarer la CI ni la qualification complète du framework réussies avant disponibilité de zcc. Aucun workflow déclenché dans ce lot.
