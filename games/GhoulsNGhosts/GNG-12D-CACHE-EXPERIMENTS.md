# GNG12D — expérimentation du cache de résidence (2026-12-17)

Parent ae886e2644cfa08f778f32527f7ed2129f7f7f9e. Témoin GNG11B SHA256 9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff. Aucun changement de ROM ni de runtime retenu. DevEnv-v1.1, openMSX22.0 et z88dk-z80asm. Aucune Action.

## Prototypes et contraintes

La mesure GNG12BC montre 19552/38064 octets redondants pour les cellules live, pas pour l'ensemble du renderer. Quatre ROM expérimentales ont été assemblées et rejouées sur les deux routes de 800 ticks; elles ne constituent pas des candidats release.

- cache : 16 tags de résidence à E71B..E72A, validité E72B, source paire encodée par ID+1, 0 invalide. Emplacements SAT 0..15 seulement. Invalidation globale sur chargement d'actif vidéo, dynamic et retour legacy; préfixe joueur invalidé à chaque présentation. ID30 non caché car la lance fusionnée remplace ensuite la moitié droite. Worker expérimental dans la moitié haute de la banque 16K 32 (A000), sélection de banque ASCII8 65 depuis le trampoline 85AB; invalidations en fin du code RAM EEEC..EEFD. Les emplacements expérimentaux ont été choisis après inspection de la map et des références adapter, mais ne sont pas déclarés libres pour tous les modes sans audit exhaustif.
- fast : même cache, mapper haut sélectionné une fois après traitement du joueur, y compris chemin sans joueur; invalidation du préfixe uniquement à l'upload du joueur, les poses déjà résidentes conservant leurs slots.
- pair : fast plus entrée spécialisée A140 qui évite d'écrire 16 octets nuls dans la moitié droite avant qu'elle soit entièrement remplacée par merge_lance. Tag correspondant invalidé.
- narrow : fast, cache réservé aux ID28 et >=120; invalidation globale sur transferts non packés et chargement d'actif, non sur la voie packée du joueur. Sur les deux parcours, 154 transferts packés observés, C136=4000h, C13A max 512/384 octets, donc les plages de motifs et encres réellement écrites ne recouvrent pas les cellules retenues. Hypothèse expérimentale liée aux plages; pas de garde runtime générale sur les tailles inhabituelles, ni preuve exhaustive des autres propriétaires d'écriture. Ne pas promouvoir cette variante.

Les quatre prototypes sont reconstruits à l'identique par build_prototypes.py (archive de qualification), qui vérifie SHA256 du témoin, octets d'origine aux patches, tailles des helpers, SHA256 des résultats. Les sources asm et les deux scripts Tcl sont conservés dans l'archive privée, aucun binaire du jeu ajouté au dépôt.

## Mesures

Même protocole que GNG12BC : C049/C306/C05E/C300/C031 identiques pour chaque tick, temps machine_info time, publication SAT à EC28. Un minimum sur une seconde est calculé dans les fenêtres complètes commençant aux ticks observés. Oracle debug au hit : comparer source VRAM 3800+8*(A&FE), 16 octets, plus 16 zéros, avec les 32 octets de destination; comparer les 16 encres EF00+8*(A&FE), masquées 0F, avec les 16 couleurs du slot. Le contrôle n'est pas exécuté par le Z80. Les résultats d'égalité ne portent que sur les hits observés, pas sur tout le rendu ni la simulation RAM entière.

| Variante | Zone0 ticks/s min1s SAT/s | Zone1 ticks/s min1s SAT/s | Hits valides 0/1 |
|---|---|---|---|
| base | 55.598 / 46 / 15.726 | 53.236 / 40 / 11.793 | — |
| cache | 55.162 / 46 / 16.362 | 53.072 / 41 / 12.421 | 77/111 |
| fast | 55.608 / 46 / 16.286 | 52.914 / 40 / 11.722 | 94/114 |
| pair | 55.608 / 46 / 16.286 | 52.319 / 38 / 11.918 | 94/92 |
| narrow | 55.441 / 46 / 16.029 | 52.911 / 40 / 11.920 | 114/213 |

Audit effectivement exécuté : 8 routes, 6400 ticks, 909/909 réutilisations contrôlées conformes, 154 transferts packés conformes à l'hypothèse des plages. SAT moyenne zone1 6.161 ms témoin, 6.108 cache, 5.833 fast, 6.200 pair, 5.525 narrow. Paint moyen zone1 8.886 ms témoin, 9.069 narrow. Le gain local du cache narrow (~0.636 ms par publication SAT, non par tick logique) ne se traduit pas par une amélioration de la cadence de simulation. Le cache conservateur augmente les publications SAT dans les deux zones mais coûte des ticks/s moyens; il ne satisfait donc pas le critère prioritaire du propriétaire. La cadence source cible reste non atteinte en zone chargée. Ne pas attribuer avec certitude le recul à un seul facteur : le coût du cache et la phase relative du scheduler VDP peuvent interagir. Aucune validation physique, six sorts, autres armes, transitions de zone ou pause/reprise n'a été exécutée pour ces prototypes rejetés.

SHA256 des prototypes :
- cache f6c94d1ba7b2079c28a0bc29663ca36fc6035275eb70e2c3aa0db87fced336ce
- fast 7837549f0548f51ea722482cad94251a956d735d2acfa8fa6ef8aa5657dfa17f
- pair 04dbd552dc1ff8c7ffa9104e9df9298c3a236fcb5b136cae79211918cf944f45
- narrow 96d100ee707a835dc9c5964ebea8d511053809d49dc4d22827a6dc01d3302efd

## Reproduction et décision

Archive GNG12D-qualification : sources expérimentales, build_prototypes.py, route.tcl, narrow_route.tcl, captures témoins/prototypes, audit_cache.py, audit.log, SHA256SUMS. Exécuter avec DevEnv activé :
```sh
python3 build_prototypes.py "$GNG11B"
for name in cache fast pair narrow; do
 script=route.tcl
 [ "$name" != narrow ] || script=narrow_route.tcl
 for z in 0 1; do
  ZONE=$z LOG="$PWD/$name-$z" xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart "$PWD/$name.rom" -romtype ASCII8 -script "$script"
 done
done
python3 audit_cache.py . baseline
```
OPENMSX_USER_DATA et SDL_AUDIODRIVER comme GNG12BC. Les adresses de hooks sont propres au témoin et aux helpers expérimentaux.

Conserver GNG11B. Aucun prototype intégré dans le build ni dans main. En particulier, ne pas généraliser un cache dont les propriétaires et invalidations n'ont pas tous été qualifiés. Prochain chantier recommandé : réduire les attentes CE (5.139 ms par publication paint en moyenne en zone1), en étudiant un pipeline où préparation logique et commandes VDP coopèrent sans bloquer la simulation, et mesurer la distribution temporelle réelle des commandes et publications. Les résultats GNG12D évitent de surestimer le bénéfice global d'un pourcentage de transferts redondants mesuré sur une seule routine. Les patches de clipping identifiés en GNG11B restent ouverts.
