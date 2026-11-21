#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "button2_terrain.h"
#include "terrain_mutation_world.h"
#include "pnt_frame_scheduler.h"

static uint8_t graphics[PL_WORLD_CELLS], classes[PL_WORLD_CELLS], ring[1024];
static pl_world_collision world={graphics,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_terrain_world adapter={classes,&world,&dirty};

static void flush(void)
{
    while(dirty.count) {
        uint16_t address;
        assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,50)==PL_PNT_TX_DIRTY);
        address=scheduler.transfer.vram_address;
        assert(address>=PL_WORLD_PNT_BASE && address<PL_WORLD_PNT_BASE+1024);
        assert(scheduler.transfer.size==1);
        ring[address-PL_WORLD_PNT_BASE]=scheduler.transfer.bytes[0];
        assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
    }
}
int main(void)
{
    pl_b2_terrain_state s;
    pl_b2_terrain_write effect, writes[PL_B2_MAX_WRITES];
    static const uint8_t tiles80[4]={13,14,15,16};
    static const uint8_t tilesa0[4]={17,18,19,20};
    static const uint8_t tiles0[4]={25,26,27,28};
    unsigned n;
    pl_b2_init(&s);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,50);
    memset(graphics,0, sizeof graphics);
    memset(classes,0, sizeof classes);
    /* H13 source data: class80 at (22,72), classA0 at (18,72). */
    assert(pl_b2_request(&s,0x80,22,72,1,&effect));
    assert(effect.class_value==0x90);
    assert(pl_terrain_world_set2x2(&adapter,22,72,50,0x90,tiles80)==3);
    flush();
    assert(pl_b2_request(&s,0xa0,18,72,1,&effect));
    assert(effect.class_value==0xb0);
    assert(pl_terrain_world_set2x2(&adapter,18,72,50,0xb0,tilesa0)==3);
    flush();
    for(n=0;n<31;++n) assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,writes)==0);
    assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,writes)==2);
    assert(pl_terrain_world_set2x2(&adapter,writes[0].x,writes[0].y,50,
           writes[0].class_value,tiles80)==3);
    assert(pl_terrain_world_set2x2(&adapter,writes[1].x,writes[1].y,50,
           writes[1].class_value,tilesa0)==3);
    flush();
    assert(classes[72*32+22]==0x80 && classes[72*32+18]==0xa0);
    assert(ring[(72U&31U)*32U+22U]==13 && ring[(72U&31U)*32U+18U]==17);
    /* H12 actor class40 clears after 64 effective state24 calls. */
    assert(pl_b2_request(&s,0x40,10,66,1,&effect));
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==0);
    for(n=0;n<63;++n)assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==0);
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==1);
    assert(writes[0].class_value==0);
    assert(pl_terrain_world_set2x2(&adapter,10,66,50,writes[0].class_value,tiles0)==3);
    flush();
    assert(classes[66U*32U+10]==0 && graphics[66U*32U+10]==25);
    assert(ring[(66U&31U)*32U+10U]==25);
    assert(dirty.revision==20);
    /* Nonresident changes are retained in WORLD, never queued to VRAM. */
    assert(pl_terrain_world_set2x2(&adapter,4,18,50,0,tiles0)==5);
    assert(dirty.count==0 && dirty.revision==24);
    assert(!pl_terrain_world_set2x2(&adapter,5,18,50,0,tiles0));
    assert(!pl_terrain_world_set2x2(&adapter,4,18,50,0,0));
    assert(!pl_terrain_world_set2x2(&adapter,4,18,50,0x91,tiles0));
    puts("PASS source H10-H12 effects through mutable WORLD/PNT frame scheduler");
    return 0;
}