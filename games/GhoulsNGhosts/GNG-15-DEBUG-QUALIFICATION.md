# GNG15 — qualification du mode de diagnostic externe (2026-12-19)

Base : branche development/gng05-spell16-cram, d30601c71c48941f7d5ecf01596769c5605b47ee.
ROM DEV privée fournie par le propriétaire, 1 Mio, SHA-256
54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619.
DevEnv v1.1 SHA-256 fed9f9905ec46d7afb9459c017550460649cc406da162b6df0f46e87b2850571.
openMSX 22.0 / C-BIOS_MSX2 / ASCII8, SDL video/audio dummy, renderer none.
Aucune modification de la ROM, aucun asset, aucune compilation du jeu, aucune CI.

## Résultat

Watchpoint sur l'état joueur : le contournement initial de profil n'intercepte
pas les deux chemins de dommages. Les tests isolent quatre points d'entrée et
les contournent dans le debugger, avec retour par la pile. Ce n'est pas une
preuve d'équivalence de toutes les instructions ni de validité sur d'autres
ROM. Les états 05/06/07/09 sont comptabilisés explicitement.

66 replays instrumentés (6 témoins, 12 guards partiels, 48 guard complet).
48/48 gardes complets : 3600 ticks, aucun état létal écrit, aucune victoire.
Le garde complet n'est pas un mode jouable certifié : chute persistante ou
immobilisation malgré les inversions de direction sur certaines routes.

| Zone | Témoin: dernier tick / zone | Garde complet, cible/saut24, tick | Statut |
|---|---|---:|---|
| 07 | 618 / 00 | 3600 | danger répété / bloqué |
| 08 | 3600 / 08 | 3600 | survie seule |
| 10 | 1785 / 00 | 3600 | survie seule, X3559/Y892 |
| 11 | 1473 / 00 | 3600 | danger répété / bloqué |
| 14 | 3600 / 14 | 3600 | survie seule |
| 15 | 1979 / 00 | 3600 | danger répété / bloqué |

## Reproduction

    bash run_debug_route.sh /path/DevEnv-v1.1/bin/openmsx /path/private-dev.rom out/zone10 10 4 24 1

GOD=0 témoin, 1 ancienne interception, 2/3 partiels, 4 complet.
MODE=0 marche droite, 1 cible existante, 2 inversion si stagnation,
3 tir/saut sur place, 4 alternance gauche/droite.
Pas d'injection de score, de PV d'ennemi ou de victoire. La cartouche reste
inchangée; les points d'arrêt et la modification des registres sont externes.
Le classifieur ne déclare jamais de victoire, même en cas de changement de zone.

Revalidation des six routes avec le wrapper final PASS. Test négatif de SHA
incompatible : rejet code 3 avant lancement. Syntaxe Bash et py_compile PASS.
Aucune certification du framework complet, de la version standard ou du matériel.

## Arbre de décision

- État létal observé => échec du garde, examiner le writer et le contexte.
- Aucun état létal, danger répété ou immobilisation => survie seule, pas de
  progression; ne pas compenser avec une téléportation ou une victoire forcée.
- Aucun état létal, progression => examiner mécanisme de sortie réel, comparer
  une route sans garde; ne déclarer la victoire qu'avec un oracle indépendant.
- Arrêt de ce lot : outil de diagnostic livré; le mode invincible jouable
  complet et les six victoires restent non certifiés.

Tests unitaires du classifieur : 5/5 PASS. Garde complet : 172800 ticks cumulés, 23 survies sans stagnation détectée, 25 survies avec blocage/danger répété.

Preuves privées : archive GNG15-debug-qualification.zip (211 entrées, CRC
vérifié, manifeste SHA256SUMS), SHA-256
1f8ee0333d90be3d5e4359dfe08c288b54d6687716e36d64a20ce4155718f590.
Référence bibliothèque libfile_2aa2589af8988191a9c2941caa000fac.
L'archive contient les scripts, journaux et mesures, aucune ROM.
