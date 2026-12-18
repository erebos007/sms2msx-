# GNG13E — chemin rapide de résidence dans le vrai renderer (2026-12-17)

Parent d35f7814e24b993fadb340675734c616c9c7c0a0. Référence jouable GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Candidat optionnel GNG13E SCREEN5 ASCII8 1 MiB SHA256 c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463. DevEnv-v1.1, openMSX22.0, z88dk-z80asm; SMS v1.2 SHA256 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb. Aucune Action. Le build normal GNG11B est reconstruit bit à bit avec les nouvelles options désactivées. Le candidat est construit intégralement depuis les sources, identique au prototype. Ce lot est une intégration runtime partielle, pas la refonte transactionnelle complète du peintre avec acteurs bitmap.

## 1. Contrat du chemin rapide

GNG13C/D montrent que les images dont le bitmap est identique à la précédente sont fréquentes dans le second couloir. L'inspection du corpus donne 87/169 bitmap identiques à la précédente (même origine/HUD/acteurs), aucune paire identique avec des overlays d'acteurs non vides. Ne pas introduire prématurément un cache général de descripteurs pour ces acteurs.

Option GNG_BITMAP_RESIDENCY=1 : trampoline A4B6 vers helper A900 (231 octets, bank33). Le helper utilise la propriété existante du bitmap : used=0, atlas chargé, HUD live, owner=front. Préflight de la liste SMS C200 limitée à 192 octets, terminateur D0, aucun candidat au peintre bitmap dans les bornes de Y et ID du peintre existant; tous les HUD reconnus doivent correspondre à leurs IDs résidents. Au plus six cellules HUD à retirer. Ne pas modifier C200 avant validation complète. Puis compacter les runs contigus via LDIR, préserver l'ordre de la liste, écrire D0, restaurer IX et SP. 8 octets locaux sur pile + sauvegarde IX et pushes temporaires. Pas de nouvelle RAM persistante. Fallback A469 puis A4B9 en cas de miss, source intacte. Aucune commande VDP ni écriture de registre sur hit (variante retenue), pas d'attente CE dans le peintre sur hit; la construction/transmission normale de SAT suit, comme dans le moteur existant. Ne pas assimiler cette absence d'attente à une nouvelle transaction bitmap atomique. Build vérifie les adresses, les octets du trampoline et les bornes de taille des workers/painter, réserve A900..A9FF si option activée. Garde R18 inchangée. Paramètre GNG_FRAME_DEBT=1..16 (défaut 6) contrôle la resynchronisation du compteur existant. Profil candidat cap6/debt12. Pas de changement de la logique SMS.

## 2. Essais de runtime sur deux routes réelles

800 ticks zone0 (sauts/inversions), 800 zone1 (tirs). Temps émulé, ticks/s depuis les timestamps de 1984, SAT/s depuis les publications EC28, pas FPS vidéo. Min 1s sur fenêtres complètes commençant à un tick. Les traces de 922400 octets par zone sont identiques au témoin. Les 79 pages et R18/CE sont vérifiés pour chaque variante. 11 prototypes, 22 routes, plus 2 routes instrumentées du candidat final. Premier chemin rapide à double scan, puis compactage à runs LDIR, variantes busy-only et cap/dette. Source et script de reconstruction des prototypes rejetés dans l'archive privée, pas d'intégration de leurs ROM.

| Variante | Zone0 ticks/s / SAT/s / erreur cam max | Zone1 ticks/s / SAT/s / erreur cam max |
|---|---|---|
| GNG11B | 55.598 / 15.726 / 11 | 53.236 / 11.793 / 6 |
| resident | 55.210 / 15.133 / 10 | 53.319 / 13.013 / 6 |
| busy | 55.473 / 14.233 / 16 | 53.136 / 12.170 / 6 |
| compact | 55.218 / 15.757 / 11 | 53.191 / 13.914 / 6 |
| compactbusy | 55.537 / 14.944 / 15 | 53.145 / 12.704 / 6 |
| compact cap6/debt6 | 56.513 / 15.065 / 18 | 54.475 / 13.499 / 6 |
| compact cap6/debt12 | 56.636 / 14.744 / 14 | 54.836 / 12.971 / 6 |
| compact cap5/debt12 | 55.974 / 14.081 / 14 | 53.848 / 13.681 / 6 |
| compact cap6/debt16 | 57.233 / 14.398 / 18 | 55.598 / 11.899 / 6 |
| service | 55.084 / 15.167 / 24 | 52.158 / 11.554 / 11 |
| service16 | 54.747 / 15.143 / 22 | 52.158 / 11.554 / 11 |
| service-skip | 55.253 / 14.937 / 22 | 52.192 / 11.039 / 11 |

Le second essai runtime (service.asm/service_stub.asm) soumet une bande HMMM de préparation du terrain au retour de 06A0 dans pacing, sous DI, sans publier R18 et uniquement lorsque CE=0, used=0, part et pages conformes, cached=0. 938 soumissions supplémentaires inspectées, toutes CE=0. Mais dégradation de cadence et retard caméra (jusqu'à 24px) : cette politique met le VDP en charge pendant des fenêtres qui devraient servir la publication. Rejet. Le découplage temporel de la composition réellement nécessaire et de la simulation reste le chantier architectural.

## 3. Candidat sélectionné et qualification

Choix provisoire compact cap6/debt12 pour rapprocher les ticks/s du SMS tout en augmentant la cadence graphique du second couloir; aucun optimum global. Par rapport à GNG11B :

| Indicateur | Zone0 base -> candidat | Zone1 base -> candidat |
|---|---|---|
| Ticks/s | 55.598 -> 56.636 | 53.236 -> 54.836 |
| Min ticks sur 1s | 46 -> 48 | 40 -> 41 |
| SAT/s | 15.726 -> 14.744 | 11.793 -> 12.971 |
| Intervalle SAT max ms | 148.069 -> 154.153 | 157.249 -> 177.462 |
| Erreur caméra moy/max px | 3.27/11 -> 3.94/14 | 1.05/6 -> 1.09/6 |
| Sauts >2px | 0 -> 0 | 0 -> 0 |
| Pages conformes | 54/54 -> 54/54 | 25/25 -> 25/25 |

Audit test_bitmap_residency.py exécuté PASS : 241 hits conformes à l'oracle indépendant (111 zone0, 130 zone1), 108 sous CE=1, 1426 cellules HUD retirées, 6562 octets de listes valides comparés; SP et IX conservés, liste intacte avant compactage. 77 rebases SAT et 896 slots vérifiés, 2 wraps X en zone0 (le clipping n'est pas résolu), 796 descripteurs de préparation adaptative, 1420 écritures R18 CE=0. 1 844 800 octets de simulation identiques aux deux traces GNG11B. Rejeu plant_rows_origin_route : 6 événements, 2304/2304 pixels conformes, 640/640 pour chacune des quatre origines 1032/1048/1080/1128; trace 1153000 octets identique au témoin. verify.py PASS 112 IRQ/2s, 21 VBlanks supplémentaires/18s (identique témoin); spells.py PASS six sorts 31/31/61/55/94/181 mises à jour. Pas de test physique, RGB vidéo continu, benchmark audio exhaustif, ni toutes armes/niveaux. Le gain de simulation est modeste (+1.9%/+3.0%) et le profil cap/dette contribue au résultat. Le compactage seul ne rétablit pas la cadence SMS. Ne pas présenter ces chiffres comme FPS ni comme preuve que le renderer asynchrone complet est intégré.

## 4. Reproduction

DevEnv activé, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, mêmes ressources privées que GNG11B. Depuis racine :
```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_SCROLL_ADAPT=6,16,48
export GNG_PRESENT_CAP=6 GNG_FRAME_DEBT=12 GNG_BITMAP_RESIDENCY=1
python3 games/GhoulsNGhosts/msx2/build.py "$SMS" --arthur "$ARTHUR_ZIP"
D=games/GhoulsNGhosts/msx2/tests
for z in 0 1; do
 ZONE=$z LOG="$BASE_DIR/base-$z" AUDIT=0 ADJUST_OK=0xff09 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$BASE" -romtype ASCII8 -script "$D/cache_route.tcl"
 ZONE=$z LOG="$EVIDENCE/qual-$z" AUDIT=0 ADJUST_OK=0xff09 HIT=0xa9a1 xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$CANDIDATE" -romtype ASCII8 -script "$D/residency_route.tcl"
done
python3 "$D/test_bitmap_residency.py" "$BASE" "$CANDIDATE" "$BASE_DIR" "$EVIDENCE"
```
GNG_SPRITE_CONVERTER doit pointer sur le convertisseur propriétaire. Le test utilise les adresses des maps de ce candidat, vérifier si le code est déplacé. Pour obtenir GNG11B bit-identique, cap5, unset GNG_FRAME_DEBT GNG_BITMAP_RESIDENCY. Les traces, ROM et actifs privés restent hors Git. Conserver GNG11B comme témoin; GNG13E livré comme candidat optionnel à tester. Pas de promotion runtime dans main. Prochaine priorité : migrer la production des commandes du peintre pour les miss (instantané de la liste, région de sauvegarde et génération SAT stables, frontière de service et budget réel), avec tests de concurrence IRQ et mutation, au lieu de multiplier les réglages de priorité. La preuve GNG13E est limitée au chemin sans travail bitmap; ne pas relancer des variantes qui soumettent des HMMM hors IRQ sans arbitrage d'échéance.
