#!/usr/bin/env python3
"""Reproduce local Gearsystem 3.9.25 original SMS Button-2 contact and branch stop.

All inputs are private existing paths; never exports the proprietary ROM. Uses
Gearsystem's stdio MCP, no GUI, no external network or GitHub Actions.
"""
import argparse, base64, hashlib, json, os, select, subprocess, time
from pathlib import Path

SHA='4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310'
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--rom',type=Path,required=True)
p.add_argument('--emulator',type=Path,required=True)
p.add_argument('--lib-dir',type=Path,action='append',default=[])
p.add_argument('--output',type=Path,required=True)
p.add_argument('--break-on-class',action='store_true',help='stop on first of four H10 class branches')
p.add_argument('--wall-jump',choices=('left','right'),
               help='after normal boot, approach in this direction and jump')
p.add_argument('--screenshot',type=Path,help='capture the position before the wall jump')
p.add_argument('--dig-after-push',action='store_true',
               help='dig to the right after approaching and pushing the egg')
a=p.parse_args()
if a.dig_after_push and a.wall_jump!='right':
 p.error('--dig-after-push requires --wall-jump right')
if a.wall_jump and a.break_on_class:
 p.error('--wall-jump and --break-on-class are mutually exclusive')
if a.screenshot and not a.wall_jump:
 p.error('--screenshot requires --wall-jump')
assert len(a.rom.read_bytes())==131072 and hashlib.sha256(a.rom.read_bytes()).hexdigest()==SHA
env=os.environ.copy()
env['LD_LIBRARY_PATH']=':'.join(map(str,a.lib_dir))+(':'+env.get('LD_LIBRARY_PATH','') if env.get('LD_LIBRARY_PATH') else '')
env['SDL_AUDIODRIVER']='dummy'
env['SDL_VIDEODRIVER']='dummy'
proc=subprocess.Popen([str(a.emulator.resolve()),'--headless','--mcp-stdio',str(a.rom.resolve())],
 stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,env=env,bufsize=0)
n=0; pending=b''
def rpc(method, params=None, timeout=45):
 global n,pending
 n+=1
 q={'jsonrpc':'2.0','id':n,'method':method}
 if params is not None:q['params']=params
 proc.stdin.write((json.dumps(q)+'\n').encode());proc.stdin.flush()
 end=time.monotonic()+timeout
 while time.monotonic()<end:
  if b'\n' not in pending:
   ready,_,_=select.select([proc.stdout],[],[],min(.2,max(0,end-time.monotonic())))
   if ready:pending+=os.read(proc.stdout.fileno(),1000000)
  while b'\n' in pending:
   line,pending=pending.split(b'\n',1)
   try:msg=json.loads(line)
   except json.JSONDecodeError:continue
   if msg.get('id')==n:return msg
 raise RuntimeError('MCP timed out: '+method)
def tool(name,params=None):
 r=rpc('tools/call',{'name':name,'arguments':params or {}},60)
 if 'error' in r:raise RuntimeError(str(r['error']))
 result=r['result']
 texts=[x['text'] for x in result.get('content',[]) if x.get('type')=='text']
 parsed=json.loads(texts[0]) if texts else result
 if result.get('isError') and not (name=='debug_step_frame' and a.break_on_class):
  raise RuntimeError(name+': '+str(parsed))
 return parsed
def step(frames):
 assert 0<frames<=900
 ret=tool('debug_step_frame',{'frames':frames,'mode':'sync'})
 if not a.break_on_class:assert ret.get('frames_executed')==frames,ret
 return ret
def button(key,action):return tool('controller_button',{'player':1,'button':key,'action':action})
def snap(label,frame):
 ram=tool('read_memory',{'area':7,'offset':'0100','size':2048})
 mem=bytes.fromhex(ram['data'])
 def b(addr):return mem[addr-0xC100]
 def w(addr):return b(addr)|b(addr+1)<<8
 return {'label':label,'frame_boundary':frame,'c110':b(0xC110),'c113':b(0xC113),'c114':b(0xC114),
 'c15b':b(0xC15B),'c19c':b(0xC19C),'c29c':b(0xC29C),'c29d':b(0xC29D),
 'player':{'state':b(0xC401),'x8_8':w(0xC407),'y8_8':w(0xC405)},
 'egg':{'state':b(0xC441),'x8_8':w(0xC447),'y8_8':w(0xC445)},
 'cpu':tool('debug_get_status')}
try:
 init=rpc('initialize',{'protocolVersion':'2025-03-26','capabilities':{},
   'clientInfo':{'name':'sms2msx-re-h16','version':'1'}})
 assert 'result' in init,init
 proc.stdin.write(b'{"jsonrpc":"2.0","method":"notifications/initialized"}\n');proc.stdin.flush()
 assert tool('get_media_info')['ready']
 step(686);button('1','press');step(12);button('1','release');step(111)
 button('1','press');step(12);button('1','release');step(344)
 button('1','press');step(8);button('1','release');step(324)
 if a.wall_jump:
  observations=[snap('start',1497)]
  button(a.wall_jump,'press');step(120);button(a.wall_jump,'release');step(15)
  observations.append(snap('before-jump',1632))
  if a.screenshot:
   result=rpc('tools/call',{'name':'get_screenshot','arguments':{}})['result']
   png=next(base64.b64decode(item['data']) for item in result['content']
            if item['type']=='image')
   assert png.startswith(b'\x89PNG\r\n\x1a\n')
   a.screenshot.write_bytes(png)
  if a.dig_after_push:
   button('2','press');step(8);button('2','release')
   for frame in range(1648,1793,8):
    step(8);observations.append(snap('after-dig',frame))
  else:
   button('1','press')
   for frame in range(1634,1657,2):
    step(2);observations.append(snap('jump-held',frame))
   button('1','release')
   for frame in range(1660,1721,4):
    step(4);observations.append(snap('jump-released',frame))
 else:
  observations=[snap('before-button2',1497)]
  if a.break_on_class:
   for pc in ('0F42','0F57','0F6D','0F8E'):tool('set_breakpoint',{'address':pc})
  button('2','press')
  result=step(1)
  if a.break_on_class:
   observations.append(snap('breakpoint',1497))
   observations[-1]['z80']=tool('get_z80_status')
   observations[-1]['step_result']=result
  else:
   observations.append(snap('after-button2-one-frame',1498))
   button('2','release');step(40)
   observations.append(snap('after-40-frames',1538))
 data={'schema':1,'rom_sha256':SHA,'emulator_sha256':hashlib.sha256(a.emulator.read_bytes()).hexdigest(),
  'breakpoint_mode':a.break_on_class,'wall_jump':a.wall_jump,'dig_after_push':a.dig_after_push,'observations':observations}
 a.output.parent.mkdir(parents=True,exist_ok=True)
 a.output.write_text(json.dumps(data,indent=2)+'\n')
 print(json.dumps({'result':'PASS','observations':observations},indent=2))
finally:
 proc.terminate()
 try:proc.wait(timeout=3)
 except subprocess.TimeoutExpired:proc.kill();proc.wait()
