#!/usr/bin/env python3
"""Verify original-SMS Gearsystem Z80 step traces for 90h/B0h early returns.

Contact classes were deliberately injected into emulator VRAM while the SMS
CPU and original ROM executed without modification. These are not natural
Level01 contact paths.
"""
import argparse
import hashlib
import json
from pathlib import Path

def records(path):
    data={}
    for line in path.read_text().splitlines():
        for key in ('AFTER_CALL','AFTER_AND'):
            if line.startswith(key+' '):
                data[key]=json.loads(line[len(key)+1:])
        if line.startswith('CPU_BRANCH '):
            _,step,raw=line.split(' ',2)
            data.setdefault('CPU_BRANCH',{})[int(step)]=json.loads(raw)
    return data

def verify(path,terrain,call_pc,and_pc,compare_pc,returned_pc,compare_step,return_step):
    data=records(path)
    assert data['AFTER_CALL']['A']==terrain
    assert data['AFTER_CALL']['PC']==call_pc
    assert data['AFTER_AND']['A']==terrain
    assert data['AFTER_AND']['PC']==and_pc
    assert data['CPU_BRANCH'][compare_step]['PC']==compare_pc
    assert data['CPU_BRANCH'][compare_step]['flag_Z'] is True
    assert data['CPU_BRANCH'][return_step]['PC']==returned_pc
    return {'trace_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
            'class_returned_by_0744':terrain,
            'after_call_pc':call_pc,'compare_success_pc':compare_pc,
            'early_ret_destination':returned_pc}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('egg_90_log',type=Path)
    p.add_argument('player_b0_log',type=Path)
    p.add_argument('--output',type=Path)
    a=p.parse_args()
    out={'result':'PASS','method':'ORIGINAL_SMS_Z80_INSTRUMENTED_CONTACT',
         'egg_state13_90':verify(a.egg_90_log,'90','16DD','16DF','16E2','0B55',1,2),
         'player_state03_B0':verify(a.player_b0_log,'B0','11DB','11DD','11DF','0B55',0,1)}
    print(json.dumps(out,indent=2))
    if a.output:a.output.write_text(json.dumps(out,indent=2)+'\n')

if __name__=='__main__':main()
