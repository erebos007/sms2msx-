#!/usr/bin/env python3
"""Verify private SMS ROM and Gearsystem 3.9.25 runtime; optionally discover MCP tools.

Only source assets supplied by operator are read. No workflows, no ROM upload,
no emulator test is claimed on a failed dependency probe. The manifest contains
hashes and minimal diagnostics, not proprietary ROM bytes.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
import select
import subprocess
import sys
import time
from pathlib import Path

EXPECTED_ROM_SHA = '4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
EXPECTED_ROM_SIZE = 131072


def sha256(path: Path) -> str:
    h=hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda:f.read(128*1024),b''):
            h.update(block)
    return h.hexdigest()


def mcp_rpc(proc: subprocess.Popen, request: dict, timeout: float) -> dict:
    assert proc.stdin is not None and proc.stdout is not None
    proc.stdin.write((json.dumps(request, separators=(',',':'))+'\n').encode())
    proc.stdin.flush()
    end=time.monotonic()+timeout
    # stdout is unbuffered; each MCP stdio frame is one JSON document line.
    buf=bytearray()
    while time.monotonic()<end:
        if proc.poll() is not None:
            raise RuntimeError('Gearsystem terminated before returning MCP reply')
        ready,_,_=select.select([proc.stdout],[],[],min(0.25,max(0,end-time.monotonic())))
        if not ready:
            continue
        part=os.read(proc.stdout.fileno(),8192)
        if not part:
            raise RuntimeError('MCP stdout closed without reply')
        buf.extend(part)
        while b'\n' in buf:
            line,_,remainder=buf.partition(b'\n')
            buf[:]=remainder
            try: msg=json.loads(line)
            except json.JSONDecodeError: continue
            if msg.get('id')==request.get('id'):
                return msg
    raise TimeoutError(f'Gearsystem MCP timeout after {timeout}s')


def main() -> int:
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument('--rom',type=Path,required=True)
    a.add_argument('--emulator',type=Path,required=True)
    a.add_argument('--output',type=Path,required=True)
    a.add_argument('--discover-mcp',action='store_true',help='Connect via stdio, enumerate MCP tools; do not advance a frame')
    args=a.parse_args()
    manifest={'schema':1,'status':'not_run','rom':{},'emulator':{},'mcp':{},'other_priorities':[
        'Issue #3 per-actor terrain collisions and fixed-point transition traces',
        'Issue #4 real mutation and timer/frame mapping',
        'Button 2 trigger and state 23-25 actor lifecycle',
        'C19C/E0 side-effects and egg C0 gate',
    ]}
    try:
        if not args.rom.is_file():
            raise RuntimeError('Original SMS ROM path missing')
        actual=sha256(args.rom)
        manifest['rom']={'size':args.rom.stat().st_size,'sha256':actual}
        if args.rom.stat().st_size!=EXPECTED_ROM_SIZE or actual!=EXPECTED_ROM_SHA:
            raise RuntimeError('Original SMS ROM identity mismatch: refuse to run')
        if not args.emulator.is_file():
            raise RuntimeError('Gearsystem executable missing')
        manifest['emulator']={'sha256':sha256(args.emulator),'size':args.emulator.stat().st_size}
        dep=subprocess.run(['ldd',str(args.emulator)],capture_output=True,text=True,timeout=6)
        if dep.returncode!=0:
            raise RuntimeError(f'ldd failed ({dep.returncode}): {dep.stderr.strip()[:200]}')
        missing=[l.strip() for l in dep.stdout.splitlines() if 'not found' in l]
        manifest['emulator']['missing_libraries']=missing
        if missing:
            raise RuntimeError('Required ELF dependencies missing: '+', '.join(missing))
        manifest['status']='dependency_pass'
        if args.discover_mcp:
            proc=subprocess.Popen([str(args.emulator),'--headless','--mcp-stdio',str(args.rom)],
                                  stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,bufsize=0)
            try:
                hello=mcp_rpc(proc,{'jsonrpc':'2.0','id':1,'method':'initialize','params':{
                    'protocolVersion':'2025-03-26','capabilities':{},'clientInfo':{
                        'name':'sms2msx-re-probe','version':'0.1'}}},timeout=10)
                manifest['mcp']['initialize']=hello
                if 'error' in hello:
                    raise RuntimeError('MCP init error: '+json.dumps(hello['error']))
                proc.stdin.write(b'{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
                proc.stdin.flush()
                tools=mcp_rpc(proc,{'jsonrpc':'2.0','id':2,'method':'tools/list','params':{}},timeout=12)
                manifest['mcp']['tools']=[{'name':t.get('name'),'inputSchema':t.get('inputSchema')}
                                          for t in tools.get('result',{}).get('tools',[])]
                if 'error' in tools:
                    raise RuntimeError('MCP tools/list error: '+json.dumps(tools['error']))
                manifest['status']='mcp_ready_no_frame_executed'
            finally:
                proc.terminate()
                try: proc.communicate(timeout=3)
                except subprocess.TimeoutExpired: proc.kill(); proc.communicate()
    except (RuntimeError,TimeoutError,OSError,subprocess.TimeoutExpired) as exc:
        manifest['status']='blocked'
        manifest['error']=str(exc)
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
    print(json.dumps({'status':manifest['status'],'error':manifest.get('error'),
                      'manifest':str(args.output),'mcp_tool_count':len(manifest['mcp'].get('tools',[]))},indent=2))
    return 0 if manifest['status'] in ('dependency_pass','mcp_ready_no_frame_executed') else 2


if __name__=='__main__':
    raise SystemExit(main())
