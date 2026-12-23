from pathlib import Path
import hashlib,sys
r=bytearray(Path(sys.argv[1]).read_bytes());assert hashlib.sha256(r).hexdigest()=='9d40cc3abdba157b9440e70ee12a257789d4e318931d3fb2d94dfcb22f6da4ff'
# initial seed HMMM to page 1. Keep the wait and all state initialisation.
p=bytes.fromhex('21 6a ff cd 5c ff cd 45 ff 20 fb');i=r.find(p,0x7e000,0x7e400);assert i>=0 and r.find(p,i+1,0x7e400)==-1
r[i+3:i+6]=bytes(3)
# Skip cache hit lookup result; part stays unchanged and both edge tiles upload.
p=bytes.fromhex('e1 b7 28 10 32 88 ff 47 0f 0f 0f 32 83 ff');j=r.find(p,0x7e000,0x7e400);assert j>=0 and r.find(p,j+1,0x7e400)==-1
r[j+1]=0xaf
print(hex(i+3),hex(j+1),hashlib.sha256(r).hexdigest());Path(sys.argv[2]).write_bytes(r)
