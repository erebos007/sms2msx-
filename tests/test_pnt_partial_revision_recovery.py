"""A partially uploaded row must trigger full ring resync if WORLD changes.

Host test uses the actual mutable scheduler, chunker, dirty queue and recovery;
no emulator-specific timing assumptions or artificial direct state edits.
"""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
RUNTIME = ROOT / 'games/PenguinLand/runtime'
PROBE = r'''
#include <stdint.h>
#include <string.h>
#include "pnt_frame_scheduler.h"
#include "pnt_chunk_upload.h"

static uint8_t world_bytes[PL_WORLD_CELLS];
static uint8_t vram[1024];
static pl_world_collision world = {world_bytes, 0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler sched;
static pl_pnt_chunk_upload chunk;

static uint8_t send_one_chunk(void) {
    uint16_t addr;
    const uint8_t *src;
    uint8_t n;
    if (!pl_pnt_chunk_peek(&chunk, &addr, &src, &n)) return 0;
    if (addr < PL_WORLD_PNT_BASE || addr + n > PL_WORLD_PNT_BASE + 1024) return 0;
    memcpy(vram + addr - PL_WORLD_PNT_BASE, src, n);
    return pl_pnt_chunk_ack(&chunk);
}
static int prep(uint8_t requested) {
    uint8_t kind=pl_pnt_frame_prepare(&sched,&dirty,&world,requested);
    if (!sched.pending) return 0;
    if (kind!=PL_PNT_TX_NONE && !pl_pnt_chunk_begin(&chunk,
       sched.transfer.vram_address,sched.transfer.bytes,sched.transfer.size)) return 0;
    return kind;
}
int main(void) {
    uint16_t y,x,iter;
    uint8_t k;
    for(y=0;y<PL_WORLD_HEIGHT;y++) for(x=0;x<32;x++)
        world_bytes[y*32+x]=(uint8_t)((y+x)&255);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&sched,0);
    pl_pnt_chunk_reset(&chunk);
    /* Match a correctly populated initial 32x32 ring. */
    memcpy(vram,world_bytes,sizeof(vram));
    /* Begin incoming row #32. Upload only its first 8 bytes. */
    if(prep(1)!=PL_PNT_TX_ROW) return 1;
    if(send_one_chunk()) return 2; /* must not complete after 8/32 bytes */
    if(sched.scroll_row!=0 || !sched.pending) return 3;
    /* Concurrent WORLD edit changes a byte in the partially uploaded row. */
    if(pl_pnt_dirty_edit(&dirty,&world,3,32,0xe7,0)==PL_PNT_EDIT_INVALID) return 4;
    if(dirty.revision==sched.transfer.revision) return 5;
    pl_pnt_chunk_abort(&chunk);
    if(!pl_pnt_frame_abort_partial(&sched,&dirty)) return 6;
    if(!dirty.needs_resync || sched.pending || chunk.active) return 7;
    if(sched.scroll_row!=0) return 8;
    /* The camera must stay frozen until all 32 recovery rows are verified. */
    for(k=0;k<32;k++) {
       if(prep(0)!=PL_PNT_TX_RECOVERY) return 9;
       for(x=0;x<4;x++) {
          uint8_t finished=send_one_chunk();
          if(finished!=(x==3)) return 10;
          if(sched.scroll_row!=0 || !dirty.needs_resync) return 11;
       }
       if(!pl_pnt_frame_commit(&sched,&dirty,&world)) return 12;
       if(k<31 && !dirty.needs_resync) return 13;
    }
    if(dirty.needs_resync || dirty.count || sched.pending || sched.recovery.active) return 14;
    /* Incoming row has not yet been re-streamed; scroll can resume normally. */
    for(iter=0;iter<1024;iter++) if(vram[iter]!=world_bytes[iter]) return 15;
    if(prep(1)!=PL_PNT_TX_ROW) return 16;
    for(x=0;x<4;x++) if(send_one_chunk()!=(x==3)) return 17;
    if(!pl_pnt_frame_commit(&sched,&dirty,&world) || sched.scroll_row!=1) return 18;
    if(vram[3]!=0xe7) return 19; /* world row 32 in ring slot 0 */
    /* Second case: abort a partially completed RECOVERY itself. */
    if(!pl_pnt_dirty_edit(&dirty,&world,7,3,0xa9,1)) return 20;
    dirty.needs_resync=1;
    if(prep(1)!=PL_PNT_TX_RECOVERY) return 21;
    if(send_one_chunk()) return 22;
    if(!pl_pnt_dirty_edit(&dirty,&world,8,3,0xb8,1)) return 23;
    pl_pnt_chunk_abort(&chunk);
    if(!pl_pnt_frame_abort_partial(&sched,&dirty)) return 24;
    if(!dirty.needs_resync || sched.recovery.active || sched.pending) return 25;
    if(prep(1)!=PL_PNT_TX_RECOVERY || sched.recovery.next_row!=0) return 26;
    return 0;
}
'''

class PartialRevisionRecovery(unittest.TestCase):
    def test_revision_invalidation_and_full_resync(self):
        cc=shutil.which('gcc')
        if not cc: self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            source=Path(tmp)/'probe.c'; binary=Path(tmp)/'probe'
            source.write_text(PROBE)
            subprocess.run([cc,'-std=c99','-Wall','-Wextra','-Werror',
                '-fsanitize=undefined','-I',str(RUNTIME),str(source),
                *map(str,[RUNTIME/'world_collision.c',RUNTIME/'pnt_dirty_queue.c',
                    RUNTIME/'pnt_ring_recovery.c',RUNTIME/'pnt_frame_scheduler.c',
                    RUNTIME/'pnt_chunk_upload.c']),'-o',str(binary)],check=True)
            subprocess.run([str(binary)],check=True)

if __name__=='__main__': unittest.main()
