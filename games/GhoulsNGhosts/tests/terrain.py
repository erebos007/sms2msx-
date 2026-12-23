"""Tester chaque cellule de départ avec le code Z80 et le mapper émulé."""
import sys,csv
from pathlib import Path
from skoolkit.simulator import Simulator
from skoolkit.simutils import PC,SP,A
r=Path(sys.argv[1]).read_bytes()
zones=Path(sys.argv[2])
class Mapper(bytearray):
    def __setitem__(self,k,v):
        super().__setitem__(k,v)
        if k==65535:self[32768:49152]=r[v*16384:v*16384+16384]

n=0
for row in csv.DictReader((zones/'index.csv').open()):
    z=zones/f"{int(row['zone']):02d}"
    terrain=(z/'terrain.bin').read_bytes()
    m=Mapper(r[:49152]+bytes(16384))
    m[0xc123:0xc125]=b'\0\xdd'
    m[0xdd00:0xde00]=terrain
    m[0xc06c]=int(row['banque'])
    m[0xc13d]=2
    sim=Simulator(m,{'IX':0xc300})
    regs=sim.registers
    for i,idx in enumerate((z/'indices.bin').read_bytes()):
        x=int(row['x'])//16*16+i%16*16
        y=int(row['y'])//16*16+i//16*16
        m[0xc306:0xc308]=(x+8).to_bytes(2,'little')
        m[0xc309:0xc30b]=(y+2).to_bytes(2,'little')
        m[0xdff0:0xdff2]=b'\xef\xbe'
        regs[PC]=0x4841
        regs[A]=0
        regs[SP]=0xdff0
        for _ in range(160):
            if regs[PC]==0xbeef:break
            sim.opcodes[m[regs[PC]]]()
        if regs[PC]!=0xbeef or regs[A]!=terrain[idx] or m[65535]!=2:
            raise ValueError((z,i,regs[A],terrain[idx],hex(regs[PC]),m[65535]))
        n+=1
print(n,'sondages de terrain confirmés par 4841')
