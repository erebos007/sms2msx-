# GNG09C — qualification de l'acteur 11h (2026-12-17)

Base 1197c9f1c06dba73d06b4a0d3b5e069b91f98066, ROM GNG09B SHA256 b939a0bc6f354842e0084856538fac89cb5d8986b6d1723791e09499e4810096, SCREEN5 ASCII8. SMS v1.2 SHA256 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb. Aucun changement de ROM ni de logique. Acteur 11h dans le second couloir, candidat plausible pour l'ennemi signalé; identification avec le cas exact du propriétaire non démontrée.

## Résultats

- Source et cible alignées au breakpoint B7A9, C049=90, zone1 injectée à 4414, même flux d'entrées injecté à 1984. Premier C049=125, fiche joueur identique. Gearsystem 3.9.25 MCP / openMSX 22.0. Les 80 premiers ticks donnent 92240 octets identiques (C049 + C300..C77F, SHA256 d68323ba4129b99de7041c4cb85c32fec3ecf6416f399eb047b7e8b50f348a38). Les trois phases 0/1/2 de la séquence 16h apparaissent dans cette fenêtre. Rejeu source initial de 250 ticks arrêté par délai local; seul le rejeu de 80 ticks est qualifié.
- Sur 1000 ticks MSX : type 11h, état 2, séquence 16h, frames 0/1/2, descripteurs A0F4/A0FA/A100, motifs 84..9B; état 3, séquences 17h/18h, descripteurs A106/A10C, motifs 9C..AB. Les données du compteur et des descripteurs varient; aucune immobilisation de la séquence n'est reproduite. Trace MSX SHA256 ed207420b187a1872072ea4b7fd6c5b0fac7f0fa5453f2abd0385d0c90122020.
- Comparaison directe de 592 octets source/cible : banque03 9B00..9C24, banque01 5B8D..5BDE, banque03 A0F4..A111, banque00 11FD..12B7 : identiques. Ne pas extrapoler à tout le moteur.
- Atlas zone1 VRAM 1E000..1EFFF conforme aux données converties dans cinq captures. Publications bitmap aux ticks 57/65/71/106 : 941 pixels non transparents comparés, tous conformes à l'atlas (pas comparaison RGB indépendante au SMS). Tick 235 : chemin matériel.
- SAT : 482 publications actives, 4097 entrées effectivement émises, aucune terminaison D8 prématurée; 482 listes vérifiées selon E736. SHA256 trace longueurs 541d7f3e64b226de7a01d4fbde1300a5fc17520b29ed06ac55d330d2b55f67d5. Le D8 du tick235 est à l'offset 32, exactement la longueur prévue; les données suivantes sont anciennes. Hypothèse de collision avec terminateur écartée pour ce parcours. Prototype de protection abandonné, ne pas intégrer : en plus d'être non justifié par les données, il a échoué à l'assemblage (saut relatif hors plage).
- Audit test_actor11.py réellement exécuté PASS. Aucun test matériel, aucune Action.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy. Depuis racine :
```sh
D=games/GhoulsNGhosts/msx2/tests
ZONE=1 LOG="$EVIDENCE/skelqual" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$GNG09B" -romtype ASCII8 -script "$D/actor11_route.tcl"
python3 "$D/test_actor11_reference.py" "$SMS" "$EVIDENCE/actor11-sms.trace" 80
python3 "$D/test_actor11.py" "$SMS" "$GNG09B" "$EVIDENCE/skelqual" "$EVIDENCE/actor11-sms.trace"
```
Le test de non-régression est spécifique à ce ROM et cette route. Les captures privées ne sont pas dans Git.

## Décision

Conserver GNG09B. Ne pas annoncer le squelette corrigé : le cas signalé n'est pas reproduit; la comparaison dynamique source après 80 ticks, les transitions tardives, le rendu continu (notamment les intervalles effacés entre publications), l'identification exacte de l'ennemi et la validation physique restent ouverts. La prochaine investigation ciblée peut exploiter un emplacement ou une capture du cas signalé. En parallèle GNG10 (R18/CE) demeure le prochain chantier indépendant. Capitalisation : aligner le PC et les compteurs avant comparaison, séparer états source, publication bitmap et SAT, vérifier la longueur valide plutôt que les octets résiduels au-delà du terminateur.
