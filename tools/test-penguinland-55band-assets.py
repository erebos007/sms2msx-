#!/usr/bin/env python3
"""Host-side real-asset geometry regression for Penguin Land Level 1."""
from pathlib import Path
import argparse, base64, hashlib, io, json, zipfile

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("asset_zip",type=Path)
    ap.add_argument("--report",type=Path,default=Path("build/penguinland_55band_host_model.json"))
    a=ap.parse_args()
    if a.asset_zip.suffix == ".b64":
        archive_data=base64.b64decode(a.asset_zip.read_text().strip(),validate=True)
        archive=zipfile.ZipFile(io.BytesIO(archive_data))
    else:
        archive=zipfile.ZipFile(a.asset_zip)
    with archive as z:
        patterns=z.read("level01_patterns_v9938_packed_90.bin")
        tilemap=z.read("level01_tilemap_v9938_compact.bin")
    assert len(patterns)==2880 and len(tilemap)==7040
    atlas=bytearray(6144)
    for p in range(90):
        for y in range(8):
            src=p*32+y*4
            dst=(p//16)*1024+y*128+(p%16)*4
            atlas[dst:dst+4]=patterns[src:src+4]
    ring=bytearray(32768)
    commands=compared=0
    for band in range(55):
        for row in range(2):
            for x in range(32):
                off=((band*2+row)*32+x)*2
                p=int.from_bytes(tilemap[off:off+2],"little")&0x0fff
                assert p<90,(band,row,x,p)
                sx=(p&15)*8
                sy=256+(p>>4)*8
                dx=x*8
                dy=(band&15)*16+row*8
                for y in range(8):
                    src=(sy-256+y)*128+sx//2
                    dst=(dy+y)*128+dx//2
                    actual=atlas[src:src+4]
                    expected=patterns[p*32+y*4:p*32+y*4+4]
                    assert actual==expected,(p,y,src)
                    ring[dst:dst+4]=actual
                    assert ring[dst:dst+4]==expected,(band,row,x,y)
                    compared+=4
                commands+=1
    assert commands==3520 and compared==112640
    result={
      "result":"PASS",
      "scope":"host-side asset/atlas/HMMM geometry model; not V9938 execution",
      "bands":55,"commands":commands,"compared_destination_bytes":compared,
      "pattern_bank_sha256":hashlib.sha256(patterns).hexdigest(),
      "tilemap_sha256":hashlib.sha256(tilemap).hexdigest(),
      "reconstructed_atlas_sha256":hashlib.sha256(atlas).hexdigest(),
      "final_ring_sha256":hashlib.sha256(ring).hexdigest()
    }
    a.report.parent.mkdir(parents=True,exist_ok=True)
    a.report.write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps(result,indent=2))
if __name__=="__main__": main()
