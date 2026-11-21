#!/usr/bin/env python3
"""Verify no-injection original SMS class20 Button2 2x2 terrain destruction capture."""
import argparse,hashlib,json
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
MOVIE_SHA='ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2'
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('capture',type=Path)
a=p.parse_args()
obj=json.loads(a.capture.read_text())
assert obj['rom_sha256']==ROM_SHA
assert obj['movie_sha256']==MOVIE_SHA
rows=obj['frames']
assert len(rows)==93 and [x['frame'] for x in rows]==list(range(2808,2901))
lookup={x['frame']:x for x in rows}
phases={2808:['2104','2105','2106','2107'],
        2811:['611C','611D','611E','611F'],
        2823:['6120','6121','6122','6123'],
        2835:['6124','6125','6126','6127'],
        2847:['6128','6129','612A','612B'],
        2859:['012C','012D','012E','012F'],
        2871:['0130','0131','0132','0133']}
assert all(lookup[fr]['words']==words for fr,words in phases.items())
actual=[x['frame'] for i,x in enumerate(rows) if i==0 or x['words']!=rows[i-1]['words']]
assert actual==list(phases)
assert all(b-a==12 for a,b in zip(actual[1:],actual[2:]))
assert lookup[2808]['c292']==0 and lookup[2809]['c292']==1
assert all(lookup[fr]['c290']==0x3A98 for fr in range(2809,2871))
assert lookup[2871]['c292']==0 and lookup[2871]['c290']==0
assert lookup[2900]['words']==phases[2871]
assert all(x['c29c']==x['c29d']==0 for x in rows)
for f,state in ((2808,2),(2809,4),(2848,4),(2849,2),(2900,2)):
    assert lookup[f]['player_state']==state
for f,state in ((2808,0x12),(2858,0x12),(2859,0x13),(2875,0x13),(2876,0x12)):
    assert lookup[f]['egg_state']==state
print('PASS: natural SMS Button2 class20 20→60→00 exact 12-frame phase boundaries, actor states')
print('capture_sha256',hashlib.sha256(a.capture.read_bytes()).hexdigest())
