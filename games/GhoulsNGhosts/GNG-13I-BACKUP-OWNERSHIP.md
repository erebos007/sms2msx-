# GNG13I — séparation des sauvegardes bitmap (18 décembre 2026)

Base `44c405d0022562fe007867e1979021205c1d0c7e`, ROM GNG13H SCREEN5 ASCII8 1 Mio SHA-256 `8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2`. Le build de production reste celui de GNG13H. Ce lot expérimental reprend le jalon de GNG13F avec les corrections de plantes GNG13G/H. Aucun changement de simulation, d'actifs ni de mode vidéo.

## Contrat et arbre de décision

1. Une bande à préparer possède sa géométrie R32–R46, les anciens rectangles de sauvegarde et leurs pixels jusqu'à la fin des restaurations. Vérifier la copie de cette liste et les pixels de chaque bande par oracle indépendant.
2. Si une bande ne recouvre aucun rectangle, soumettre le HMMM sans réserver de sauvegarde. Sinon, réserver le pool actif et capturer les coordonnées dans un espace distinct. Le peintre peut renouveler le front dans l'autre pool lorsque CE=0, avant la fin de la transaction.
3. Si la mutation ou le changement de mode entre en conflit avec le travail en cours, drainer les commandes nécessaires avant l'écriture ou abandonner la page cachée selon l'entrée existante. Vérifier les mutations, les changements de mode et la comparaison de simulation.
4. Si les oracles échouent, corriger la cause et rejouer le lot. Si les oracles passent mais que les publications ou leur intervalle maximal régressent, conserver la ROM de référence et mesurer quelles commandes peuvent être supprimées. Qualifier une release uniquement après un gain mesuré avec les contrôles de fidélité.

## Expérience de propriété

Le pool d'origine `1F800..1FFFF` (16 sauvegardes de 10x16 dans des slots 16x16) et le pool expérimental `F800..FFFF` ont la même géométrie. `F7E0..F7FF` reçoit au plus 32 octets de coordonnées avant la soumission. Ces espaces se trouvent dans la fin de la page 1, au-delà des 24 Kio du cache de terrain actuel. `E7AE` identifie le pool réservé et l'offre d'une fenêtre de présentation; `E7AF` identifie le pool actif et l'état de présentation. La place est justifiée pour les parcours testés seulement, sans garantie de disponibilité globale. Le peintre lit son propre pool pour effacer puis choisit l'autre pool si celui-ci appartient à une transaction. La liste active E7B0 peut évoluer pendant le nettoyage. Un renouvellement n'écrit que lorsque CE=0. Le verrou de mutation explicite et la barrière de changement de mode sont conservés.

Le premier rejeu non groupé a révélé une page incorrecte (zone1, origine 2392). L'ancien effacement supposait NY=16 alors qu'un descripteur de nettoyage suspendu pouvait laisser une hauteur tronquée dans E792. `paint_erase` réinitialise donc le descripteur avant restauration durant une transaction en cours. Les premières ROM de diagnostic sont exclues des mesures qualifiées.

## Mesures

DevEnv-v1.1 local sous Debian WSL, openMSX22.0 C-BIOS_MSX2, ASCII8. Deux parcours injectés de 800 ticks par variante; chaque trace C049+C300..C77F (922400 octets par zone) est identique à GNG13H. Toutes les captures de pages des huit variantes finales sont vérifiées par `check_bitmap.py`; toutes les écritures R18 capturées sont à CE=0 et aucun saut du curseur affiché ne dépasse 2 px. Chaque soumission snapshot est vérifiée contre ses anciens rectangles/pixels, chaque fin de bande contre la reconstruction indépendante de son terrain. La mesure SAT/s compte EC28; ce compteur ne mesure pas les images vidéo distinctes.

| Profil | Zone0 ticks/s / SAT/s / gap SAT ms / lag max px | Zone1 ticks/s / SAT/s / gap SAT ms / lag max px |
|---|---|---|
| GNG13H | 56.636 / 14.744 / 154.153 / 14 | 54.836 / 12.971 / 177.462 / 6 |
| snapshot | 57.504 / 14.538 / 503.100 / 42 | 56.854 / 11.954 / 471.359 / 19 |
| snapshot fast | 57.114 / 13.725 / 373.251 / 18 | 56.253 / 12.462 / 511.081 / 9 |
| fast dette 0 | 56.488 / 12.938 / 180.375 / 18 | 54.585 / 11.546 / 210.693 / 10 |
| fast dette 1 | 57.309 / 13.485 / 279.328 / 18 | 55.152 / 12.908 / 304.906 / 10 |
| fast dette 2 | 57.114 / 13.725 / 373.252 / 18 | 56.070 / 12.491 / 423.977 / 9 |
| fast intersection vide | 56.975 / 13.335 / 283.554 / 18 | 54.586 / 13.049 / 320.651 / 6 |
| fast intersection vide dette 0 | 56.336 / 13.397 / 162.371 / 18 | 54.461 / 12.405 / 181.954 / 6 |
| fast intersection vide dette 1 | 56.975 / 13.335 / 283.582 / 18 | 55.357 / 11.640 / 291.338 / 7 |

Sur snapshot non groupé, 122 transactions terminées, 441600 octets de bande vérifiés. Au sein de ces transactions, 110 nouvelles sauvegardes d'acteurs ont été écrites dans le pool indépendant, sur 23 bandes. Sur fast intersection vide, 167 bandes avec acteurs ont évité la réservation de pool (92+75), 72 transactions terminées avec 226560 octets vérifiés; 60 sauvegardes supplémentaires pendant 12 transactions. Les variantes dont une transaction est ouverte à la fin du parcours signalent explicitement ce cas, sans compter la bande inachevée comme vérifiée. Le paramètre de dette limite les appels de présentation ignorés, pas un délai garanti en millisecondes.

Deux replays de mutation de 1000 ticks (`fast intersection vide` avec et sans dette 0) ont produit chacun 0/2304 pixels incorrects aux six événements et 0/640 aux quatre origines persistantes 1032, 1048, 1080, 1128. Traces identiques sur 1153000 octets à GNG13H. Deux tests de pause ont déclenché P pendant une transaction CE=1; position stable dans les deux prélèvements de pause, mode4 et E760/E7A3/CE/part nuls. Reprise logique et retour SCREEN5 observés. Pas de preuve vidéo continue, de validation physique, de validation tous modes ou de requalification des sorts/du son dans ce lot.

## Reproduction

Prérequis privés: GNG13H au SHA ci-dessus, DevEnv-v1.1 activé, C-BIOS_MSX2. Depuis le répertoire `games/GhoulsNGhosts/msx2/tests/experiments/gng13f` (ou copie hors dépôt pour les fichiers générés):

```sh
python3 build_hidden.py "$BASE" "$W/snapshot.rom" --snapshot
python3 build_hidden.py "$BASE" "$W/emptyfast.rom" --snapshot --fast --snapshot-empty
python3 build_hidden.py "$BASE" "$W/emptydebt0.rom" --snapshot --fast --snapshot-empty --snapshot-debt 0
```

Options testées supplémentaires: `--fast`, puis `--fast --snapshot-debt 0/1/2` et `--fast --snapshot-empty --snapshot-debt 1`. Relever `cleanup_issue` et `clean_finish` dans la map de chaque variante (préfixe 0x). Depuis un répertoire de résultats `$W`, avec `D` égal au chemin absolu de `msx2/tests`, et `PROFILE` le nom de la ROM:

```sh
for z in 0 1; do
  ZONE=$z LOG="$W/base-$z" AUDIT=0 ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$BASE" -romtype ASCII8 -script "$D/cache_route.tcl"
  ZONE=$z LOG="$W/$PROFILE-$z" AUDIT=0 ADJUST_OK=0xff09 CLEAN_ISSUE=$ISSUE CLEAN_FINISH=$FINISH xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$W/$PROFILE.rom" -romtype ASCII8 -script "$D/experiments/gng13f/snapshot_route.tcl"
done
python3 "$D/experiments/gng13f/audit_snapshot.py" "$BASE" "$W/$PROFILE.rom" "$W" "$PROFILE"
```

Exporter `SNAPSHOT_EMPTY=1` pour la variante intersection vide uniquement; exporter `GNG_SNAPSHOT=1` pour ses captures `plant_rows_origin_route.tcl`. `test_plant_rows.audit` peut comparer chaque résultat à l'oracle des motifs SMS; pour une référence GNG13H saine le script principal historique attend une référence négative, appeler directement `audit` et comparer les traces. `pending_pause.tcl` déclenche le test pause. Les anciennes variantes sans SNAPSHOT ont été réassemblées et comparées à leurs binaires issus de 44c405d (version non groupée, groupée et layered-z1), égalité exacte.

SHA-256: snapshot `efc116aa51c8fe4e0c57c5b250ed66257bd09f7becdb495b0031e15c37c88c14`, fast `5dc5805e779aa5099dfe78acd7986ee324a190c1218f1204c4453797368f9cb9`, dette0 `8e81970b00a81893dc845437988d86c6c6b55ad4812eb30aabd46daa1dc72a3b`, dette1 `eb3348b1fb6b5306f173db60961d05a90222726c4d3b9b58ba7b891c9d9daddf`, dette2 `b63db276390b255972ba1f1c6a731af03e1c804d0fa36fc9bd600c333a065995`, emptyfast `9261b051292997557263780f105e0464afd7c2ebbb6854dd22c1e9748196bf02`, emptydebt0 `9482ff4607b16f48e20b7b658e4154351c9c051ba3a8c06b93d85d755b6191a0`, emptydebt1 `f3d6a0f20e3eabf95d7a2f87feddffa36157814eaf67421a67ddddf8e032157d`.

**Décision.** La séparation des sauvegardes est démontrée dans les parcours. Aucun de ces profils ne satisfait le critère de cadence graphique et de retard caméra par rapport à GNG13H. Conserver la ROM GNG13H. Poursuivre la suppression des restaurations de rectangles qui ne croisent pas une bande, et mesurer la réutilisation d'acteurs réellement inchangés pour supprimer des HMMM/LMMM plutôt que régler à nouveau les priorités.
