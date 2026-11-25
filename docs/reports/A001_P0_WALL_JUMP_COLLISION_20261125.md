# A001 — Cause du saut bloqué à la paroi gauche

- TASK_ID A001 · OWNER Agent A · STATUS mécanisme établi sur MSX2
- BASE_SHA c471c408d962c957de08dd68f993d92bfb7f9112
- HEAD_SHA d142c228614ade611bf958a173497ec4b9b04af7
- DEPENDENCIES archive validée side-probes 61f6893f1f33ddb45c8415210a315f47ba7975a1, contrôles 60a1420 et c1475a1
- LAST_UPDATE_UTC 2026-11-25 07:16:35 UTC

TESTS_EXECUTED. Deux replays clavier openMSX 22.0 C-BIOS MSX2 64K, ASCII8/ASCII16. Reprendre wall-control.tcl du rapport 60a1420. À chaque échantillon ajouter 20 lectures de classes (y=7..10, x=1..5 en ordre ligne, adresse _level_classes+32*y+x), puis _input_trig et le champ entier vy à _penguin+9. Adresses dans les deux maps tracées CE4Ch, E09Ah et DECDh pour les symboles de base. Aucune écriture RAM, 650 échantillons par mapper.

EVIDENCE. À X14/Y64 au sol, Espace est consommé (_input_trig FFh), Y reste 64 et vy entier vaut 0 après mise à jour. Les cellules (1,7), (1,8), (1,9) valent 20h et les colonnes 2–5 de ces lignes valent 00h. À X26 le même scénario permet d'atteindre Y27. SHA-256 des traces ASCII8 9534f9ac3e85fab3dd27aea4b4a5c8390e6f447c79d3f0b75c1c2971d43375ee et ASCII16 508c4126e7024cc7d07fc3ee558d7fef52116ff8256a99ee40d75659e314a46b.

Déduction à partir du source exact et des classes lues. Les sondes latérales laissent le coin gauche atteindre X14 car la sonde gauche est à X+2=16, colonne 2. Au premier déplacement vers le haut, occupied(14,63) parcourt la boîte X14..29 et Y63..78. Sa première cellule (1,7) vaut 20h, classée solide par la règle &E0h. Le mouvement vertical est rejeté et le chemin de collision annule la vitesse. À X16 la boîte commence en colonne 2. Le conflit vient des empreintes différentes entre collision latérale et verticale sur MSX2.

NEXT_ACTION. Codex possède le runtime P0. Comparer la garde verticale et la position à la paroi avec le comportement source SMS avant modification, puis réexécuter saut au mur, saut libre et descente des deux mappers. Cette passe utilise les ROM archivées et ne compare pas directement le SMS. H32 suspendu. Aucune Action.
