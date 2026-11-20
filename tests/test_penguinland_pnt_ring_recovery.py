"""Test ring repair after 16-entry dirty PNT overflow (native C)."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'games/PenguinLand/runtime'
HARNESS = r'''
#include <stdint.h>
#include <string.h>
#include "pnt_ring_recovery.h"
static uint8_t map[PL_WORLD_CELLS], flags[256];
static uint8_t physical[32*32];
static pl_world_collision world={map,flags};
static pl_pnt_dirty_queue q;
static pl_pnt_ring_recovery r;
static pl_pnt_ring_transfer tx;
static uint8_t fill(uint8_t scroll) {
    uint8_t i;
    pl_pnt_dirty_reset(&q);
    for(i=0;i<17;++i) {
        uint8_t status=pl_pnt_dirty_edit(&q,&world,i,scroll,0x55,scroll);
        if(i==16 && status!=PL_PNT_EDIT_RESYNC) return 1;
    }
    return !q.needs_resync;
}
static uint8_t send(uint8_t scroll) {
    uint8_t i;
    if (!pl_pnt_ring_recovery_prepare(&r,&q,&world,scroll,&tx)) return 0;
    for(i=0;i<32;++i) physical[tx.vram_address-PL_WORLD_PNT_BASE+i]=tx.row[i];
    return pl_pnt_ring_recovery_commit(&r,&q,scroll);
}
static uint8_t check_ring(uint8_t scroll) {
    uint16_t y;
    uint8_t x;
    for(y=scroll;y<(uint16_t)scroll+32;++y)
      for(x=0;x<32;++x) {
        uint8_t expected=y<110 ? map[y*32+x] : 0;
        if(physical[(y&31)*32+x]!=expected) return 0;
      }
    return 1;
}
int main(void) {
    uint16_t i;
    pl_pnt_dirty_reset(&q);
    pl_pnt_ring_recovery_init(&r);
    for(i=0;i<PL_WORLD_CELLS;++i) map[i]=(uint8_t)((i*13u)&255u);
    memset(physical,0,sizeof(physical));
    if(fill(0)) return 1;
    for(i=0;i<31;++i) if(send(0)) return 2;
    if(!q.needs_resync || r.next_row!=31 || check_ring(0)) return 3;
    if(!send(0) || q.needs_resync || r.active || !check_ring(0)) return 4;
    /* A valid edit during repair restarts from row zero, even if overflowed. */
    if(fill(45)) return 5;
    for(i=0;i<12;++i) if(send(45)) return 6;
    if(pl_pnt_dirty_edit(&q,&world,3,45,0xAB,45)!=PL_PNT_EDIT_RESYNC) return 7;
    if(!pl_pnt_ring_recovery_prepare(&r,&q,&world,45,&tx) || r.next_row!=0) return 8;
    if(tx.row[3]!=0xAB) return 9;
    for(i=0;i<32;++i) physical[tx.vram_address-PL_WORLD_PNT_BASE+i]=tx.row[i];
    if(pl_pnt_ring_recovery_commit(&r,&q,45)) return 10;
    for(i=0;i<30;++i) if(send(45)) return 11;
    if(!send(45) || !check_ring(45)) return 12;
    /* Changing scroll while repairing invalidates all previously uploaded rows. */
    if(fill(70)) return 13;
    for(i=0;i<10;++i) if(send(70)) return 14;
    if(!pl_pnt_ring_recovery_prepare(&r,&q,&world,71,&tx) || r.next_row!=0) return 15;
    for(i=0;i<32;++i) physical[tx.vram_address-PL_WORLD_PNT_BASE+i]=tx.row[i];
    if(pl_pnt_ring_recovery_commit(&r,&q,70)) return 16; /* stale scroll */
    if(!pl_pnt_ring_recovery_prepare(&r,&q,&world,71,&tx) || r.next_row!=0) return 17;
    for(i=0;i<32;++i) physical[tx.vram_address-PL_WORLD_PNT_BASE+i]=tx.row[i];
    if(pl_pnt_ring_recovery_commit(&r,&q,71)) return 18;
    for(i=0;i<31;++i) {
        if((i<30 && send(71)) || (i==30 && !send(71))) return 19;
    }
    if(!check_ring(71)) return 20;
    /* End-of-map blank rows 110..117 are present at scroll 86. */
    if(fill(86)) return 21;
    for(i=0;i<32;++i) {
        if((i<31 && send(86)) || (i==31 && !send(86))) return 22;
    }
    if(!check_ring(86)) return 23;
    if(pl_pnt_ring_recovery_prepare(&r,&q,&world,86,&tx)) return 24;
    return 0;
}
'''

class RingRecoveryTests(unittest.TestCase):
    def test_recovery_scroll_and_world_edit_invalidation(self):
        gcc=shutil.which('gcc')
        if gcc is None:
            self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as td:
            p=Path(td)/'main.c';exe=Path(td)/'test'
            p.write_text(HARNESS)
            subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror',
                            '-fsanitize=undefined','-I',str(SRC),str(p),
                            str(SRC/'pnt_ring_recovery.c'),str(SRC/'pnt_dirty_queue.c'),
                            str(SRC/'world_collision.c'),'-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)

if __name__=='__main__': unittest.main()
