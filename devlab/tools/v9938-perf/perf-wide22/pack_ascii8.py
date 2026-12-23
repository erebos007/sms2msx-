"""Pack the fixed 32KiB bootstrap/code/atlas and true bank-4 resources into 64KiB."""
from pathlib import Path
import sys
p=Path(sys.argv[1])
base=p.read_bytes()
assert len(base)==32768
resources=Path('map.bin').read_bytes()+Path('bitmap.bin').read_bytes()
assert len(resources)==384 and base[3*8192:3*8192+384]!=resources
bank4=resources+bytes([0xff])*(8192-len(resources))
p.write_bytes(base+bank4+bytes([0xff])*(3*8192))
assert p.stat().st_size==65536
