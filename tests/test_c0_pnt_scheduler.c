/* Host integration smoke for H06/H07 service phases -> mutable WORLD/PNT.
 * No actual original ROM, VRAM device or user-visible gameplay is exercised.
 * Run with:
 * cc -std=c99 -Wall -Wextra -Werror -Igames/PenguinLand/runtime \
 *   games/PenguinLand/runtime/{terrain_c0_event,world_collision,pnt_dirty_queue,pnt_ring_recovery,pnt_frame_scheduler}.c \
 *   tests/test_c0_pnt_scheduler.c -o /tmp/test-c0-pnt && /tmp/test-c0-pnt
 */
#include <stdint.h>
#include <assert.h>
#include <stdio.h>
#include "terrain_c0_event.h"
#include "world_collision.h"
#include "pnt_dirty_queue.h"
#include "pnt_frame_scheduler.h"

static uint8_t tiles[PL_WORLD_CELLS], logical_classes[PL_WORLD_CELLS], ring[1024];
static pl_world_collision world={tiles,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;

int main(void)
{
    pl_c0_event event={0,0,0};
    unsigned tick, phases=0, uploads=0;
    uint8_t x,y;
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    assert(pl_c0_event_enqueue(&event,0x3a94));
    for(tick=1;tick<=81;++tick) {
        pl_c0_transition phase;
        pl_c0_event_service(&event,&phase);
        if (!phase.changed) continue;
        ++phases;
        for(y=10;y<12;++y) for(x=10;x<12;++x) {
            logical_classes[(uint16_t)y*32U+x]=phase.new_class;
            assert(pl_pnt_dirty_edit(&dirty,&world,x,y,
                       (uint8_t)(20+phase.phase),0)==PL_PNT_EDIT_QUEUED);
        }
        assert(dirty.count==4);
        while(dirty.count) {
            assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,0)==PL_PNT_TX_DIRTY);
            assert(scheduler.transfer.size==1);
            assert(scheduler.transfer.vram_address>=0x8000U);
            assert(scheduler.transfer.vram_address<0x8400U);
            ring[scheduler.transfer.vram_address-0x8000U]=scheduler.transfer.bytes[0];
            assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
            ++uploads;
        }
        for(y=10;y<12;++y) for(x=10;x<12;++x) {
            assert(ring[(y&31U)*32U+x]==(uint8_t)(20+phase.phase));
            assert(logical_classes[(uint16_t)y*32U+x]==phase.new_class);
        }
    }
    assert(phases==5 && uploads==20 && dirty.revision==20);
    assert(logical_classes[10*32+10]==0);
    /* An evicted row changes WORLD only, never a stale VRAM slot. */
    for(y=10;y<12;++y) for(x=10;x<12;++x)
        assert(pl_pnt_dirty_edit(&dirty,&world,x,y,33,32)==PL_PNT_EDIT_NONRESIDENT);
    assert(dirty.count==0 && dirty.revision==24);
    printf("PASS C0+WORLD+PNT scheduler: %u phases, %u committed edits, 4 nonresident edits\n",phases,uploads);
    return 0;
}
