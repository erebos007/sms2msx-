#!/usr/bin/env python3
"""Validate actor collision (not class40) from original SMS Gearsystem Chimera trace."""
import argparse,hashlib,json,zipfile
from pathlib import Path
ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOVIE_SHA='12ff47df483b25f6b949deddc66f201b0024f5f33dea9c643275c4eb435391b2'
def main():
 p=argparse.ArgumentParser(description=__doc__)
 for arg in ('rom','chimera','natural_trace','actor_counterfactual'):p.add_argument(arg,type=Path)
 a=p.parse_args()
 rom=a.rom.read_bytes();mov=a.chimera.read_bytes()
 assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==ROM_SHA
 assert hashlib.sha256(mov).hexdigest()==MOVIE_SHA
 with zipfile.ZipFile(a.chimera) as z:
  assert len(z.read('input.input').splitlines())==2094
 assert rom[0x2FA3:0x2FB0]==bytes.fromhex('dd2100c4cd8c0bd0dd36010ac9')
 trace=json.loads(a.natural_trace.read_text())
 assert trace['rom_sha256']==ROM_SHA and trace['movie_sha256']==MOVIE_SHA
 frames={int(k):v for k,v in trace['frames'].items()}
 assert [frames[f]['player']['state'] for f in (1685,1686,1687,1688)]==[2,10,11,11]
 assert all(frames[f]['c15b']==0x20 for f in (1685,1686,1687,1688))
 expected={('3CA4','4108'),('3CA6','4109'),('3CE4','410A'),('3CE6','410B')}
 for f in (1685,1686,1687,1688):
  assert {(x['addr'],x['word']) for x in frames[f]['class40']}==expected
  assert frames[f]['c292']==frames[f]['c29c']==frames[f]['c29d']==0
 ctr=json.loads(a.actor_counterfactual.read_text())
 assert ctr['rom_sha256']==ROM_SHA and ctr['movie_sha256']==MOVIE_SHA
 natural=ctr['variants']['natural']
 disable=ctr['variants']['disable_actor_C5C0']
 assert natural['player_state_before']==disable['player_state_before']==2
 assert natural['player_state_after']==0x0A
 assert disable['player_state_after']==2
 assert natural['actor_c5c1_before']==disable['actor_c5c1_before']==0x33
 assert natural['actor_c5c1_after']==0x33 and disable['actor_c5c1_after']==0
 assert natural['player_x_after']==disable['player_x_after']==0x7460
 assert natural['actor_x_after']==0x7800 and natural['actor_y_after']==0x7400
 print('PASS H30: original-SMS no-injection actor C5C0 state33 collision sets player0A; controlled actor removal blocks it; class40 unchanged')
if __name__=='__main__':main()
