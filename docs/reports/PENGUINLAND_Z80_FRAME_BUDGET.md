# Budget de trame Z80 pour le portage MSX2

Le compteur de ticks de jeu doit être lu une fois par trame vidéo, avec le même
scénario sur les deux plateformes. En NTSC, le premier échantillon de 240
trames donne 240 ticks sur la SMS et 73 sur la ROM MSX2 candidate en ASCII8
comme en ASCII16. Le VDP MSX2 affiche à 59,92 Hz pendant ce test. Les 18,23
ticks/s mesurent la progression du jeu.

La fenêtre de profilage MSX2 couvre 32 ticks. Les temps médians sont de
44,52 ms pour la préparation CPU, dont 21,69 ms pour la construction du SAT,
les couleurs et le cache de motifs. Les transferts VDP mesurés prennent
2,10 ms. Une trame NTSC offre environ 16,69 ms. Réduire uniquement le coût
des écritures VDP ne suffit donc pas à atteindre un tick par trame.

## Points réutilisables

- Relever séparément le temps de préparation CPU, le temps des transferts et
  l'attente de trame. Compter aussi les mises à jour effectivement présentées.
- Émettre les tables immuables sous forme de données assembleur. Développer
  hors cible les cartes lorsque la place en ROM le permet. Mesurer la taille
  des banques et le plafond RAM à chaque assemblage.
- Conserver les données de collision en RAM et préparer les mutations terrain
  dans les coordonnées absolues. Écrire en VRAM après validation de la
  transaction de défilement et traiter le bouclage de la table des noms.
- Protéger les motifs du SAT affiché jusqu'au changement de page. Comparer les
  identifiants de palettes par page et ne transférer que les plages modifiées.
- Contrôler les conventions d'appel aux frontières restantes avec le code C.
  Avec sccz80 Small-C, les arguments octet occupent deux octets sur la pile et
  le dernier argument est le plus proche de l'adresse de retour.
- Comparer les replays au même point de progression. Contrôler le score BCD,
  les vies, la fin de manche et le CRC de la carte chargée, en complément
  des captures et de la cadence.

Les profils ont été enregistrés sous
`validation-locale/vdp-framerate/native-clean` sur Armada.
