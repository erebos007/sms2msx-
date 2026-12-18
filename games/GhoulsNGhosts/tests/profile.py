"""Condenser les traces SMS Plus GX. Les essais forcés sont toujours séparés."""
from pathlib import Path
import csv,sys,struct,collections
base=Path(sys.argv[1])
r=Path(sys.argv[2]).read_bytes()
root=Path(sys.argv[3])
root.mkdir(exist_ok=True)
def table(name,header,rows):
    with (root/name).open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow(header.split())
        w.writerows(rows)
def vgm(name,data):
    head=bytearray(64)
    head[:4]=b'Vgm '
    struct.pack_into('<III',head,4,60+len(data),0x150,3579545)
    struct.pack_into('<I',head,24,6000*735)
    struct.pack_into('<I',head,36,60)
    struct.pack_into('<HB',head,40,9,16)
    struct.pack_into('<I',head,52,12)
    (root/(name+'.vgm')).write_bytes(head+data)
counts=[[0]*4 for _ in range(8192)]
visits=collections.Counter()
seq=collections.Counter()
loads=collections.Counter()
observed=set()
forced=set()
for k,name in enumerate(['pad','idle','release']+list(range(22))):
    test=k>=3
    path=base/'stages'/f'{name}.log' if test else base/(name+'.full')
    stream=bytearray()
    zone=False
    nram=0
    for line in path.read_text().splitlines():
        if not line:continue
        tag,*v=line.split()
        if tag=='F':
            frame=int(v[0])
            if not test and frame:stream.append(0x62)
        if tag=='ZONE':zone=int(v[0])==name
        if tag=='RAM':
            row=counts[int(v[0],16)-0xc000]
            nram+=1
            for j in (0,1):row[2*test+j]+=int(v[1+j])
        if tag=='PSG' and not test:stream.extend([0x50,int(v[0],16)])
        if tag=='TRACE':
            off,pc=[int(x,16) for x in v]
            assert min(off//16384,2)*16384+off%16384==pc
            (forced if test else observed).add(off)
        if tag!='EV':continue
        pc,a,ix,hl,de,bank,obj,terrain=[int(x,16) for x in v]
        if pc==0x7df:loads[bank*16384+hl%16384,test]+=1
        if pc==0x8387 and 0x8000<=de<0xc000:seq[de,test]+=1
        if pc==0x91a and 0xc300<=ix<0xc800 and ix%64==0 and hl not in (0xb2e,0x46fc):
            adr=hl if hl<32768 else bank*16384+hl%16384
            target=int.from_bytes(r[adr+2*a:adr+2*a+2],'little')
            visits[str(name),f'{ix:04X}',f'{obj:02X}',f'{adr:05X}',a,f'{target:04X}']+=1
    assert nram==8192 and frame==(1199 if test else 5999)
    if test:assert zone
    else:vgm(name,stream+b'\x62\x66')
table('ram_counts.csv','adresse lectures ecritures lectures_test ecritures_test',([f'{i+49152:04X}',*c] for i,c in enumerate(counts)))
table('dispatch.csv','parcours IX type_IX table_ROM indice cible_PC visites',([*key,val] for key,val in sorted(visits.items())))
for name,counter in [('sequences',seq),('chargements',loads)]:
    table(name+'.csv','offset_ROM octet normal test',([f'{i:05X}',f'{r[i]:02X}',counter[i,False],counter[i,True]] for i in sorted({i for i,t in counter})))
(root/'forced.txt').write_text(''.join(f'{o:x}\n' for o in sorted(forced-observed)))
print('normal',len(observed),'test seulement',len(forced-observed),'ressources',len({i for i,t in loads}))
