#!/usr/bin/env python3
"""Generic JSON-driven Gearsystem MCP scenario executor."""
from __future__ import annotations
import argparse, base64, hashlib, json, os, selectors, subprocess, time
from pathlib import Path
from typing import Any

ROOT=Path(__file__).resolve().parents[1]
BIN=ROOT/".tools"/"gearsystem-3.9.25"/"gearsystem"
OUT=Path(os.environ.get("GEARSYSTEM_SCENARIO_ARTIFACT_DIR","ci-artifacts/gearsystem-scenario")).resolve()

class MCP:
 def __init__(self):
  self.err=(OUT/"stderr.log").open("w",encoding="utf-8")
  self.p=subprocess.Popen([str(BIN),"--mcp-stdio","--headless","--portable"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=self.err,text=True,encoding="utf-8",bufsize=1)
  self.sel=selectors.DefaultSelector(); self.sel.register(self.p.stdout,selectors.EVENT_READ); self.i=1
 def call(self,method,params=None):
  i=self.i; self.i+=1; self.p.stdin.write(json.dumps({"jsonrpc":"2.0","id":i,"method":method,"params":params or {}})+"\n"); self.p.stdin.flush()
  end=time.monotonic()+30
  while time.monotonic()<end:
   if self.p.poll() is not None: raise RuntimeError(f"Gearsystem exited {self.p.returncode}")
   if not self.sel.select(end-time.monotonic()): break
   m=json.loads(self.p.stdout.readline())
   if m.get("id")!=i: continue
   if "error" in m: raise RuntimeError(str(m["error"]))
   r=m.get("result",{})
   if r.get("isError"): raise RuntimeError(str(r))
   return r
  raise TimeoutError(method)
 def notify(self,m): self.p.stdin.write(json.dumps({"jsonrpc":"2.0","method":m,"params":{}})+"\n"); self.p.stdin.flush()
 def close(self):
  self.sel.close(); self.p.stdin.close(); self.p.terminate()
  try:self.p.wait(timeout=5)
  except subprocess.TimeoutExpired:self.p.kill(); self.p.wait()
  self.err.close()

def images(v,out,seen):
 if isinstance(v,dict):
  if v.get("type")=="image" and isinstance(v.get("data"),str):
   try:
    b=base64.b64decode(v["data"])
    if b.startswith(b"\x89PNG\r\n\x1a\n"):
     h=hashlib.sha256(b).hexdigest()
     # Preserve every checkpoint, even when two consecutive frames are pixel-identical.
     p=OUT/f"screenshot-{len(out)+1}.png"; p.write_bytes(b); out.append(p.name); seen.append(h)
   except Exception:pass
  for x in v.values():images(x,out,seen)
 elif isinstance(v,list):
  for x in v:images(x,out,seen)

def main():
 ap=argparse.ArgumentParser(); ap.add_argument("--scenario",required=True,type=Path); ap.add_argument("--rom-metadata",required=True,type=Path); a=ap.parse_args()
 OUT.mkdir(parents=True,exist_ok=True); s=json.loads(a.scenario.read_text()); meta=json.loads(a.rom_metadata.read_text())
 if s["game_id"]!=meta["game_id"]: raise SystemExit("Scenario and staged ROM game_id differ")
 report={"scenario_id":s["scenario_id"],"version":s.get("version",1),"game_id":meta["game_id"],"rom":meta,"steps":[],"screenshots":[],"emulated_frames_stepped":0,"debug_frames_requested":0,"status":"running","gameplay_validation":"not_evaluated","assertions":[]}
 c=MCP()
 try:
  init=c.call("initialize",{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"sms2msx-scenario-runner","version":"0.1"}})
  report["server_info"]=init.get("serverInfo",{}); c.notify("notifications/initialized")
  tools={x["name"] for x in c.call("tools/list").get("tools",[])}; report["tool_count"]=len(tools)
  need={"load_media","debug_reset","debug_step_frame","controller_macro","get_screenshot"}
  if not need<=tools: raise RuntimeError(f"Missing MCP tools: {sorted(need-tools)}")
  rom=Path(os.environ["GEARSYSTEM_TEST_ROM"]).resolve()
  c.call("tools/call",{"name":"load_media","arguments":{"file_path":str(rom)}}); c.call("tools/call",{"name":"debug_reset","arguments":{}})
  seen=[]
  for n,st in enumerate(s["steps"],1):
   k=st["type"]; e={"index":n,"type":k,"label":st.get("label","")}
   for field in ("frame_boundary","video_frame_index"):
    if field in st:e[field]=st[field]
   if k=="reset":
    e["result"]=c.call("tools/call",{"name":"debug_reset","arguments":{}})
   elif k=="wait_frames":
    f=int(st["frames"]); e["result"]=c.call("tools/call",{"name":"debug_step_frame","arguments":{"frames":f,"mode":"sync"}}); report["emulated_frames_stepped"]+=f
   elif k=="macro":
    cmds=st["commands"]; e["result"]=c.call("tools/call",{"name":"controller_macro","arguments":{"player":st.get("player",1),"commands":cmds}})
    report["emulated_frames_stepped"]+=sum(x.get("wait",0)+(1 if "tap" in x else 0) for x in cmds)
   elif k=="observe":
    e["observations"]={}
    for name in st["tools"]:
     if name not in tools: raise RuntimeError(f"Unavailable observation tool: {name}")
     args=st.get("arguments",{}).get(name,{})
     e["observations"][name]=c.call("tools/call",{"name":name,"arguments":args})
     if name=="debug_step_frame":
      requested=int(args.get("frames",1)); report["debug_frames_requested"]+=requested
      e.setdefault("debug_frames_requested",0); e["debug_frames_requested"]+=requested
   elif k=="capture":
    shot=c.call("tools/call",{"name":"get_screenshot","arguments":{}}); before=len(report["screenshots"]); images(shot,report["screenshots"],seen)
    e["screenshot_files"]=report["screenshots"][before:]
    if not e["screenshot_files"]: raise RuntimeError(f"No PNG at checkpoint {e['label']}")
   else: raise ValueError(f"Unknown scenario step type: {k}")
   report["steps"].append(e)
  report["screenshot_sha256"]=seen; report["status"]="execution_completed"
  (OUT/"report.json").write_text(json.dumps(report,indent=2)+"\n"); print(json.dumps(report,indent=2)); return 0
 except Exception as ex:
  report["status"]="execution_failed"; report["error"]=repr(ex); (OUT/"report.json").write_text(json.dumps(report,indent=2)+"\n"); raise
 finally:c.close()
if __name__=="__main__":raise SystemExit(main())
