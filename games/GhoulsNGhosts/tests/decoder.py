"""Comparer le décodeur Python aux sorties VDP du programme original."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from graphics import discover,decode
from skoolkit.simulator import Simulator
from skoolkit.simutils import PC
class Vdp:
    def __init__(self):self.data=bytearray()
    def write_port(self,regs,port,value,*args):
        assert port&255==190
        self.data.append(value)
r=Path(sys.argv[1]).read_bytes()
count=0
for o,end,items in discover(r):
    mem=bytearray(r[:32768]+r[o//16384*16384:o//16384*16384+16384]+bytes(16384))
    mem[0xdff0:0xdff2]=b'\xef\xbe'
    cpu=Simulator(mem,{'SP':0xdff0,'HL':o%16384+32768 if o>=32768 else o,'A':0})
    tracer=Vdp()
    cpu.set_tracer(tracer)
    pc=0x7df
    for _ in range(5000*len(items)+200):
        if pc==0xbeef:break
        cpu.run(pc)
        pc=cpu.registers[PC]
    if pc!=0xbeef or tracer.data!=decode(r,items):raise ValueError(hex(o))
    count+=1
print(count,'blocs confirmés par exécution de 07DF')
