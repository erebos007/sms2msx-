"""Conservative SMS bank extraction and verified assembly."""
from collections import deque
from hashlib import sha256
from pathlib import Path
import json,re,sys,csv
from collections import defaultdict
from skoolkit.traceutils import disassemble
from skoolkit.z80 import Assembler

SIZE=16384
asm=Assembler()

def require(condition,msg):
    if not condition: raise SystemExit(msg)

def origin(b):
    return min(b,2)*SIZE

def extract(source,folder,trace=None,controlled=None):
    raw=source.read_bytes()
    require(raw and len(raw)%SIZE==0,'Taille non multiple de 16 Kio')
    folder.mkdir(exist_ok=True)
    require(not list(folder.glob('*.asm')) and not (folder/'manifest.json').exists(),'Projet existant')
    notes=folder/'notes.json'
    if not notes.exists():notes.write_text('{}\n')
    comments={int(k,16):v for k,v in json.loads(notes.read_text()).items()}
    seeds={0,56,102}
    normal,forced=set(),set()
    ram=defaultdict(list)
    coverage=[]
    for path,seen in [(trace,normal),(controlled,forced)]:
        if path is None:continue
        for line in path.read_text().splitlines():
            if not line.strip():continue
            off,pc=(int(v,16) for v in line.split())
            require(0<=off<len(raw) and origin(off//SIZE)+off%SIZE==pc,'Mapper incompatible')
            seeds.add(off)
            seen.add(off)
    forced-=normal
    observed=normal|forced
    protected=set()
    rules=folder/'data.json'
    if rules.exists():
        for item in json.loads(rules.read_text()):
            lo,hi=item['offset'],item['end']
            require(0<=lo<hi<=len(raw),'Plage de données incorrecte')
            protected.update(range(lo,hi))
    require(not protected.intersection(normal|forced),'Conflit entre données et trace')

    count=len(raw)//SIZE
    for bank in range(count):
        start=bank*SIZE
        base=origin(bank)
        data=raw[start:start+SIZE]
        mem=bytes(base)+data+bytes(65536)
        todo=deque(sorted(x-start for x in seeds if start<=x<start+SIZE))
        code={}
        used=set()
        while todo:
            i=todo.popleft()
            while 0<=i<SIZE and i not in used:
                if data[i:i+4] in (bytes(4),bytes([255])*4) and start+i not in seeds:break
                op,n=disassemble(mem,base+i)
                if any(start+j in protected or (j!=i and start+j in observed) for j in range(i,i+n)):break
                if i+n>SIZE or op.startswith('DEF') or used.intersection(range(i,i+n)):break
                if bytes(asm.assemble(op,base+i))!=data[i:i+n]:break
                code[i]=(op,n)
                used.update(range(i,i+n))
                m=re.match(r'(?:JP|JR|DJNZ|CALL|RST) .*\$([0-9A-F]+)$',op)
                if m:todo.append(int(m[1],16)-base)
                if op in ('RET','RETI','RETN') or op.startswith(('JP $','JR $','JP (')):break
                i+=n
        decoded={start+i for i in code}
        seen={x for x in normal|forced if start<=x<start+SIZE}
        coverage.append([bank,len(code),len(used),len(decoded&normal),len(decoded&forced),len(seen-decoded)])
        lines=[]
        i=0
        while i<SIZE:
            if i in code:op,n=code[i]
            else:
                n=1
                while n<16 and i+n<SIZE and i+n not in code and start+i+n not in comments:n+=1
                op='DEFB '+','.join(f'${x:02X}' for x in data[i:i+n])
            note=' '.join(comments.get(start+i,'').splitlines())
            if i in code:
                mark='*' if start+i in normal else '~' if start+i in forced else '?'
                note=mark+' '+note
                for address in re.findall(r'\(\$([CD][0-9A-F]{3})\)',op):
                    ram[int(address,16)].append(f'{bank:02X}:{base+i:04X}')
            lines.append(f'    {op} ; {base+i:04X} {note}'.rstrip())
            i+=n
        (folder/f'{bank:03d}.asm').write_text('\n'.join(lines)+'\n')
    with (folder/'ram.csv').open('w',newline='') as f:
        writer=csv.writer(f)
        writer.writerow(['adresse','symbole','references_directes'])
        for a in range(49152,57344):writer.writerow([f'{a:04X}',f'R_{a:04X}',' '.join(ram[a])])
    with (folder/'coverage.csv').open('w',newline='') as f:
        writer=csv.writer(f)
        writer.writerow('banque instructions octets normales controlees non_decodees'.split())
        writer.writerows(coverage)
    (folder/'manifest.json').write_text(json.dumps(dict(banks=count,sha256=sha256(raw).hexdigest()),indent=2))

def build(folder,dest):
    meta=json.loads((folder/'manifest.json').read_text())
    out=bytearray()
    for b in range(meta['banks']):
        pc=origin(b)
        for line in (folder/f'{b:03d}.asm').read_text().splitlines():
            op=line.partition(';')[0].strip()
            if not op:continue
            chunk=asm.assemble(op,pc)
            require(chunk,f'Banque {b}, instruction invalide {op}')
            pc+=len(chunk)
            out.extend(chunk)
        require(pc==origin(b)+SIZE,f'Taille banque {b}')
    require(sha256(out).hexdigest()==meta['sha256'],'SHA-256 différent')
    with dest.open('xb') as f:f.write(out)

def check(a,b):
    x,y=a.read_bytes(),b.read_bytes()
    if x!=y:
        first=next((i for i,(u,v) in enumerate(zip(x,y)) if u!=v),min(len(x),len(y)))
        sys.exit(f'Première différence à 0x{first:X}')
    print(len(x),sha256(x).hexdigest())

if __name__=='__main__':
    cmd,*paths=sys.argv[1:]
    {'extract':extract,'build':build,'check':check}[cmd](*map(Path,paths))
