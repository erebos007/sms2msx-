"""Exercise the actual plant_rows worker at page edges under openMSX.
Synthetic producer world coordinates are known independently of the circular PNT.
No assets from the game are required. Stubs stand in for the existing fences.
Run in a work directory with DevEnv active; args: plant_rows.asm path, output dir.
"""
from pathlib import Path
from collections import Counter
import os,re,shutil,subprocess,sys

HERE=Path(__file__).resolve().parent

def cases():
    # Cover both physical pages, cached and prepared +/-16, low-byte wrap,
    # signed negative and positive out-of-page positions, no back owner.
    for i,origin in enumerate((248,264,984,1000,1016,1032)):
        for mode,delta in ((0,0),(7,-16),(7,16),(0,-16),(0,16)):
            for k,rel in enumerate((-16,-8,0,8,232,240,248,256,264)):
                count=2 if k%2 else 4
                world=origin+rel
                camera=origin+(-24 if rel<0 else 24 if rel>=256 else 0)+3
                anchor=camera&~7
                if not anchor<=world<anchor+256 or world%256+count*8>256:
                    continue
                target=origin+delta
                cached=target%256 if mode==0 and delta else 0
                y=(0,120,125,127,128,184,185,191,-3)[(i+k)%9]
                yield 2+i%2,origin,camera,world,y,count,mode,cached,target


def tile(k):
    return bytes((17*(k+1)+7*r+3*x)%256 for r in range(8) for x in range(4))


def main(worker,w):
    w.mkdir(parents=True,exist_ok=False)
    for name in ('plant_clip_fixture.asm','plant_clip_fixture.tcl'):
        shutil.copyfile(HERE/name,w/name)
    shutil.copyfile(worker,w/'plant_rows.asm')
    for name in ('plant_clip_fixture','plant_rows'):
        subprocess.run(['z88dk-z80asm','-b','-m',name+'.asm'],cwd=w,check=True)
    data=(w/'plant_clip_fixture.bin').read_bytes();code=(w/'plant_rows.bin').read_bytes()
    assert len(data)<0x6406 and len(code)<=0x200
    rom=bytearray([255])*32768;rom[:len(data)]=data
    for a in (0xa406,0xa469):rom[a-0x4000]=0xc9
    rom[0x7500:0x7500+len(code)]=code
    rom[0x7700:0x7700+128]=b''.join(tile(k) for k in range(4))
    (w/'fixture.rom').write_bytes(rom)
    symbols=dict(re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',(w/'plant_clip_fixture.map').read_text(),re.M))
    cs=list(cases());(w/'cases.txt').write_text(''.join(' '.join(map(str,c))+'\n' for c in cs))
    env=dict(os.environ,START='0x'+symbols['case_start'],DONE='0x'+symbols['case_done'],CASES=str(w/'cases.txt'),OUT=str(w/'capture'))
    subprocess.run(['xvfb-run','-a','openmsx','-machine','C-BIOS_MSX2','-cart',str(w/'fixture.rom'),'-romtype','Normal','-script',str(w/'plant_clip_fixture.tcl')],env=env,check=True,timeout=60)
    rows=(w/'capture.log').read_text().splitlines();assert len(rows)==len(cs)
    stats=Counter()
    with (w/'capture.vram').open('rb') as f:
        for i,(pg,origin,camera,world,y,count,part,cached,target) in enumerate(cs):
            assert list(map(int,rows[i].split()))==[i,0,0x1234,1]
            want=bytearray([165])*131072
            for page,o in [(pg,origin)]+([(pg^1,target)] if part or cached else []):
                dx=world-o
                if dx<0<dx+count*8:stats['left_partial']+=1
                if dx<256<dx+count*8:stats['right_partial']+=1
                if dx>=256 or dx+count*8<=0:stats['outside']+=1
                for k in range(count):
                    x=dx+k*8
                    if 0<=x<256:
                        assert x%8==0 and x+8<=256
                        stats['tiles']+=1
                        for r in range(8):
                            if not 0<=y+r<192:
                                continue
                            a=page*32768+(y+r)*128+x//2
                            want[a:a+4]=tile(k)[r*4:r*4+4]
            actual=f.read(131072)
            assert actual==want,(i,cs[i],next((j for j,(a,b) in enumerate(zip(actual,want)) if a!=b),None))
        assert not f.read(1)
    assert stats['left_partial'] and stats['right_partial'] and stats['outside']
    print('PASS',len(cs),'cases',len(cs)*131072,'VRAM bytes',dict(stats),'R14, IX and SP exact')

if __name__=='__main__':main(Path(sys.argv[1]).resolve(),Path(sys.argv[2]).resolve())
