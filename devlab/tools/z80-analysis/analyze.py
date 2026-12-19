#!/usr/bin/env python3
"""Export explicit Sega mapper views; no inferred runtime bank selection."""
import argparse, csv, hashlib, json, os, subprocess
from pathlib import Path
BANK=0x4000

def physical(pc,banks):
    if not 0 <= pc < 0xc000: return None
    if pc < 0x400: return pc  # Sega fixed 1 KiB
    return banks[pc//BANK]*BANK+pc%BANK

def digest(data): return hashlib.sha256(data).hexdigest()

def run(rom, banks, entries, ghidra, java, out):
    raw=rom.read_bytes()
    if len(raw)%BANK or not raw: raise ValueError('headerless whole banks required')
    if len(banks)!=3 or any(not 0<=b<len(raw)//BANK for b in banks): raise ValueError('invalid bank IDs')
    if any(not 0<=entry<0xc000 for entry in entries): raise ValueError('seed outside cartridge ROM')
    out.mkdir(parents=True,exist_ok=False)
    view=bytearray(b''.join(raw[b*BANK:(b+1)*BANK] for b in banks));view[:0x400]=raw[:0x400]
    image=out/'view.bin'; image.write_bytes(view)
    tsv=out/'export.tsv'; env=dict(os.environ,JAVA_HOME=str(java),PATH=str(java/'bin')+':'+os.environ['PATH'])
    with (out/'ghidra.log').open('w') as log:
        subprocess.run([str(ghidra/'support/analyzeHeadless'),str(out),'view','-import',str(image),'-processor','z80:LE:16:default','-loader','BinaryLoader','-noanalysis','-scriptPath',str(Path(__file__).resolve().parent),'-postScript','ExportBank.java',str(tsv),*[f'{e:04x}' for e in entries]],env=env,stdout=log,stderr=subprocess.STDOUT,check=True,timeout=120)
    rows=[]; refs=[]
    for r in csv.reader(tsv.open(),delimiter='\t'):
        entry,pc=int(r[1],16),int(r[2],16); offset=physical(pc,banks)
        if r[0]=='I':
            binary=bytes.fromhex(r[3]); offsets=[physical(pc+n,banks) for n in range(len(binary))]
            if any(o is None for o in offsets) or bytes(raw[o] for o in offsets)!=binary: raise ValueError(f'byte mismatch at {pc:04x}')
            rows.append(dict(entry=entry,pc=pc,rom_offset=offset,physical_byte_offsets=offsets,bank=offset//BANK,bytes=r[3],asm=r[4]))
        elif r[0]=='R':
            target=int(r[4],16); dest=physical(target,banks)
            refs.append(dict(entry=entry,pc=pc,rom_offset=offset,type=r[3],target_pc=target,target_rom_offset=dest,qualification='static_view_only' if dest is not None else 'non_rom_or_unmapped',mapper_register_candidate=0xfffc<=target<=0xffff and 'WRITE' in r[3]))
        else: raise ValueError(r)
    if not rows or not all(any(r['pc']==e for r in rows) for e in entries): raise ValueError('missing seed')
    evidence=dict(schema='sms2msx.z80.static-view.v1',rom_sha256=digest(raw),view_sha256=digest(view),slot_banks=banks,entries=entries,scope='static snapshot; mapper writes are NOT applied; indirect targets not resolved; RAM references may be incomplete',instructions=rows,references=refs)
    (out/'evidence.json').write_text(json.dumps(evidence,indent=2)+'\n')
    print(f'PASS view={banks}, {len(rows)} instructions, {len(refs)} references; bytes checked')

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('rom',type=Path);p.add_argument('--banks',nargs=3,type=int,required=True);p.add_argument('--entries',nargs='+',type=lambda x:int(x,16),required=True); p.add_argument('--ghidra',type=Path,required=True);p.add_argument('--java',type=Path,required=True);p.add_argument('--out',type=Path,required=True); a=p.parse_args();run(a.rom.resolve(),a.banks,a.entries,a.ghidra.resolve(),a.java.resolve(),a.out.resolve())
