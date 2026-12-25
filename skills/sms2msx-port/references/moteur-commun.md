# Moteur commun : le code SMS tourne tel quel

Guide complet : `docs/MOTEUR_SMS_VERS_MSX.md` (étapes, modules, remèdes, pièges). Modules dans `src/backend/msx2plus`, outils dans `tools/mode4` et `tools/son`. Prendre `games/PenguinLand/moteur` comme modèle : c'est le plus petit.

## Ordre de travail

1. **Référence SMS** : un petit émulateur qui note RAM, VRAM et images à chaque pas, touches et hasard fixés (`ref_sms.c`).
2. **Accès au matériel** : `acces_vdp.py bilan`, puis `remplace`. Aucune adresse du jeu ne doit bouger ; `build.sh` le contrôle.
3. **Liaison, attente, interruption** : RAM identique à la SMS avant de soigner l'image.
4. **Écrans fixes, puis un stage, puis les personnages.**
5. **Son** : voir [son.md](son.md).
6. **Vitesse** : voir [vitesse.md](vitesse.md).

## Où ranger le code

- Ce qui ne contient aucune adresse du jeu va dans `src/backend/msx2plus` ou `tools`, activé par une définition. Ce qui n'est pas défini n'est pas assemblé.
- Après un changement commun, reconstruire tous les jeux du moteur. Un jeu qui n'active pas la nouveauté doit rester identique octet pour octet.
- La zone de liaison (`$E000-$E7FF`) est presque pleine : mettre les ajouts dans la banque du moteur. Les trous d'alignement avant `$E100` et `$E200` peuvent servir.

## Preuves à réunir à chaque changement

| Contrôle | Pourquoi |
|---|---|
| RAM du jeu à chaque pas, plusieurs parcours, MSX2 et MSX2+ | la logique |
| Captures contre l'image SMS du pas le plus proche | la RAM peut être identique et l'image fausse |
| Vitesse en % de la SMS, et images par seconde à part | un jeu à 100 % peut montrer peu d'images |
| `tools/son/banc_son.sh` | notes, volumes, tempo |

Comparer toujours à la version d'avant, mêmes captures : une image de transition ou un personnage décalé de quelques pas n'est pas un défaut nouveau.
