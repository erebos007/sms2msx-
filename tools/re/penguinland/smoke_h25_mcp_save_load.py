#!/usr/bin/env python3
"""Smoke test Gearsystem 3.9.25 MCP save_state/load_state on private original SMS ROM.

Requires locally extracted SDL3 and sndio runtime via --lib-dir (repeat twice).
No system installation, network, ROM upload, or GitHub Actions. This tests
only a 2+1-frame boot; it does NOT capture the Level01 frame2858 counterfactual.
"""
import argparse
import hashlib
import json
import os
import select
import subprocess
import time
from pathlib import Path

SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--rom',type=Path,required=True)
parser.add_argument('--emulator',type=Path,required=True)
parser.add_argument('--lib-dir',type=Path,action='append',default=[])
a=parser.parse_args()
rom=a.rom.read_bytes()
assert len(rom)==131072 and hashlib.sha256(rom).hexdigest()==SHA
env=os.environ.copy()
if a.lib_dir: env['LD_LIBRARY_PATH']=':'.join(str(p.resolve()) for p in a.lib_dir)
env['SDL_VIDEODRIVER']='dummy'
env['SDL_AUDIODRIVER']='dummy'
proc=subprocess.Popen([str(a.emulator.resolve()),'--headless','--mcp-stdio',str(a.rom.resolve())],
                      stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,
                      env=env,bufsize=0)
serial=0
pending=b''

def rpc(method,params=None):
    global serial,pending
    serial+=1
    ident=serial
    request={'jsonrpc':'2.0','id':ident,'method':method}
    if params is not None:request['params']=params
    proc.stdin.write((json.dumps(request)+'\n').encode())
    proc.stdin.flush()
    deadline=time.monotonic()+12
    while time.monotonic()<deadline:
        while b'\n' in pending:
            ln,pending=pending.split(b'\n',1)
            try: obj=json.loads(ln)
            except json.JSONDecodeError:continue
            if obj.get('id')==ident:return obj
        if select.select([proc.stdout],[],[],0.1)[0]:
            pending+=os.read(proc.stdout.fileno(),300000)
    raise TimeoutError(method)

def tool(name,arguments=None):
    response=rpc('tools/call',{'name':name,'arguments':arguments or {}})
    assert 'result' in response,response
    result=response['result']
    assert not result.get('isError'),response
    texts=[e['text'] for e in result.get('content',[]) if e.get('type')=='text']
    return json.loads(texts[0]) if texts else result

try:
    init=rpc('initialize',{'protocolVersion':'2025-03-26','capabilities':{},
          'clientInfo':{'name':'sms2msx-re-h25-checkpoint','version':'1'}})
    assert 'result' in init
    proc.stdin.write(b'{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
    proc.stdin.flush()
    assert tool('debug_step_frame',{'frames':2,'mode':'sync'})['frames_executed']==2
    before=tool('get_z80_status')
    assert tool('save_state')['success']
    assert tool('debug_step_frame',{'frames':1,'mode':'sync'})['frames_executed']==1
    advanced=tool('get_z80_status')
    assert advanced['BC']!=before['BC']
    assert tool('load_state')['success']
    restored=tool('get_z80_status')
    assert restored==before,(before,restored)
    print('PASS: original SMS Gearsystem save/load restores all Z80 status fields after one intervening frame')
finally:
    proc.terminate()
    try:proc.wait(timeout=3)
    except subprocess.TimeoutExpired:proc.kill();proc.wait()
