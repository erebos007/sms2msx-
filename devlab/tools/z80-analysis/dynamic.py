#!/usr/bin/env python3
import argparse,json,os,select,subprocess,tempfile
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('gearsystem',type=Path);p.add_argument('fixture',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
with tempfile.TemporaryDirectory() as h:
 env=dict(os.environ,HOME=h,XDG_CONFIG_HOME=h,XDG_DATA_HOME=h,XDG_CACHE_HOME=h,SDL_AUDIODRIVER='dummy')
 with open(Path(h)/'stderr.log','w+b') as err:
  proc=subprocess.Popen([str(a.gearsystem.resolve()),'--headless','--mcp-stdio'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=err,env=env)
  seq=0
  def send(msg):
   proc.stdin.write((json.dumps(msg)+'\n').encode());proc.stdin.flush()
  def call(method,params):
   global seq
   seq+=1;send(dict(jsonrpc='2.0',id=seq,method=method,params=params))
   if not select.select([proc.stdout],[],[],10)[0]: raise TimeoutError(method)
   reply=json.loads(proc.stdout.readline());assert reply.get('id')==seq and 'error' not in reply,reply
   return reply['result']
  def tool(name,**kwargs):
   r=call('tools/call',dict(name=name,arguments=kwargs));assert not r.get('isError'),r
   return json.loads(r['content'][0]['text'])
  try:
   info=call('initialize',dict(protocolVersion='2025-11-25',capabilities={},clientInfo=dict(name='z80-bank-probe',version='1')))
   send(dict(jsonrpc='2.0',method='notifications/initialized'))
   assert tool('load_media',file_path=str(a.fixture.resolve()))['success'];assert tool('debug_pause')['success']
   assert tool('set_trace_log',enabled=True,filters=['cpu.instructions','mapper.rom'],memory_size='1M')['status']=='started'
   for _ in range(40): tool('debug_step_into')
   trace=tool('get_trace_log',count=1000);a.output.with_name('trace.json').write_text(json.dumps(trace,indent=2)+'\n')
   tool('set_trace_log',enabled=False)
   frames=tool('debug_step_frame',frames=2,mode='sync');assert frames['success']
   ram=next(x for x in tool('list_memory_areas')['areas'] if x['name']=='RAM')
   m=tool('read_memory',area=ram['id'],offset='0010',size=3); data=bytes.fromhex(m['data']);assert data==b'\x22\x33\x44',m
   report=dict(status='pass',emulator=info['serverInfo'],frames=frames,ram_address='C010-C012',expected='223344',observed=data.hex(),qualification='execution of synthetic fixture, CPU and mapper trace saved separately')
   a.output.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
  except BaseException:
   err.seek(0); print(err.read().decode(errors='replace'));raise
  finally:
   if proc.poll() is None:proc.terminate()
   try:proc.wait(3)
   except subprocess.TimeoutExpired:proc.kill();proc.wait()
