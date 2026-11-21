"""Sparse recovery: coalesce 17+ edits in one row, protect torn PNT writes."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'games/PenguinLand/runtime'
PROBE=r'''
#include <stdint.h>
#include <string.h>
#include "pnt_frame_scheduler.h"
#include "pnt_chunk_upload.h"
static uint8_t mem[PL_WORLD_CELLS],vram[1024];
static pl_world_collision world={mem,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler s;
static pl_pnt_chunk_upload chunk;
static int upload_next(uint8_t limit){
    uint8_t kind=pl_pnt_frame_prepare(&s,&dirty,&world,s.scroll_row);
    uint16_t addr;const uint8_t *ptr;uint8_t n,done=0;
    if(kind!=PL_PNT_TX_RECOVERY || !s.pending) return -1;
    if(!pl_pnt_chunk_begin_limited(&chunk,s.transfer.vram_address,
                                  s.transfer.bytes,s.transfer.size,limit))return -2;
    while(chunk.active){
        if(!pl_pnt_chunk_peek(&chunk,&addr,&ptr,&n))return -3;
        if(addr<0x8000 || addr+n>0x8400)return -4;
        memcpy(&vram[addr-0x8000],ptr,n);
        done=pl_pnt_chunk_ack(&chunk);
    }
    if(!done || !pl_pnt_frame_commit(&s,&dirty,&world))return -5;
    return 1;
}
int main(void){
    uint16_t x,y;
    uint8_t bits_before[4];
    for(y=0;y<PL_WORLD_HEIGHT;y++)for(x=0;x<32;x++)mem[y*32+x]=(uint8_t)(x+y);
    /* camera at top world row 30; physical ring contains rows 30..61 */
    pl_pnt_dirty_reset(&dirty);pl_pnt_frame_scheduler_init(&s,30);
    pl_pnt_chunk_reset(&chunk);
    for(y=30;y<62;y++)memcpy(&vram[(y&31)*32],&mem[y*32],32);
    /* Deliberate overflow: 17 distinct tiles, ONE physical row. */
    for(x=0;x<17;x++){
        uint8_t status=pl_pnt_dirty_edit(&dirty,&world,(uint8_t)x,45,(uint8_t)(0x80+x),30);
        if(x<16 && status!=PL_PNT_EDIT_QUEUED)return 1;
        if(x==16 && status!=PL_PNT_EDIT_RESYNC)return 2;
    }
    if(!dirty.needs_resync)return 3;
    memcpy(bits_before,dirty.resync_slots,4);
    if(bits_before[45%32/8]!=(uint8_t)(1u<<(45%8)))return 4;
    if(upload_next(16)!=1)return 5;
    if(dirty.needs_resync || s.scroll_row!=30)return 6;
    for(y=30;y<62;y++)for(x=0;x<32;x++)
      if(vram[(y&31)*32+x]!=mem[y*32+x])return 7;
    /* Torn incoming ROW at 31 -> physical slot 30; concurrent edit row 41. */
    if(pl_pnt_frame_prepare(&s,&dirty,&world,31)!=PL_PNT_TX_ROW)return 8;
    if(!pl_pnt_chunk_begin_limited(&chunk,s.transfer.vram_address,s.transfer.bytes,32,8))return 9;
    {
      uint16_t addr;const uint8_t *ptr;uint8_t n;
      if(!pl_pnt_chunk_peek(&chunk,&addr,&ptr,&n) || n!=8)return 10;
      memcpy(vram+addr-0x8000,ptr,n);
      if(pl_pnt_chunk_ack(&chunk))return 11;
    }
    if(pl_pnt_dirty_edit(&dirty,&world,7,41,0xef,30)!=PL_PNT_EDIT_QUEUED)return 12;
    pl_pnt_chunk_abort(&chunk);
    if(!pl_pnt_frame_abort_partial(&s,&dirty))return 13;
    if(!dirty.needs_resync || s.scroll_row!=30)return 14;
    /* Must rewrite BOTH torn physical slot 30 and edited row41 slot9. */
    if(upload_next(16)!=1)return 15;
    if(!dirty.needs_resync)return 16;
    if(upload_next(16)!=1)return 17;
    if(dirty.needs_resync)return 18;
    for(y=30;y<62;y++)for(x=0;x<32;x++)
      if(vram[(y&31)*32+x]!=mem[y*32+x])return 19;
    /* Repeat with mutation during RECOVERY and verify remaining slots retained. */
    if(pl_pnt_dirty_edit(&dirty,&world,5,50,0xc1,30)!=PL_PNT_EDIT_QUEUED)return 20;
    pl_pnt_dirty_force_resync(&dirty,30,(uint8_t)(50&31));
    if(pl_pnt_frame_prepare(&s,&dirty,&world,30)!=PL_PNT_TX_RECOVERY)return 21;
    if(!pl_pnt_chunk_begin_limited(&chunk,s.transfer.vram_address,s.transfer.bytes,32,16))return 22;
    {
      uint16_t addr;const uint8_t *ptr;uint8_t n;
      if(!pl_pnt_chunk_peek(&chunk,&addr,&ptr,&n)||n!=16)return 23;
      memcpy(vram+addr-0x8000,ptr,n);
      if(pl_pnt_chunk_ack(&chunk))return 24;
    }
    if(pl_pnt_dirty_edit(&dirty,&world,6,50,0xc2,30)!=PL_PNT_EDIT_RESYNC)return 25;
    pl_pnt_chunk_abort(&chunk);
    if(!pl_pnt_frame_abort_partial(&s,&dirty))return 26;
    if(upload_next(16)!=1 || dirty.needs_resync)return 27;
    if(vram[(50&31)*32+5]!=0xc1 || vram[(50&31)*32+6]!=0xc2)return 28;
    /* Whole-row recovery updates all 17 edits with a single ACK. */
    for(x=0;x<17;x++)
        if(pl_pnt_dirty_edit(&dirty,&world,(uint8_t)x,51,(uint8_t)(0x50+x),30)==PL_PNT_EDIT_INVALID)return 29;
    if(!dirty.needs_resync || upload_next(32)!=1 || dirty.needs_resync)return 30;
    for(x=0;x<32;x++)if(vram[(51&31)*32+x]!=mem[51*32+x])return 31;
    /* 17 edits spread over three resident WORLD rows must rebuild precisely
     * three physical slots, rather than degenerate to a full 32-row pass. */
    for(x=0;x<17;x++) {
        uint8_t row=(uint8_t)(39+(x%3));
        if(pl_pnt_dirty_edit(&dirty,&world,(uint8_t)(x/3),row,
                             (uint8_t)(0x90+x),30)==PL_PNT_EDIT_INVALID)return 32;
    }
    if(!dirty.needs_resync)return 33;
    {uint8_t visited=0;
     while(dirty.needs_resync){
         if(++visited>3)return 34;
         if(upload_next(32)!=1)return 35;
     }
     if(visited!=3)return 36;
    }
    for(y=30;y<62;y++)for(x=0;x<32;x++)
        if(vram[(y&31)*32+x]!=mem[y*32+x])return 37;
    return 0;
}
'''
class SparseRecovery(unittest.TestCase):
    def test_coalesced_rows_and_torn_revisions(self):
        cc=shutil.which('gcc')
        if not cc:self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/'probe.c';out=Path(tmp)/'probe';p.write_text(PROBE)
            c=[cc,'-std=c99','-Wall','-Wextra','-Werror','-fsanitize=undefined',
               '-DPL_PNT_SPARSE_RECOVERY','-I',str(SRC),str(p),
               *map(str,[SRC/'world_collision.c',SRC/'pnt_dirty_queue.c',
                SRC/'pnt_ring_recovery.c',SRC/'pnt_frame_scheduler.c',SRC/'pnt_chunk_upload.c']),'-o',str(out)]
            subprocess.run(c,check=True)
            subprocess.run([str(out)],check=True)
if __name__=='__main__':unittest.main()
