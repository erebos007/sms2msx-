import hashlib,sys
from pathlib import Path
r=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(r).hexdigest()=='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
sigs={0x179e:'fd360120fd360358fd360418fd360201fd360680fd360902fd360a08affd770ffd7710fd770dfd770efd7705fd770bfd770cc9',0x17d1:'cd1b1b2a47c4fd7507fd7408c9',0x1b9a:'9e17d117',0x4219:'fd7e02b7c8dd2100c4cd8c0bd03e8e3203ddfd7e20fe02280afe032812fe04281d1822',0x4248:'3a86c4c6103286c43e0132a8c21807',0x16e3:'3a86c4c608fd960630123a5cc1fe3d302a'}
for a,s in sigs.items():assert r[a:a+len(bytes.fromhex(s))]==bytes.fromhex(s),hex(a)
for y,e,w in [(128,136,True),(128,137,False),(144,150,True),(248,0,True),(248,1,False)]:assert (((y+8)&255)>=e)==w
print('PASS 6 signatures; 5 threshold model vectors')
