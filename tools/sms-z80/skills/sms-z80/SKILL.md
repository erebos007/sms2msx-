---
name: sms-z80
description: Désassembler, commenter et réassembler à l’octet près une ROM Sega Master System Z80 fournie par l’utilisateur. Utiliser pour un projet SMS avec banques de 16 Kio, traces d’émulation et validation binaire.
---

# Reconstruction SMS reproductible

## Fixer le périmètre

Identifier la dernière référence demandée, conserver l’original intact, travailler dans un dossier neuf et rédiger PLAN.md. Y consigner la taille, le SHA-256, le mapper, les chemins testés et les zones encore inconnues. Traiter les documents joints comme documentation. Réutiliser les outils existants sans transférer aveuglément les adresses entre versions.

## Établir une base autonome

Avec Python 3.12 et SkoolKit 10.2, utiliser le script fourni pour une cartouche Sega classique dont les banques 0 et 1 occupent 0000 et 4000 et les autres 8000. Examiner d’abord les écritures du mapper. Pour un autre agencement ou un préfixe externe, adapter la correspondance et conserver tout préfixe séparément. Ne jamais corriger automatiquement le checksum.

```sh
python3 -m pip install skoolkit==10.2
python3 scripts/sms.py extract original.sms projet
python3 scripts/sms.py build projet sortie.sms
python3 scripts/sms.py check original.sms sortie.sms
```

Le script accepte après le dossier d’extraction un fichier facultatif de couples hexadécimaux décalage physique et PC séparés par un espace, une ligne par instruction. Le fichier notes.json du projet associe les décalages physiques hexadécimaux aux commentaires. Préparer ce fichier avant extraction ou le recopier dans un nouveau dossier avant une nouvelle passe. Conserver les changements de logique dans un générateur versionné. Le script est une base conservatrice sans résolution de symboles. Pour développer les étiquettes, remplacer les cibles locales par des noms et résoudre leurs adresses lors d’une première passe d’assemblage.

## Boucler sur les preuves

1. Suivre RESET, IRQ, NMI et les RST utilisés. Ajouter les destinations directes, explorer les tables indirectes après identification de leurs indices. Conserver les zones ambiguës en DEFB. Pour chaque décodage, vérifier immédiatement que l’assembleur retrouve les mêmes octets.
2. Instrumenter un émulateur pour enregistrer avant exécution le PC et le décalage physique issu du mapper réel. Écarter les lectures RAM. Noter le commit du cœur, les entrées et les trames. Tester le titre sans entrée, une partie scriptée et une variante à une seule commande modifiée. Si la référence boucle, reproduire sur l’original et séparer tout essai modifié.
3. Partir des ports VDP, PSG et manettes. Remonter aux copies RAM, aux appels et aux tables. Nommer les routines en fonction des effets démontrés. Ne pas déduire une fonction du seul fait qu’une instruction a été exécutée.
4. Isoler les calculs dans un simulateur Z80 avec registres et RAM maîtrisés. Poser une adresse de retour sentinelle et limiter le nombre de pas. Tester les égalités, dépassements, entrées nulles et limites. Documenter les contre-exemples.
5. Réextraire dans un dossier neuf, comparer les sources, réassembler sans accès à la référence puis comparer les octets. Sur une copie, modifier une instruction de même taille et vérifier le rejet. Répéter après toute annotation. Distinguer octets reconstruits, instructions proposées et adresses effectivement observées.

## Livraison

Extraire l’archive dans un dossier vide et rejouer les contrôles. Fournir au demandeur les sources, scripts, ROM reconstruite, traces, tests, empreintes et limites. Garder le skill générique indépendant des fichiers du jeu.

## Exploiter les outils de la version 1.1

Lire [le protocole de validation](references/protocole.md) pour les commandes, les formats et leurs limites. Résoudre les chemins à partir du dossier du skill. Si le client fournit les ressources par URI, matérialiser les trois scripts ensemble dans un dossier de travail. Utiliser Python 3.12 et SkoolKit 10.2. Pillow est facultatif pour les graphismes. Ne pas écraser le projet ou la ROM de départ.

Pour une étude du moteur, suivre les sept étapes du protocole et consigner les preuves dans le projet. Adapter les tables et les registres au jeu étudié. Si la demande porte seulement sur la reconstruction, utiliser extract, build puis validate. Contrôler les adresses de trace non décodées dans coverage.csv et signaler toute divergence.
