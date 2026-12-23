"""Simule la cadence adaptative sur les couts de logique mesures tick par tick (r2/*.csv).
A : tout-ou-rien (regle de Penguin Land / GnG : saut du rendu si le tick suivant est deja du)
B : couches (base = defilement + sprites a chaque tick ; couche lourde faite dans le temps restant)"""
import csv,glob,sys
F=20.0
def seqs(boss):
    for f in sorted(glob.glob('r2/*.csv')):
        k=f[4:6]
        if (k[1]=='3' or k=='72')!=boss:continue
        S=[]
        for r in csv.DictReader(open(f)):
            g={a:int(b) for a,b in r.items()}
            if g['gf']>200 and str(g['stage'])==k[0] and str(g['act'])==k[1] and g['r0']==118 and g['actw']<100:
                lo=(71364-g['idleT']+g['m1']-g['m1i']-g['vdpT']-g['m1v']-g['dly']-g['m1d']-g['spr'])/3579.5
                S.append((lo,(3.1 if g['ntchg']>=6 else 0),.9+.1*min(32,1.6*g['nspr'])+.14*g['sptiles']))
        if len(S)>50:yield S
def run(S,X,mode,cap,debt,K=1.0):
    t=0.;due=0.;pres=[];heavy=[];sk=0;late=0;lost=0;left=X;mx=0
    for lo,col,base in S:
        lo*=K
        if t<due:
            if mode=='B' and X:
                fr=due-t
                while fr>=left:t+=left;fr-=left;left=X;heavy.append(t)
                left-=fr
            t=due
        if t-due>debt*F:lost+=int((t-due)//F);due=t
        mx=max(mx,t-due);late+=(t-due)>=F
        t+=lo+col
        nxt=due+F
        if t>=nxt and sk<cap:sk+=1
        else:
            sk=0;t+=base+(X if mode=='A' else 0);pres.append(int(t//F))
        due=nxt
    n=len(S);d=[b-a for a,b in zip(pres,pres[1:])]
    T=max(t,n*F)/1000
    return n,T,len(set(pres)),len(heavy) if mode=='B' else len(set(pres)),max(d),sum(x==1 for x in d),len(d),lost,mx
print('scenes couche_lourde_ms mode | ticks/s  base img/s  lourd img/s  %intervalles d une image  ecart max (images)  ticks perdus  retard max ms')
for boss in(False,True):
  for K in(1.0,1.15):
    for X in(0,4,8,12,16,20):
        for mode,cap,debt in(('A',3,4),('A',6,12),('B',3,1e9)):
            R=[run(S,X,mode,cap,debt,K) for S in seqs(boss)]
            T=sum(r[1] for r in R)
            print('combat' if boss else 'normal','K%.2f'%K,'%2d'%X,mode,cap,'| %.1f %.1f %.1f %.0f%% %d %d %.0f'%((sum(r[0] for r in R)-sum(r[7] for r in R)*0)/T,sum(r[2] for r in R)/T,sum(r[3] for r in R)/T if X else 0,100*sum(r[5] for r in R)/sum(r[6] for r in R),max(r[4] for r in R),sum(r[7] for r in R),max(r[8] for r in R)))
