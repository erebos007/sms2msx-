"""Exercise physical PNT slot rollover with sparse recovery and concurrent WORLD edits."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'games/PenguinLand/runtime'
C = r'''
#include <stdint.h>
#include <string.h>
#include "pnt_frame_scheduler.h"
#include "pnt_chunk_upload.h"

static uint8_t mem[PL_WORLD_CELLS],vram[1024];
static pl_world_collision world={mem,0};
static pl_pnt_dirty_queue q;
static pl_pnt_frame_scheduler s;
static pl_pnt_chunk_upload tx;

static int verify(uint8_t top) {
    uint16_t y,x;
    for(y=top;y<(uint16_t)top+32;y++)
        for(x=0;x<32;x++) {
            uint8_t want=(y<PL_WORLD_HEIGHT)?mem[y*32+x]:0;
            if(vram[(y&31)*32+x]!=want) return 0;
        }
    return 1;
}
static int write_snapshot(uint8_t slice) {
    uint16_t a; const uint8_t *src; uint8_t n,done=0;
    if(!s.pending || !pl_pnt_chunk_begin_limited(&tx,s.transfer.vram_address,
                s.transfer.bytes,s.transfer.size,slice))return -1;
    while(tx.active){
        if(!pl_pnt_chunk_peek(&tx,&a,&src,&n) || a<0x8000 || a+n>0x8400)return -2;
        memcpy(vram+a-0x8000,src,n);
        done=pl_pnt_chunk_ack(&tx);
    }
    if(!done || !pl_pnt_frame_commit(&s,&q,&world))return -3;
    return 0;
}
static int drain_recovery(uint8_t top){
    uint8_t steps=0;
    while(q.needs_resync){
        if(++steps>32 || pl_pnt_frame_prepare(&s,&q,&world,top)!=PL_PNT_TX_RECOVERY ||
           write_snapshot(32))return -1;
        if(s.scroll_row!=top)return -2;
    }
    if(!verify(top))return -3;
    return steps;
}
static int stream(uint8_t top){
    if(pl_pnt_frame_prepare(&s,&q,&world,top+1)!=PL_PNT_TX_ROW)return -1;
    if(write_snapshot(8))return -2;
    return (s.scroll_row==top+1 && verify(top+1))?0:-3;
}
int main(void) {
    uint16_t x,y;
    uint8_t top;
    for(y=0;y<110;y++)for(x=0;x<32;x++)mem[y*32+x]=(uint8_t)(y^x);
    pl_pnt_dirty_reset(&q);pl_pnt_frame_scheduler_init(&s,0);pl_pnt_chunk_reset(&tx);
    for(y=0;y<32;y++)memcpy(vram+(y&31)*32,mem+y*32,32);
    if(!verify(0))return 1;
    for(top=0;top<86;top++) {
        /* Nonresident edits must be folded into the future incoming row. */
        if((uint16_t)(top+32u)<PL_WORLD_HEIGHT &&
           pl_pnt_dirty_edit(&q,&world,1,top+32,(uint8_t)(top^0xa6),top)!=PL_PNT_EDIT_NONRESIDENT)
            return 18;
        /* Resident dirty edits should be committed without changing camera. */
        if(top%7==0) {
            if(pl_pnt_dirty_edit(&q,&world,11,top+12,(uint8_t)(top+0x71),top)!=PL_PNT_EDIT_QUEUED)
                return 19;
            if(pl_pnt_frame_prepare(&s,&q,&world,top)!=PL_PNT_TX_DIRTY ||
               write_snapshot(8) || !verify(top))return 20;
        }
        /* Every row will recycle its physical slot after 32-row turnover. */
        if(top==30 || top==31 || top==62) {
            uint8_t slot=(uint8_t)(top&31);
            uint8_t old=mem[top*32+3];
            /* Edit outgoing row: becomes obsolete when the slot is recycled. */
            if(pl_pnt_dirty_edit(&q,&world,3,top,(uint8_t)(old^0x5a),top)!=PL_PNT_EDIT_QUEUED)
                return 2;
            /* Concurrent edit of the incoming row is nonresident and must
             * be included when the aborted stream is tried again. */
            if(pl_pnt_dirty_edit(&q,&world,4,top+32,0xe3,top)!=PL_PNT_EDIT_NONRESIDENT)
                return 3;
            if(pl_pnt_frame_prepare(&s,&q,&world,(uint8_t)(top+1))!=PL_PNT_TX_ROW)return 4;
            if(!pl_pnt_chunk_begin_limited(&tx,s.transfer.vram_address,
                             s.transfer.bytes,32,8))return 5;
            {
                uint16_t addr;const uint8_t *src;uint8_t n;
                if(!pl_pnt_chunk_peek(&tx,&addr,&src,&n) || n!=8)return 6;
                memcpy(vram+addr-0x8000,src,8);
                if(pl_pnt_chunk_ack(&tx))return 7;
            }
            /* Change another visible row DURING partial slot overwrite. */
            if(pl_pnt_dirty_edit(&q,&world,7,top+5,0xd4,top)!=PL_PNT_EDIT_QUEUED)
                return 8;
            pl_pnt_chunk_abort(&tx);
            if(!pl_pnt_frame_abort_partial(&s,&q))return 9;
            if(!q.needs_resync || s.scroll_row!=top ||
               !(q.resync_slots[slot>>3]&(1u<<(slot&7))))return 10;
            {
                int steps=drain_recovery(top);
                /* Must restore outgoing physical slot AND the other edited resident row. */
                if(steps!=2)return 11;
            }
            if(vram[slot*32+3]!=mem[top*32+3])return 12;
            if(stream(top))return 13;
            if(vram[slot*32+4]!=0xe3)return 14;
        } else {
            if(stream(top))return 15;
        }
        if(q.needs_resync || s.pending || tx.active || s.scroll_row!=top+1)return 16;
    }
    if(!verify(86))return 17;
    return 0;
}
'''

class SparseSlotReuse(unittest.TestCase):
    def test_slot_rollover_with_torn_row_and_edits(self):
        cc = shutil.which('gcc')
        if not cc: self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            src=Path(tmp)/'test.c'; exe=Path(tmp)/'test';src.write_text(C)
            subprocess.run([cc,'-std=c99','-Wall','-Wextra','-Werror',
                '-fsanitize=undefined','-DPL_PNT_SPARSE_RECOVERY',
                '-I',str(SRC),str(src),
                *map(str,[SRC/'world_collision.c',SRC/'pnt_dirty_queue.c',
                SRC/'pnt_ring_recovery.c',SRC/'pnt_frame_scheduler.c',
                SRC/'pnt_chunk_upload.c']),'-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)

if __name__=='__main__':unittest.main()
