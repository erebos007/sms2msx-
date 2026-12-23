import numpy as np,glob,collections,csv
def tiles(v):
    a=np.unpackbits(v[:8192].reshape(256,8,4,1),axis=3);return a[:,:,0]|a[:,:,1]<<1|a[:,:,2]<<2|a[:,:,3]<<3
sb=lambda b:b-256 if b>127 else b
ALL=[];frames=set();nob=[];BL=[];per=collections.defaultdict(list);stagecols={}
data=collections.defaultdict(list);J2=collections.defaultdict(list)
for f in sorted(glob.glob('r2/*.obj')):
    raw=np.fromfile(f[:-3]+'dump',np.uint8).reshape(-1,16436);k=f[4:6]
    meta={int(r['gf']):r for r in csv.DictReader(open(f[:-3]+'csv'))}
    gfn=lambda q:int(q[0])|int(q[1])<<8
    def OK(q):
        m=meta[gfn(q)];return gfn(q)>200 and m['r0']=='118' and m['stage']==k[0] and m['act']==k[1] and int(m['actw'])<100
    pc=collections.Counter(tuple(q[16388:16420].tolist()) for q in raw if OK(q));PAL=pc.most_common(1)[0][0] if pc else ()
    for ln,r in list(zip(open(f),raw))[::1]:
        gf,o=ln.rstrip('\n').split('|');m=meta[int(gf)]
        if not OK(r) or m['r0']!='118' or m['stage']!=k[0] or m['act']!=k[1] or tuple(r[16388:16420].tolist())!=PAL or not o:continue
        T=tiles(r[4:16388]);O=[]
        for q in o.split(';')[:-1]:
            a=list(map(int,q.split(':')));frames.add((a[0] if a[1]>=0x8000 else -1,a[1]));L=[]
            for i in range(4,len(a),3):
                y=a[2]+sb(a[i])-16;x=a[3]+sb(a[i+1]);t=a[i+2]
                if -8<y<192 and 0<x<256 and T[t].any():L.append((x,y,t))
            rem=sorted(L,key=lambda q:(q[1],q[0]));bl=[]
            while rem:
                y0=rem[0][1];b=None
                for x0 in {q[0] for q in rem if y0<=q[1]<=y0+8}|{rem[0][0]-8}:
                    if not x0<=rem[0][0]<=x0+8:continue
                    g=[q for q in rem if x0<=q[0]<=x0+8 and y0<=q[1]<=y0+8]
                    if b is None or len(g)>len(b[1]):b=(x0,g)
                cs=set()
                for q in b[1]:cs|={PAL[16+int(c)] for c in np.unique(T[q[2]]) if c}
                bl.append((y0,frozenset(cs)));rem=[q for q in rem if q not in b[1]]
            if bl:O.append(bl)
        data[k].append(O);J2[k].append(m)
def ev(O,code,cap=9):
    l=[0]*230;n=0
    for ob in O:
        for y,cs in ob:
            m=0
            for c in cs:m|=code[c]
            p=min(cap,bin(m).count('1'));n+=p
            for yy in range(max(0,y),y+16):l[yy]+=p
    return n,max(l),sum(1 for x in l[:192] if x>8)
import random;random.seed(2)
p95=lambda a:sorted(a)[int(.95*(len(a)-1))]
tot=[0]*8;N=0;JT=[]
for k in sorted(data):
    fr=data[k];fc=collections.Counter(c for O in fr for ob in O for y,cs in ob for c in cs);cols=[c for c,_ in fc.most_common()]
    code={c:i+1 for i,c in enumerate(cols)};sub=random.sample(fr,min(100,len(fr)))
    J=lambda cd:sum(n+3*max(0,n-32)+20*max(0,m-8) for n,m,_ in (ev(O,cd) for O in sub))
    best,bc=code,J(code)
    for it in range(800):
        n=dict(best);a=random.choice(cols);v=random.randint(1,15)
        for q in n:
            if n[q]==v:n[q]=n[a]
        n[a]=v;c=J(n)
        if c<=bc:best,bc=n,c
    e=[ev(O,best) for O in fr];e2=[ev(O,best,2) for O in fr]
    nb=[sum(len(x) for x in O) for O in fr]
    print(k,len(fr),'coul',len(cols),'obj',p95([len(O) for O in fr]),'blocs',p95(nb),max(nb),'plans',p95([x[0] for x in e]),max(x[0] for x in e),'ligne',p95([x[1] for x in e]),max(x[1] for x in e),'%%>8 %.0f %%>32 %.0f | 2plans %%>8 %.0f %%>32 %.0f'%tuple(100*sum(c)/len(fr) for c in ([x[1]>8 for x in e],[x[0]>32 for x in e],[x[1]>8 for x in e2],[x[0]>32 for x in e2])))
    boss=k in('63','72');
    for i,c in enumerate(([x[1]>8 for x in e],[x[0]>32 for x in e],[x[1]>8 for x in e2],[x[0]>32 for x in e2])):
        tot[i]+=sum(c);tot[i+4]+=0 if boss else sum(c)
    for (n_,mx,_),m in zip(e,J2[k]):
        g={q:int(v) for q,v in m.items() if q!='run'}
        lo=(71364-g['idleT']+g['m1']-g['m1i']-g['vdpT']-g['m1v']-g['dly']-g['m1d']-g['spr'])/3579.5
        c=lo+.1*min(n_,32)+.7+.2+.14*g['sptiles'];JT.append((k,c,c+(3.1 if g['ntchg']>=6 else 0),g['ntchg']>=6))
    N+=len(fr);ALL.append((boss,len(fr)))
NB=sum(n for b,n in ALL if not b)
print('tous >8 %.1f >32 %.1f ; 2 plans %.1f %.1f'%tuple(100*x/N for x in tot[:4]),'| hors 6-3,7-2 : %.1f %.1f ; %.1f %.1f'%tuple(100*x/NB for x in tot[4:]),N,'poses distinctes vues',len(frames))

for i,t in((1,'sans colonne'),(2,'avec colonne')):
    v=sorted(x[i] for x in JT);print(t,'p50 %.1f p95 %.1f p99 %.1f max %.1f'%tuple(v[int(p*(len(v)-1))] for p in(.5,.95,.99,1)),'>18 %.1f%% >20 %.2f%%'%tuple(100*sum(x>l for x in v)/len(v) for l in(18,20)))
v=sorted(x[2] for x in JT if x[3]);print('images a colonne',len(v),v and (v[len(v)//2],v[int(.95*len(v))],v[-1]))
