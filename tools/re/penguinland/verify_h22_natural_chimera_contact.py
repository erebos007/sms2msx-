#!/usr/bin/env python3
"""Verify original-SMS unmodified Chimera START01 3020-frame contact evidence.

Input: local JSON summaries from Gearsystem. This does not require/publish ROM.
"""
import argparse,hashlib,json
from pathlib import Path

SHA_ROM='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
SHA_MOVIE='ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2'

p=argparse.ArgumentParser(description=__doc__)
p.add_argument('replay',type=Path)
p.add_argument('breakpoint',type=Path)
a=p.parse_args()
m=json.loads(a.replay.read_text())
b=json.loads(a.breakpoint.read_text())
assert m['rom_sha256']==b['rom_sha256']==SHA_ROM
assert m['movie_sha256']==b['movie_sha256']==SHA_MOVIE
events=[(f,k,act) for f,k,act in m['changes']]
assert (2808,'2','press') in events
assert (2839,'2','release') in events
cap={r['frame']:r for r in m['captures']}
for f in (1497,1959,2673,2807,2808,2809,2810,2820,2838,2839,2840,2900,3019):assert f in cap
assert cap[2808]['player']['state']==2
assert cap[2808]['player']['x']==0x7A40
assert cap[2808]['player']['y']==0x5000
assert cap[2809]['player']['state']==4
assert cap[2809]['player']['x']==0x7800
assert cap[2809]['ram']['C114']==0x20
assert cap[2900]['player']['state']==2
assert cap[2900]['player']['y']==0x3000
for frame in (2808,2809,2810,2820,2838,2839,2840,2900):
    r=cap[frame]
    assert r['ram']['C29C']==r['ram']['C29D']==0
    for special in ('80','90','A0','B0','C0'):
        assert r['classes'].get(special,0)==0
assert cap[2810]['classes']['20']==336 and cap[2810]['classes']['60']==16
assert cap[2820]['classes']['20']==332 and cap[2820]['classes']['60']==20
assert b['frame']==2808 and b['cpu']['PC']=='0F42'
assert b['cpu']['A']=='20' and b['cpu']['BC']=='3A98'
assert b['cpu']['IY']=='C400' and b['ram']['ram']['C114']==0x20
assert b['step']['frames_executed']==0 and b['step']['success'] is False
print('PASS: 3020-frame natural Chimera original SMS replay, Button2 class20 PC0F42 and actor 02→04→02')
print(json.dumps({'rom_sha256':SHA_ROM,'movie_sha256':SHA_MOVIE,
                  'replay_sha256':hashlib.sha256(a.replay.read_bytes()).hexdigest(),
                  'breakpoint_sha256':hashlib.sha256(a.breakpoint.read_bytes()).hexdigest()},indent=2))
