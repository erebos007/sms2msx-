# A001 — Roulage 8.8 par service

Source testée e5c2baeaa7f7f82eb6b5ddbff7e72ebd9407fb20, archive 93f9b272629bfebb0e4bb7a32761039f8d990e09. Deux jeux sans trace, ASCII8 et ASCII16, sous openMSX 22.0 C-BIOS_MSX2_64K.

Rejouer PUSH_LEFT=1 avec le script au SHA testé. Ajouter un point d’arrêt à l’entrée de _run_one_frame selon chaque map. Entre 16,8 et 18 s émulées, relever les mots little-endian _frame_count DEC1h, _pl_preview_egg_x_fp DEECh et _pl_egg_vx_fp DEE3h (signé). Le point lit l’état laissé par le service précédent sans modification RAM. Relâchement clavier à 17 s.

33 lignes par mapper. Les couples X/Vx suivants sont communs après relâchement, en unités brutes 8.8 : (39936,−528), (39408,−512), (38896,−496), (38400,−480), (37920,−432). Le minimum relevé est X33040 (129,0625 px) avec Vx déjà positif à +32. Le passage négatif→positif se produit avec déplacement de −16 et variation de vitesse +48. C’est compatible avec le freinage +10h suivi de la correction angulaire +20h, et ne correspond pas au chemin de rebond du port qui retourne avant déplacement. La correction angulaire est dans pl_egg_roll_x, référence SMS Egg_SetHitbox 1820h/table 1852h. L’angle n’a pas été capturé.

SHA-256 CSV ASCII8 c3b36bb46445aac3448c6b43dda9ee46121c3c8eefc22e2259364732c55bf546, ASCII16 72950991f3253f329d991ca0e14587796fd914d3de5892496a94e6041871e912.

Suite de l’arbre : cette trajectoire exerce le freinage et le changement de signe sans contact attesté. Pour tester le rebond, tracer une sonde latérale bloquée avec Vx inversé et X constant au même service. Côté SMS, acquérir C447:C448, C44F:C450 et C28C aux mêmes frontières de service avant de calculer une divergence. Aucune trace SMS appariée ni recompilation dans cette passe. Cinq workflows manuels vérifiés, aucune Action.
