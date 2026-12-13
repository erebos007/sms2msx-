"""Assemble chaque banque à son adresse CPU et vérifie l'image complète."""
from pathlib import Path
import hashlib,sys,re
from skoolkit.z80 import Assembler
root=Path(__file__).resolve().parent
asm=Assembler()
ram={}
for line in (root/'src/ram.inc').read_text().splitlines():
    name,value=line.split(' EQU ')
    if name in ram:raise ValueError(name)
    ram[name]=value
out=bytearray()
for b in range(16):
    pc=min(b,2)*16384
    lines=(root/f'src/bank{b:02X}.asm').read_text().splitlines()
    labels={}
    for line in lines:
        if ':' in line.split(';')[0]:
            key=line.split(':')[0]
            if key in labels: raise ValueError(key)
            labels[key]=int(line.split(';')[1].strip()[:4],16)
    for i,line in enumerate(lines,1):
        op=line.split(';')[0].strip()
        if not op: continue
        if op.endswith(':'):
            if pc!=labels[op[:-1]]: raise ValueError(line)
            continue
        op=re.sub(r'\bL_[A-Z0-9_]+',lambda m:f'${labels[m[0]]:04X}',op)
        op=re.sub(r"\bR_[A-Z0-9_]+",lambda m:ram[m[0]],op)
        data=asm.assemble(op,pc)
        if not data: raise ValueError((b,i,line))
        out.extend(data)
        pc+=len(data)
    if len(out)!=(b+1)*16384: raise ValueError(f'Taille banque {b}')
digest=hashlib.sha256(out).hexdigest()
print(len(out),digest)
if digest!='19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb': sys.exit("SHA-256 différent")
if len(sys.argv)>1 and out!=Path(sys.argv[1]).read_bytes(): sys.exit("Référence différente")
(root/'GNG-v1.2.sms').write_bytes(out)
