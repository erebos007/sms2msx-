import csv,numpy as np,glob,struct,collections,random,sys
random.seed(1)
def tiles(v):
    a=np.unpackbits(v[:14336].reshape(448,8,4,1),axis=3) # t,y,plane,x
    return (a[:,:,0]|a[:,:,1]<<1|a[:,:,2]<<2|a[:,:,3]<<3)
tot=collections.Counter();stat={}
for f in sorted(glob.glob('r2/*m2.dump')+glob.glob('r2/*m3.dump')):
    raw=np.fromfile(f,np.uint8);rec=16384+4+48;raw=raw[:len(raw)//rec*rec].reshape(-1,rec)
    key=f[3:6];meta={int(r['gf']):r for r in csv.DictReader(open(f[:-4]+'csv'))};OK=lambda q:(lambda m,g:g>200 and m['r0']=='118' and m['stage']==key[1] and m['act']==key[2] and int(m['actw'])<100)(meta[int(q[0])|int(q[1])<<8],int(q[0])|int(q[1])<<8);raw=np.array([q for q in raw if OK(q)])
    if len(raw)<5:continue
    S=stat.setdefault(key,dict(fr=[],prio=0,priov=0,combo=set(),seg=0,seg2=0,n=0,maxl=[],sm=[]))
    pc=collections.Counter(tuple(q[16388:16420].tolist()) for q in raw);PAL=pc.most_common(1)[0][0];rm=np.array([0]+[1+PAL[16+i] for i in range(1,16)]);
    for r in raw[::3]:
        v=r[4:4+16384];reg=r[-16:]
        gf=int(r[0])|int(r[1])<<8
        if not(reg[0]&64) or not(reg[1]&64) or gf<=200 or tuple(r[16388:16420].tolist())!=PAL:continue
        T=tiles(v);S['n']+=1
        nt=v[0x3800:0x3800+1536];e=nt[0::2].astype(int)|nt[1::2].astype(int)<<8
        pr=(e&4096)>0;S['prio']+=int(pr.sum())
        for x in np.unique(e&0x0FFF):S['combo'].add(int(x))
        c=np.sort(T[np.minimum(e[64:]&511,447)],axis=2);d=(np.diff(c.astype(int),axis=2)!=0).sum(2)+1
        S['seg']+=d.size;S['seg2']+=int((d>2).sum())
        L=[]
        for i in range(64):
            y=int(v[0x3F00+i])
            if y==0xD0:break
            y=(y+1)&255; 
            if y>=192:continue
            if v[0x3F80+2*i]==0:continue
            L.append((int(v[0x3F80+2*i]),y,int(v[0x3F81+2*i])))
        ln=np.zeros(200,int)
        for x,y,t in L:ln[y:y+8]+=1
        S['maxl'].append(int(ln.max()));S['sm'].append(len(L))
        # retirer tuiles vides
        L=[q for q in L if T[q[2]].any()]
        # priorite : sprite sur cellule prioritaire
        sc=int(reg[8])
        hit=0
        for x,y,t in L:
            cx=((x+4-sc)&255)>>3;cy=((y+4)>>3)
            if cy<24 and pr[cy*32+cx]:hit+=1
        S['priov']+=hit
        # fusion gloutonne 16x16
        rem=sorted(L,key=lambda q:(q[1],q[0]));bl=[]
        while rem:
            y0=rem[0][1];best=None
            for x0 in {q[0] for q in rem if y0<=q[1]<=y0+8}|{rem[0][0]-8,rem[0][0]}:
                if not(x0<=rem[0][0]<=x0+8):continue
                g=[q for q in rem if x0<=q[0]<=x0+8 and y0<=q[1]<=y0+8]
                if best is None or len(g)>len(best[1]):best=(x0,g)
            g=best[1];cs=set()
            for q in g:cs|=set(rm[np.unique(T[q[2]])].tolist())
            cs.discard(0);bl.append((y0,frozenset(cs)));rem=[q for q in rem if q not in g]
        nv=[(y,frozenset(set(rm[np.unique(T[t])].tolist())-{0})) for x,y,t in L]
        S['fr'].append((bl,nv))
def ev(fr,code,w=1):
    P=[];M=[]
    for bl,nv in fr:
        ln=[0]*208;n=0
        for y,cs in (bl if w else nv):
            m=0
            for c in cs:m|=code[c]
            k=bin(m).count('1');n+=k
            for yy in range(y,y+(16 if w else 8)):
                if yy<208:ln[yy]+=k
        P.append(n);M.append(max(ln))
    return P,M
def cost(fr,code):
    P,M=ev(fr,code);return sum(P)+3*sum(max(0,p-32) for p in P)+30*sum(max(0,m-8) for m in M)
p95=lambda a:sorted(a)[int(.95*(len(a)-1))]
print('stage n | SMS spr moy/max, max/ligne p95/max | 8x8 plans p95/max ligne p95/max | 16x16 freq p95/max ligne p95/max | codes optimises | %img>32 %img>8/l | prio/img spr/prio | combos | seg>2coul%')
G=collections.Counter()
for k in sorted(stat):
    S=stat[k];fr=S['fr']
    if len(fr)<8:continue
    fc=collections.Counter()
    for bl,nv in fr:
        for y,cs in bl:
            for c in cs:fc[c]+=1
    cols=[c for c,_ in fc.most_common()]
    code={c:i+1 for i,c in enumerate(cols)}
    sub=random.sample(fr,min(120,len(fr)))
    best=dict(code);bc=cost(sub,best)
    for it in range(1200):
        n=dict(best);a=random.choice(cols);nv=random.randint(1,15)
        for q in n:
            if n[q]==nv:n[q]=n[a]
        n[a]=nv
        c=cost(sub,n)
        if c<=bc:best,bc=n,c
    a=ev(fr,code,0);b=ev(fr,code);o=ev(fr,best)
    print(k,len(fr),'|','%.0f/%d'%(sum(S['sm'])/len(fr),max(S['sm'])),'%d/%d'%(p95(S['maxl']),max(S['maxl'])),'|',p95(a[0]),max(a[0]),p95(a[1]),max(a[1]),'|',p95(b[0]),max(b[0]),p95(b[1]),max(b[1]),'|',p95(o[0]),max(o[0]),p95(o[1]),max(o[1]),'| %.1f %.1f'%(100*sum(x>32 for x in o[0])/len(fr),100*sum(x>8 for x in o[1])/len(fr)),'| %.0f %.2f'%(S['prio']/S['n'],S['priov']/S['n']),'|',len(S['combo']),'| %.0f'%(100*S['seg2']/S['seg']),'col',len(cols),sorted(best.values()))
    G['n']+=len(fr);G['32']+=sum(x>32 for x in o[0]);G['8']+=sum(x>8 for x in o[1]);G['f32']+=sum(x>32 for x in b[0]);G['f8']+=sum(x>8 for x in b[1]);G['n8']+=sum(x>8 for x in a[1]);G['n32']+=sum(x>32 for x in a[0]);G['s8']+=sum(x>8 for x in S['maxl'])
print({k:'%.1f%%'%(100*v/G['n']) for k,v in G.items()},G['n'])
