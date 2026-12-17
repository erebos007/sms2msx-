# GNG-10 / GNG-11 — scrolling fin et stabilisation des bordures (2026-12-17)

Piste transmise par le propriétaire. À traiter dans la boucle après GNG-08B (charge/projectiles) et GNG-09 (acteurs), sans interrompre ces lots. Exception : qualifier le risque matériel R18/CE dès le premier lot vidéo pertinent, avant toute release physique. Ce document est une analyse statique, pas une implémentation ni un test exécuté.

## Sources
- Grauw, A guide to scrolling game engines on MSX: https://map.grauw.nl/articles/scrolling.php (section V9938 et Combined scrolling).
- Grauw, VDP programming guide: https://map.grauw.nl/articles/vdp_guide.php (R18 pendant commande).
- Expérience complémentaire de Grauw du 13 février 2022: https://www.msx.org/forum/development/msx-development/screen-8-smooth-horizontal-scrolling?page=4 (test avec/sans sprites et discussion des limites d'émulation).

## Correspondance au moteur
Au commit 71b5aa974e624a500d2086103dde5d983322cc32, msx2/bitmap.asm utilise déjà R18 pour le déplacement fin, deux pages SCREEN5 2/3, recopie HMMM du rectangle 240x192 et basculement par 16 pixels. scroll_stripes.asm découpe HMMM en tranches de 48 lignes (profil testé), avec upload concurrent de la bande exposée. Ne pas remplacer ce moteur par celui du démonstrateur. Le masquage des bords est une piste de présentation, pas un gain de débit intrinsèque. Grauw rapporte 50 Hz avec très peu de marge pour le reste, et 60 Hz en désactivant les sprites.

## P1 matériel : R18/CE
Observation statique : bitmap.asm present5 lignes 162–166 branche vers adjust lorsque CE=1; stream ligne 323 appelle adjust après stripe_dispatch; cache_copy lignes 534–535 lance issue puis adjust. adjust_ok lignes 462–468 écrit R18 sans vérifier CE. scroll_stripes.asm émet HMMM puis revient avant sa fin. Les chemins de risque existent dans le profil overlap; leur fréquence et leurs conséquences sur GNG ne sont pas encore mesurées. Grauw reproduit la corruption avec sprites actifs ou non, et signalait en 2022 qu'openMSX ne l'émulait pas. Ne pas extrapoler à la version 22.0 sans vérifier.
Protocole : instrumenter toutes les écritures R18, CE (S2 bit0) et la valeur effectivement publiée. Test synthétique HMMM sur motifs déterministes, CRC/lecture de la zone de destination avec/sans changement R18, sprites actifs, 50/60 Hz, openMSX et si possible V9938 physique. Vérifier également l'intégrité de la VRAM durant reversals, cache hits et pages 2/3. Si risque confirmé ou par prudence matérielle, ne publier R18 différent qu'à CE=0 avant de soumettre la prochaine tranche, viser VBlank, conserver une correction publiée cohérente avec les sprites, ne pas bloquer la boucle sur CE. Revalider cadence, synchronisation SAT, origine visuelle, inversion, HUD et audio. Une écriture redondante peut être supprimée après vérification de tous les chemins de changement de mode. Auditer aussi wide.asm et les autres auteurs de R18.

## P2 bordures (GNG10/11)
Comparer d'abord une capture vidéo brute non recadrée de l'original SMS et du candidat sur un aller/retour identique. R18 déplace le champ entier; objectif d'ouverture fixe ~240 px (intersection théorique de 241 px pour 16 positions) à confirmer avec le signe de R18 et le masquage SMS du bord gauche. Ne pas rogner inutilement le HUD, ni modifier la logique/collisions/caméra SMS.
Prototype A/B optionnel : deux bandes étroites de couleur du bord, compensation inverse du décalage R18 dans les X des sprites, découpe selon l'ouverture fixe, priorité SAT. Les sprites ne peuvent pas peindre en dehors de la zone active. En mode 2 16x16, couverture de deux bords sur 192 lignes = jusqu'à 24 entrées SAT (28 sur 212 lignes), deux slots/ligne, ne laissant que six pour le gameplay. GNG08A a déjà mesuré sept slots/ligne sur certaines publications du feu : un masque permanent par sprites risque de provoquer occultations/flicker et manque de SAT. Ne jamais le rendre obligatoire sans preuve. Tester masquage bitmap des bords sur pages préparées/éventuellement compromis ouverture asymétrique; mesurer coût de transfert et restauration, ne pas supposer que cela suffit à annuler le déplacement du bord physique. Aucun passage à SCREEN4, V9958 ou V9990 requis.
Critères A/B : delta d'origine visuelle par VBlank (incluant R18 réellement publié), distribution des sauts et répétitions, inversion, stabilité des bords mesurée sur vidéo, intégrité VRAM, sprites perdus (SAT et 8/ligne), VBlank manqués, cadence logique/audio, HUD intact. Tester scènes chargées, sort de feu et bords d'écran. Conserver la variante uniquement si elle améliore la perception sans dégrader le gameplay. Validation visuelle propriétaire, puis matériel réel avant qualification.

## Ordre
GNG08B charge/projectiles reste la priorité; GNG09 acteurs ensuite. GNG10 traiter inversion + sécurité R18/CE; GNG11 comparer les masques et optimiser seulement si gain démontré. Si risque matériel P1 démontré avant, ouvrir un correctif isolé au premier lot vidéo. Aucune Action ni ROM publiée.

## Résultat expérimental GNG10A

Voir [GNG-10A-VALIDATION.md](GNG-10A-VALIDATION.md). Chemin corridor : 494 changements R18 avec CE=1 au témoin, zéro après garde et publication avant HMMM; 54/54 pages et simulation échantillonnée identique. Compromis démontré de cadence selon tailles de tranches. Ce n'est ni une reproduction de corruption physique ni un gain de fluidité. Maintenir une distinction entre état demandé et correction publiée, instrumenter l'état CE au point d'écriture. La preuve se limite au renderer et aux routes testés. La note générique est dans main/docs/FRAMEWORK_SCROLLING.md; runtime et preuves GNG restent sur branche, jusqu'à qualification indépendante.

## Résultat expérimental GNG10B

[Qualification GNG10B](GNG-10B-VALIDATION.md) : profil non uniforme optionnel, (16,48)x3 sélectionné parmi 15 partitions. Garde CE conservée, 53 flips et six inversions de page à gauche, 54/54 pages vérifiées, sauts >2 px 83->53 et répétitions 282->219, retard max 7->9 px. Le choix reste spécifique à la route; pas de généralisation du runtime ni de garantie physique. Le paramétrage du scheduler et les critères de mesure sont réutilisables.

## Résultat expérimental GNG10C

[Qualification GNG10C](GNG-10C-VALIDATION.md) : sélection adaptative 16/48 lignes selon distance caméra/page, seuil 6. 539 descripteurs HMMM vérifiés; 53 flips, 54/54 pages conformes, CE=0, simulation identique; sauts >2 px 53->20, répétitions 219->142, retard maximum 9->11 px, VBlanks supplémentaires 20->21. La politique de décision est une heuristique de proximité de page, non un prédicteur temporel. Les captures de persistance sont désormais indexées par origine publiée plutôt que par tick : recette applicable aux autres tests de scheduling. Le contrat générique de conception est dans main/docs/FRAMEWORK_SCROLLING.md, qualification indépendante et matériel encore requis avant promotion runtime.

## Résultat expérimental GNG11A

[Qualification GNG11A](GNG-11A-QUALIFICATION.md) : fixture autonome 50/60 Hz, 96 captures conformes, masques sprites efficaces en géométrie, bitmap seul insuffisant. Modèle d'admission sur 519 publications GNG10C : 434 affectées et 12884 lignes de sprites centrales non vides supplémentaires potentiellement rejetées par les masques prioritaires. Pas d'intégration runtime : ROM inchangée. Le test autonome est proposé séparément à main.

## Résultat expérimental GNG11B

[Qualification GNG11B](GNG-11B-VALIDATION.md) : le lissage FBA0 est recalculé depuis origine réellement affichée + correction signée publiée, plutôt que depuis le curseur souhaité accumulé pendant CE occupé. Deux routes 800 ticks : 22->0 sauts >2 px, 79/79 pages, 77 rebases SAT et 890 slots conformes, simulation identique, aucune écriture R18 CE=1. Quatre wraps X déjà présents au témoin restent à qualifier. Le principe d'un état publié distinct de la proposition est réutilisable; l'implémentation GNG et les adresses ne sont pas encore une primitive commune qualifiée.
