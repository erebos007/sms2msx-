from PIL import Image;import numpy as np,re
im0=np.array(Image.open('s1.png').convert('RGB'));print(im0.shape)
S={int(m[1]):int(m[2]) for m in re.finditer(r'shot (\d+) scr (\d+)',open('log.txt').read())}
def page(x,y): return ((x//2*2)&15|(x//2*2&15)<<0)+0 if False else None
P=np.zeros((256,256),int)
for y in range(256):
  for e in range(128):
    if y&1: v=e>>3; b=(v<<4)|v
    else: c=(2*e)&15; b=(c<<4)|(c); b=(b+1)&255
    P[y,2*e]=b>>4;P[y,2*e+1]=b&15
cols={}
for n in range(1,8):
  a=np.array(Image.open(f's{n}.png').convert('RGB'));k=a.shape[1]//320;a=a[::k,::k].astype(int)
  s=S[n-1] if n-1 in S else 0
  best=None
  for sc in range(256):
   for oy in range(14,40,1) if n==1 else [OY]:
    ox=32
    w=np.concatenate([P[:16],np.roll(P,-sc,axis=1)[16:192]])
    reg=a[oy:oy+192,ox+8:ox+256]
    # correspondance couleur->indice par moyenne : compare via palette estimee
    pal=PAL if n>1 else None
    if pal is None:
      # palette theorique approx
      pal=np.array([[(i&7)*255/7,((i*3)&7)*255/7,((i>>3)*7)*255/7] for i in range(16)]);PAL=pal
    d=(np.abs(pal[w[:,8:]]-reg).max(2)>40)
    r=d.mean()
    if best is None or r<best[0]:best=(r,sc,oy,d)
  OY=best[2]
  d=best[3];ls=d.sum(1)
  print(n,'erreur %.3f%%'%(100*best[0]),'scroll mesure',best[1],'oy',best[2],'journal',S.get(n),'lignes fautives',{i:int(x) for i,x in list(enumerate(ls)) if x and best[0]<.2} if best[0]<.2 else '')
a=np.array(Image.open('s3.png').convert('RGB'));k=a.shape[1]//320;a=a[::k,::k].astype(int)
for y0 in(98,99,100,101,102,104,108,109):
  reg=a[OY+y0,32+99:32+115];print(y0,[int(np.abs(PAL-p).max(1).argmin()) for p in reg])
