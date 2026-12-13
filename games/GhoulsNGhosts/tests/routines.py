"""Injecter des opérandes en RAM et exécuter les instructions réelles de la v1.2."""
from pathlib import Path
from struct import pack_into,unpack_from
from skoolkit.simulator import Simulator
from skoolkit.simutils import F,PC
rom=(Path(__file__).resolve().parents[1]/'GNG-v1.2.sms').read_bytes()
def run(pc,params,setup):
    mem=bytearray(rom[:32768])+bytearray(32768)
    setup(mem)
    pack_into('<H',mem,0xdff0,0xbeef)
    cpu=Simulator(mem,{'SP':0xdff0,**params})
    for i in range(600):
        if pc==0xbeef:return mem,cpu.registers[F]&1
        cpu.run(pc)
        pc=cpu.registers[PC]
    raise RuntimeError(hex(pc))
for x in (91,92,93,100,107,108,109):
    for y in (83,84,85,100,107,108,109):
        def setup(m):
            pack_into('<H',m,0xc306,100)
            pack_into('<H',m,0xc309,100)
            pack_into('<H',m,0xc386,x)
            pack_into('<H',m,0xc389,y)
        m,carry=run(0x2f46,{'IX':0xc300,'DE':0xc380},setup)
        assert unpack_from('<4H',m,0xc010)==(92,84,108,108)
        assert carry==int(92<x<108 and 84<y<108),(x,y)
for c in range(4):
    for n,k in [(0,0),(2,5),(5,5),(7,3)]:
        def setup(m):
            m[0xc311]=n
            m[0xc391+64*c]=k
        m,_=run(0x2f34,{'IX':0xc300,'C':c},setup)
        assert m[0xc311]==max(0,n-k)
print('49 tests de collision et 16 soustractions validés')
for button in (0,16,32,48):
    for airborne in (0,8):
        def setup(m):
            m[0xc056]=button
            m[0xc301]=airborne
        m,_=run(0x1b6d,{'IX':0xc300},setup)
        if button&32 and not airborne:
            assert m[0xc300]==1 and m[0xc301]==24 and m[0xde04]==0x95
            assert unpack_from('<h',m,0xc30d)[0]==-1024 and unpack_from('<h',m,0xc31c)[0]==56
        else:assert m[0xc301]==airborne and m[0xc300]==0
for speed in (-1150,-1024,-56,0,500,968,1024):
    def setup(m):
        pack_into('<h',m,0xc30d,speed)
        pack_into('<h',m,0xc31c,56)
        pack_into('<H',m,0xc309,100)
    m,_=run(0x1d2f,{'IX':0xc300},setup)
    v=max(-1024,min(1024,speed+56))
    assert unpack_from('<h',m,0xc30d)[0]==v
    assert int.from_bytes(m[0xc308:0xc30b],'little')==25600+v
for button in (0,16,32,48):
    for form in (1,2,3):
        def setup(m):
            m[0xc056]=button
            m[0xc03f]=form
        m,_=run(0x2b01,{'IX':0xc300},setup)
        assert bool(m[0xc301]&32)==bool(button&16 and form!=2)
print('27 tests de saut, vitesse et action validés')
for velocity in (-1024,-257,-1,0,1,255,256,1024):
    def setup(m):
        m[0xc305]=127
        pack_into('<H',m,0xc306,50)
        pack_into('<h',m,0xc30b,velocity)
    m,_=run(0x11b7,{'IX':0xc300},setup)
    assert int.from_bytes(m[0xc305:0xc308],'little')==50*256+127+velocity
for gear,impact in enumerate([2,3,4,6,8,12]):
    for variant in range(6):
        def setup(m):
            m[0xc041]=gear
            m[0xc040]=variant
        m,_=run(0x2ba7,{'IX':0xc300},setup)
        assert m[0xc391]==impact and m[0xc390]==gear and m[0xde04]==0x97,(gear,variant,m[0xc391])
print('8 vitesses X et 36 combinaisons équipement / variante validées')
