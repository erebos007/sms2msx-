import hashlib,sys
from pathlib import Path
r=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(r).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
for a,s in {0x122c:'3a14c1cb67c2620ecdcb073a81c2e6e0c4d90acd6e0acd820add2140c4cdee0b3001c9fd360103cdd90ac9',0xbee:'fd7e121801affd8606fd8611676fcd9d0ccd880c3013cda90ccd880c300bdd362201fd7e00dd7723c9dd362200c9',0xc88:'7cba30047dba3fc9bbc9',0x766:'2100383a5bc1813804fee03802c6201600e6f887cb1287cb1287cb125f1978e6f80f0f5f160019c9',0x74b:'cd6607545d13cdf904e6f0fee0c032a6c23a9cc1b73aa6c2c8afc9'}.items(): assert r[a:a+len(bytes.fromhex(s))]==bytes.fromhex(s),hex(a)
# Source-derived arithmetic model, not CPU execution.
for y in range(224):
 for scroll in range(224):
  s=y+scroll; a=s&255
  if s>=256 or a>=224:a=(a+32)&255
  assert a==(s%224)
def overlap(h,l,d,e):return l>=d if h<d else h<e
for h,l,d,e,w in [(10,20,20,30,True),(10,19,20,30,False),(30,40,20,30,False),(20,20,20,30,True),(250,4,0,8,False),(0,4,250,255,False)]:assert overlap(h,l,d,e)==w
print('PASS 5 opcode signatures, 50176 nominal scroll model cases, 6 overlap model cases')
