from pathlib import Path
import hashlib, subprocess,re,sys
base=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(base).hexdigest() in ('c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463','9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff')
tail='--tail' in sys.argv
advance='--advance' in sys.argv
subprocess.run(['z88dk-z80asm','-b','-m']+(['-DTAIL=1'] if tail else [])+(['-DDIRECT=1'] if '--direct' in sys.argv else [])+(['-DADVANCE=1'] if advance else [])+['paint_pipeline.asm'],check=True)
sym={k:int(v,16) for k,v in re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',Path('paint_pipeline.map').read_text(),re.M)}
b=Path('paint_pipeline.bin').read_bytes();assert len(b)<=0x600
r=bytearray(base)
def patch(addr,expected,new):
 i=33*16384+addr-0x8000
 assert r[i:i+len(expected)]==expected,(hex(addr),r[i:i+len(expected)].hex(),expected.hex())
 assert len(new)==len(expected)
 r[i:i+len(new)]=new
def jump(addr,expected,label,op=0xc3):
 old=bytes.fromhex(expected);a=sym[label];patch(addr,old,bytes((op,a&255,a>>8))+bytes(len(old)-3))
patch(0xaa00,b'\xff'*len(b),b)
jump(0xa53f,'32a7e71805','q_begin')
jump(0xa544,'3e0232a7e7','q_filter')
jump(0xa646,'3ed012c9','q_done')
jump(0xa5f8,'cd1ba4','q_send',0xcd)
jump(0xa630,'cd1ba4','q_send',0xcd)
jump(0xa7ab,'cdb3a7','q_draw_cell',0xcd)
if advance: jump(0xa640,'7dfec0da55a5','q_advance')
if tail:
 subprocess.run(['z88dk-z80asm','-b',f'-DTAIL_ADDR={sym["q_tail"]}','tail_stub.asm'],check=True)
 stub=Path('tail_stub.bin').read_bytes();assert len(stub)<=20
 assert r[0x78c:0x78c+len(stub)]==b'\xff'*len(stub)
 r[0x78c:0x78c+len(stub)]=stub
 off=0x40a0-0x4000+0xec4b-0xe800
 assert r[off:off+3]==bytes.fromhex('c31cec'),(hex(off),r[off:off+3].hex())
 r[off:off+3]=bytes.fromhex('c3ecee')
Path(sys.argv[2]).write_bytes(r)
print(len(b),hashlib.sha256(r).hexdigest(),{k:hex(v) for k,v in sym.items() if k.startswith('q_') or k=='vdpq_issue'})
