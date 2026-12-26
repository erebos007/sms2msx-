# Le son

## Principe

Garder le pilote de son du jeu : tempo, fondus et priorités restent justes sans rien réécrire. C'est un choix, pas une obligation. Il coûte 1 à 2,5 ms sur les 20 ms d'une image ; des données préparées à l'avance feraient gagner environ 1 ms (estimation).

| Puce, dans cet ordre | Module | Fidélité |
|---|---|---|
| FM : MSX-MUSIC ou FM-PAC, si le jeu a une version FM | `fm_cherche`, `fm_muet` | la même puce que sur SMS |
| SCC | `scc_cherche`, `sn76489_scc` | hauteurs exactes, volumes au plus proche, bruit blanc sur le PSG |
| PSG | `sn76489_ay` | le bruit partage la voie de la troisième note |

`son_sms.inc` réunit le tout : `son_debut`, `son_envoi`, `son_coupe`, `son_reprend`.

**Timbres.** Par défaut la SCC reprend l'onde carrée de la SMS : fidèle, mais elle sonne comme le PSG. `SCC_RONDE` met des ondes douces et double les notes 1 et 2 une octave dessous, sur les voies 4 et 5. À n'employer que si le jeu ne se sert pas du bruit périodique ; le banc le dit (`bruit periodique demande`). Réglages : `tools/son/timbres_scc.py`. Contrôle : puce `ronde` au lieu de `scc` dans `banc_son.sh`. Faire choisir l'utilisateur sur des enregistrements.

## Brancher un jeu

1. Repérer dans les sources l'appel du pilote dans l'interruption, l'octet de demande de son, la RAM du pilote, la détection de la puce FM (port `$F2`).
2. `SON_BANQUE` et `SON_JEU` pour `sms_irq.inc` ; inclure `son_sms.inc` dans la banque du moteur, `scc_cherche.inc` au démarrage.
3. Version FM : appeler `fm_directe` d'`acces_vdp.py` sur le fichier du pilote, **avant** `remplace`. Il écrit alors sur les ports `$7C` et `$7D`, sans changer de longueur. Mettre `FM_LA` à la place du résultat de la détection. Dans ce fichier, `OUT (C),r` et `OUTI` ne doivent servir qu'à la FM.
4. `son_coupe` quand l'écran s'éteint pour un chargement, `son_reprend` à l'allumage.

## Vérifier

Copier `games/PenguinLand/moteur/tools/son.conf`, changer les adresses, puis :

```sh
Z80CORE=DOSSIER_Z80 bash tools/son/banc_son.sh son.conf JEU.sms jeu.rom jeu.map sortie C-BIOS_MSX2_EU:scc C-BIOS_MSX2+_EU:fm
```

Le banc demande chaque musique et chaque bruitage aux mêmes instants sur SMS et sur MSX, et compare les registres des puces à chaque tour. Pour le PSG seul, ajouter `0xFFE5=255` à `SON_POSE` (adresse de `SN_SCC`) et demander `:psg`.

Le banc ne voit ni les coupures pendant les chargements, ni l'équilibre entre puces : rejouer aussi une vraie partie, et faire écouter un enregistrement à l'utilisateur.

## Pièges

- En FM, le jeu demande à la console de couper le PSG (`$F2` = 1) : ne plus rien envoyer au PSG ni à la SCC.
- MSX-MUSIC interne et FM-PAC ensemble : n'ouvrir que l'interne, sinon les deux jouent.
- Écran éteint, la SMS n'a plus d'interruption, donc plus de musique. Sans `son_coupe`, la dernière note dure tout le chargement.
- openMSX range les registres de la SCC à partir de `$A0` dans son bloc de mise au point, pas `$80`.
