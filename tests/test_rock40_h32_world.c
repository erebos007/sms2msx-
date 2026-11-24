#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "rock40_h32_world.h"
/* This is an isolated host integration test: the editor and bridge are
 * production sources, and only the PNT queue's hardware-facing edit is
 * replaced by this test double. No openMSX execution is claimed. */
static uint8_t classes[3520],pnt[3520],edits;
uint8_t pl_pnt_dirty_edit(pl_pnt_dirty_queue *q,pl_world_collision *w,
                          uint8_t x,uint8_t y,uint8_t tile,uint8_t scroll)
{
    (void)scroll;
    assert(q && w && w->world_pnt);
    w->world_pnt[(uint16_t)y*32U+x]=tile;
    ++edits;
    return PL_PNT_EDIT_QUEUED;
}
int main(void)
{
    pl_world_collision world={0};
    pl_pnt_dirty_queue dirty={0};
    pl_pnt_frame_scheduler scheduler={0};
    pl_terrain_world terrain={0};
    /* Test sentinel IDs. NOT claimed to be converted 033C..033F graphics. */
    const uint8_t graphics[4]={29,30,31,32};
    pl_h32_world_bridge bridge={0};
    pl_h32_rock rock={0};
    unsigned i;
    for(i=0;i<4;i++)
        classes[(18U+(i>>1))*32U+18U+(i&1)]=0x40;
    world.world_pnt=pnt;
    terrain.classes=classes;terrain.world=&world;terrain.dirty=&dirty;
    bridge.terrain=&terrain;bridge.scheduler=&scheduler;
    bridge.empty_art=graphics;
    assert(pl_h32_begin(&rock,classes,18,18,1));
    scheduler.pending=1;
    assert(!pl_h32_remove_terrain(&rock,pl_h32_clear_world,&bridge));
    assert(!edits && !rock.removed_terrain);
    scheduler.pending=0;
    assert(pl_h32_remove_terrain(&rock,pl_h32_clear_world,&bridge));
    assert(edits==4 && rock.removed_terrain);
    assert(bridge.result==(PL_TERRAIN_APPLY_OK|PL_TERRAIN_APPLY_QUEUED));
    for(i=0;i<4;i++) {
        unsigned idx=(18U+(i>>1))*32U+18U+(i&1);
        assert(classes[idx]==0 && pnt[idx]==graphics[i]);
    }
    assert(!pl_h32_remove_terrain(&rock,pl_h32_clear_world,&bridge));
    assert(edits==4);
    puts("PASS H32 WORLD/PNT bridge: pending guard, four edits, idempotence");
    return 0;
}

/* The playable H32 path does NOT pass a banked callback as a plain function
 * pointer across ROM banks; this direct bank5 entry handles the transition. */
uint8_t pl_h32_clear_rock_world(pl_h32_rock *r,pl_h32_world_bridge *b)
{
    if(!r || r->state!=PL_H32_ROCK_PUSH || r->removed_terrain)
        return PL_H32_REJECT;
    if(!pl_h32_clear_world(r->macro_x,r->macro_y,b))
        return PL_H32_REJECT;
    r->removed_terrain=1U;
    return PL_H32_OK;
}
