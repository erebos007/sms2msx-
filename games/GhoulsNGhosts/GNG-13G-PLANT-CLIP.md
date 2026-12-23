# GNG13G — correction des mutations partielles de terrain (2026-12-18)

Parent 94856ce11e9eff65e03ac67d9661d150c8cecec4. Témoin jouable optionnel GNG13E SHA256 c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463, prototype hiddenfast GNG13F a04286663272b08db8e7a00dec87378444879bbca71c75edc53bcbc860aaa590. DevEnv-v1.1 restauré, openMSX22.0, z88dk-z80asm. Aucune Action.

## Correctif et contrat

plant_rows.asm B500 (banque33) : 248 -> 282 octets, dans le slot de 512 octets. L'ancien code soustrait l'origine en arithmétique modulo 256 et refuse toute ligne débordant à droite. En GNG13F, à tick873 front origine 984, mutation de 32px à X monde 1216 : seuls 24px appartiennent au front. À tick875, le front 1000 est correct mais la précédente page 984 reçoit le même défaut. 120 pixels erronés à chacune de ces deux captures. Les origines suivantes étaient déjà correctes; c'est une régression transitoire réelle, pas une modification gameplay.

Résoudre la colonne PNT circulaire à partir de la caméra logique C05E alignée à 8px, puis soustraire l'origine complète de chaque page en 16 bits. L'origine préparée E764 est un mot; le cache E778 est valide seulement s'il désigne un voisin à +/-16px (zéro invalide). Reconstituer le mot à partir du front et du delta signé. Les origines et noms étant alignés à 8px, chaque cellule est entièrement dedans ou dehors : n'écrire que les cellules avec 0<=X<256, avancer X et l'index de noms même si cellule rejetée. Préserver le décalage de Y, les validations de noms/attributs et les barrières wait_ce/erase_guard. Pas de nouvelle RAM persistante, R14 remis à zéro, IX et pile conservés. L'ancrage PNT est validé pour le producteur de plante observé (C05E de 1001 à 1007 sur les six événements; C037 diffère de 1 au premier événement hiddenfast). Ce n'est pas la preuve d'une transformation générale pour tous producteurs PNT. Les cas de ligne source qui franchirait une rangée PNT ne sont pas qualifiés. Aucun journal de mutations, aucune garantie de restauration après un retour arbitraire hors des pages résidentes.

## Tests exécutés

1. Fixture autonome plant_clip_fixture.asm/.tcl, test_plant_clip_fixture.py : linker le vrai worker à B500, RET stubs A406/A469 (pas de commande/overlay concurrent), tuiles synthétiques distinctes. Sur openMSX C-BIOS_MSX2, 190 cas, 24 903 680 octets de VRAM comparés intégralement à l'oracle des coordonnées monde fournies par le générateur. 58 intersections partielles gauche, 66 droite, 95 intersections vides (comptes par page), 508 tuiles écrites. Couverture des pages 2/3, voisin préparé/cache +/-16, sans voisin, franchissement low-byte, Y0/120/128/184. R14=0, IX=1234h, SP identique, aucune écriture hors région attendue. Premiers essais rejetés : HL position signé écrasé par H pendant R14 (corrigé par C), puis fixture page2 non mappée (corrigée par ENASLT). Les résultats finaux sont ceux du code corrigé et de la fixture corrigée.
2. Rejeu réel 1000 ticks, six événements et quatre origines 1032/1048/1080/1128, oracle issu des patterns SMS : hiddenfast 240/2176 incorrects -> 0/2176 après clipping; GNG13E corrigée 0/2304, les 640 pixels persistants conformes à chaque origine pour les trois ROM. Les trois traces 1 153 000 octets sont identiques au témoin (SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9).
3. Quatre replays de 800 ticks (GNG13E corrigée et hiddenfast corrigé, zones0/1), audit R18/pages/rebase/stripes exécuté : 158 pages exactes, 154 flips, aucun R18 CE=1, aucun saut >2px, quatre traces identiques au témoin. Cadence inchangée sur ces routes : GNG13E 56.636/54.836 ticks/s et 14.744/12.971 SAT/s; hiddenfast 57.202/56.937 et 13.746/10.974 SAT/s. Ce n'est pas une nouvelle optimisation FPS.
4. Rebuild complet du candidat GNG13E corrigé depuis les sources restaurées et les assets privés, identique bit à bit au patch du worker. verify.py PASS 112 IRQ/2s, 21 VBlanks supplémentaires/18s; spells.py PASS six poses, 31/31/61/55/94/181 mises à jour. Pas de test physique ni qualification exhaustive des niveaux et mutations.

## Livraison et reproduction

GNG13G candidat normal SCREEN5 ASCII8 1MiB SHA256 d97ed28d6a307391b08e69b10faa08cefaa4d846a8cf0fe8cfb84fe24fa007f8. Profil de GNG13E conservé : GNG_SCROLL_STRIPE=48, GNG_SCROLL_OVERLAP=1, GNG_SCROLL_ADAPT=6,16,48, GNG_PRESENT_CAP=6, GNG_FRAME_DEBT=12, GNG_BITMAP_RESIDENCY=1. GNG_SPRITE_CONVERTER et SMS/Arthur privés comme GNG13E. Prototype hiddenfast corrigé 03afcd8ed2e2eefb2b96337a9177aa6da8ad3cb685ef8c42ab3fb4c5e3822351; reste expérimental et non promu (SAT encore figée jusqu'à 433ms). Worker binaire SHA256 5d6698ef79f8ecf97f7d2429e03c9e9ebcfebfbdfb5517bc1f7ee32984426070.

Depuis racine, DevEnv activé, OPENMSX_USER_DATA et SDL_AUDIODRIVER comme précédemment :
```sh
D=games/GhoulsNGhosts/msx2
python3 "$D/tests/test_plant_clip_fixture.py" "$D/plant_rows.asm" "$W/fixture"
python3 "$D/tests/experiments/gng13f/make_plant_clip.py" "$HIDDENFAST" "$W/cliphidden.rom" "$D/plant_rows.asm"
# CANDIDATE = ROM normale reconstruite avec build.py
for name in original clip13e cliphidden; do
 case "$name" in
 original) cart="$HIDDENFAST";;
 clip13e) cart="$CANDIDATE";;
 cliphidden) cart="$W/cliphidden.rom";;
 esac
 ZONE=0 LOG="$W/$name" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$cart" -romtype ASCII8 -script "$D/tests/plant_rows_clip_route.tcl"
done
PYTHONPATH="$D/tests:$D:games/GhoulsNGhosts" python3 "$D/tests/audit_plant_clip.py" "$SMS" "$W" "$BASE13E_PLANT_TRACE"
```
Le script make_plant_clip vérifie les SHA du témoin et du worker; il sert aux expériences binaires, le candidat normal provient d'un build complet. Les dumps et ROM restent privés.

## Décision de suite

La mutation partielle ne bloque plus ces deux chemins sur la route testée. Conserver GNG13G comme successeur optionnel de GNG13E (même profil et cadence), GNG11B comme témoin historique. Ne pas promouvoir le renderer hiddenfast. Le prochain objectif architectural reste de séparer la résidence des sauvegardes des overlays de la génération affichée. Examiner un deuxième espace de sauvegarde hors du cache terrain, métadonnées immuables par transaction et politique d'échéance, sans déclarer une adresse libre sans inventaire. Même un deuxième espace de sauvegarde ne permet pas d'écrire le front pendant que HMMM le lit : il faut une barrière de fin de lecture, et distinguer le drainage des restaurations sur back. Qualifier les deux propriétaires, les mutations en cours de préparation et l'âge de la composition/SAT, puis mesurer la cadence. Aucun changement de main.
