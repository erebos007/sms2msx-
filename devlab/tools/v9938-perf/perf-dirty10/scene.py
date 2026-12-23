"""Original deterministic synthetic scene, 4 independent band identities."""
from pathlib import Path
import json
p=Path(__file__).parent
scenes={}
for profile in ('sparse','mixed','dense'):
    a=[]
    for g in range(121):
        if profile=='sparse': colors=[2,5,(g//12)%16,(g//4)%16]
        elif profile=='mixed': colors=[2,(g//5)%16,(g//2)%16,g%16]
        else: colors=[(g+3*b)%16 for b in range(4)]
        a.append(colors)
    scenes[profile]=a
    (p/f'{profile}.inc').write_text('scene:\n'+''.join('    defb '+','.join(map(str,row))+'\n' for row in a))
(p/'scene.json').write_text(json.dumps(scenes)+'\n')
