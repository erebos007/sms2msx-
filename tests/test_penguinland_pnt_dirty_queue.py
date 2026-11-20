"""Host C, deterministic queue tests for SCREEN4/G3 world-to-ring dirty edits."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'games/PenguinLand/runtime'
HARNESS=r'''
#include <stdint.h>
#include "pnt_dirty_queue.h"
static uint8_t world_data[PL_WORLD_CELLS], solidity[256];
static pl_world_collision w={world_data,solidity};
static pl_pnt_dirty_queue q;
static uint16_t addrs[32];
static uint8_t values[32], nwrite;
static void sink(uint16_t a,uint8_t v,void *ctx) {
    (void)ctx;
    if(nwrite<32) {addrs[nwrite]=a;values[nwrite]=v;}
    ++nwrite;
}
int main(void) {
 uint8_t i;
 pl_pnt_dirty_reset(&q);
 if(pl_pnt_dirty_edit(&q,&w,3,8,7,0)!=PL_PNT_EDIT_QUEUED) return 1;
 if(pl_pnt_dirty_edit(&q,&w,3,8,9,0)!=PL_PNT_EDIT_QUEUED) return 2;
 if(q.count!=1) return 3;
 if(pl_pnt_dirty_flush(&q,&w,0,PL_PNT_NO_REPLACED_ROW,2,sink,0)!=1) return 4;
 if(nwrite!=1 || addrs[0]!=0x8103 || values[0]!=9 || q.count) return 5;
 if(pl_pnt_dirty_edit(&q,&w,0,90,2,0)!=PL_PNT_EDIT_NONRESIDENT || q.count) return 6;
 /* At row transition, freshly streamed row 32 already has the new WORLD tile. */
 if(pl_pnt_dirty_edit(&q,&w,2,31,5,0)!=PL_PNT_EDIT_QUEUED) return 7;
 if(pl_pnt_dirty_edit(&q,&w,4,30,6,0)!=PL_PNT_EDIT_QUEUED) return 8;
 if(pl_pnt_dirty_flush(&q,&w,1,32,0,sink,0)!=0 || q.count!=2) return 9;
 if(pl_pnt_dirty_flush(&q,&w,1,32,1,sink,0)!=1 || q.count!=1) return 10;
 if(addrs[1]!=0x83e2 || values[1]!=5) return 11;
 if(pl_pnt_dirty_flush(&q,&w,32,PL_PNT_NO_REPLACED_ROW,8,sink,0)!=0 || q.count) return 12;
 /* Edits queued immediately before row replacement are consumed by streaming. */
 if(pl_pnt_dirty_edit(&q,&w,3,63,4,32)!=PL_PNT_EDIT_QUEUED) return 13;
 if(pl_pnt_dirty_flush(&q,&w,33,63,5,sink,0)!=0 || q.count) return 14;
 /* Repeat after wrap, ensure aliased old-world row is never written. */
 if(pl_pnt_dirty_edit(&q,&w,2,63,7,32)!=PL_PNT_EDIT_QUEUED) return 15;
 if(pl_pnt_dirty_flush(&q,&w,64,PL_PNT_NO_REPLACED_ROW,3,sink,0)!=0 || q.count) return 16;
 /* Queue saturation requires a full ring resync; no dropped writes. */
 pl_pnt_dirty_reset(&q);
 for(i=0;i<PL_PNT_DIRTY_CAPACITY;++i)
   if(pl_pnt_dirty_edit(&q,&w,i,65,i,64)!=PL_PNT_EDIT_QUEUED) return 17;
 if(pl_pnt_dirty_edit(&q,&w,16,65,77,64)!=PL_PNT_EDIT_RESYNC || !q.needs_resync) return 18;
 if(world_data[65*32+16]!=77) return 19;
 if(pl_pnt_dirty_flush(&q,&w,64,PL_PNT_NO_REPLACED_ROW,16,sink,0)!=0) return 20;
 pl_pnt_dirty_reset(&q); /* caller did an entire-ring reload beforehand */
 if(q.count || q.needs_resync) return 21;
 /* Drain can discard stale rows even with budget zero. */
 if(pl_pnt_dirty_edit(&q,&w,2,95,5,86)!=PL_PNT_EDIT_QUEUED) return 22;
 if(pl_pnt_dirty_flush(&q,&w,86,PL_PNT_NO_REPLACED_ROW,0,sink,0)!=0 || q.count!=1) return 23;
 if(pl_pnt_dirty_flush(&q,&w,86,PL_PNT_NO_REPLACED_ROW,1,sink,0)!=1 || q.count) return 24;
 if(addrs[2]!=(uint16_t)(0x8000+31*32+2) || values[2]!=5) return 25;
 if(pl_pnt_dirty_edit(&q,&w,32,0,1,0)!=PL_PNT_EDIT_INVALID) return 26;
 return 0;
}
'''
class PntDirtyQueueTests(unittest.TestCase):
    def test_dirty_queue(self):
        gcc=shutil.which('gcc')
        if not gcc: self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/'main.c';exe=Path(tmp)/'test'
            p.write_text(HARNESS)
            subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror',
                            '-fsanitize=undefined','-I',str(SRC),
                            str(SRC/'pnt_dirty_queue.c'),str(SRC/'world_collision.c'),
                            str(p),'-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)
if __name__=='__main__': unittest.main()
