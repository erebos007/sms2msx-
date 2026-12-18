"""Annotations vérifiées par lecture, essai contrôlé ou trace. Offsets physiques."""
import struct
from graphics import discover

symbols={
0xc010:'TEMP_10',0xc012:'TEMP_12',0xc014:'TEMP_14',0xc016:'TEMP_16',0xc018:'TEMP_18',
0xc031:'MODE_BOUCLE',0xc035:'VDP_R1',0xc037:'SCROLL_X',0xc03b:'SCROLL_Y',0xc03c:'DRAPEAUX_JEU',0xc03f:'FORME',0xc041:'EQUIPEMENT',0xc042:'INDICE_42',0xc043:'INDICE_PROTECTION',0xc045:'CHOIX_45',0xc047:'CACHE_45',0xc04c:'RESERVE',0xc04d:'RESERVE_INIT',0xc04f:'TEMPORISATION',0xc055:'COMMANDES',0xc056:'APPUIS',0xc058:'CONTACT_X',0xc05a:'CONTACT_Y',0xc05e:'ORIGINE_X',0xc061:'ORIGINE_Y',0xc06b:'ZONE',0xc06c:'BANQUE_CARTE',0xc110:'CAMERA_X',0xc113:'CAMERA_Y',0xc121:'BASE_META',0xc123:'BASE_TERRAIN',0xc129:'J1',0xc12a:'J1_AVANT',0xc12b:'J1_APPUIS',0xc12c:'J2',0xc12d:'J2_AVANT',0xc12e:'J2_APPUIS',0xc12f:'MANETTES',0xc130:'FRONTS',0xc13c:'ATTENTE',0xc13d:'BANQUE',0xc13f:'PAUSE',0xc141:'TRAMES',0xc143:'COPIE_SPRITES',0xc200:'SPRITES',0xc2c0:'PALETTE',0xc300:'ETAT_JOUEUR',0xc301:'FLAGS_JOUEUR',0xc302:'FLAGS2_JOUEUR',0xc306:'X',0xc309:'Y',0xc312:'ANIMATION',0xc318:'PROFIL',0xcca0:'PAIRE',0xcca1:'NB_BLOCS',0xcca3:'PTR_MODES',0xcca5:'PTR_CHARGE',0xccab:'SORTIE_RAM',0xcd5e:'DESTINATION',0xcdc0:'BLOC',0xd500:'METATUILES',0xdd00:'TERRAIN',0xde03:'AUDIO_CMD',0xde04:'AUDIO_DEMANDE',0xde08:'AUDIO_PAUSE',0xde09:'FONDU',0xde0a:'COMPTEUR_FONDU',0xde0b:'PERIODE_FONDU',0xde12:'AUDIO_PHASE'}
symbols.update({0xc040:'VARIANTE',0xc046:'PARAM_46',0xc14f:'DELAI_8',0xc150:'DELAI_MODE',0xcd00:'LIGNE_IRQ',0xcd01:'SCROLL_LIGNE',0xc30d:'VITESSE_Y',0xc31c:'ACCELERATION_Y',0xc31e:'SOUS_ETAT',0xc310:'PARAM_JOUEUR_10',0xc119:'LIMITE_0',0xc11b:'LIMITE_1',0xc11d:'LIMITE_2',0xc11f:'LIMITE_3',0xde01:'TEMPO_RESTANT',0xde02:'TEMPO',0xde0f:'PRIORITE',0xde16:'ATTENUATION',0xccba:'BANQUE_MOTIFS',0xccbc:'PTR_MOTIFS'})
def symbol(addr):return 'R_'+symbols.get(addr,f'{addr:04X}')

def extend(r,notes,names):
    data=set()
    def reserve(o,n):
        data.update(range(o,o+n))
    def entry(o,name,body):
        names[o]=name
        notes[o]=body
    import csv
    from collections import defaultdict
    from pathlib import Path
    targets=defaultdict(set)
    with Path(__file__).with_name('mesures').joinpath('dispatch.csv').open() as f:
        for row in csv.DictReader(f):
            a=int(row['table_ROM'],16)+2*int(row['indice'])
            t=int(row['cible_PC'],16)
            assert struct.unpack_from('<H',r,a)[0]==t
            reserve(a,2)
            targets[a].add((int(row['indice']),t))
    for a,dests in targets.items():
        notes[a]='Saut observé via 091A. '+', '.join(f'indice {i} → PC {t:04X}' for i,t in sorted(dests))
    for k in range(6):
        notes[0xce7+2*k]=f'Équipement {k}. Motifs en 07:{struct.unpack_from("<H",r,0xce7+2*k)[0]:04X}.'
        notes[0x2caa+6*k]=f'Équipement {k}. Types par variante. Valeur de contact = {r[0x2ca4+k]}.'
    for k in range(61):
        b,t=struct.unpack_from('<BH',r,0xedb+3*k)
        notes[0xedb+3*k]=f'Ressource {k:02X} → {b:02X}:{t:04X}.'
    reserve(0xce7,12)
    reserve(0x2ca4,42)
    reserve(0x2bb5,12)
    for o,end,items in discover(r):
        reserve(o,end-o)
        notes[o]=f'Bloc {o:05X}, {len(items)} unités de 32 octets. Indices bruts dans tiles/{o:05X}.png.'
    for off,n in [(0x100,256),(0x24e,27),(0x27a,20),(0xbec,44),(0xd70,176),(0xedb,183),(0x19e9,20),(0x1c5e,40),(0x2f2c,8),(0x4593,352),(0x46fc,44),(0x482b,22),(0x8434,10),(0x8717,64),(0x8af5,0xb642-0x8af5)]:
        reserve(off,n)
    for i in range(22):
        addr=struct.unpack_from('<H',r,0x4593+i*2)[0]
        x,y,b,u,v,p,c,t=struct.unpack_from('<HHBHHHBH',r,addr)
        notes[addr]=f'Zone {i}. Départ ({x},{y}), banque {b:02X}, métatuiles {u:04X}, terrain {v:04X}, palette {p:04X}, motifs {c:02X}:{t:04X}.'
        target=struct.unpack_from('<H',r,0xbec+i*2)[0]
        if target>=32768:
            entry(0x38000+target-32768,f'INIT_ZONE_{i}',f'Entrée spéciale de la zone {i} par 0BD9, banque 0E.')
    for i in range(63):
        start=struct.unpack_from('<H',r,0x8b09+i*2)[0]
        notes[start]=f'Commande {129+i:02X}, {r[start]} fiche(s) de neuf octets avant le flux sonore.'
    for i in range(32):
        dest=struct.unpack_from('<H',r,0x8717+2*i)[0]
        notes[0x8717+2*i]=f'Commande {224+i:02X} → 02:{dest:04X}.'
        if dest<0x8969:names.setdefault(dest,f'OP_AUDIO_{224+i:02X}')
    for i in range(10):
        target=struct.unpack_from('<H',r,0x19e9+2*i)[0]
        notes[0x19e9+2*i]=f'État joueur {i} → {target:04X}.'
        names[target]=f'JOUEUR_{i}'
    for line in ROUTINES.strip().splitlines():
        off,key,desc=line.split(' ',2)
        entry(int(off,16),key,desc)
    return data

ROUTINES="""
07DF DECOMPRESSER HL est le début du bloc. A nul écrit au VDP, A non nul en RAM. Lire N et le décalage des contrôles à +2 et +4.
080E LIRE_MODE Choisir pour chaque unité entre zéro, copie brute, masque et masque suivi de XOR.
0849 MODE_BRUT Copier exactement 32 octets et avancer le pointeur de charge.
085B MODE_MASQUE Lire 32 bits de présence, poids faible en premier. Un zéro ne consomme aucun octet supplémentaire.
088C MODE_XOR Dans chaque demi-bloc de 16 octets, cumuler le XOR par pas de deux pour restituer les octets 2 à 15.
08BD CHAMP_MODE Quatre paires de bits par octet. Passer au contrôle suivant après la quatrième.
08F4 SORTIE_BLOC Transférer CDC0–CDDF au port BE ou à l’adresse de CD5E.
0BD9 INIT_SPECIALE Sélectionner la banque 0E et indexer la table 0BEC avec la zone.
0CCD MOTIFS_EQUIPEMENT C041 sélectionne un pointeur en 0CE7, dans la banque 07. Écriture à VRAM 0380.
0CF3 MOTIFS_ZONE Première liste de motifs de la zone. La table 0D70 donne commande VDP et pointeur.
0D0A MOTIFS_ZONE_B Deuxième liste à partir de 0DC8. La zone 13 applique aussi des corrections conditionnelles.
0D37 CHARGER_LISTE Préserver la banque et parcourir les identifiants jusqu’à FF.
0D4B CHARGER_BLOC Chaque entrée de 0EDB contient une banque et une adresse 16 bits.
11B7 INTEGRER_X Ajouter la vitesse signée à la fraction +05 et au mot X en +06.
11DA INTEGRER_Y Ajouter la vitesse verticale signée sur 16 bits à la position sur 24 bits, fraction en +08.
1594 RESERVE_INITIALE C043 indexe 2, 3, 4, 5 en 15A3. La réserve initiale est ensuite copiée en C04C.
15AB TABLE_42 C042 indexe 1, 2, 3, 4. Le dernier cas dépend aussi de C046.
15DB CONTACT_HOSTILE Sous conditions, décrémenter C04C. Une réserve épuisée change la forme en C03F.
19DE ETAT_PERSONNAGE Les quatre bits faibles du champ zéro sélectionnent un pointeur en 19E9.
1AE1 JOUEUR_SOL Tester la présence et les valeurs de terrain FC et FE, puis traiter mouvement et actions.
1BAB JOUEUR_AIR Traiter le mouvement vertical. Revenir à l’état zéro si le bit 4 de +01 est effacé.
1B6D SAUT Tester le front du bouton 2 hors saut. Poser les bits 3 et 4, demander le son 95 et charger le profil 4.
1C01 APPUI_SOL Si le bit 0 du terrain manque sous les pieds, avancer Y de un puis sonder de nouveau.
1C43 PROFIL_VERTICAL A est un décalage dans 1C5E. Charger la vitesse en +0D et son incrément en +1C.
1C86 ACCELERER Additionner deux mots. Le profil de saut commence à FC00 avec un incrément de 0038.
1C9A MOUVEMENT_VERTICAL Vérifier le sens de déplacement et le contact avant intégration.
1D2F BORNER_VITESSE Ajouter l’accélération et limiter la vitesse à l’intervalle signé FC00–0400 avant 11DA.
207D ACCROUPIR Si autorisé, la direction bas (masque 02) active le bit 2 du champ +01.
2967 CHOIX_IMAGE L’animation +12 indexe 396A pour le profil et 3998 pour les images. Reporter le bit d’orientation dans le bit 7 de +16.
2B01 ACTION Si le délai et la forme le permettent, le front du bouton 1 lance une animation de cinq mises à jour.
2B79 ANIMER_ACTION Décompter +15. Au premier seuil appeler 2BA7, puis attendre 14 mises à jour.
2BA7 ACTION_EQUIPEMENT Positionner le bit 3 de C342 puis sélectionner la routine d’équipement via C041.
2CD4 POSITION_ACTION Lire les décalages de 2D5A selon C040 et inverser X si le bit 6 du champ +02 est actif.
2D1F VITESSE_ACTION Lire les deux composantes à 2D72 ou 2E02 selon C03F, avec un pas de 24 octets par équipement.
2BE9 CREER_ACTION Demander le son 97. Choisir le type dans 2CAA à l’indice 6 × C041 + C040.
2E92 CHERCHER_QUATRE Chercher une fiche libre parmi les quatre adresses de 2F2C.
2E97 CHERCHER_LIBRE B limite les essais. Retour Z et DE sur une fiche disponible, retenue si toutes sont occupées.
4414 CHARGER_ZONE Réinitialiser les substitutions puis lire la fiche de 14 octets via 4593.
4455 CHARGER_META Décompresser 2048 octets vers D500 et 256 octets vers DD00. Copier la palette puis charger les motifs.
481C MUSIQUE_ZONE Envoyer l’identifiant de 482B indexé par C06B dans DE04.
4916 LIMITES_CAMERA Indexer une grille avec le centre de la caméra, puis copier quatre mots de 4AFA en C119–C120.
804F PARCOURIR_VOIX Tester sept fiches espacées de 30h, de DE40 à DF60. DED0 utilise le traitement distinct 8671.
809D CADENCE Décompter DE01. À échéance recharger DE02 et incrémenter les compteurs des quatre premières fiches.
80B6 PRIORITES Examiner DE04, DE05, DE06. Comparer les priorités via 8AA1 et effacer chaque demande après lecture.
80E7 FONDU_AUDIO Décompter DE0A, recharger depuis DE0B puis réduire DE09. À zéro réinitialiser le pilote.
811E COMMANDES_AUDIO Classer DE03 selon les seuils 95, C0 et D5. Les flux musicaux et les effets ont des tables séparées.
816C MUSIQUE Identifiants 81 à 94. Charger la cadence en 8AF5 puis le pointeur en 8B09.
8199 EFFET Identifiants 95 à BF. Lire le pointeur via 8B31 et choisir la fiche selon le canal.
81E7 INIT_VOIX Copier les neuf octets du descripteur dans la fiche IX. Initialiser le compteur et avancer de 48 octets.
8379 EVENEMENT Lire le curseur en IX+03. Les octets E0 et suivants sont des commandes. Le bit 3 sélectionne un traitement distinct.
83BD DUREE Multiplier la durée par +02 puis sauvegarder compteur, durée et curseur.
8455 MULTIPLIER_DUREE Addition répétée sur huit bits avec le multiplicateur en IX+02.
84E9 AVANCER_VOIX Décompter +0A. À zéro, interpréter l’événement suivant puis mettre à jour le canal.
86FF DISPATCH_AUDIO Soustraire E0 et lire un pointeur en 8717. 8713 reprend la lecture après le paramètre.
8757 VOLUME_RELATIF Ajouter A au champ +08 modulo 16 sauf pendant un fondu.
8779 ECHELLE_TEMPS Écrire le multiplicateur de durée en +02.
87DE SAUT_AUDIO Charger le pointeur cible moins un pour compenser le INC DE en 8713.
8840 APPEL_AUDIO Empiler la position dans la fiche de voix via +09 et sauter à l’adresse fournie.
885A RETOUR_AUDIO Restaurer le curseur DE et remonter de deux octets dans la pile locale.
0D390 ENTITE_0D Sélectionner un des huit pointeurs de 939B avec les trois bits faibles du champ +01.
0D3AB POSITION_0D Prendre X de caméra, ajouter éventuellement 256. Aligner Y sur 16 après ajout de 32.
0D67C ENTITE_0E Table 9687, quatre phases connues. Comparer X joueur et X objet en 96CE.
0D6CE SEUIL_0E Passer à la phase suivante si le joueur est à droite d’au moins 32 unités.
0D6F0 CONTACT_0E Tester le joueur puis la hauteur et le terrain. Le contact appelle 15DB.
0E7A0 GROUPE_40 Initialiser huit fiches de C580 à C740 par pas de 40h. A951 fournit Y, X, vitesse et deux paramètres.
0E822 CONTACT_40 Après contact, soustraire la valeur de l’autre fiche. À zéro, changer de phase et charger le délai 8.
0E9B4 ENTITE_41 Six entrées en A9BF. L’initialisation peut supprimer la fiche selon la zone et la hauteur.
0EC1F ENTITE_42 Annuler la vitesse horizontale et régler la vitesse verticale à 0300.
38058 ZONE_02_OBJET Initialiser le type 51 dans C640 à X=0FC0 et Y=0BF0.
38187 BOSS_02 Décrémenter la réserve de la fiche. Si elle atteint zéro, incrémenter la phase.
38734 BOSS_05 Tester successivement le joueur et les fiches de contact. Une réserve nulle incrémente la phase.
3935D ATTENTE_GROUPE Attendre que C500, C540 et C580 soient inactifs avant de demander le son AB.
39D10 BOSS_14 Déduire la valeur du contact. Si la réserve est épuisée, passer en phase 4.
3A8D5 BOSS_15 Type 3A. Cinq pointeurs en A8E0 indexés par le champ +01 masqué.
3A90F CONTACT_3A En cas de réserve épuisée, avancer la phase et effacer 32 octets à partir de CC00.
3AB99 ENTITE_3B Trois phases en ABA4. Le champ +2B indexe des fiches de cinq octets en ABD5.
"""
