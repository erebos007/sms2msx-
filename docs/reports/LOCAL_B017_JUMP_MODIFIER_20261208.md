# Penguin Land MSX2 — Modificateur de saut B017

## Plan appliqué

1. Relever les lecteurs, les producteurs et la remise à zéro de C2A9h et C297h dans les sources Z80.
2. Partager la sélection d’impulsion C2A9h entre le saut depuis le sol et le saut depuis OnEgg, dans la configuration expérimentale B017.
3. Vérifier les impulsions au clavier et avec C2A9h injecté, reconstruire les variantes et rejouer H28 sur les deux mappers.

## Correspondance source

Dans la banque 00, Penguin_StartJump à 0E66h est appelée depuis Penguin_Walk et Penguin_OnEgg. Elle lit le terrain à X de l’ancre et Y écran moins 40, modulo 256. Si le masque E0h du terrain est non nul, elle sélectionne FD80h. Sinon, l’impulsion est FC80h avec C2A9h nul ou FC00h avec C2A9h non nul. Le port réutilise la même sonde SCREEN pour les deux appels. Les vecteurs hôtes couvrent également la priorité du terrain sur le modificateur.

Le bonus en banque 01 à 4257h produit C2A9h. RoundIntro_Run remet à zéro C2A9h lors du LDIR de C157h à C2FFh. Le bonus naturel reste à raccorder. C297h est effacé en marche et armé à 10h après la branche plafond à 109Bh. Object_Gravity peut consommer ce compteur depuis plusieurs objets. Le raccordement global de C297h demande de préserver l’ordre de dispatch et reste ouvert.

## Résultat

- Source testée d3cc68bf8cf1da56becb74c696ef43e7be4fb00e avec z88dk 2.5. Builds ASCII8 et ASCII16 B017 jouables, tracés et H28 réussis. Les deux builds sans options reproduisent les ROM C003 octet pour octet.
- 79 tests hôtes DevLab et 20 scénarios GCC/UBSan OnEgg réussis.
- 16 replays openMSX réussis. Saut depuis la marche et depuis OnEgg, deux mappers, C-BIOS MSX2 64K et Sony HB-F1, un essai à l’impulsion normale FC80h et un essai avec l’équivalent C2A9h injecté pour observer FC00h. Dans le replay OnEgg, l’état est atteint au clavier avant l’injection. L’ancienne ROM échoue au contrôle de FC00h depuis le sol.
- 12 replays H28/OnEgg réussis sur les mêmes machines et mappers. Le scénario action atteint Y112, le témoin reste à Y80. Le scénario OnEgg démarre indépendamment dans la même configuration H28.
- Fin du code fixe de la variante jouable à 5BEEh et 5BCFh pour ASCII8 et ASCII16. La variante tracée atteint 5C23h et 5C04h.
- ROM jouable ASCII8 SHA-256 7fd8a6776030bd4ca04167b19d86a594b7327fde05bae8aa841468249b2b9b67. ASCII16 SHA-256 85de7a30897331d5bcf8f89aff2eb9c2cb61a920b0f9f1ff81adc0e270f4dc97.
- La validation physique, le bonus naturel producteur de C2A9h et les effets globaux de C297h restent ouverts.
