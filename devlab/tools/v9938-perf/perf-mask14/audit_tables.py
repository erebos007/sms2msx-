from pathlib import Path
import re
p=Path(__file__).parent
tables=[int(x,16) for x in re.findall(r'\$([0-9a-fA-F]{4})',(p/'coverage.inc').read_text())]
assert len(tables)==32
for x0 in range(4):
 for x1 in range(4):
  for y0 in range(4):
   for y1 in range(4):
    got=tables[4*x0+x1]&tables[16+4*y0+y1]
    expected=sum(1<<(4*y+x) for y in range(4) for x in range(4) if x0<=x<=x1 and y0<=y<=y1)
    assert got==expected,(x0,x1,y0,y1)
print('PASS: all 256 row/column endpoint combinations, including reversed intervals.')
