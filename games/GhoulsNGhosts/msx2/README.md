# Ghouls ’n Ghosts v1.2 sur MSX2

À partir de la réassemblée SMS v1.2 sans en-tête, validée par SHA-256. Le code Z80 du jeu reste aux adresses d’origine. La recette « même processeur » de Portage_Opti f5599fc guide la substitution des accès matériels. Le bootstrap sélectionne la RAM en page 0, la banque fixe en page 1 et une fenêtre commutable de 16 Kio en page 2. La RAM C000–DFEF et le pilote audio d’origine sont conservés. Le BIOS devient inaccessible en jeu.

## Utilisation

MSX2 avec 64 Kio de RAM et 128 Kio de VRAM. Spécifier le mapper correspondant au nom du fichier. Flèches pour se déplacer, Espace pour démarrer ou attaquer, N pour sauter, P pour la pause. La fréquence demandée au V9938 est 60 Hz.

Depuis la racine du dépôt avec le DevLab et les dépendances Python de GhoulsNGhosts installés, remplacer les chemins par ceux de la [reproduction SMS](../README.md).

    . tools/env.sh
    python3 games/GhoulsNGhosts/msx2/build.py /chemin/GNG-v1.2.sms
    python3 games/GhoulsNGhosts/msx2/verify.py
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII16
    python3 games/GhoulsNGhosts/msx2/zones.py /chemin/zones ASCII8
    openmsx -cart build/gng/gng-ascii16.rom -romtype ASCII16

Les ROM, maps et captures sont locales sous build/gng. Pour le jeu et les ressources privées, ne distribuer que les scripts.

## SCREEN 4

Le répertoire des blocs compressés est en banque 17. Les tuiles sont converties hors ligne en motifs, couleurs, masques et encres par ligne. Le titre possède sa propre table, avec 188 motifs de logo. La banque 31 fournit jusqu’à 64 variantes retournées par jeu de motifs compatible. Les cartes et collisions utilisent toujours les données originales. La routine 3EC6 actualise les deux copies des colonnes du tampon circulaire E000. Le V9938 affiche le défilement fin via R18 et R23. Le cache des couleurs évite de retransmettre les lignes des sprites statiques inchangés.

Le test naturel sous openMSX avec C-BIOS MSX2 64K mesure les entrées, le saut, la pause, les déplacements, les registres PSG et le premier sprite. E73B compte les présentations appelées, E748 les ressources manquantes et E749 les interruptions où le prochain retour vertical est déjà arrivé. Ce dernier compteur ne mesure pas la durée de la zone de suppression verticale. Le rendu SCREEN 4 ne pratique pas de saut adaptatif.

Le test de zones écrit une seule fois C06B à 4414, puis compare à 448D les 2 336 octets de métatuiles, propriétés et palettes à la reconstruction de chaque zone. Une capture suit à 13 s. Vérifier les apparitions naturelles, boutiques, transitions et fins de jeu séparément.

Limites connues du prototype : deux couleurs par huit pixels de décor, réduction des palettes, motifs retournés partiels, 16 cellules SMS de 8×16 au maximum, sprites simplifiés, certaines priorités et animations non reproduites. La voie C de l’AY est partagée avec le bruit, dont les périodes sont approchées. Le son a été contrôlé par registres. Aucune validation physique ni partie complète.
