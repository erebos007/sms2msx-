# SMS2MSX — Scrolling V9938 : contrats de conception et qualification

17 décembre 2026 — note de capitalisation inter-portages. **État : conception et protocole de qualification, pas API runtime commune validée.** Documenter les enseignements disponibles dans main est distinct de promouvoir un moteur. Les expérimentations GNG10/11 et les adaptations jeu demeurent sur leur branche jusqu'à démonstration de la généralité.

## Références et état des preuves

- Grauw, [A guide to scrolling game engines on MSX](https://map.grauw.nl/articles/scrolling.php), sections V9938 / Combined scrolling; [VDP programming guide](https://map.grauw.nl/articles/vdp_guide.php); [discussion expérimentale de 2022](https://www.msx.org/forum/development/msx-development/screen-8-smooth-horizontal-scrolling?page=4). Le démonstrateur combine déplacement fin R18, préparation de page et masques par sprites. 50 Hz rapportés avec marge réduite; 60 Hz sans sprites. Ce n'est pas une mesure de SMS2MSX.
- [Analyse GNG spécifique épinglée à 0e06003d](https://github.com/erebos007/sms2msx-/blob/0e06003d11c545af452f1228603ab8e898eea632/games/GhoulsNGhosts/GNG-10-SCROLL-R18-RESEARCH.md). Le port GNG utilise déjà SCREEN5, deux pages 2/3, recopie 240x192, R18 et pas grossier 16 pixels; tranches HMMM 48 lignes et streaming de la bande exposée. Ne pas traiter ces valeurs comme constantes universelles. Fonctionnement dans les couloirs démontré en émulation; autres zones, inversion, sécurité matérielle et bordures à qualifier.
- [Penguin Land SCREEN4, scheduler](reports/SCREEN4_G3_REAL_LEVEL_688_SCROLL_SCHEDULER_2026-11-20.md), [benchmark vertical](research/PENGUINLAND_VERTICAL_SCROLL_BENCHMARK_2026-11-15.md), [expérience CPU streaming](research/SCROLLING_CPU_STREAM_EXPERIMENT_2026-11-15.md). Autres contraintes et chemins de transfert; respecter les limites et statuts de chaque rapport. Ne pas confondre défilement horizontal SCREEN5 avec vertical SCREEN4 ou transposer leurs débits.
- [Références primaires V9938 et sprites](research/MSX2_PRIMARY_REFERENCES_AND_SPRITE_SCROLL_REVIEW_2026-11-20.md), [modèle SAT](FRAMEWORK_SAT_SCANLINE.md). Le modèle SAT est générique côté hôte, non une qualification physique du rendu.

## Contrat proposé, séparation des responsabilités

| Adaptateur de jeu | Scheduler candidat | Backend V9938 |
|---|---|---|
| Caméra logique / monde, trajectoires, contraintes de niveau et fournisseur de bandes de décor | Origine demandée, origine préparée, origine effectivement publiée; direction, dette, rectangle sale, état des pages et overlays | Transactions ports VDP, lecture CE, soumission HMMM ou upload CPU, registres de page/R18/R23, publication cohérente |
| HUD, règles de priorité, coordonnées source | Budget et échéances, report non bloquant, validation d'une génération de page | Banque VRAM, clipping, SAT/SCT, ordre de publication |

Ne pas faire dépendre la simulation ou le tempo PSG des publications graphiques. Conserver un état distinct demandé et publié; les coordonnées sprites et HUD doivent utiliser la correction réellement publiée, pas un futur déplacement demandé. Un changement de direction invalide uniquement la génération de page préparée devenue obsolète; ne jamais publier une page incomplète. Les rectangles CPU et VDP simultanés doivent être disjoints et autorisés par le modèle de timing; une opération de restauration d'overlay doit précéder la copie de décor ou utiliser une source propre.

## P1 — sécurité R18 / CE

Grauw signale une corruption VRAM lorsque R18 change pendant une commande VDP, y compris avec sprites actifs. La couverture de cette anomalie dans openMSX 22.0 n'est pas démontrée. Audit GNG : des écritures R18 peuvent suivre une soumission HMMM asynchrone ou un CE occupé. Risque statique identifié, conséquence effective dans GNG inconnue.

Politique candidate : propriétaire unique du latch de contrôle VDP, état CE lu via S2 puis restauration S0; ne changer R18 que lorsque CE=0, avant la prochaine soumission, de préférence à une fenêtre de publication déterministe. Si CE=1, différer la correction plutôt que d'attendre dans la boucle logique; garder SAT cohérente avec l'ancienne correction. Ne pas prendre une lecture CE à un autre instant pour une garantie d'atomicité. Ne pas supprimer d'écritures redondantes sans invalidation du cache à chaque changement de mode. Ce contrat doit être testé sur V9938 physique avant toute garantie.

Sonde indépendante sans assets : motif déterministe source/destination, HMMM à charge variable, balayage des écritures R18 pendant CE=0/1, lecture VRAM et comparaison octet par octet / CRC; contrôle négatif sans écriture, sprites on/off, 50/60 Hz, plusieurs tailles et directions. Utiliser uniquement VRAM et registres de la sonde, pas un jeu en production. Capturer CE au point de publication et différencier émulation et matériel. Aucune Action.

## P2 — stabilisation des bords

R18 déplace le champ entier; objectif d'ouverture fixe, non une hausse automatique du débit. Pour un champ de 256 pixels et 16 décalages consécutifs (amplitude 15), intersection géométrique de 241 pixels avant contraintes réelles, cible pratique ~240 à valider. Vérifier signe, zone active et éventuelle colonne masquée dans le SMS. Les sprites ne peignent pas hors du champ actif. Deux masques verticaux matériels de 16 pixels de hauteur par entrée nécessitent 24 slots pour 192 lignes ou 28 pour 212, et deux slots par scanline si chacun est couvert par une entrée. Le coût est critique dans les scènes proches de 8 slots; utiliser le modèle SAT déjà intégré. Une alternative bitmap ou ouverture asymétrique reste expérimentale et peut ne pas stabiliser le bord physique. HUD intact; ne pas déplacer la caméra logique pour satisfaire un masque.

Comparatif A/B à route, cadence et actifs identiques, capture vidéo brute incluant les bords, mouvement et inversion; mesurer distribution des deltas d'origine effectivement publiée par VBlank, répétitions/sauts, taux de slots rejetés, pixels du HUD, intégrité VRAM, retard de présentation, ticks et PSG. Acceptation visuelle du propriétaire, test physique. Ne conserver une option que si le bénéfice est démontré sans régression de gameplay.

## P3 — lien avec le rendu hybride et promotion

Les overlays bitmap effacés avant une copie asynchrone peuvent manquer pendant des publications intermédiaires. Le port GNG09A teste une admission conservatrice des acteurs matériels sous la borne 32/8 slots; une baisse de compteur d'effacement ne vaut pas preuve de flicker visible. Le futur scheduler doit suivre génération/validité des overlays, réserver l'occupation SAT et préserver le décor. La logique de sélection des acteurs reste dans l'adaptateur tant qu'un second consommateur ou une fixture indépendante n'a pas qualifié une interface générique.

Ordre GNG : finir acteurs (plantes/squelette), puis GNG10 inversion et sécurité R18/CE, GNG11 comparatifs bordures et performance. Promouvoir des lots atomiques autonomes dans main au fur et à mesure des preuves : tests génériques, interfaces paramétrées, rapports et non-régression des consommateurs; pas de fusion globale GNG. Cette note n'intègre aucun code expérimental.

## Qualification indépendante de la géométrie des bordures — 17 décembre 2026

**Validé en émulation, pas en runtime ni sur matériel physique.** SCREEN5, 192 lignes, sprites mode2 16x16, R23=0. Avec c = R18 horizontal signé dans [-8,+7], la zone active se translate de -c. Une ouverture fixe de 240 pixels [8,248) dans les coordonnées nominales 256 nécessite des masques de largeur gauche 8+c et droite 8-c. Les 12 sprites par bord non vide doivent être prioritaires, opaques et de couleur identique au bord physique. À c=-8, seul le bord droit est nécessaire; sinon coût 24 slots et deux par ligne. Adapter la hauteur, le mode et la palette avant réemploi.

La fixture autonome `tests/framework/border_geometry.asm`, `border_geometry.tcl`, `test_border_geometry.py` produit un fond vert et trois sprites rouges, dont deux aux extrémités, sans aucun actif de jeu. Exécuter avec DevEnv activé et Pillow :
```sh
python3 tests/framework/test_border_geometry.py
```
96 captures brutes de 320x240, toutes les positions R18, R9 réglé 50/60 Hz, trois configurations; 7 372 800 pixels RGB conformes. Exécuté sur C-BIOS_MSX2 puis C-BIOS_MSX2_64K via le helper commun. Masques sprites : ouverture fixe 240x192, y compris devant les sprites; bitmap seul : ouverture du décor fixe mais 256 pixels de sprites dépassent par image. Fixture SHA256 7aec4e9212f0f971f2fc2e897fc4844752cd7912ffaea5058882ffaefbe28802. Les écritures debug isolent la géométrie et n'établissent ni coût de publication ni timing physique; le scénario est volontairement non saturé. Utiliser throttle on, maxframeskip=0 : les premières captures accélérées étaient obsolètes.

Avant de promouvoir une technique runtime, mesurer sur les publications réelles la longueur de SAT, les flags, le nombre de sprites géométriques par ligne et les lignes non vides qui restent dans l'ouverture après clipping. GNG11A a appliqué ce protocole et le modèle SAT générique sur 519 publications de GNG10C : 434 affectées par l'ajout de masques prioritaires, 12 884 lignes de sprites centrales supplémentaires potentiellement rejetées. Voir le [rapport épinglé GNG11A](https://github.com/erebos007/sms2msx-/blob/8d85de6fec8ecb92c3785725fcf53d31043f4011/games/GhoulsNGhosts/GNG-11A-QUALIFICATION.md). Le résultat GNG ne condamne pas la méthode pour les autres jeux moins chargés. Bitmap + clipping des sprites + conservation des bandes propres reste une hypothèse; ne pas confondre masquage et amélioration intrinsèque du débit ou de la cadence. Aucune implémentation runtime commune promue par ce lot.
