# GNG14B — transfert direct de la paire de lance

Candidat SCREEN5 ASCII8 1 Mio `GNG14B-test.rom`, SHA-256 `b82b0ce207eb5121bdaa6050b1ada68f21259022d117810e002d43aaaa96a4ec`. Base GNG13K `bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62`.

## Décision sur mesures

Profilage réel EC48/EC4B, 8400/EC28 et A406/A41A. Zone1 GNG13K: paint 5.300 ms moyenne/pub dont 531.740 ms cumulés d'attente CE, SAT 6.058 ms/pub. In-place dirty GNG14A: paint 5.588 ms et SAT 6.056 ms. Le probe des cellules hardware observe 605 objets en zone1, 302 adjacences dont 285 lances déjà regroupées et seulement deux autres compatibles; en zone0 aucune autre paire compatible. Priorité au transfert existant de la lance.

`GNG_LANCE_FAST=1` conserve le masque droit validé par `lance_compat` dans FB90..FB9F. `GNG_LANCE_DIRECT=1` lit le masque gauche dans FB80..FB8F, envoie les 32 octets de motifs consécutivement, puis réutilise la fin de `cell` pour les couleurs. L'original remplissait 16 octets par des zéros puis relisait/réécrivait la moitié droite. Les autres armes et cas incompatibles conservent le trajet original. 77 octets différents de GNG13K, tous dans les deux helpers de lance; aucun écart dans le pilote audio.

## Qualification

Deux routes de 800 ticks, traces byte à byte identiques à GNG13K, 79 pages affichées exactes. Fixture lance: sept cas (compatible, incompatibilité, encre transparente, non-adjacence, Y différent, wrap X et autre arme). Les 295 sorties de lance réellement regroupées sont exactes à l'octet pour les deux masques et les encres. DevEnv-v1.1/openMSX.

| Indicateur zone1 | GNG13K | FAST | DIRECT |
|---|---:|---:|---:|
| Ticks/s | 55.151 | 54.962 | 55.154 |
| SAT/s | 13.460 | 14.033 | 14.151 |
| Max gap SAT ms | 169.785 | 174.815 | 174.618 |
| Lag caméra moyen/max px | 1.086/6 | 1.045/6 | 1.069/6 |

DIRECT SAT moyenne 5.527 ms (-8.76%), paint 5.080 ms/pub. Zone0 les mesures de ticks/SAT/lag sont identiques à GNG13K. État visible échantillonné zone1: 19.005 changements sprites/s et 46.510 combinés/s contre 19.834 et 46.924 pour GNG13K; intervalle combiné max 100.139 ms contre 100.140. La réduction du coût CPU et le gain de publications sont démontrés, le gain d'images effectivement distinctes reste mixte.

Rejeu naturel `verify.py` PASS (112 IRQs/2s, 17 VBlanks supplémentaires/18s), plantes 1000 ticks exactes 0/2304 et 0/640 aux quatre origines, six sorts 31/31/61/55/94/181 mises à jour PASS. Audio inchangé bit à bit par rapport au candidat GNG13K déjà qualifié. Pas de test physique ni de partie complète.

## Rebuild et décision

Reprendre le profil complet GNG13K avec les mêmes entrées privées et ajouter `export GNG_LANCE_DIRECT=1`. Alternative expérimentale intermédiaire FAST SHA-256 `348da1c782efef46fe9116e75c33647c3c998b1799753a157ff95364a24f46f3`, écartée. Tester `test_lance_pair.py` avec le même flag, `verify.py` avec `GNG_BITMAP_PAIR=1`, les routes `bitmap_pair_route.tcl` et `lance_output_route.tcl` (`LANCE_RETURN` de pair_uploaded dans la map). Les scripts de mesure `timing_route.tcl`/`audit_timing.py` et `hardware_pair_probe.tcl`/`audit_hardware_pair.py` reproduisent les constats.

Candidat optionnel GNG14B livré pour essai; GNG13K reste un témoin pour comparer la fluidité réelle. Suite: profilage des mises à jour de la SAT et des poses à travers une route de jeu plus longue, puis décisions fondées sur les changements visibles et les échéances CE, sans nouvelle modification logique.
