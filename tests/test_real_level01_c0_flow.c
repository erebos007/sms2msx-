#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "terrain_c0_coordinates.h"
#include "terrain_c0_world.h"
#include "terrain_c0_event.h"
#include "pnt_frame_scheduler.h"
/* Link from host fixture: these are actual Level01 classes/graphics as read
 * from hash-verified original SMS ROM and validated packed V9938 assets. */
extern const uint8_t real_c0_positions[8][2];
extern const uint8_t real_c0_phase_tiles[8][4];
static uint8_t world_tiles[PL_WORLD_CELLS],logical_classes[PL_WORLD_CELLS];
static uint8_t pnt_ring[1024];
static pl_world_collision world={world_tiles,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_c0_world_adapter adapter={logical_classes,&world,&dirty};
int main(void)
{
    unsigned top, i, tick, phases=0,commits=0;
    pl_c0_event e={0,0,0};
    pl_c0_world_coord selected={0,0};
    pl_sms_world_anchor anchor;
    pl_c0_transition transition;
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,40);
    memset(pnt_ring,0xff,sizeof pnt_ring);
    for(i=0;i<8;i++) {
        uint8_t x=real_c0_positions[i][0],y=real_c0_positions[i][1];
        for(top=0;top<=86;top++) {
            unsigned cy,source_y;
            uint16_t address;
            pl_c0_world_coord out;
            if(y<top)continue;
            cy=y-top;
            if(cy>=24U || y+1U>=110U)continue; /* 0744h accepts Y<C0 */
            source_y=cy*8U;
            assert(pl_sms_make_anchor((uint16_t)(top*8U),
                   (uint8_t)((top*8U)%224U),&anchor));
            address=pl_sms_name_address_0766((uint8_t)(x*8U),
                   (uint8_t)source_y,(uint8_t)((top*8U)%224U));
            assert(address!=PL_SMS_NAME_INVALID);
            assert(pl_c0_name_to_world(address,&anchor,&out));
            assert(out.x==x && out.y==y);
        }
    }
    /* Use an actually present C0 macro at WORLD (2,50). At scroll top
     * 40, the ledger anchors physical row 8 -> name row 18. */
    assert(pl_sms_make_anchor(320U,96U,&anchor));
    assert(pl_sms_name_address_0766(16U,80U,96U)==0x3d84U);
    assert(pl_c0_name_to_world(0x3d84U,&anchor,&selected));
    assert(selected.x==2 && selected.y==50);
    /* Our PNT ring top=40; a 2x2 at y=50 is resident. */
    assert(pl_c0_event_enqueue(&e,0x3d84U));
    for(tick=1;tick<=81;tick++) {
        uint8_t status,phase_index;
        pl_c0_event_service(&e,&transition);
        if(!transition.changed)continue;
        phase_index=(uint8_t)((transition.phase==1U)?4U:5U-transition.phase);
        status=pl_c0_world_apply(&adapter,selected.x,selected.y,40,
                                  &transition,real_c0_phase_tiles[phase_index]);
        assert(status==(PL_C0_WORLD_APPLIED|PL_C0_WORLD_QUEUED));
        assert(dirty.count==4);
        while(dirty.count) {
            uint16_t addr;
            assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,40)==PL_PNT_TX_DIRTY);
            addr=scheduler.transfer.vram_address;
            assert(addr>=0x8000U && addr<0x8400U);
            pnt_ring[addr-0x8000U]=scheduler.transfer.bytes[0];
            assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
            commits++;
        }
        phases++;
        for(i=0;i<4;i++) {
            uint8_t x=(uint8_t)(2+(i&1U)),y=(uint8_t)(50+(i>>1));
            uint16_t index=(uint16_t)y*32U+x;
            assert(logical_classes[index]==transition.new_class);
            assert(world_tiles[index]==real_c0_phase_tiles[phase_index][i]);
            assert(pnt_ring[(y&31U)*32U+x]==world_tiles[index]);
        }
    }
    assert(phases==5 && commits==20 && e.tag==0);
    assert(logical_classes[50U*32U+2U]==0);
    /* Same physical name address after a different anchored scroll epoch
     * can refer to a DIFFERENT absolute WORLD block. */
    assert(pl_sms_make_anchor(480U,32U,&anchor));
    assert(pl_c0_name_to_world(0x3d84U,&anchor,&selected));
    assert(selected.x==2 && selected.y==78);
    anchor.anchor_valid=0;
    assert(!pl_c0_name_to_world(0x3d84U,&anchor,&selected));
    printf("PASS real Level01: 8 C0 anchors, 5 original graphic phases, %u committed PNT writes\n",commits);
    return 0;
}