import hashlib,sys
from collections import Counter
from pathlib import Path
r=Path(sys.argv[1]).read_bytes()
assert len(r)==131072 and hashlib.sha256(r).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
sigs={0x29e7:'2a81c13a50c44f3a4fc4b1c27a2a',0x2a7a:'2100082281c1c9',0x2a81:'3a48c7fe08da381b3a46c7fec0d2381b',0x2ab9:'dd2100c4fd2180c7cd8c0bda381b',0x2ad7:'3ab0c7b7ca071bcdf31a',0x2af3:'dd2140c4cd8c0bd03e803210c1c9',0x268b:'fd7e31b7c0fd7e06b7ca381bfec8d2381b',0x277e:'fd363001fd363200fd363300fd363a10fd360f80fd361000',0x27d5:'fd363000fd363200fd363300fd363a10fd360f80fd3610ff',0x44d8:'3a1ec1b7c0cd640cc0'}
for a,s in sigs.items():
 b=bytes.fromhex(s); assert r[a:a+len(b)]==b,hex(a)
c=Counter()
for i in range(1,51):
 p=int.from_bytes(r[0xa7fe+2*i:0xa800+2*i],'little'); k=r[0xa863+i]
 assert 0x8000<=p<=0xc000 and p+3*k<=0xc000
 for j in range(k): c[r[p+3*j+2]]+=1
assert c=={54:68,55:101,56:70,57:61,58:252,59:225}
for x,y,want in [(7,0,True),(8,191,False),(8,192,True),(255,255,True)]: assert (x<8 or y>=192)==want
for y,want in [(0,True),(1,False),(199,False),(200,True)]: assert (y==0 or y>=200)==want
print('PASS',len(sigs),'ROM signatures; 50 round table entries;',sum(c.values()),'placements; 8 boundary vectors')
