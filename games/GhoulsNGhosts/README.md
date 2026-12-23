# Ghouls ’n Ghosts — Master System v1.2 (headerless)
[Portage MSX2 et essais SCREEN 4 / SCREEN 5](msx2/README.md)

Seule la v1.2 est incluse. Le projet reprend les scripts et annotations existants, avec une nouvelle trace SMS Plus GX et une nouvelle analyse des banques. La méthode de descente récursive et de couverture est inspirée du [kit de Portage_Opti](https://github.com/erebos007/Portage_Opti/tree/f5599fc41af0c6a320dca54a45c79da6ff9b5b80/kits/coleco2cpc-kit/template/tools).

## Reproduction depuis Git

La ROM, les sources extraites, les graphismes et les sons restent locaux. Fournir sa propre copie de la v1.2. Depuis ce répertoire, exécuter

    python3 -m pip install -r requirements.txt
    python3 reproduce.py /chemin/jeu.sms /tmp/gng-v12-local

Choisir un nouveau répertoire hors du dépôt. Ouvrir ensuite le README de cette copie pour consulter les liens vers les résultats générés et exécuter les commandes suivantes. Les journaux détaillés et les VGM des parcours sont produits séparément par tests/replay.sh dans le répertoire temporaire indiqué par le script.

## Résultats des étapes 1 à 7

La [documentation du moteur](MOTEUR.md) explique la RAM, les personnages, les entités, les cartes, le décodeur et le son. Le [journal de travail](PLAN.md) détaille les preuves, la portée et les limites. Les adresses de code et les identifiants sont hexadécimaux. Les numéros de zones sont décimaux.

- [Cartographie RAM](index/ram.csv) et [index des étiquettes](index/etiquettes.csv)
- [Zones](zones/index.csv), [blocs compressés](tiles/index.json) et [descripteurs sonores](sons/voix.csv)
- [Tables de sauts observées](mesures/dispatch.csv) et [chargements observés](mesures/chargements.csv)
- [Résultats de validation](VALIDATION.txt)

## Construire

Depuis ce dossier sous Python 3.12, exécuter

```sh
python3 -m pip install -r requirements.txt
python3 build.py
```

Le script assemble les 16 sources sans lire la ROM et produit GNG-v1.2.sms après contrôle des tailles et du SHA-256. Un chemin de référence facultatif en argument déclenche également une comparaison octet par octet. Pour reproduire le désassemblage dans un dossier inexistant, lancer `python3 analyse.py original.sms nouveau_dossier` avec la v1.2.

## Vérification

- 262 144 octets, aucune différence avec le fichier fourni.
- SHA-256 commun `19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb`
- Somme Sega FADE vérifiée hors zone 7FF0–7FFF. Aucun en-tête externe ajouté.
- SMS Plus GX ebb3fe1, 4 000 trames par fichier avec entrées identiques. Même trace des premières visites et même empreinte du flux de pixels RGB565. Ce test couvre le démarrage et une partie du jeu.

## Lire les sources

Commencer dans src/bank00.asm en 0000 puis 0200. En 0238, le jeu multiplie A par trois pour consulter la table de neuf états en 024E. Le premier monte la banque 09 et saute en B77C (src/bank09.asm). RST 18 sélectionne la banque par FFFF et la mémorise en C13D. Les interruptions en 0038 et 0066 gèrent respectivement le VDP et la pause.

Les adresses sont hexadécimales. Le fichier src/ram.inc centralise les symboles R_ des accès directs. Chaque banque fait 16 Kio. Les origines CPU sont 0000, 4000 puis 8000 pour les banques commutées. Les étiquettes sont locales à la banque. Le premier champ du commentaire de chaque étiquette fixe son adresse attendue par build.py.

Le tilde indique les 4 120 adresses supplémentaires des essais contrôlés. L’astérisque indique une adresse observée dans trace.txt (décalage fichier et PC issus des trois parcours). coverage.txt donne par banque le nombre d’instructions et d’octets décodés. Les 17 745 instructions proposées couvrent 37 584 octets. Les autres octets restent en DEFB et peuvent contenir du code non identifié. Les chemins déduits statiquement peuvent comporter des erreurs d’interprétation. Les noms et les commentaires ont été reconstruits.

## Parcours vérifiés sur la v1.2

Trois essais supplémentaires de 6 000 trames sous SMS Plus GX ont permis de repérer 7 262 adresses d’instructions distinctes. Les fichiers idle.txt, pad.txt et release.txt donnent en décimal la trame (origine zéro) et la valeur de A à l’entrée de L_CHANGER_ETAT. Les écrans ont été identifiés par échantillonnage vidéo.

| État | Banque et PC | Fonction observée |
|---|---|---|
| 0 | 09:B77C | Écran-titre |
| 2 | 0A:B9DB | Écran READY avec score, niveau et vies |
| 3 | 00:0A37 | Initialisation commune à la démo et au jeu |
| 5 | 0A:BB3E | Transition avec extinction de l’image |

Sans entrée, le titre apparaît après le passage à l’état 0 en trame 15. La démo démarre à la trame 950. Après la transition en 2067, le jeu revient au titre en 2099.

Avec droite maintenue et les boutons libretro B et A actifs respectivement 8 trames sur 20 et 12 sur 59 dès la trame 0, le jeu passe par READY en 72, le niveau en 140, la transition en 1946 puis READY en 2009. Le retour après la transition dépend donc du parcours. Les états 1, 4, 6, 7 et 8 ne sont pas entrés via 0238 dans ces essais. Le code de 0A48 est aussi accessible en continuant depuis 0A37.

## Suivre une trame dans bank00.asm

1. L_IRQ_VERTICALE règle le défilement, appelle L_MANETTES et décrémente C13C pour libérer L_ATTENDRE_TRAME. Le programme principal reprend après le retour de l’interruption.
2. L_MANETTES inverse les entrées actives à zéro. Dans le parcours à deux ports, C129 et C12C portent les masques courants. L_ATTENDRE_TRAME calcule les nouveaux appuis dans C12B et C12E. C130 compare les masques fusionnés. Si J1 maintient une direction, la même direction pressée par J2 ne crée donc aucun nouvel événement combiné.
3. RST 10 demande une copie des sprites via C143. Lors de l’interruption, 09AF teste ce drapeau et peut transférer le contrôle à L_SPRITES_RAPIDES dans bank01.asm. Les 64 triplets Y, X, motif de C200–C2BF sont répartis entre 3F00–3F3F et 3F80–3FFF en VRAM. L_SPRITES réalise la même répartition avec des boucles plus courtes en mémoire.
4. L_PALETTE transfère les 32 octets de C2C0–C2DF à la mémoire des couleurs. La fin de l’interruption efface C143, sélectionne temporairement la banque 02 et rétablit la banque mémorisée dans C13D.


## Reproduire les tests

Exécuter depuis le répertoire du projet, en donnant à la validation le chemin de la ROM v1.2 fournie séparément. Python 3.12 a été utilisé. L’option -O doit rester désactivée pour conserver les assertions.

```sh
python3 -m pip install -r requirements.txt
python3 tests/validate.py original.sms
```

Le test reconstruit tout dans un répertoire temporaire, compare les sources et les index, exécute les routines sur Z80 simulé, vérifie les ressources et rejette une modification volontaire. Pour reproduire également la collecte des mesures sous Linux, exécuter `bash tests/replay.sh original.sms`. Cette étape facultative télécharge et compile SMS Plus GX dans un dossier temporaire.

## Ressources

```sh
python3 graphics.py export original.sms nouvelles_tuiles
python3 graphics.py import original.sms nouvelles_tuiles reinsertion.sms
python3 levels.py original.sms nouvelles_zones
python3 audio.py original.sms nouveaux_sons
```

Choisir des destinations inexistantes. Pour le contrôle 1:1, comparer également reinsertion.sms à la référence. La réinsertion conserve le format et les masques de chaque bloc. Le script ne recalcule pas la somme Sega après modification. Un changement graphique peut toucher des données de terrain, voir MOTEUR.md.
