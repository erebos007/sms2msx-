"""Contrôles reproductibles et export PSG. Les nombres JSON sont décimaux."""
import json,struct,sys,tempfile,shutil,re
from pathlib import Path
from skoolkit.simulator import Simulator
from skoolkit.simutils import PC,SP,F
from sms import build,check,require

def validate(reference,project):
    with tempfile.TemporaryDirectory() as tmp:
        base=Path(tmp)
        for f in [project/'manifest.json',*project.glob('*.asm')]:
            shutil.copyfile(f,base/f.name)
        out=base/'test.sms'
        build(base,out)
        check(reference,out)
        out.unlink()
        for f in sorted(base.glob('*.asm')):
            text=f.read_text()
            match=re.search(r'(?m)^\s*DEFB \$([A-F0-9]{2})',text)
            if match:
                f.write_text(text[:match.start(1)]+f'{int(match[1],16)^1:02X}'+text[match.end(1):])
                break
        else:
            f=base/'000.asm'
            lines=f.read_text().splitlines()
            from sms import asm
            data=bytearray(asm.assemble(lines[0].split(';')[0].strip(),0))
            data[0]^=1
            lines[0]='DEFB '+','.join(map(str,data))
            f.write_text('\n'.join(lines))
        try:build(base,out)
        except SystemExit as exc:
            if str(exc)!='SHA-256 différent':raise
        else:raise ValueError('Mutation acceptée')
        require(not out.exists(),'Sortie inattendue')
        print('Mutation rejetée')

def routines(reference,cases):
    raw=reference.read_bytes()
    tests=json.loads(cases.read_text())
    require(tests,'Liste vide')
    for num,test in enumerate(tests,1):
        bank=test.get('bank',2)
        rom=raw[:32768]+raw[bank*16384:(bank+1)*16384]
        require(bank>=0 and len(rom)==49152,'Banque absente')
        mem=bytearray(rom+bytes(16384))
        for key,value in test.get('ram',{}).items():
            require(49152<=int(key)<57342,'Adresse RAM')
            mem[int(key)]=value
        mem[57342:57344]=b'\xff\xff'
        sim=Simulator(mem,{**test.get('registers',{}),'SP':57342})
        regs=sim.registers
        regs[PC]=test['pc']
        for _ in range(100000):
            if regs[PC]==65535:break
            sim.opcodes[mem[regs[PC]]]()
        require(regs[PC]==65535,f'Cas {num} sans retour')
        require(test.get('expect') or 'carry' in test,'Résultat attendu absent')
        for key,value in test.get('expect',{}).items():
            require(mem[int(key)]==value,f'Cas {num}, adresse {key}')
        if 'carry' in test:require(regs[F]&1==test['carry'],f'Cas {num}, retenue')
    print(len(tests),'cas validés')

def vgm(log,out):
    stream=bytearray()
    frames=0
    for line in log.read_text().splitlines():
        fields=line.split()
        if not fields:continue
        if fields[0]=='F':
            require(int(fields[1])==frames,'Ordre des trames')
            if frames:stream.append(98)
            frames+=1
        elif fields[0]=='PSG':stream.extend([80,int(fields[1],16)])
    require(frames and len(stream)>frames-1,'Journal sans trame ou sans PSG')
    stream.extend([98,102])
    header=bytearray(64)
    header[:4]=b'Vgm '
    struct.pack_into('<III',header,4,60+len(stream),0x150,3579545)
    struct.pack_into('<I',header,24,735*frames)
    struct.pack_into('<I',header,36,60)
    struct.pack_into('<HB',header,40,9,16)
    struct.pack_into('<I',header,52,12)
    with out.open('xb') as f:f.write(header+stream)

if __name__=='__main__':
    cmd,*paths=sys.argv[1:]
    {'validate':validate,'routines':routines,'vgm':vgm}[cmd](*map(Path,paths))
