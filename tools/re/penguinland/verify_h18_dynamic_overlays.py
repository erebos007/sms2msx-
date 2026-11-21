#!/usr/bin/env python3
"""Analyze captured original-SMS Gearsystem per-frame VRAM and state telemetry.

The original source ROM is private. This script reads capture JSON only.
It distinguishes effective service invocations from displayed frames.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROM_SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'

def check(path,initial,intermediate,restored,timer,restore_frame,paused_expected):
    data=json.loads(path.read_text())
    assert data['status']=='instrumented' and data['rom_sha']==ROM_SHA
    rows=data['frames']
    assert rows[0]['frame']==1497 and rows[1]['frame']==1498
    assert all(b['frame']==a['frame']+1 for a,b in zip(rows,rows[1:]))
    assert rows[0]['class']==[initial]*4
    assert rows[1]['class']==[intermediate]*4 and rows[1][timer]==32
    first_restore=next(r for r in rows[2:] if r['class']==[restored]*4)
    assert first_restore['frame']==restore_frame and first_restore[timer]==0
    assert all(r['class']==[intermediate]*4 for r in rows[1:] if r['frame']<restore_frame)
    paused=[a['frame'] for a,b in zip(rows,rows[1:]) if a['frame']>=1498
            and a[timer]>0 and b[timer]==a[timer]]
    assert len(paused)==paused_expected
    assert all(r['c15a']==1 for r in rows if r['frame'] in paused)
    assert restore_frame-1498==32+len(paused)
    for a,b in zip(rows[1:],rows[2:]):
        if b['frame']>restore_frame:break
        assert b[timer] in (a[timer],a[timer]-1)
    return {'capture_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
            'activation_frame':1498,'restoration_frame':restore_frame,
            'elapsed_frames':restore_frame-1498,'timer_services':32,'scroll_pauses':paused,
            'phase_words':{'injected':rows[0]['words'],
                           'original_written':rows[1]['words'],
                           'original_restored':first_restore['words']},
            'actor_state_transitions':{actor:[{'frame':r['frame'],'state':r[actor]['state']}
                       for i,r in enumerate(rows) if i==0 or r[actor]['state']!=rows[i-1][actor]['state']]
                       for actor in ('player','egg')}}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('a0_json',type=Path)
    p.add_argument('c80_json',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    report={'rom_sha256':ROM_SHA,'method':'instrumented_original_SMS_CPU_and_VDP',
            'experiments':{
               'A0_B0_A0':check(a.a0_json,0xA0,0xB0,0xA0,'c29d',1530,0),
               '80_90_80':check(a.c80_json,0x80,0x90,0x80,'c29c',1539,9)}}
    print('PASS: both 2x2 mutations, 32 service ticks, nine scroll pauses, frame-accurate VRAM states')
    print(json.dumps(report,indent=2))
    if a.output:
        a.output.write_text(json.dumps(report,indent=2)+'\n')

if __name__=='__main__':main()
