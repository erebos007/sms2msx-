"""Native host regression for transactional PNT frame scheduler."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'games/PenguinLand/runtime'
HARNESS=r'''
#include <stdint.h>
#include <string.h>
#include "pnt_frame_scheduler.h"
static uint8_t tiles[PL_WORLD_CELLS], flags[256], vram[1024];
static pl_world_collision w={tiles,flags};
static pl_pnt_dirty_queue q;
static pl_pnt_frame_scheduler s;
static uint8_t send(uint8_t scroll) {
    uint8_t kind=pl_pnt_frame_prepare(&s,&q,&w,scroll);
    uint8_t i;
    if(s.transfer.size && kind) {
        for(i=0;i<s.transfer.size;++i)
            vram[s.transfer.vram_address-0x8000U+i]=s.transfer.bytes[i];
    }
    if(!s.pending || !pl_pnt_frame_commit(&s,&q,&w)) return 0xff;
    return kind;
}
static uint8_t check_ring(uint8_t scroll) {
    uint16_t y; uint8_t x;
    for(y=scroll;y<(uint16_t)scroll+32;++y)
      for(x=0;x<32;++x) {
        uint8_t expected=y<110?tiles[y*32+x]:0;
        if(vram[(y&31)*32+x]!=expected) return 0;
      }
    return 1;
}
int main(void) {
    uint16_t i;
    uint8_t n;
    for(i=0;i<PL_WORLD_CELLS;++i) tiles[i]=(uint8_t)((i*17U+3)&255);
    for(i=0;i<1024;++i) vram[i]=tiles[i];
    pl_pnt_dirty_reset(&q);
    pl_pnt_frame_scheduler_init(&s,0);
    /* Resident edit, coalesced value, transactional dequeue. */
    if(pl_pnt_dirty_edit(&q,&w,3,10,7,0)!=PL_PNT_EDIT_QUEUED) return 1;
    if(pl_pnt_dirty_edit(&q,&w,3,10,9,0)!=PL_PNT_EDIT_QUEUED) return 2;
    if(send(0)!=PL_PNT_TX_DIRTY || q.count || vram[10*32+3]!=9) return 3;
    /* Pending dirty is retained if a new edit occurs after prepare. */
    if(pl_pnt_dirty_edit(&q,&w,4,12,11,0)!=PL_PNT_EDIT_QUEUED) return 4;
    if(pl_pnt_frame_prepare(&s,&q,&w,0)!=PL_PNT_TX_DIRTY) return 5;
    if(pl_pnt_dirty_edit(&q,&w,4,12,13,0)!=PL_PNT_EDIT_QUEUED) return 6;
    if(pl_pnt_frame_commit(&s,&q,&w)!=0 || q.count!=1) return 7;
    if(send(0)!=PL_PNT_TX_DIRTY || vram[12*32+4]!=13) return 8;
    /* Row replacement must win priority over dirty edits. */
    if(pl_pnt_dirty_edit(&q,&w,2,31,27,0)!=PL_PNT_EDIT_QUEUED) return 9;
    if(pl_pnt_dirty_edit(&q,&w,3,32,37,0)!=PL_PNT_EDIT_NONRESIDENT) return 10;
    if(send(1)!=PL_PNT_TX_ROW || s.scroll_row!=1 || q.count!=1) return 11;
    if(send(1)!=PL_PNT_TX_DIRTY || q.count!=0) return 12;
    if(vram[(32&31)*32+3]!=37) return 13;
    /* Bounded overflow resync: freeze camera and resend 32 complete rows. */
    for(n=0;n<17;++n)
        pl_pnt_dirty_edit(&q,&w,n,1,(uint8_t)(70+n),1);
    if(!q.needs_resync) return 14;
    for(n=0;n<32;++n) {
        if(send(2)!=PL_PNT_TX_RECOVERY || s.scroll_row!=1) return 15;
        if(n<31 && !q.needs_resync) return 16;
    }
    if(q.needs_resync || q.count || !check_ring(1)) return 17;
    /* After overflow recovery the scroll may resume. */
    if(send(2)!=PL_PNT_TX_ROW || s.scroll_row!=2) return 18;
    /* Recovery interrupted by an edit before commit must not clear latch. */
    pl_pnt_frame_scheduler_init(&s,40);
    pl_pnt_dirty_reset(&q);
    for(n=0;n<17;++n) pl_pnt_dirty_edit(&q,&w,n,40,n,40);
    if(pl_pnt_frame_prepare(&s,&q,&w,41)!=PL_PNT_TX_RECOVERY) return 19;
    if(pl_pnt_dirty_edit(&q,&w,20,40,99,40)!=PL_PNT_EDIT_RESYNC) return 20;
    if(pl_pnt_frame_commit(&s,&q,&w)!=0 || !q.needs_resync) return 21;
    if(pl_pnt_frame_prepare(&s,&q,&w,41)!=PL_PNT_TX_RECOVERY ||
        s.recovery.next_row!=0) return 22;
    if(pl_pnt_frame_commit(&s,&q,&w)!=1) return 23;
    return 0;
}
'''
class SchedulerTests(unittest.TestCase):
    def test_frame_arbitration(self):
        gcc=shutil.which('gcc')
        if not gcc: self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            main=Path(tmp)/'main.c'; out=Path(tmp)/'test'
            main.write_text(HARNESS)
            subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror',
                '-fsanitize=undefined','-I',str(SRC),str(main),
                *map(str,[SRC/'pnt_frame_scheduler.c', SRC/'pnt_ring_recovery.c',
                           SRC/'pnt_dirty_queue.c', SRC/'world_collision.c']),
                '-o',str(out)],check=True)
            subprocess.run([str(out)],check=True)
if __name__=='__main__': unittest.main()
