"""Reconstituer les ressources de départ des 22 entrées de 4593."""
from graphics import parse,decode,atlas,Path,struct,sys,Image
import csv

def word(data,offset):return struct.unpack_from('<H',data,offset)[0]
def offset(bank,a):return a if a<32768 else bank*16384+a%16384

def levels(r,dest):
    dest.mkdir(exist_ok=False)
    rows=[]
    for i in range(22):
        addr=word(r,0x4593+2*i)
        x,y,b,u,v,p,c,t=struct.unpack_from('<HHBHHHBH',r,addr)
        def block(bank,a):
            o=offset(bank,a)
            return decode(r,parse(r,o)[1])
        meta,terrain,patterns=block(b,u),block(b,v),block(c,t)
        pal=r[offset(b,p):offset(b,p)+32]
        assert len(meta)==2048 and len(terrain)==256 and len(pal)==32
        folder=dest/f'{i:02d}'
        folder.mkdir()
        for name,data in [('metatiles',meta),('terrain',terrain),('palette',pal)]:
            (folder/(name+'.bin')).write_bytes(data)
        vram=bytearray(16384)
        present=set()
        def load(addr,raw):
            assert addr+len(raw)<=len(vram)
            vram[addr:addr+len(raw)]=raw
            present.update(range(addr//32,(addr+len(raw))//32))
        load(8192,patterns)
        for directory in (0xd70,0xdc8):
            addr_vdp,ptr=struct.unpack_from('<HH',r,directory+4*i)
            pos=addr_vdp&16383
            for key in r[ptr:r.index(255,ptr)]:
                bank,pc=struct.unpack_from('<BH',r,0xedb+3*key)
                data=block(bank,pc)
                load(pos,data)
                pos+=len(data)
        sheet=atlas(vram)
        colors=[((val>>s)&3)*85 for val in pal for s in (0,2,4)]
        sheet.putpalette(colors[:48])
        sheet.save(folder/'motifs.png')
        # Échantillon du décor statique à partir de la cellule englobant l’origine.
        grid=bytearray()
        preview=Image.new('P',(256,192))
        preview.putpalette(colors+[255,0,255])
        misses=0
        for j in range(12):
            gy=y//16+j
            line=word(r,0x40ed+2*(gy//4))
            for k in range(16):
                gx=x//16+k
                page=word(r,offset(7,line)+2*(gx//16))
                idx=r[offset(b,page)+((r[0x4153+gy]+gx%16)&255)]
                grid.append(idx)
                for q in range(4):
                    entry=word(meta,idx*8+2*q)
                    tile=entry&511
                    missing=tile not in present
                    misses+=missing
                    for py in range(8):
                        for px in range(8):
                            color=32
                            if not missing:
                                sx=tile%16*8+(7-px if entry&512 else px)
                                sy=tile//16*8+(7-py if entry&1024 else py)
                                color=sheet.getpixel((sx,sy))+(16 if entry&2048 else 0)
                            preview.putpixel((16*k+8*(q%2)+px,16*j+8*(q//2)+py),color)
        preview.save(folder/'fenetre.png')
        (folder/'indices.bin').write_bytes(grid)
        rows.append([i,f'{addr:04X}',x,y,b,f'{u:04X}',f'{v:04X}',f'{p:04X}',c,f'{t:04X}',f'{r[0x482b+i]:02X}',f'{word(r,0xbec+2*i):04X}',f'{word(r,0x46fc+2*i):04X}',misses])
    with (dest/'index.csv').open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow('zone fiche x y banque meta terrain palette banque_motifs motifs audio entree_0BEC entree_46FC motifs_absents'.split())
        w.writerows(rows)

if __name__=='__main__':levels(Path(sys.argv[1]).read_bytes(),Path(sys.argv[2]))
