# Mesurer la cadence d'un portage : jeu, emulation VDP et rendu (methode et resultats Ninja Gaiden)

Note de transfert redigee le 17 decembre 2026 a partir du portage Ninja Gaiden (MSX2, ASCII8, SCREEN 5). Les chiffres
sont propres a ce jeu et a son shim ; la methode est reutilisable.

## Principe retenu

- La duree d'un parcours doit rester celle du SMS : on compte le temps en ticks de simulation (une mise a jour de la table
  des sprites du jeu = un tick), pas en images video. Le saut d'images ne doit sacrifier que des presentations.
- On separe trois choses : ticks de jeu par seconde, presentations (bascules de page) par seconde, images video (50 ou 60 Hz).

## Mesures disponibles (tools/openmsx_replay.tcl et tools/probe_engine.tcl, rapport CI dans ci-logs/)

- ticks, presentations, bascules R#2 et ecritures de palette hors retour de balayage vertical ;
- histogramme de l'etat du moteur (ESTATE) et intervalle entre presentations ;
- duree des ticks en images video (1 = pleine vitesse, 2 = un tick perdu...) ;
- repartition du CPU par echantillonnage du PC en temps emule (jeu, etage 2 par page de 256 octets, moteur), le moteur etant
  repere par deux points d'arret autour de l'appel du moteur ; avec decoupage du moteur en attente VDP, lecture de statut,
  vdp_busy, lancement de commande et reste ;
- images ou l'affichage est eteint (R#1 bit 6 a 0).

## Resultats Ninja Gaiden (parcours marche et sauts, openMSX PAL)

- 34,2 ticks/s et 5,9 presentations/s ; un tick dure 1,46 image video en moyenne (64 % des ticks tiennent en 1 image, 29 % en 2).
- CPU : moteur de rendu 38,8 %, etage 2 (emulation des ecritures VDP, conversions) 37,3 %, code du jeu SMS 23,9 %.
- Par tick : environ 0,35 image de jeu, 0,54 d'emulation, 0,57 de rendu ; par presentation : environ 3,3 images de CPU.
- Aucune bascule de page hors retour de balayage dans le parcours marche et sauts.

## Pieges rencontres

- Le moteur de rendu tourne dans les temps morts du jeu : son temps n'est pas nul pour le jeu quand il deborde d'une image.
- Une attente active sur le statut du VDP annule le parallelisme CPU/VDP ; a mesurer avant de concevoir un pompage des commandes.
- L'analyse de captures par correlation est ambigue sur les images presque uniformes ; verifier les images d'ecran eteint.
- La region de la ROM SMS fixe la cadence cible (50 ou 60 ticks/s) : la relever avant de comparer.
