"""End-to-end native-C scheduler test with the actual level01 32x110 PNT.

No SMS solidity inference: all terrain changes are deterministic synthetic edits.
"""
from pathlib import Path
import base64
import hashlib
import io
import shutil
import subprocess
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'games/PenguinLand/runtime'
ASSET = ROOT / 'games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64'
PACKER = ROOT / 'tools/extract/pack_level01_screen4_g3.py'

HARNESS = r'''
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pnt_frame_scheduler.h"

static uint8_t tilemap[PL_WORLD_CELLS];
static uint8_t ring[PL_WORLD_WIDTH * PL_WORLD_PNT_RING_ROWS];
static pl_world_collision world = {tilemap, 0};
static pl_pnt_dirty_queue edits;
static pl_pnt_frame_scheduler scheduler;

static uint16_t frames, camera_pixel, rows, dirty, recovery, no_pnt, checked;
static uint8_t overflow_seen;
static uint16_t first_bad = 0xffffU;

static int ring_consistent(uint8_t top) {
    uint16_t world_y;
    uint8_t x;
    for (world_y=top; world_y<(uint16_t)top+32U; ++world_y) {
        for (x=0;x<32U;++x) {
            uint8_t expected=world_y<110U ? tilemap[world_y*32U+x] : 0;
            if (ring[(world_y&31U)*32U+x]!=expected) {
                first_bad=(uint16_t)((world_y&31U)*32U+x);
                return 0;
            }
        }
    }
    ++checked;
    return 1;
}
static void write_transfer(const pl_pnt_frame_transfer *tx) {
    uint16_t at=(uint16_t)(tx->vram_address-PL_WORLD_PNT_BASE);
    uint8_t i;
    if (at>1023U || (uint16_t)(at+tx->size)>1024U) exit(70);
    for (i=0;i<tx->size;++i) ring[at+i]=tx->bytes[i];
}
static int edit(uint8_t x,uint8_t y,uint8_t value,uint8_t scroll) {
    return pl_pnt_dirty_edit(&edits,&world,x,y,value,scroll)!=PL_PNT_EDIT_INVALID;
}
int main(int argc, char **argv) {
    FILE *f;
    unsigned i;
    if (argc!=2) return 90;
    f=fopen(argv[1],"rb");
    if (!f) return 91;
    if (fread(tilemap,1,sizeof(tilemap),f)!=sizeof(tilemap)) return 92;
    fclose(f);
    memcpy(ring,tilemap,sizeof(ring));
    pl_pnt_dirty_reset(&edits);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    /* All 688 scroll pixels must be accepted. An overflow induces 32
       additional physical frames, during which R#23/camera are frozen. */
    for (frames=1;frames<=750U && camera_pixel<688U;++frames) {
        uint8_t requested,kind;
        uint16_t next_pixel=camera_pixel;
        if (frames==12U && !edit(4,10,0x51,scheduler.scroll_row)) return 1;
        if (frames==14U && !edit(4,10,0x52,scheduler.scroll_row)) return 2;
        if (frames==35U && !edit(9,77,0x53,scheduler.scroll_row)) return 3;
        if (frames==100U && !edit(5,30,0x54,scheduler.scroll_row)) return 4;
        if (frames==320U) {
            for(i=0;i<17;++i)
                if (!edit((uint8_t)i,45,(uint8_t)(0x60+i),scheduler.scroll_row)) return 5;
            if (!edits.needs_resync) return 6;
            overflow_seen=1;
        }
        if (!edits.needs_resync) ++next_pixel;
        requested=(uint8_t)(next_pixel>>3);
        kind=pl_pnt_frame_prepare(&scheduler,&edits,&world,requested);
        if (!scheduler.pending) return 7;
        if (edits.needs_resync && kind!=PL_PNT_TX_RECOVERY) return 8;
        if (kind==PL_PNT_TX_ROW && scheduler.transfer.size!=32) return 9;
        if (kind==PL_PNT_TX_DIRTY && scheduler.transfer.size!=1) return 10;
        if (kind==PL_PNT_TX_RECOVERY && scheduler.transfer.size!=32) return 11;
        if (kind) write_transfer(&scheduler.transfer);
        if (!pl_pnt_frame_commit(&scheduler,&edits,&world)) return 12;
        if (kind==PL_PNT_TX_ROW) ++rows;
        else if (kind==PL_PNT_TX_DIRTY) ++dirty;
        else if (kind==PL_PNT_TX_RECOVERY) ++recovery;
        else ++no_pnt;
        if (kind!=PL_PNT_TX_RECOVERY) camera_pixel=next_pixel;
        if (scheduler.scroll_row!=(uint8_t)(camera_pixel>>3)) return 13;
        if (!edits.needs_resync && !edits.count && !ring_consistent(scheduler.scroll_row)) return 14;
    }
    if (camera_pixel!=688 || rows!=86 || recovery!=32 || !overflow_seen) return 15;
    if (edits.count || edits.needs_resync || scheduler.pending || scheduler.scroll_row!=86) return 16;
    if (!ring_consistent(86)) return 17;
    if (frames!=721U) return 18; /* 688 pixels + 32 frozen recovery frames. */
    printf("PASS real level01: pixels=%u frames=%u rows=%u dirty=%u recovery=%u idle=%u ring_checks=%u overflow=%u ring_sha_input=%u\n",
        camera_pixel,frames-1,rows,dirty,recovery,no_pnt,checked,overflow_seen,(unsigned)tilemap[0]);
    return 0;
}
'''

class RealLevelSchedulerTests(unittest.TestCase):
    def test_688_pixel_scroll_recovery_and_mutations(self):
        gcc=shutil.which('gcc')
        if gcc is None: self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            t=Path(tmp)
            with zipfile.ZipFile(io.BytesIO(base64.b64decode(ASSET.read_bytes()))) as bundle:
                patterns=t/'patterns.bin'; compact=t/'compact.bin'
                patterns.write_bytes(bundle.read('level01_patterns_v9938_packed_90.bin'))
                compact.write_bytes(bundle.read('level01_tilemap_v9938_compact.bin'))
            out=t/'generated'
            subprocess.run(['python3',str(PACKER),'--patterns',str(patterns),
                '--tilemap',str(compact),'--out-dir',str(out)],check=True,
                stdout=subprocess.DEVNULL)
            world=out/'screen4_g3_pnt_world.bin'
            self.assertEqual(len(world.read_bytes()), 3520)
            self.assertEqual(hashlib.sha256(world.read_bytes()).hexdigest(),
                '181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4')
            driver=t/'test.c';driver.write_text(HARNESS)
            exe=t/'test'; sources=['pnt_frame_scheduler.c','pnt_ring_recovery.c',
                'pnt_dirty_queue.c','world_collision.c']
            subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror',
                '-fsanitize=undefined','-I',str(SRC),str(driver),
                *[str(SRC/s) for s in sources],'-o',str(exe)],check=True)
            subprocess.run([str(exe),str(out/'screen4_g3_pnt_world.bin')],check=True)

if __name__=='__main__': unittest.main()
