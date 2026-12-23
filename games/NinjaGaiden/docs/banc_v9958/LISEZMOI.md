# Bancs de mesure de l'avis V9958 (23/12/2026)

Sources des chiffres de `../AVIS_ARCHITECTURE_V9958_20261223.md`. Aucune ROM ni donnée du jeu ici.
Lancer toutes les commandes depuis une **copie de ce dossier hors du dépôt** : les sorties contiennent des données du jeu.

Dépendances : gcc, sjasmplus, openMSX avec C-BIOS, Python 3 (numpy, Pillow), et le cœur Z80 `https://github.com/superzazu/z80` cloné dans `../z80core`.

## VDP (openMSX)

    sjasmplus banc_vdp.asm            # produit t.rom, a essayer aussi sur un vrai MSX2+
    openmsx -machine C-BIOS_MSX2+ -cart t.rom -script banc_vdp.tcl
    python3 durees_vdp.py             # durees entre marques, en ms
    python3 captures_vdp.py           # comparaison au pixel des captures

`captures_vdp.py` compte 14 a 15 pixels « fautifs » sur les lignes 100 a 115 : c'est le sprite de test, pas une erreur.
Les mesures de durée passent par le port $2F, lu par le script openMSX : sur une machine réelle, seule la scène de défilement est exploitable.

## SMS

    gcc -O2 -w -DIDL0=0xBD -DIDL1=0xBF banc_sms.c -o banc_sms
    mkdir r2 && ./banc_sms ROM.sms STAGE ACTE 4400 SCRIPT r2/sSAmM      # ex. 1 2 4400 2 r2/s12m2
    python3 plans_par_objet.py        # plans par objet du jeu, budget par image
    python3 plans_fusion_libre.py     # plans en fusion libre

SCRIPT : 1 = droite, 2 = droite + boutons, 3 = sauts + boutons. La vie est forcée au maximum.

## Cadence adaptative

    python3 cadence_sim.py            # apres banc_sms : compare tout-ou-rien et couches

## Constructeur de table d'attributs

    sjasmplus constructeur_sat.asm && gcc -O2 -w mesure_sat.c -o mesure_sat && ./mesure_sat
