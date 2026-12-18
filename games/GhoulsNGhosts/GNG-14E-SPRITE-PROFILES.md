# GNG14E — préparation de motifs et rafales CPU

Le témoin reste GNG14B (`b82b0ce207eb5121bdaa6050b1ada68f21259022d117810e002d43aaaa96a4ec`). Le probe `sprite_reuse_probe.tcl` observe 617/831 cellules déjà identiques au contenu de leur slot (masques et encres). Zone1: 207 cellules répètent un type auparavant rencontré dans la même publication. `sprite_epoch_probe.tcl` observe une source VRAM/encres entière identique à la publication précédente 141/208 et 135/205 fois. Cela justifie un cache par génération, sous réserve d'une invalidation liée aux véritables producteurs des motifs et couleurs.

Trois techniques isolées, puis une combinaison (banque physique 65 libre du témoin):

| Profil | SAT ms Z1 | SAT/s Z0 | SAT/s Z1 | ticks/s Z1 |
|---|---:|---:|---:|---:|
| GNG14B | 5,527 | 14,777 | 14,151 | 55,154 |
| split | 5,480 | 14,825 | 13,892 | 55,221 |
| shared | 5,233 | 14,328 | 13,616 | 55,223 |
| bursts | 5,040 | 15,631 | 14,169 | 55,224 |
| sharedbursts | 4,688 | 15,274 | 13,387 | 56,003 |

- split: réserver les 32 motifs supérieurs aux cellules simples, leurs demi-motifs droits sont initialisés une fois; SHA `72ef987466bd15aad70d111c043478ca574f5956656d5a35d7e0ad8206fc1255`.
- shared: pendant une publication DI, toutes les lances regroupées réutilisent le premier motif validé compatible; SCT propre à chaque entrée; SHA `1f548e9be99cfe3b46a395fa28e5dc4a5ee39bcd2dbfda8c7e0c4315b8ddf62a`.
- bursts: INI/OUTI déroulés pour 16/32 octets, SAT par quatre, encres live déroulées; SHA `dc26cea9fad749ce5233f4d846bc979bee670e08813d249fd001022bb78ea262`.
- sharedbursts: combinaison; SHA `cbbb7a0ad8bba8840b38fad37e35909bc94dd7378982a5eec2012d457f75c01c`.

Chaque variante: deux routes de 800 ticks, traces originales identiques, 79 pages et rebases exactes, 832/816/826/786 cellules vérifiées respectivement. `bursts` vérifie le parcours naturel, 114 IRQ/2s, 13 VBlanks extra/18s. Effets de feu: ancien et nouveau sont sous le seuil du test (2 publications exactes au lieu des 3 demandées), aucune qualification complète de ce lot. Changements combinés échantillonnés `bursts`: Z0 50,453→51,051/s, Z1 46,510→42,205/s. Cap4/5: cadence logique plus basse (bursts cap5 Z1 54,16 ticks/s et 14,51 SAT/s). Le gain de coût CPU seul ne qualifie pas une nouvelle ROM.

Reproduire dans tests/experiments/gng13f avec DevEnv activé, `build_sprite_stage.py BASE SORTIE --cell-split`, `--lance-shared`, `--bursts` ou `--lance-shared --bursts`. Routes `sprite_split_route.tcl` avec GNG_CELL_SPLIT=1, GNG_LANCE_SHARED=1 ou GNG_SPRITE_BURSTS=1 suivant le profil, CELL_ENTRY=0x8208 pour bursts ou 0x820d pour sharedbursts, ADJUST_OK=0xff09, ZONE=0/1. Inclure les deux captures lancedirect; `PYTHONPATH=../.. python audit_sprite_profiles.py DOSSIER PROFIL`. Pour cap4/5, vérifier et modifier l'immédiat 06 à l'offset 131E, CP à 131D. Binaires du profil témoin identiques après réassemblage, GNG14D reproduit octet pour octet.

Suite: suivre les écritures vers les masques SMS convertis 3800..3FFF et les encres EF00..F6FF. Les chemins identifiés sont loadspr, dynamic/layers et details; vérifier les invalidations sur changements de mode et de source. Expérimenter un cache de motifs par génération, conserver les sources et les encres exactes, puis libérer du temps pour des publications graphiques plus fréquentes.
