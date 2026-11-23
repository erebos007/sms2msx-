#!/usr/bin/env python3
"""Validate original SMS natural class40 rock push and delayed bear crush.

Use with private original SMS ROM, user Chimera project, and local Gearsystem
capture JSONs. No copyrighted ROM or savestate data is distributed.
"""
import argparse,hashlib,json
from pathlib import Path
ROM='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOV='972d40b12fcb9dca21e454de7d0b977d58c325405536425be5abc686c42dd0e3'
p=argparse.ArgumentParser(description=__doc__)
for field in ('rom','chimera','native_frames','framewise','class40_counterfactual','impact_counterfactual'):p.add_argument(field,type=Path)
a=p.parse_args()
assert len(a.rom.read_bytes())==131072 and hashlib.sha256(a.rom.read_bytes()).hexdigest()==ROM
assert hashlib.sha256(a.chimera.read_bytes()).hexdigest()==MOV
native=json.loads(a.native_frames.read_text());framewise=json.loads(a.framewise.read_text())
control=json.loads(a.class40_counterfactual.read_text());impact=json.loads(a.impact_counterfactual.read_text())
assert all(o['rom_sha256']==ROM and o['movie_sha256']==MOV for o in (native,framewise,control,impact))
n={int(k):v for k,v in native['frames'].items()}
f={x['frame']:x for x in framewise['frames']}
assert n[4980]['class_count']['40']==4
assert all(n[fr]['class_count']['40']==0 for fr in (5004,5020,5240))
def actor(fr,slot):return next((x for x in f[fr]['actors'] if x['slot']==slot),None)
assert actor(5002,3) is None and actor(5003,3)['state']==0x22
assert actor(5017,3)['state']==0x22 and actor(5018,3)['state']==0x25
assert actor(5018,3)['x']==136 and actor(5018,3)['y']==160
assert actor(5038,3)['y']==207.5 and actor(5039,3) is None
assert all(f[fr]['words']['3CA4']=='0841' for fr in (4980,5000,5003))
assert all(f[fr]['words']['3CA4']=='3C03' for fr in (5004,5018,5039))
assert actor(5162,8)['state']==0x31 and actor(5164,8) is None
def at(tag,fr):return next(x for x in control['variants'][tag] if x['f']==fr)
assert at('normal',5164)['actors']['08']['state']==0
assert at('remove_class40',5164)['actors']['08']['state']==0x31
assert at('normal',5164)['first_1024_ram'][0x117*2:0x117*2+2]=='02'
assert at('remove_class40',5164)['first_1024_ram'][0x117*2:0x117*2+2]=='00'
d={tag:{x['frame']:x for x in impact['records'] if x['name']==tag} for tag in ('normal','disable_rock','disable_bear')}
assert d['normal'][5032]['bear']['x']==145
assert d['disable_rock'][5032]['bear']['x']<145
assert d['normal'][5032]['bear']['raw']!=d['disable_rock'][5032]['bear']['raw']
assert d['disable_rock'][5035]['rock']['state']==0
assert d['disable_bear'][5035]['bear']['state']==0
assert d['normal'][5035]['rock']['state']==0x25
print('PASS H32: 40→00 rock actor22→25, bear hit, score +200, bear cleanup, 2 counterfactuals')
