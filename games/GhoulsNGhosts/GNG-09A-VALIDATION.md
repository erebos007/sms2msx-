# GNG09A — admission conservatrice des acteurs matériels (2026-12-17)

Candidat sur base 23c37f8117e0806f5c8fcdf130a61a0f68db0319, SCREEN5 ASCII8 1 MiB. Build GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5 GNG_SPRITE_CONVERTER, --arthur, mêmes entrées privées et profils que GNG08C. SHA256 53bb73c32298cd5f1c887ca322d121175d0a643bdfc488cfe45f63c18a8fd9d2. Build complet exécuté, identique octet par octet au prototype3 testé.

## Observation et stratégie

Le code hybride restaure les overlays avant certaines préparations HMMM. Les compteurs de publication et d'interruption permettent de détecter des passages où une publication contenait des overlays mais où leur compteur est remis à zéro. C'est un indicateur structurel, pas une preuve par pixels que chaque acteur a disparu. Ne pas réutiliser les deux premiers prototypes rejetés. La troisième variante ne choisit les sprites matériels pendant un scrolling en cours que si la liste entière tient selon une borne géométrique conservatrice : 32 slots, huit par ligne, paires de lignes (8 ou 9 paires par cellule), borne maximale du joueur sur toutes ses variantes, exclusion du HUD filtré. Vérification du préfixe joueur et de la pose; repli sur le peintre précédent en cas de refus. Regroupement lance non nécessaire au calcul de la borne. Pas de modification de la logique SMS. Risque résiduel aux clips, alias Y D8, changements de palette, interactions de priorités, autres zones, et coût CPU en forte charge : à qualifier.

Banque 33 logique: B000–B0FF réservé admission (184 octets), B100–B4FF table de 1024 octets calculée à partir des records joueur. Scratch FB00–FB7F réutilisé avant écriture SAT. La zone FB80–FBFF est laissée intacte. A400 painter 986/1024 avec stripes; A800 worker de scrolling reste inchangé. Le helper est spécifique au contrat GNG, pas une API commune.

## Preuves

Parcours 1000 ticks, zone 0, démarrage C049=90, injection des entrées au hook source (pas un parcours naturel complet). Les deux captures contiennent 241 publications. Témoin 1037 interruptions instrumentées, 505 avec dernière publication overlay>0, dont 325 avec compteur courant nul. Candidat 1035, 426, 258 respectivement. Nombre brut 325->258 (-20,6%); proportion conditionnelle 64,4%->60,6%. L'amélioration ne prouve pas une baisse égale du flicker visible. 46 publications en mode admission=1, dont 15 avec 46 cellules d'acteurs dans la plage auditée; positions et masques live conformes 46/46, pic géométrique huit slots sur ces publications, sans simulation d'occlusion ni comparaison de couleur RGB. Traces C049 et C300..C77F, 1 153 000 octets identiques (SHA256 78a1125c9d23ea259d529d033043c9e2b40c49c5917f6b40389d08c2a39622e9). Audit Python sur les traces réellement capturées PASS. Aucun nouveau rejeu long dans cette session puisque le build complet est identique au prototype testé. verify.py exécuté PASS 113 IRQ/2 s, 19 VBlanks supplémentaires/18 s; spells.py exécuté PASS six sorts 31/31/61/55/94/181 updates. Aucun test physique ni validation visuelle propriétaire.

## Reproduction

DevEnv actif, OPENMSX_USER_DATA, SDL_AUDIODRIVER=dummy, ZONE=0, LOG=chemin/prefix ; xvfb-run -a openmsx -machine C-BIOS_MSX2 -cart ROM -romtype ASCII8 -script games/GhoulsNGhosts/msx2/tests/actor_admission_route.tcl. Exécuter pour GNG08C et candidat, puis python3 games/GhoulsNGhosts/msx2/tests/test_actor_admission.py prefix-base prefix-candidat. Les traces restent privées.

## Suite

Isoler les plantes et le squelette individuellement, avec ROM SMS de référence et traces par acteur; distinguer absence des cellules, disparition temporaire overlay, rejet SAT, priorité, et éventuelle divergence d'état. La mitigation ne constitue pas un correctif spécifique démontré de ces deux ennemis. Capitaliser la politique générique de choix bitmap/SAT, preuves et limites, sans promouvoir le helper GNG. Le scrolling horizontal R18/CE reste GNG10/11.
