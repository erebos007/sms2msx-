# Budget de trame Z80 pour le portage MSX2

Calculer la cadence du jeu à partir de son compteur de services, relevé une
fois par trame vidéo. Les relevés ci-dessous couvrent 240 trames NTSC. Le VDP
MSX2 reste à 59,92 Hz dans openMSX.

| Exécutable | Services sur 240 trames | Services par seconde |
| --- | ---: | ---: |
| SMS, Gearsystem | 240 | ≈ 60 |
| MSX2, ROM avant la conversion intégrale | 73 | 18,23 |
| MSX2, Z80 intégral ASCII8 | 114 | 28,46 |
| MSX2, Z80 intégral ASCII16 | 116 | 28,96 |

| Profil MSX2 ASCII8, 32 services | Avant | Z80 intégral |
| --- | ---: | ---: |
| Préparation CPU, médiane | 44,52 ms | 23,29 ms |
| Construction SAT, couleurs et cache, médiane | 21,69 ms | 11,41 ms |
| Transferts VDP mesurés en VBlank, médiane | 2,10 ms | 1,79 ms |
| Préparation CPU, maximum | 62,41 ms | 34,74 ms |

Une trame NTSC offre environ 16,69 ms. Les transferts en VBlank sont
déjà effectués par blocs de huit OUTI avec le reste traité séparément.
La préparation CPU médiane occupe encore plus d'une trame.

## Points réutilisables

- Relever séparément la préparation CPU, les transferts VDP et l'attente de
  trame. Compter aussi les mises à jour effectivement présentées.
- Émettre les tables immuables sous forme de données assembleur. Développer
  hors cible les cartes lorsque la place en ROM le permet. Mesurer la taille
  des banques et le plafond RAM à chaque assemblage.
- Conserver les données de collision en RAM et préparer les mutations terrain
  dans les coordonnées absolues. Écrire en VRAM après validation de la
  transaction de défilement et traiter le bouclage de la table des noms.
- Stocker ensemble les identifiants de motifs et de palettes. Vérifier la
  visibilité d'une bande une fois pour toutes ses couches. Conserver l'ordre
  des couches et le traitement de la valeur Y réservée.
- Protéger les motifs du SAT affiché jusqu'au changement de page. Comparer les
  palettes par page et ne transférer que les plages modifiées. Dans le cache
  de motifs, poursuivre la recherche d'un emplacement libre après le dernier
  emplacement alloué pour exploiter les 64 emplacements.
- Contrôler les conventions d'appel aux frontières avec les anciens tests C.
  Avec sccz80 Small-C, les arguments octet occupent deux octets sur la pile et
  le dernier argument est le plus proche de l'adresse de retour.
- Vérifier le fichier map de la ROM. La variante jouable normale lie les
  sources Z80 et les données de jeu générées en assembleur.
- Rejouer les actions avec de vraies transitions clavier. Le registre de
  rafraîchissement du Z80 peut donner des trajectoires Gangow différentes
  selon l'émulation et le mapper. Vérifier le score BCD, les vies, la fin de
  manche et le CRC de la carte chargée sur chaque combinaison.

Les fichiers de mesure sont dans
`validation-locale/vdp-framerate/native-level01-z80` sur Armada.
