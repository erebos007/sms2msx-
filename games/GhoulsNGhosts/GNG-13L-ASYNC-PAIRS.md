# GNG13L — sauvegardes groupées et concurrence du renderer (18 décembre 2026)

Témoin GNG13K `897a549`, SHA-256 `bc56ffa2558caf308dbb9d36f0523db22820ef545c88aa07c4e97c849ef81c62`. DevEnv-v1.1, openMSX22.0, ASCII8 1 Mio. Ce lot reprend GNG13I avec le worker de paires validé en GNG13K. Tous les profils ci-dessous sont expérimentaux, le candidat local reste GNG13K.

## Propriété et descripteurs

`hidden_pair_snapshot.asm` conserve deux pools VRAM 1F800..1FFFF et F800..FFFF. Le masque des paires et la liste des rectangles d'un HMMM sont copiés ensemble dans F7DE..F7FF, avant la soumission. Le masque courant E7AE/E7AF reste au peintre GNG13K; les cinq bits bas de E7A3 comptent les records à restaurer, bits 5 et 6 désignent respectivement le pool actif et celui réservé. Le profil groupé utilise bit7 pour la fenêtre de présentation offerte, E7A2 bit7 pour le saut SAT transitoire, effacé aux entrées/sorties de mode. Le masque immuable est lu dans IX et aligné sur le dernier record; chaque restauration consomme un ou deux records et tronque le rectangle 10x16 ou 18x16 au recouvrement réel. Le peintre restaure ses propres records, change de pool si une bande possède l'ancien, puis redessine normalement, uniquement CE=0. L'effacement explicite reste une barrière avant changement du terrain. Le pool actif revient à la valeur initiale aux entrées/sorties de SCREEN5.

- Grouped cleanup traite les petites restaurations en série avec attente CE locale. Un HMMM sans intersection de sauvegarde ne réserve aucun pool.
- Deadline mesure l'âge en IRQ C141 depuis le dernier appel du peintre effectif, dans E7A1. Si l'âge dépasse le seuil, attente de la commande CE en cours puis publication; avant la limite, une fenêtre de présentation peut être réservée à l'entrée de la bande ou du nettoyage. C'est une dette en IRQ, pas une échéance garantie en millisecondes.
- Dirty zone1 reprend les tables statiques GNG13J dans la banque physique ASCII8 65 et réduit SX/DX/NX; le clipping des sauvegardes est adapté aux bornes arbitraires de la bande. E7A1 identifie la prédiction valide, exclusif au profil deadline. Les mutations zone0 gardent la géométrie complète.
- Cooperative émet au plus une restauration par appel, sans attente CE; le compte 31 représente la dernière commande encore en vol. Le progrès de bande n'est publié que lorsque CE=0. La version foreground ajoute le service à la frontière DI avant 06A0 via le trampoline E7E5 avec restauration des registres et de la banque; bit7 E7A3 sert au saut SAT, E7A1 à la fenêtre offerte. Elle n'émet aucune nouvelle copie de scrolling à cette frontière.

Le builder vérifie les octets à modifier de GNG13K; il déplace le worker de paires en B9E0 (jusqu'à BB82), relie son chargement de Y au pool actif, installe le worker hidden en AA00, interpose l'effacement explicite A469 et le peintre A99B et conserve les entrées de sauvegarde individuelle. L'ancien code de nettoyage groupé est validé hors build normal. `dirty_bounds.inc` est partagé avec GNG13J; le binaire dirtycandidate historique et celui hiddenpair sans nouveaux paramètres ont été reconstruits à l'identique.

## Résultats réels

Deux routes de 800 ticks par variante, états C049+C300..C77F identiques à GNG13K (2 x 922400 octets par variante). Oracle par commande des paires, oracle de bande reconstruite depuis le front original et le masque de sauvegarde immuable, oracle de page affichée/terrain, toutes les écritures R18 capturées à CE=0 et aucun saut caméra >2px. Les transactions encore ouvertes à la fin du parcours ne sont pas comptées comme vérifiées. Les logs distinguent les nouveaux backups réellement écrits pendant une transaction et les bandes dont aucune nouvelle sauvegarde n'a recouvert la transaction.

| Profil | Zone0 ticks/s / SAT/s / gap SAT ms / lag max px | Zone1 ticks/s / SAT/s / gap SAT ms / lag max px |
|---|---|---|
| GNG13K | 56.764 / 14.777 / 155.439 / 14 | 55.151 / 13.460 / 169.785 / 6 |
| hiddenpair | 56.872 / 13.382 / 283.687 / 18 | 55.679 / 13.171 / 398.058 / 6 |
| deadline6 | 56.241 / 14.078 / 165.035 / 18 | 55.471 / 12.983 / 181.578 / 7 |
| deadline8 | 56.788 / 14.002 / 259.185 / 20 | 55.088 / 13.376 / 236.515 / 6 |
| deadline10 | 57.486 / 13.814 / 272.290 / 16 | 55.485 / 12.430 / 304.068 / 6 |
| dirty | 57.035 / 13.420 / 283.698 / 18 | 55.808 / 11.455 / 298.700 / 7 |
| cooperative | 57.240 / 13.253 / 247.077 / 22 | 55.614 / 12.529 / 285.903 / 12 |
| cooperative deadline6 | 56.859 / 14.588 / 165.493 / 22 | 55.166 / 12.773 / 177.969 / 18 |
| cooperative foreground | 55.911 / 13.086 / 258.954 / 13 | 55.922 / 11.128 / 368.435 / 8 |

Le premier profil hiddenpair termine 76 transactions (28/48), avec 238080 octets de bande vérifiés, 174 paires dessinées/restaurées vérifiées et 22 nouvelles sauvegardes émises pendant neuf transactions. Le profil cooperative deadline6 réalise 65 nouveaux backups pendant 26 transactions et vérifie 243840 octets sur 57 bandes, mais son retard maximal de caméra atteint 22/18 px. Foreground termine 76 bandes, 238080 octets de recouvrement vérifiés et 41 nouvelles sauvegardes pendant 15 transactions. Dirty zone1 vérifie 122496 octets de bande et économise 97792 octets sur 599040 HMMM potentiels; SAT/s recule. Deadline10 zone0 ne présente aucun nouveau backup pendant une transaction sur cette route: ne pas compter cette variante comme preuve de concurrence dans ce couloir. Le premier audit deadline10 s'arrêtait sur cette attente de concurrence; l'audit corrigé rapporte explicitement zéro et vérifie les autres preuves.

Les parcours plantes 1000 ticks hiddenpair et deadline6 ont chacun 0/2304 pixels incorrects, 0/640 aux quatre origines ultérieures et 1 153 000 octets de trace identiques à GNG13K. Pause réelle déclenchée pendant CE=1 et quatre records réservés, stabilité en pause, mode4 et E760/compte/CE/part nuls; reprise logique et SCREEN5 observées sur les deux profils. Pas de nouvelle validation physique ni exhaustive des modes, du son ou des sorts de ces ROM rejetées.

## Reproduction cloud

Depuis un répertoire hors dépôt, DevEnv activé, `D` = chemin absolu `msx2/tests`, `GNG13K` = candidat au SHA de référence, `W` = résultats. Le builder copie les sources et génère les maps.

```sh
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair.rom"
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair-d6.rom" 6
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair-dirty.rom" --dirty
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair-coop.rom" --cooperative
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair-coopd6.rom" --cooperative 6
python3 "$D/experiments/gng13f/build_hidden_pair.py" "$GNG13K" "$W/hiddenpair-fg.rom" --foreground
```

Autres deadlines testées: 8 et 10. Exporter les symboles maps avec `0x`: `PAIR_ENTRY` = draw_pair du worker relocalisé, `CLEAN_ISSUE` = cleanup_issue, `CLEAN_FINISH` = clean_publish (dans les profils sans cooperative, clean_finish ou clean_publish). Pour dirty uniquement exporter `HIDDEN_DIRTY=1 COPY_DECISION=0x...` (dirty_decision). Lancer `hidden_pair_route.tcl` avec les mêmes variables `ZONE=0/1 LOG=$W/$PROFILE-$ZONE AUDIT=0 ADJUST_OK=0xff09` et la même machine que GNG13K. Rejouer `audit_bitmap_pair.py "$GNG13K" "$W/$PROFILE.rom" "$W" "$PROFILE"`, les captures témoins attendues sont `bitmappair-0/1` du lot GNG13K. Pour mutation/pause, exporter `GNG_PAIRED_SNAPSHOT=1` et interpréter les sauvegardes par `test_plant_rows.audit(..., bitmap_pairs=True)`. Les données privées restent locales.

SHA-256 hiddenpair `f23731aed7f8252efee3994cb31fc6da80a9035194942510619028a72076560a`; d6 `81f8c437f75ff55178143c2f9c661d99d1c515e9c21f473e55adb615b91b4514`; d8 `44975a67ae7680bc785a351708b20398f6f1082fbcc964dd8b83672212d15e62`; d10 `7142a55221245b86e2adbc5731eb9e39835127e673186b708c2b9cf57f1372d9`; dirty `72cff3ae6849ec89565a9f05b365f74d7ab43a47980ebd294324a41ae13ce4c9`; coop `687dfd290ca0cb692db643c0d6dab7b911927ba3c4cfa04467ebbbfc871ded8e`; coopd6 `7a6469c07e2bb8838a1fd7b332d9aec2959401c0279eccc68cc8609356953224`; fg `a855c1649c484f3eb69e291646a00b2dec11856d53ea32c8315c398ea9a223a4`.

## Décision pour le chantier suivant

La génération de sauvegardes groupées est maintenant indépendante, y compris les petites restaurations émises individuellement entre ticks. Les cadences ne progressent pas assez par rapport à GNG13K; aucune nouvelle ROM release. Ne pas multiplier les seuils de dette. Examiner le changement de source du recouvrement: la page cachée valide contient l'ancienne origine propre (O−16), le prochain objectif est O+16. Un HMMM en place de 224px avec direction correcte peut reconstruire la majeure partie du recouvrement depuis cette page propre, puis un HMMM de 16px depuis le front complète la bande qui le recouvre, et l'ancien flux CPU fournit la colonne nouvelle de 16px. Cela éviterait le nettoyage des acteurs pour l'essentiel du HMMM. Point bloquant à qualifier avant intégration: les écritures CPU d'arête recouvrent temporairement la source de l'HMMM en place. Le scheduler doit connaître les lignes de source effectivement consommées par CE, différer les écritures qui les intersectent, préserver le cache, les mutations, la compensation HUD et invalider la prédiction sur inversion ou changement de mode. Commencer par une fixture HMMM DIX gauche/droite avec copie en place et un oracle de bandes propres; ensuite comparer la vraie cadence. Aucun comportement de jeu ne doit changer.
