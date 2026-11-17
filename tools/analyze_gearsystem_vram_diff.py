#!/usr/bin/env python3
"""Compare Button 2 VRAM snapshots with a matched no-input control."""
from __future__ import annotations
import argparse, json
from pathlib import Path
NAME_TABLE_START, NAME_TABLE_END, NAME_TABLE_COLUMNS = 0x3800, 0x3E00, 32
def load_report(path): return json.loads(path.read_text(encoding="utf-8"))
def snapshot(report,label):
    matches=[s for s in report["steps"] if s.get("label")==label]
    if len(matches)!=1: raise ValueError(f"Expected one step labelled {label!r}, found {len(matches)}")
    raw=matches[0]["observations"]["read_memory"]["content"][0]["text"]
    data=bytes.fromhex(json.loads(raw)["data"])
    if len(data)!=0x4000: raise ValueError(f"Expected 16 KiB VRAM, got {len(data)} bytes")
    return data
def changed_offsets(a,b): return {i for i,(x,y) in enumerate(zip(a,b)) if x!=y}
def changed_name_entries(before,after):
    out=[]
    for address in range(NAME_TABLE_START,NAME_TABLE_END,2):
        old,new=before[address:address+2],after[address:address+2]
        if old!=new:
            row,col=divmod((address-NAME_TABLE_START)//2,NAME_TABLE_COLUMNS)
            out.append({"address":f"{address:04X}","row":row,"column":col,"before":old.hex().upper(),"after":new.hex().upper()})
    return out
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--button2-report",type=Path,required=True); ap.add_argument("--control-report",type=Path,required=True); ap.add_argument("--output",type=Path,required=True)
    args=ap.parse_args(); action,control=load_report(args.button2_report),load_report(args.control_report)
    phases=[
      ("tap_4_frames","capture VRAM after Button 2 tap","capture VRAM after 4-frame no-input interval"),
      ("hold_34_frames","capture VRAM after 30-frame Button 2 hold","capture VRAM after 30-frame no-input interval"),
      ("release_64_frames","capture VRAM after Button 2 release interval","capture VRAM after final 30-frame no-input interval")]
    base_a=snapshot(action,"capture baseline VDP registers and full VRAM"); base_c=snapshot(control,"capture baseline VDP registers and full VRAM")
    if base_a!=base_c: raise ValueError("Action and control baselines differ; comparison is not controlled")
    out=[]
    for phase,alabel,clabel in phases:
        a,c=snapshot(action,alabel),snapshot(control,clabel); ad,cd=changed_offsets(base_a,a),changed_offsets(base_c,c)
        names,cnames=changed_name_entries(base_a,a),changed_name_entries(base_c,c); coords={(e["row"],e["column"]) for e in names}
        exact=len(coords)==4 and any({(r,col),(r,col+1),(r+1,col),(r+1,col+1)}==coords for r,col in coords)
        out.append({"phase":phase,"action_changed_bytes":len(ad),"control_changed_bytes":len(cd),"action_only_changed_bytes":len(ad-cd),"control_only_changed_bytes":len(cd-ad),"name_table_action_changes":names,"name_table_control_changes":cnames,"exact_2x2_name_table_footprint":exact,"terrain_mutation_asserted":False})
    controlled=all(p["name_table_action_changes"] and not p["name_table_control_changes"] for p in out); footprint=all(p["exact_2x2_name_table_footprint"] for p in out)
    report={"schema_version":1,"scenario":"Penguin Land Button 2 vs matched no-input VRAM control","name_table_base":"3800","name_table_extent":"3800-3DFF (32x24 entries, 2 bytes each)","baseline_identical":True,"verdict":"BUTTON2_ANIMATES_2X2_NAME_TABLE_FOOTPRINT_NO_TERRAIN_PROOF" if controlled and footprint else "INCONCLUSIVE","likely_player_animation_candidate":bool(controlled and footprint),"terrain_mutation_asserted":False,"interpretation_limit":"Name-table changes alone do not prove terrain destruction. Correlate the 2x2 footprint with player position and screenshots; terrain mutation requires a map-cell change outside the player footprint.","phases":out}
    args.output.parent.mkdir(parents=True,exist_ok=True); args.output.write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8"); print(json.dumps(report,indent=2))
if __name__=="__main__": raise SystemExit(main())
