#include <stdint.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "terrain_c0_event.h"
#include "terrain_c0_world.h"
#include "pnt_frame_scheduler.h"
static uint8_t graphics[PL_WORLD_CELLS], classes[PL_WORLD_CELLS];
static pl_world_collision world={graphics,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_c0_world_adapter adapter={classes,&world,&dirty};
static uint8_t ring[1024];
static uint8_t visual[4];

static void check_block(uint8_t x,uint8_t y,uint8_t klass,uint8_t tile)
{
    uint8_t i;
    for(i=0;i<4;i++) {
        uint8_t cx=(uint8_t)(x+(i&1U)), cy=(uint8_t)(y+(i>>1));
        assert(classes[(uint16_t)cy*32U+cx]==klass);
        assert(graphics[(uint16_t)cy*32U+cx]==tile);
    }
}
static void flush_pending(void)
{
    while(dirty.count) {
        uint16_t addr;
        assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,0)==PL_PNT_TX_DIRTY);
        addr=scheduler.transfer.vram_address;
        assert(addr>=0x8000U && addr<0x8400U);
        ring[addr-0x8000U]=scheduler.transfer.bytes[0];
        assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
    }
}
int main(void)
{
    pl_c0_event event={0,0,0};
    pl_c0_transition phase;
    unsigned tick, nphase=0, old_revision;
    uint8_t i, status;
    memset(graphics,0x11,sizeof graphics);
    memset(classes,0xc0,sizeof classes);
    memset(ring,0x11,sizeof ring);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    /* Invalid requests must not partially modify WORLD or revisions. */
    phase.changed=1; phase.new_class=0x60; phase.phase=5;
    old_revision=dirty.revision;
    assert(!pl_c0_world_apply(&adapter,31,10,0,&phase,visual));
    assert(!pl_c0_world_apply(&adapter,10,109,0,&phase,visual));
    assert(!pl_c0_world_apply(&adapter,11,10,0,&phase,visual));
    assert(!pl_c0_world_apply(&adapter,10,11,0,&phase,visual));
    assert(!pl_c0_world_apply(&adapter,10,10,87,&phase,visual));
    assert(!pl_c0_world_apply(&adapter,10,10,0,&phase,0));
    phase.new_class=0xc0;
    assert(!pl_c0_world_apply(&adapter,10,10,0,&phase,visual));
    phase.new_class=0x60;
    assert(dirty.revision==old_revision && dirty.count==0);
    check_block(10,10,0xc0,0x11);
    assert(pl_c0_event_enqueue(&event,0x3a94));
    for(tick=1;tick<=81;tick++) {
        pl_c0_event_service(&event,&phase);
        if(!phase.changed)continue;
        ++nphase;
        for(i=0;i<4;i++)visual[i]=(uint8_t)(0x30+4U*phase.phase+i);
        status=pl_c0_world_apply(&adapter,10,10,0,&phase,visual);
        assert(status==(PL_C0_WORLD_APPLIED|PL_C0_WORLD_QUEUED));
        assert(dirty.count==4);
        for(i=0;i<4;i++) {
            uint8_t tx=(uint8_t)(10+(i&1U)), ty=(uint8_t)(10+(i>>1));
            assert(classes[(uint16_t)ty*32U+tx]==phase.new_class);
            assert(graphics[(uint16_t)ty*32U+tx]==visual[i]);
        }
        flush_pending();
        for(i=0;i<4;i++) {
            uint8_t tx=(uint8_t)(10+(i&1U)), ty=(uint8_t)(10+(i>>1));
            assert(ring[(ty&31U)*32U+tx]==visual[i]);
        }
    }
    assert(nphase==5 && dirty.revision==20);
    assert(event.tag==0);
    for(i=0;i<4;i++) {
        uint8_t tx=(uint8_t)(10+(i&1U)),ty=(uint8_t)(10+(i>>1));
        assert(classes[(uint16_t)ty*32U+tx]==0);
        assert(graphics[(uint16_t)ty*32U+tx]==(uint8_t)(0x34U+i));
    }
    /* Nonresident world updates do not touch current VRAM ring. */
    phase.changed=1; phase.phase=2;phase.new_class=0;
    for(i=0;i<4;i++)visual[i]=0x45;
    status=pl_c0_world_apply(&adapter,10,10,32,&phase,visual);
    assert(status==(PL_C0_WORLD_APPLIED|PL_C0_WORLD_NONRESIDENT));
    assert(dirty.count==0 && dirty.revision==24);
    check_block(10,10,0,0x45);
    /* If queue already at capacity, edits remain in WORLD with recovery latch. */
    pl_pnt_dirty_reset(&dirty);
    for(i=0;i<PL_PNT_DIRTY_CAPACITY;i++) {
        assert(pl_pnt_dirty_edit(&dirty,&world,i,20,0x77,0)==PL_PNT_EDIT_QUEUED);
    }
    assert(dirty.count==PL_PNT_DIRTY_CAPACITY);
    status=pl_c0_world_apply(&adapter,10,10,0,&phase,visual);
    assert(status==(PL_C0_WORLD_APPLIED|PL_C0_WORLD_RESYNC));
    assert(dirty.needs_resync && dirty.revision==20);
    check_block(10,10,0,0x45);
    /* Verify the actual ring-recovery implementation rebuilds every slot
     * from authoritative WORLD after queue overflow. */
    {
        unsigned recovery_rows=0, x, ry;
        while(dirty.needs_resync) {
            uint16_t address;
            assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,0)==PL_PNT_TX_RECOVERY);
            assert(scheduler.transfer.size==32);
            address=scheduler.transfer.vram_address;
            assert(address>=0x8000U && address<=0x83e0U);
            memcpy(&ring[address-0x8000U],scheduler.transfer.bytes,32);
            assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
            ++recovery_rows;
            assert(recovery_rows<=32);
        }
        assert(recovery_rows==32);
        for(ry=0;ry<32;ry++)for(x=0;x<32;x++)
            assert(ring[ry*32U+x]==graphics[ry*32U+x]);
        assert(dirty.count==0 && dirty.revision==0);
    }
    puts("PASS C0 WORLD adapter: atomic preflight, 5 phases, 20 commits, nonresident, overflow recovery");
    return 0;
}
