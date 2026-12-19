#!/usr/bin/env python3
"""Join Gearsystem CPU evidence to bank-aware Ghidra export. Never join by PC alone."""
import argparse,json,re,hashlib
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('trace',type=Path);p.add_argument('rom',type=Path);p.add_argument('views',type=Path,nargs='+');p.add_argument('--out',type=Path,required=True);a=p.parse_args()
rom=a.rom.read_bytes();sha=hashlib.sha256(rom).hexdigest();index={}
for file in a.views:
 d=json.loads(file.read_text());assert d['rom_sha256']==sha,'ROM mismatch'
 for i in d['instructions']:
  key=(i['bank'],i['pc']); value=i['bytes'];assert key not in index or index[key]==value,'inconsistent static view';index[key]=value
trace=json.loads(a.trace.read_text());assert not trace['overrun'],'trace overrun'
rows=[];unknown=[];mismatches=[];edges=[];prior=None;mapper=[]
for line in trace['lines']:
 if '[MAP]' in line: mapper.append(line); continue
 if '[CPU]' not in line: continue
 m=re.search(r'\[CPU\]\s+([0-9A-Fa-f]{3}):([0-9A-Fa-f]{4})\s+',line); b=re.search(r'((?:[0-9A-Fa-f]{2} )+)\s*$',line)
 if not m or not b: raise ValueError(f'unparsed CPU row: {line}')
 bank,pc=(int(v,16) for v in m.groups()); observed=''.join(b.group(1).split()).lower();key=(bank,pc)
 if pc>=0xc000: prior=None;continue
 offset=bank*0x4000+pc%0x4000
 if pc<0x400: offset=pc
 # Trace opcode bytes must match reference ROM and static decode where available.
 # No assumption of continuous mapping across a 16K boundary.
 cross=pc//0x4000!=(pc+len(observed)//2-1)//0x4000 or pc<0x400<=pc+len(observed)//2-1
 row=dict(bank=bank,pc=pc,rom_offset=offset,bytes=observed,static=index.get(key),trace_line=line)
 if cross: unknown.append(dict(row,reason='cross-window instruction'))
 elif rom[offset:offset+len(observed)//2].hex()!=observed or (key in index and index[key]!=observed): mismatches.append(row)
 elif key not in index: unknown.append(row)
 else: rows.append(row)
 if prior is not None: edges.append([list(prior),list(key)])
 prior=key
result=dict(rom_sha256=sha,matched_events=len(rows),uncovered_events=len(unknown),mismatches=mismatches,uncovered=unknown,unique_matched=len({(r['bank'],r['pc']) for r in rows}),mapper_events=mapper,observed_edges=edges,matched=rows)
a.out.write_text(json.dumps(result,indent=2)+'\n');print({k:result[k] for k in ('matched_events','uncovered_events','unique_matched')},'mismatches',len(mismatches),'mapper',len(mapper));raise SystemExit(1 if mismatches or unknown else 0)
