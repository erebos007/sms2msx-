
import ctypes,os,numpy as np
from PIL import Image
class Emu:
    def __init__(s,rom,stage2,libdir='/tmp/emu'):
        s.lib=ctypes.CDLL(os.path.abspath(libdir+'/msxemu_new.so'))
        s.lib.get_vram.restype=ctypes.POINTER(ctypes.c_uint8); s.lib.get_ram.restype=ctypes.POINTER(ctypes.c_uint8)
        s.lib.get_pal.restype=ctypes.POINTER(ctypes.c_int); s.lib.get_vreg.restype=ctypes.POINTER(ctypes.c_uint8)
        s.lib.get_cycles.restype=ctypes.c_uint64
        s.hist=(ctypes.c_uint64*65536)()
        s.rom=rom;s.st=stage2
        s.lib.sys_init(rom,len(rom),stage2,len(stage2),s.hist)
    def run(s,n=1): s.lib.run_frames(n)
    def vram(s): return np.ctypeslib.as_array(s.lib.get_vram(),shape=(131072,))
    def ram(s): return np.ctypeslib.as_array(s.lib.get_ram(),shape=(65536,))
    def vreg(s): return np.ctypeslib.as_array(s.lib.get_vreg(),shape=(64,))
    def pal(s): return list(np.ctypeslib.as_array(s.lib.get_pal(),shape=(16,)))
    def stats(s):
        o=(ctypes.c_uint64*64)();s.lib.get_stats(o);return list(o)
    def key(s,row,val): s.lib.set_key(row,val)
    def png(s,path,page=None):
        v=s.vreg()
        if page is None: page=(int(v[2])>>5)&3
        base=page*0x8000
        d=s.vram()[base:base+212*128]
        px=np.zeros((212,256),np.uint8); px[:,0::2]=d.reshape(212,128)>>4; px[:,1::2]=d.reshape(212,128)&15
        pal=s.pal(); rgb=np.array([[((c>>6)&7)*255//7,((c>>3)&7)*255//7,(c&7)*255//7] for c in pal],np.uint8)
        Image.fromarray(rgb[px]).resize((512,424),Image.NEAREST).save(path)
