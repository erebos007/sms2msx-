"""Génération initiale des sources. Utiliser un dossier vierge."""
from pathlib import Path
import sys,re
from collections import deque,Counter
from skoolkit.traceutils import disassemble
from skoolkit.z80 import Assembler
r=Path(sys.argv[1]).read_bytes()
assert len(r)==262144
dest=Path(sys.argv[2])
dest.mkdir(exist_ok=False)
asm=Assembler()
trace={int(row.split()[0],16) for row in Path(__file__).with_name("trace.txt").read_text().splitlines()}
from engine import extend,symbol
forced={int(line,16) for line in Path(__file__).with_name('mesures').joinpath('forced.txt').read_text().splitlines()}
notes={
0xc2:"C conserve le masque combiné précédent. B reçoit le OU des deux manettes.",
0xd2:"Front montant = (ancien XOR courant) AND courant. Un appui maintenu ne se répète pas.",
0xd7:"Isoler les nouvelles pressions du joueur 1 avant de remplacer son état précédent.",
0xe7:"Même opération pour le joueur 2.",
0x2e8:"Positionner le VDP en écriture à 0000 puis effacer les 16 Kio de VRAM.",
0x385:"R8 reçoit l’opposé de C037 pour le défilement horizontal.",
0x390:"R9 reçoit directement C03B pour le défilement vertical.",
0x399:"Échantillonner les entrées avant de libérer la boucle de synchronisation.",
0x3b0:"Transfert conditionnel des sprites, puis envoi de la palette.",
0x3c8:"Restaurer le mapper avant de dépiler les registres de la tâche interrompue.",
0x9af:"Si RST 10 a posé C143, utiliser la copie accélérée des sprites en 01:7F50.",
0x9c1:"Envoyer les 64 ordonnées en VRAM 3F00, avec un pas de trois octets.",
0x9d2:"VRAM 3F80. Envoyer 64 couples X et numéro de motif. Sauter le Y suivant.",
0x9fb:"Déplacer les bits 6 et 7 de DC vers les bits 0 et 1 de la manette 2.",
0xa05:"Compléter les bits 2 à 5 de la manette 2 avec les quatre bits bas de DD.",
0xaf7:"Boucle principale. Si C142 et CD5D sont non nuls, passer à la transition 5.",
0xb08:"Le bit de signe de C13F commande le traitement de pause en 01:6F66.",
0xb23:"Les deux bits faibles de C031 indexent les pointeurs en 0B2E via 091A.",
0xb34:"Décompter C150 tous les huit passages. À zéro, remettre C031 à zéro.",
0xb60:"Demander la copie des sprites à la prochaine interruption verticale.",
0x1aad:"Décrémenter IX+0F. À expiration, réinitialiser plusieurs variables puis demander l’état 5.",
0x7f50:"Copie des Y par groupes de quatre. OUTI décrémente B, INC L saute X et le motif.",
0x7f6a:"Copie des couples X et motif par groupes de quatre sprites en VRAM 3F80.",
0x277dd:"Si C05C vaut 0D, bifurquer vers l’état 1. Sinon, afficher READY via l’état 2.",
0x279a7:"Démarrage de la démonstration par passage direct à l’état 3.",

0x100:"Table de retournement horizontal. Les huit bits sont lus en ordre inverse.",
0xb2e:"Trois pointeurs vers 0B74, 0BBA et 0B34.",
0xb74:"Passage en banque 0F puis appel de BCA4.",
0x924:"Envoyer la palette de C2C0 à la CRAM du VDP à partir de la couleur 0.",
0x9f5:"Isoler les six boutons et directions du premier port.",
0x3a9:"Le bit 4 actif à zéro provoque une réinitialisation.",
0x3a5:"Incrémenter le compteur de trames modulo 256.",

0:"RESET. Masquer les interruptions avant de préparer la pile.",
8:"RST 08. Commande VDP sur 16 bits, octet faible E puis D.",
16:"RST 10. Lever le drapeau C143, effacé en fin de trame.",
24:"RST 18. Sélectionner la banque 8000-BFFF et mémoriser A en RAM.",
32:"RST 20. Remplir la table des motifs à partir de 3800 en VRAM.",
40:"RST 28. Synchronisation avec la prochaine interruption verticale.",
48:"RST 30. Envoyer la commande VDP en BC, B en premier.",
56:"IRQ IM 1. Lire le statut VDP et tester le bit 7 via le signe.",
102:"NMI Pause. Si C142 est nul, inverser le bit 7 de C13F.",
125:"Comparer 14 octets de signature en RAM. Rétablir les valeurs par défaut si nécessaire.",
164:"Signature de contrôle RAM",178:"Six octets initiaux pour DFA0.",
184:"Placer 1 en C13C puis attendre la décrémentation par le gestionnaire vertical.",
512:"Initialisation. IM 1, pile en RAM haute, banques 0 et 1.",
527:"Effacer C000-DF7F par propagation du zéro initial.",
568:"Calculer 3 × A dans DE. Indexer la table des neuf destinations en 024E.",
0x42:"Si C318 vaut 1 et le bit 2 de C301 est actif, retrancher 4 au mot C016 avant comparaison.",
0x242:"Chaque entrée contient la banque, puis les octets faible et fort de la destination.",
0x247:"RST 18 monte la banque demandée. HL pointe encore sur la table en banque 00.",
0x91a:"Saut indexé. Lire le pointeur à HL + 2 × A et transférer le contrôle.",
0xa48:"Réactiver les interruptions puis appeler les routines de préparation.",
617:"Acquitter le VDP puis transmettre dix couples valeur / registre.",
634:"Paramètres initiaux des registres VDP 0 à 9.",
0x295:"Écrire BC octets de HL vers le VDP à la commande DE.",
0x341:"Tester la réponse des lignes TH via les ports 3F et DD.",
0x375:"Interruption verticale. Sauvegarder les registres et régler le défilement.",
0x3a4:"Libérer la boucle d’attente de RST 28.",
0x3c0:"Monter temporairement la banque 02 puis restaurer la banque mémorisée.",
0x3d8:"Interruption de ligne. Programmer R10 puis le défilement horizontal R8.",
0x5e6:"Sauvegarder la banque courante autour de l’appel à 02:8411.",
0x601:"Désactiver l’affichage en effaçant le bit 6 du registre VDP 1.",
0x608:"Activer l’affichage via le bit 6 du registre VDP 1.",
0x61a:"Écrire 0380 mots de valeur 0100 à partir de VRAM 3800.",
0x9e6:"Lire les manettes actives à zéro. Combiner DC et DD pour le joueur 2.",
0x2f59:"Comparer des bornes en RAM par soustraction. Retour si C012 (mot non signé) est supérieur ou égal à DE.",
0x7ff0:"En-tête TMR SEGA. Somme enregistrée FADE conservée.",
0x8000:"Appel périodique depuis 03C5 en banque 02."}
ports={'BF':'commande / statut VDP','BE':'données VDP','DC':'manettes','DD':'manette 2 et entrées système','7F':'PSG en écriture','3F':'contrôle des lignes E/S'}
ram={'FFFF':'sélection de banque en 8000','C13D':'copie RAM de la banque','C13C':'compteur de synchronisation','C129':'état manette 1','C12C':'état manette 2','C035':'copie du registre VDP 1','C141':'compteur de trames'}
ram.update({"C12A":"historique J1","C12B":"nouveaux appuis J1","C12D":"historique J2","C12E":"nouveaux appuis J2","C12F":"J1 OU J2","C130":"nouveaux appuis combinés","C13F":"pause en bit 7","C143":"demande de transfert des sprites","C037":"défilement X avant négation","C03B":"défilement Y","C031":"sélecteur de boucle en bits 0 et 1"})
states=["TITRE","ETAT_1","READY","JEU_OU_DEMO","ETAT_4","TRANSITION","ETAT_6","ETAT_7","ETAT_8"]
names={0:"RESET",8:"COMMANDE_VDP",24:"BANQUE",56:"IRQ",102:"PAUSE",184:"ATTENDRE_TRAME",512:"INITIALISER",568:"CHANGER_ETAT",0x375:"IRQ_VERTICALE",0x3d8:"IRQ_LIGNE",0x924:"PALETTE",0x9c1:"SPRITES",0x9e6:"MANETTES",0xaf7:"BOUCLE",0x7f50:"SPRITES_RAPIDES"}
from annotations import enrichir
enrichir(notes,names,ram)
protected=extend(r,notes,names)
assert not protected.intersection(trace|forced)
regions=[(0,0x3500),(0x3750,0x7900),(0x8000,0x9000),(0xd000,0xf500),(0x13800,0x13d00),(0x1f300,0x1fd00),(0x27770,0x27e00),(0x2b320,0x2bd00),(0x38000,0x3a000),(0x3a800,0x3c000),(0x3fc00,0x40000)]
seeds=sorted(trace|forced)+sorted(names)+[0xb74,0xbba,0xb34,0,8,16,24,32,40,48,56,102,0x8000,0x8411,0x38000,0x3fc91,0x2777c,0xa56,0xbd9]
for index,i in enumerate(range(0x24e,0x269,3)):
    bank=r[i]
    addr=int.from_bytes(r[i+1:i+3],"little")
    offset=bank*16384+addr%16384
    notes[i]=f"État {index} → banque {bank:02X}, adresse {addr:04X}."
    notes[offset]=f"Entrée de l’état {index} depuis 0238. "+notes.get(offset,"")
    names[offset]=states[index]
    seeds.append(offset)
for a,z in regions:
 for i in range(a,z):
    if r[i]==62 and i+5<len(r) and r[i+1]<16 and r[i+2:i+4]==b'\xdf\xcd':
        t=int.from_bytes(r[i+4:i+6],'little')
        if 32768<=t<49152: seeds.extend([i,r[i+1]*16384+t-32768])
for a,z in regions:
 for i in range(a,z-6):
    if r[i:i+2]==bytes.fromhex("dd21") and 0xc0<=r[i+3]<=0xdf and r[i+4] in (205,221,58,195):
        seeds.append(i)
    if r[i]==205 and r[i+3]==205 and r[i+2]<128 and r[i+5]<128:
        seeds.append(i)
        seeds.extend([int.from_bytes(r[j:j+2],"little") for j in (i+1,i+4) if r[j+1]>1])
for b in range(16):
 start=b*16384
 base=min(2,b)*16384
 buf=r[start:start+16384]
 mem=bytes(base)+buf+bytes(65536)
 code={}; occupied=set(); labels=set()
 def walk(entries):
    q=deque(entries)
    while q:
        p=q.popleft()
        if not base<=p<base+16384:continue
        if start+p-base not in trace: labels.add(p)
        while p<base+16384 and p not in occupied:
            i=p-base
            if start+i in protected:break
            if buf[i:i+4] in (bytes(4),b'\xff'*4):break
            op,n=disassemble(mem,p)
            if any(start+x-base in protected or x in occupied for x in range(p,p+n)) or p+n>base+16384 or op.startswith('DEF') or bytes(asm.assemble(op,p))!=buf[i:i+n]:break
            code[p]=op,n
            occupied.update(range(p,p+n))
            m=re.match(r'(?:JP|JR|CALL|DJNZ|RST) .*\$([0-9A-F]+)$',op)
            if m:q.append(int(m[1],16));labels.add(int(m[1],16))
            if op in ('RET','RETI','RETN','JP (HL)','JP (IX)','JP (IY)') or op.startswith(('JP $','JR $')):break
            p+=n
 walk([base+x-start for x in seeds if start<=x<start+16384])
 targets=Counter()
 for a,z in regions:
    for x in range(max(start,a),min(start+16384,z)-2):
        i=x-start
        if buf[i] in (205,195):
            t=int.from_bytes(buf[i+1:i+3],'little')
            if base<=t<base+16384: targets[t]+=1
        if buf[i:i+6]==bytes.fromhex('f331efdfcd01'):walk([base+i])
        if buf[i:i+3]==bytes.fromhex('195e23') and buf[i-3]==33 and buf[i+3:i+6]==bytes.fromhex('56ebe9'):
            k=int.from_bytes(buf[i-2:i],'little')-base
            if 0<=k<16384:
                for j in range(k,min(k+128,16383),2):
                    t=int.from_bytes(buf[j:j+2],'little')
                    if not 256<=t<49152:break
                    if k<=t-base<=j:break
                    if base<=t<base+16384:targets[t]+=2
 walk([t for t,c in targets.most_common() if c>=2 or (t>base and buf[t-base-1]==201)])
 for a,z in regions:
    for x in range(max(start,a),min(start+16384,z)-4):
        i=x-start
        if buf[i]==201 and buf[i+1] in (33,58,62,221,245,197,229,205,17,175,42,6,1,253,243) and (base+i in code or buf[i+1]==221):walk([base+i+1])
 lines=[f'; Banque {b:02X} | fichier ${start:05X} | origine CPU ${base:04X}', '; Les points d’entrée statiques sont des hypothèses. DEFB conserve les zones non résolues.']
 labels.update(base+x-start for x in names)
 def label(pc):return "L_"+names.get(start+pc-base,f"{pc:04X}")
 p=base
 while p<base+16384:
    i=p-base;x=start+i
    if x in notes:lines+=['','; '+notes[x]]
    if p in labels and p in code:lines+=['',f'{label(p)}: ; {p:04X}']
    comment=''
    if p in code:
        op,n=code[p]
        if op.startswith(('JR ','JP ','CALL ','DJNZ ')):
            op=re.sub(r'\$([0-9A-F]{4})$',lambda m:label(int(m[1],16)) if int(m[1],16) in labels and int(m[1],16) in code else m[0],op)
        for k,v in (ports if op.startswith(('IN ','OUT ')) else ram).items():
            if '($'+k+')' in op:comment=v
    else:
        n=1
        while n<16 and i+n<16384 and p+n not in code and x+n not in notes:n+=1
        op='DEFB '+','.join(f'${v:02X}' for v in buf[i:i+n])
    if p in code:
        op=re.sub(r'\(\$([CD][0-9A-F]{3})\)',lambda m:'('+symbol(int(m[1],16))+')',op)
    if x in forced:comment="~ "+comment
    if x in trace: comment="* "+comment
    lines.append(f'    {op:<24} ; {p:04X} {comment}'.rstrip())
    p+=n
 print('%02X'%b,len(code),len(occupied))
 (dest/f'bank{b:02X}.asm').write_text('\n'.join(lines)+'\n')

(dest/'ram.inc').write_text(''.join(f'{symbol(a)} EQU ${a:04X}\n' for a in range(0xc000,0xe000)))
