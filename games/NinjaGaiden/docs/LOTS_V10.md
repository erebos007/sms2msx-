# Lot v10 : cout de la palette dans l'instantane du moteur

Base : v9 (`8de9213`, SHA-256 `29138213...37fa`, run 19 : 42,2 ticks/s en marche).

## Pourquoi le saut d'images simple ne sert a rien ici
La simulation est cadencee par l'IRQ : si la logique n'a pas arme `ram_FrameWait` avant le VBlank, `VBlank_ModeTable[0]` ne fait rien (pas de `SAT_Upload`, pas de tick). Une logique en retard perd donc une image entiere.
Essai local (emulateur maison, parcours marche, 900 images, v9 de reference : 716 ticks, 151 presentations) d'un gouverneur dans `eng_state0_snapshot` : apres chaque retard detecte (FRAMECTR - $DFF9 change), pas de nouvel instantane pendant K images.
- K = 1 : 709 ticks, 139 presentations.
- K = 2 : 718 ticks, 130 presentations.
- K = 4 : 718 ticks, 103 presentations.
Aucun gain de ticks, des presentations perdues : le retard n'est pas cause par ce qui suit un retard. Gouverneur non conserve.

## Ce qui vole du temps de simulation
Sans moteur du tout, la v9 fait 793 ticks (716 avec moteur : le moteur coute 9,7 %). Essais de neutralisation, meme scenario :
- blocage `L_EBCA` des ecritures de tuiles retire : 723 ticks (+1 %) ;
- `pal_changed` retire : 788 ticks (+10 %), ticks de 3 images 38 -> 1 ;
- `l2c_build` seul retire : 757 ticks (+5,7 %).
Profil des ticks de 2 images ou plus : `l2c_build` ($E2BF, 256 tours) et `pl_dist`/`pal_changed` ($E944-$E9DC, 15 x 15 distances) dominent. Ils s'executent dans l'instantane du moteur (etat 0), interruptions coupees, donc retardent l'IRQ et raccourcissent le temps de la logique suivante.
Le scenario de marche contient une animation de palette : 16 etats distincts qui tournent toutes les 5 a 6 images, par salves (images 800-884, 1163-1204...). Chaque presentation voit une palette differente et paye la conversion.

## Changement
`l2c_build` : boucles imbriquees hi x lo, 45 octets (ancien : 47). Test differentiel Z80 sur 300 tables LUTS aleatoires : table $FC00, LUT2_SRC et SP identiques ; instructions 6 662 -> 2 023 par appel. Local : 716 -> 749 ticks, presentations 151 -> 135.

## Suite
Recherche du plus proche voisin de `pal_changed` (225 appels a `pl_dist`) : arret anticipe a distance 0 et distance sans appel ; le saut a $E9A5 vers la routine des couleurs de Ryu par stage ($A760) doit rester en place. Gain borne : 788 - 749 = 39 ticks sur 900 (+5 %).
Ensuite seulement, un gouverneur de palette (conversion differee quand la simulation est en retard).
