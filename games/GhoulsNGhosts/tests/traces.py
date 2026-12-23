"""Fusionner trois journaux SMS Plus GX dans un dossier de travail vide."""
import sys
from pathlib import Path
if len(sys.argv)!=4:sys.exit('traces.py pad.log idle.log release.log')
trace={}
positions=['parcours,trame,x,y,maintenu,appui,banque,profil']
for name,path in zip(('pad','idle','release'),sys.argv[1:]):
    events=[]
    for row in Path(path).read_text().splitlines():
        if not row:continue
        tag,*values=row.split()
        if tag=='F': frame=values[0]
        if tag=='STATE':events.append(frame+' '+values[0])
        if tag=='TRACE':trace[values[0]]=values[1]
        if tag=='POS':positions.append(','.join([name,frame]+values))
    if frame!='5999' or not events:raise ValueError(name)
    Path(name+'.txt').write_text('\n'.join(events)+'\n')
Path('positions.csv').write_text('\n'.join(positions)+'\n')
Path('trace.txt').write_text(''.join(f'{x} {y}\n' for x,y in trace.items()))
