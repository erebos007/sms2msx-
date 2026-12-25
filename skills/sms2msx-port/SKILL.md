---
name: sms2msx-port
description: Porter un jeu Sega Master System (SMS) vers MSX2 ou MSX2+ avec SMS2MSX, l'accélérer, porter ou vérifier son son (PSG, SCC, FM), corriger un écart de fidélité à partir du Z80 source, ou intégrer au framework une recette vérifiée. À lire avant tout travail sur Penguin Land, Ninja Gaiden, Ghouls'n Ghosts ou un nouveau jeu dans ce dépôt.
---

# Portage SMS vers MSX2 et MSX2+

## Choisir la méthode

| Situation | Méthode | Lire |
|---|---|---|
| Sources Z80 désassemblées qui se réassemblent à l'identique | **Moteur commun** : le code SMS tourne tel quel, seuls l'affichage et la sortie du son sont refaits. À prendre par défaut | [moteur-commun.md](references/moteur-commun.md), puis `docs/MOTEUR_SMS_VERS_MSX.md` |
| Pas de telles sources, ou jeu trop lourd pour son propre code | Réécriture native, décrite dans la suite de ce fichier | `docs/TUTORIEL_PORTAGE.md` |

Pour une ROM sans sources, commencer par la skill `tools/sms-z80/skills/sms-z80`.

Selon la demande :
- porter ou contrôler la musique et les bruitages : [son.md](references/son.md) ;
- accélérer, ou faire une version MSX2+ : [vitesse.md](references/vitesse.md).

Règles communes : la vitesse du jeu est celle de la ROM d'origine, on saute des images, jamais du temps. Dire ce qui est mesuré, calculé ou supposé. Ni ROM, ni source SMS, ni BIOS, ni relevé, ni capture dans le dépôt.

## Réécriture native

Lire les instructions du dépôt et les entrées pertinentes de `NEXT_SESSION.md`. Identifier le jeu, la version de référence, le profil matériel et les livrables demandés. Garder les sources privées et les ROM originales dans les entrées locales du build.

Pour un nouvel adaptateur, ouvrir `docs/FRAMEWORK_INPUTS.md` depuis la racine du dépôt. Le contrat décrit les trois points d’entrée Z80, les actifs à préparer et le service PSG. Utiliser `tests/framework/demo.asm` pour valider la chaîne autonome avant d’intégrer les données du jeu.

Suivre `docs/TUTORIEL_PORTAGE.md` pour l’installation et la progression jusqu’à une ROM complète. Lire `docs/PORTAGE_AGENT.md` pour la fiche de validation et lancer `make framework-check` sur un DevLab neuf.

## Boucle de travail

1. **Lire la source SMS.** Retrouver la routine Z80, ses appelants, ses tables et ses écritures. Relever l’ordre des sondes, les bornes, le signe, la précision fixe, les wraps et le tick auquel l’effet devient visible. Confirmer les cas ambigus avec un scénario équivalent sur SMS. Appliquer le périmètre de fidélité et les changements définis pour ce portage.
2. **Porter le contrat.** Écrire le runtime de jeu en Z80. Garder états, collisions, animations et transitions dans l’adaptateur du jeu. Adapter les unités, les accès et la cadence aux interfaces SMS2MSX. Les générateurs et les tests hôtes peuvent rester dans leurs langages existants.
3. **Vérifier aux entrées normales.** Comparer les traces SMS et MSX2 en ticks de simulation. Utiliser une sonde ciblée pour isoler un cas limite, puis rejouer depuis le titre avec les seules entrées utilisateur pour valider un parcours naturel. Consigner ce qui a réellement été terminé.
4. **Optimiser sur mesure.** Isoler le temps CPU de préparation, le débit VRAM, les commandes VDP et les vblanks dépassés. Comparer les ticks, les images réellement présentées et le temps de jeu. Réexécuter le scénario de fidélité sur le même build après chaque changement de cadence.
5. **Capitaliser et livrer.** Choisir la couche et le test selon les [recettes d’intégration](references/recettes.md). Regrouper les changements liés en lots, produire les ROM demandées et noter commit, profil, SHA-256, résultats et limites. Vérifier la marge du code fixe, des banques et du VBlank selon le périmètre.

Pour les cas concrets qui ont motivé ces règles, lire le [retour d’expérience Penguin Land](references/penguin-land.md). Pour une correction locale, ouvrir uniquement la recette et les références dont elle dépend.

## Discipline de lot

Noter au fil du travail les bugs et optimisations dans `docs/FRAMEWORK_LOTS.md` depuis la racine du dépôt, avec preuve, impact et critère de validation. Regrouper les correctifs liés avant compilation et livraison. Produire une seule release ROM par lot, selon le profil demandé. Un build isolé se justifie quand un changement est seul ou bloque un jalon. Réutiliser les replays et ne relire que les traces nécessaires.
