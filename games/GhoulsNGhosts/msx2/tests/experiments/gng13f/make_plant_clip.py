"""Rebuild only the verified B500 worker, for the hiddenfast experiment.
Usage: make_plant_clip.py INPUT_ROM OUTPUT_ROM WORKER_ASM
Normal GNG13E builds should use build.py instead.
"""
from pathlib import Path
import hashlib,shutil,subprocess,sys,tempfile

def digest(data):return hashlib.sha256(data).hexdigest()

def main(src,dst,worker):
    r=bytearray(src.read_bytes())
    expected={
        'c14ffeb3897f662fb287192c11ec0edb65ae3713320cfe2698a23ebb55e02463':'d97ed28d6a307391b08e69b10faa08cefaa4d846a8cf0fe8cfb84fe24fa007f8',
        'a04286663272b08db8e7a00dec87378444879bbca71c75edc53bcbc860aaa590':'03afcd8ed2e2eefb2b96337a9177aa6da8ad3cb685ef8c42ab3fb4c5e3822351',
    }
    want=expected[digest(r)];off=33*16384+0x3500
    assert digest(r[off:off+248])=='3965c45c5b7f8da34a016c4a37690adbfbb5ff007e2c88ecfef427371020d966'
    assert r[off+248:off+512]==bytes([255])*264
    with tempfile.TemporaryDirectory() as w:
        w=Path(w);shutil.copyfile(worker,w/'plant_rows.asm')
        subprocess.run(['z88dk-z80asm','-b','plant_rows.asm'],cwd=w,check=True)
        code=(w/'plant_rows.bin').read_bytes()
    assert len(code)==282 and digest(code)=='5d6698ef79f8ecf97f7d2429e03c9e9ebcfebfbdfb5517bc1f7ee32984426070'
    r[off:off+512]=code+bytes([255])*(512-len(code))
    assert digest(r)==want;dst.write_bytes(r);print(want)

if __name__=='__main__':main(*map(Path,sys.argv[1:]))
