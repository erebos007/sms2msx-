from pathlib import Path
import hashlib, subprocess,re,sys
snapshot = '--snapshot' in sys.argv
base=Path(sys.argv[1]).read_bytes()
expected = ('8fd52bfba77267bf40994d7b0b54b5e2e8f91b33790614ee8dd7e2271301aac2'
            if snapshot else 'c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463')
assert hashlib.sha256(base).hexdigest() == expected
if snapshot:
 assert not any(x in sys.argv for x in ('--layered', '--hybrid', '--zone1', '--foreground', '--reserve'))
if '--snapshot-debt' in sys.argv:
 debt = int(sys.argv[sys.argv.index('--snapshot-debt')+1])
 assert snapshot and 0 <= debt <= 7
else:
 debt = None
r=bytearray(base)
def symbols(name):
 opts=(['-DFAST_CLEAN=1'] if name=='hidden_cleanup' and '--fast' in sys.argv else [])+(['-DLAYERED=1'] if '--layered' in sys.argv else [])+([f'-DRESERVE={sys.argv[sys.argv.index("--reserve")+1]}'] if name=='hidden_cleanup' and '--reserve' in sys.argv else [])
 if name=='hidden_cleanup':
  if '--hybrid' in sys.argv:opts.append(f'-DHYBRID={sys.argv[sys.argv.index("--hybrid")+1]}')
  if '--zone1' in sys.argv:opts.append('-DZONE1_ONLY=1')
 if snapshot:opts.append('-DSNAPSHOT=1')
 if '--snapshot-empty' in sys.argv:
  assert snapshot
  if name == 'hidden_cleanup':opts.append('-DSNAPSHOT_EMPTY=1')
 if debt is not None and name == 'hidden_cleanup':opts.append(f'-DSNAPSHOT_DEBT={debt}')
 subprocess.run(['z88dk-z80asm','-b','-m']+opts+[name+'.asm'],check=True)
 b=Path(name+'.bin').read_bytes();sym={k:int(v,16) for k,v in re.findall(r'^(\w+)\s*= \$([0-9A-Fa-f]+)',Path(name+'.map').read_text(),re.M)}
 return b,sym
def patch(off,old,new):
 assert len(new)==len(old) and r[off:off+len(old)]==old,(hex(off),r[off:off+len(old)].hex(),old.hex())
 r[off:off+len(old)]=new
def ptr(a):return a.to_bytes(2,'little')
def bank(a):return 33*16384+a-0x8000
def resident(a):return 31*16384+0x2000+a-0xfc00
b,sym=symbols('hidden_cleanup');assert len(b)<=0x600
stub,st=symbols('hidden_stub');assert len(stub)<=20
patch(bank(0xaa00),b'\xff'*len(b),b)
patch(bank(0xa800),bytes.fromhex('3a69e7'),b'\xc3'+ptr(sym['scroll_entry']))
patch(bank(0xa4b6),bytes.fromhex('c300a9'),b'\xc3'+ptr(sym['draw_guard']))
patch(bank(0xa469),bytes.fromhex('3a90e7'),b'\xc3'+ptr(sym['erase_guard']))
if snapshot:
 for addr in (0xa496,0xa5ea):
  patch(bank(addr),bytes.fromhex('21f003'),b'\xcd'+ptr(sym['live_backup_y']))
 patch(bank(0xa99b),bytes.fromhex('cd69a4'),b'\xcd'+ptr(sym['paint_erase']))
patch(0x78c,b'\xff'*len(stub),stub)
patch(0x40a0-0x4000+0xec4b-0xe800,bytes.fromhex('c31cec'),b'\xc3'+ptr(st['sat_guard']))
patch(resident(0xfc10),bytes.fromhex('3290e7'),b'\xcd'+ptr(st['reset_enter']))
patch(resident(0xfcc7),bytes.fromhex('3269e7'),b'\xcd'+ptr(st['reset_leave']))
if '--foreground' in sys.argv:
 subprocess.run(['z88dk-z80asm','-b',f'-DSERVICE_ADDR={sym["clean_service"]}','hidden_service_stub.asm'],check=True)
 service=Path('hidden_service_stub.bin').read_bytes();assert len(service)<=17
 patch(0x40a0-0x4000+0xec37-0xe800,bytes(len(service)),service)
 sites=[i for i in range(0x1300,0x139d) if r[i:i+3]==bytes.fromhex('cda006')];assert len(sites)==2
 for i in sites:patch(i,bytes.fromhex('cda006'),bytes.fromhex('cd37ec'))
Path(sys.argv[2]).write_bytes(r);print(len(b),len(stub),hashlib.sha256(r).hexdigest())
print({k:hex(v) for k,v in sym.items()});print({k:hex(v) for k,v in st.items()})
