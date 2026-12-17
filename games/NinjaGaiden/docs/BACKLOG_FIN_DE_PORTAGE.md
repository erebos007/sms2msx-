# Ninja Gaiden MSX2 : backlog de fin de portage

Cree le 17 decembre 2026 a la demande du porteur. Ces points ne sont pas dans le perimetre de la maquette jouable : ils sont a traiter une fois le parcours complet valide.

## 1. Edition amelioree des cinematiques et ecrans fixes (SCREEN 8)

Statut : note, non demarre.

Idee du porteur : les ecrans sans defilement (introduction, histoire, titre, cinematiques, continue, fin) peuvent passer en SCREEN 8 pour afficher plus de couleurs. Puisque ce chantier demande un second chemin d'affichage, en profiter pour proposer une version amelioree (remake / enhanced) de ces scenes, en plus de la version fidele.

Faits etablis :
- Modes du jeu concernes (sources SMS) : Mode0_IntroStory, Mode1_Intro, Mode2_Title, Mode4_Cutscene, Mode5_Cutscene2, Mode9_Continue. Les ecrans de fin sont a identifier.
- SMS : 64 couleurs possibles (2 bits par composante), 32 simultanees (16 de decor et 16 de sprites). SCREEN 5 en offre 16 : les couleurs sont fusionnees.
- SCREEN 8 (V9938) : 256 couleurs fixes par pixel, sans palette ; le bleu a 2 bits du SMS est exact, le rouge et le vert sont approches. Pas de SCREEN 10 a 12 (V9958 seulement).
- VRAM : 2 pages seulement en SCREEN 8, contre 4 dans le moteur actuel (2 d'affichage, 1 de cache de decor, 1 de tuiles). Sans defilement, le cache n'est pas necessaire.
- Debit : 8 bits par pixel, donc des copies VDP deux fois plus lourdes ; sans importance sur des ecrans fixes.
- Les acteurs sont dessines en bitmap, les sprites materiels sont desactives : la couleur fixe des sprites en SCREEN 8 ne gene pas.

Contraintes et risques :
- second renderer pour les modes statiques, tuiles converties en 8 bits, bascule de mode propre (registres, VRAM, palette) ;
- les fondus s'appuient aujourd'hui sur la palette : sans palette, il faut reecrire l'image ou rester en SCREEN 5 pour les transitions ;
- l'edition amelioree suppose de nouveaux visuels : crees par le porteur, jamais d'asset commercial ni de ROM dans le depot.

Mesure prealable (avant de decider) : pour chaque ecran statique, nombre de couleurs distinctes utilisees contre les 16 de la palette MSX actuelle. Si aucun ecran ne perd de couleurs, le gain est limite a l'edition amelioree.

Criteres d'acceptation proposes : ROM testee sous openMSX, parcours des ecrans rejoue sans injection, version fidele conservee et choisissable, taille, SHA-256 et profil consignes.

## 2. Couleurs fixes de Ryu par stage

Statut : cases calculees, non integrees.

Source : table de 8 palettes de 32 octets (16 decor, 16 sprites) a l'adresse ROM SMS 0x1C29, une par stage, identique pour les 4 actes (verifie sur les 32 couples). Les couleurs de sprites de Ryu sont les memes partout (3F 2B 16 3A 35).

Methode : choix des 4 cases de la palette MSX qui minimisent la somme (usage de la case x distance de couleur) ; reproduit exactement le choix actuel de la foret. Usage mesure sur la premiere image de chaque acte.

| Stage | Garde CRAM[0..3] | Cases (peau, brun-rouge, bleu clair, bleu) | Decor touche |
|---|---|---|---|
| 1 | 002a1500 | 7, 12, 14, 10 | 0,9 % |
| 2 | 39003f2a | 14, 13, 5, 6 | 3,8 % |
| 3 | 00001a0f | 8, 3, 15, 2 | 5,3 % |
| 4 | 10203439 | 14, 9, 10, 11 | 0,1 % |
| 5 | 10203539 | 10, 11, 9, 7 | 1,2 % |
| 6 | 00340207 | 4, 11, 10, 5 | 2,5 % |
| 7 | 00003f03 | 5, 12, 8, 15 | 2,5 % |
| 8 | 00003f2a | 13, 12, 6, 7 | 3,2 % |

A faire : placer la table en banque 51 (6,3 Ko libres), l'appeler depuis l'etage 2 a la place de la table de la foret, verifier le rendu sur plusieurs ecrans par stage (le stage 7 a un acte plus charge).

## 3. Points en attente

- Defilement fin R18 avec anneau de 16 pixels et zone de HUD fixe (environ 26 lignes sur 192) : prototype sous openMSX, apres la maquette jouable. R#18 ne doit changer que commande VDP terminee (CE = 0).
- Deplacements du decor en sauts de 10 a 36 pixels a 6 presentations par seconde : piste principale pour la sensation de saccade.
- Deschirures signalees sous openMSX : aucune bascule de page du moteur ne tombe hors retour de balayage vertical dans les parcours marche et saut ; test `set vsync on` d'openMSX a faire par le porteur.
