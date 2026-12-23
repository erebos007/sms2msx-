"""Extraire les descripteurs de banque 02 et piloter le programme Z80 sans le jeu."""
from pathlib import Path
import struct,csv,sys
from skoolkit.simulator import Simulator
from skoolkit.simutils import PC,SP

def vgm(body,frames):
    head=bytearray(64)
    head[:4]=b'Vgm '
    struct.pack_into('<III',head,4,61+len(body),0x150,3579545)
    struct.pack_into('<I',head,24,frames*735)
    struct.pack_into('<I',head,36,60)
    struct.pack_into('<HB',head,40,9,16)
    struct.pack_into('<I',head,52,12)
    return head+body+b'\x66'

class PSG:
    def __init__(self):self.body=bytearray()
    def write_port(self,regs,port,value,*args):
        if port&255!=127:raise ValueError(port)
        self.body.extend([80,value])

def play(r,key,frames):
    m=bytearray(r[:49152]+bytes(16384))
    sim=Simulator(m)
    sound=PSG()
    sim.set_tracer(sound)
    regs=sim.registers
    def call(pc):
        m[0xdff0:0xdff2]=b'\xef\xbe'
        regs[SP]=0xdff0
        regs[PC]=pc
        for _ in range(30000):
            if regs[PC]==0xbeef:return
            sim.opcodes[m[regs[PC]]]()
        raise RuntimeError((key,hex(regs[PC])))
    call(0x8411)
    m[0xde04]=key
    for _ in range(frames):
        call(0x8000)
        sound.body.append(98)
    return vgm(sound.body,frames)

def export(r,out):
    out.mkdir(exist_ok=False)
    pointers=struct.unpack_from('<63H',r,0x8b09)+(0xb642,)
    with (out/'voix.csv').open('w',newline='') as f:
        writer=csv.writer(f)
        writer.writerow('id adresse voix canal multiplicateur curseur brut'.split())
        for key,(a,b) in enumerate(zip(pointers,pointers[1:]),129):
            assert 0<r[a]<=4 and a+1+9*r[a]<=b
            for i in range(r[a]):
                d=r[a+1+9*i:a+10+9*i]
                writer.writerow([f'{key:02X}',f'{a:04X}',i,f'{d[1]:02X}',d[2],f'{int.from_bytes(d[3:5],"little"):04X}',d.hex()])
            (out/f'{key:02X}.bin').write_bytes(r[a:b])
            (out/f'{key:02X}.vgm').write_bytes(play(r,key,900 if key<149 else 180))
    if b''.join(p.read_bytes() for p in sorted(out.glob('*.bin')))!=r[0x8b87:0xb642]:raise ValueError('Flux différents')

if __name__=='__main__':export(Path(sys.argv[1]).read_bytes(),Path(sys.argv[2]))
