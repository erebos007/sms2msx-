"""Croiser les noms arrivés dans les sources, les accès directs et les mesures."""
import csv,re,sys
from collections import defaultdict
from pathlib import Path
from engine import symbol
root=Path(__file__).resolve().parent
def region(a):
    if 0xc200<=a<0xc2c0:return 'Sprite %02d / '%((a-0xc200)//3)+['Y','X','motif'][(a-0xc200)%3]
    if 0xc2c0<=a<0xc2e0:return f'Palette {(a-0xc2c0)//16}, couleur {a%16}'
    if 0xc300<=a<0xc780:
        k=a%64
        fields={0:'état joueur ou identifiant',1:'phase et indicateurs',2:'indicateurs de rendu',5:'fraction X',6:'X bas',7:'X haut',8:'fraction Y',9:'Y bas',10:'Y haut',11:'vitesse X basse',12:'vitesse X haute',13:'vitesse Y basse',14:'vitesse Y haute',15:'temporisation',17:'réserve ou valeur de contact',18:'animation',19:'étape animation',20:'période',21:'compteur',22:'image',23:'image précédente',24:'profil',28:'accélération basse',29:'accélération haute'}
        return f'Fiche {a-k:04X} +{k:02X} / '+fields.get(k,'selon type')
    if 0xcc00<=a<0xcc60:return 'Drapeau de substitution de métatuile'
    if 0xcc60<=a<0xccc0:return 'Substitution ou espace temporaire du décodeur'
    if 0xcd80<=a<0xcda0:return 'Bloc nul du décodeur'
    if 0xcdc0<=a<0xcde0:return 'Bloc courant du décodeur'
    if 0xd500<=a<0xdd00:return f'Métatuile {(a-0xd500)//8:02X}, octet {a%8}'
    if 0xdd00<=a<0xde00:return 'Propriété de terrain'
    if 0xde40<=a<0xdf90:
        i,j=divmod(a-0xde40,48)
        return f'Voix {i} +{j:02X} / '+{0:'drapeaux',1:'canal',2:'multiplicateur',3:'curseur bas',4:'curseur haut',8:'atténuation',9:'pile locale',10:'compteur',13:'durée'}.get(j,'selon canal')
    if 0xdfb0<=a<0xdfbe:return 'Signature de contrôle'
    return ''
def create(dest):
    dest.mkdir(exist_ok=False)
    direct=defaultdict(list)
    refs=defaultdict(list)
    labels=[]
    for bank in sorted((root/'src').glob('bank*.asm')):
        b=bank.stem[-2:]
        note=''
        for line in bank.read_text().splitlines():
            if line.startswith('; '):note=line[2:]
            if '; ' not in line or line.startswith(';'):continue
            op,comment=line.split('; ',1)
            pc=comment[:4]
            key=b+':'+pc
            if op.strip().endswith(':'):
                labels.append((b,pc,op.strip()[:-1],note))
                continue
            for name in re.findall(r'\bR_\w+',op):direct[name].append(key)
            for name in re.findall(r'\bL_\w+',op):refs[b,name].append(pc)
            note=''
    with (dest/'ram.csv').open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow('adresse symbole usage_contextuel lectures ecritures lectures_test ecritures_test references_directes'.split())
        for row in list(csv.reader((root/'mesures/ram_counts.csv').open()))[1:]:
            a=int(row[0],16)
            w.writerow([row[0],symbol(a),region(a),*row[1:],' '.join(direct[symbol(a)])])
    with (dest/'etiquettes.csv').open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow(['banque','PC','étiquette','annotation','références locales'])
        for b,pc,name,note in labels:w.writerow([b,pc,name,note,' '.join(refs[b,name])])
if __name__=='__main__':create(Path(sys.argv[1]))
