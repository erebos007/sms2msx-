# A001 — Descente A/B et arbre de décision

- TASK_ID A001 · OWNER Agent A · STATUS PASS ciblé
- BASE_SHA main 48fb3bf94af2bae2799ce1cbbb50a567f8fadbeb
- HEAD_SHA testé 84ed5f99e4c0e86e696b3102d83dad819b65f49d
- DEPENDENCIES contrôle d142c228614ade611bf958a173497ec4b9b04af7, archives 61f6893 et eb26aba, rapports b7dc8f3 et ba3b5f1
- LAST_UPDATE_UTC 2026-11-25

TESTS_EXECUTED. Huit replays au clavier avec les ROM sans trace des archives déjà vérifiées, openMSX 22.0 DevLab. Même script penguinland_natural_descent_replay.tcl de 84ed5f9 sur les deux builds, PROBE_OUT vers un CSV distinct pour chaque essai, -machine C-BIOS_MSX2_64K ou Sony_HB-F1, -cart ROM -romtype ascii8 ou ascii16 -script TCL. Le script adapte le relâchement aux seuils X130 et X144. Il ne garantit pas des entrées aux mêmes frames. Chaque trace contient 700 échantillons, signature C7h constante.

| Machine | Mapper | Dépassements ancien → nouveau | X final ancien → nouveau |
|---|---|---:|---:|
| C-BIOS | ASCII8 | 1 → 0 | 204 → 206 |
| C-BIOS | ASCII16 | 1 → 0 | 202 → 210 |
| Sony | ASCII8 | 1 → 0 | 204 → 204 |
| Sony | ASCII16 | 1 → 0 | 208 → 206 |

EVIDENCE. Les huit essais atteignent Y128 et caméra +16. Le contrôle sur la même version du script écarte son changement comme explication suffisante du gain. Le test ne départage pas l’effet de la réduction de l’upload couleurs de celui des autres optimisations du chemin VDP.

```mermaid
flowchart TD
    A{"Même replay sur les deux builds"} -->|Divergence de parcours| B["Aligner sur mutation, chute et réception"]
    A -->|Descente reproduite| C{"VBlank en dépassement"}
    C -->|Oui sur le candidat| D["Profiler PNT, SAT et couleurs"]
    C -->|Non sur les quatre cas| E{"Trace SMS de référence disponible"}
    E -->|Oui| F["Comparer les premiers événements divergents"]
    E -->|Non| G["Vérifier provenance et contrat Gangow"]
    G -->|Contrat suffisant| H["Tester le cycle autonome isolé"]
    G -->|Données partielles| I["Consigner les transitions à confirmer"]
```

NEXT_ACTION. Le résultat A/B mène à la comparaison SMS. L’oracle des sauts aux parois reste à confirmer. Pour Gangow, le contrôle 516ee0e écarte un suivi horizontal simple à longue portée dans les deux situations testées. Relever les gardes d’apparition, de mouvement, d’animation et de retrait avant l’implémentation du cycle autonome. H32 dépendant du joueur reste suspendu. Cinq workflows identiques sur main et la branche A, vérifiés manuels. Aucune Action.
