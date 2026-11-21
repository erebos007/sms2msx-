#include <stdint.h>
#include "terrain_c0_coordinates.h"
#include "terrain_c0_event.h"
#include "terrain_c0_world.h"
extern const uint8_t real_c0_phase_tiles[8][4];
static uint8_t world_tiles[PL_WORLD_CELLS], classes[PL_WORLD_CELLS];
static pl_world_collision world={world_tiles,0};
static pl_pnt_dirty_queue dirty;
static pl_c0_world_adapter adapter={classes,&world,&dirty};
int main(void)
{
    volatile uint8_t *r=(volatile uint8_t*)0xd800;
    pl_c0_world_coord coord={0,0};
    pl_sms_world_anchor anchor={40,12,1};
    pl_c0_event event={0,0,0};
    pl_c0_transition phase;
    uint8_t count=0,tick,index,i,status;
    for(i=0;i<8;i++)r[i]=0;
    if(!pl_c0_name_to_world(0x3d84,&anchor,&coord))for(;;){}
    if(coord.x!=2 || coord.y!=50)for(;;){}
    classes[50U*32U+2U]=0xc0;
    pl_pnt_dirty_reset(&dirty);
    if(!pl_c0_event_enqueue(&event,0x3d84))for(;;){}
    for(tick=1;tick<=81;tick++) {
        pl_c0_event_service(&event,&phase);
        if(!phase.changed)continue;
        index=(uint8_t)((phase.phase==1)?4:5-phase.phase);
        status=pl_c0_world_apply(&adapter,coord.x,coord.y,0,&phase,
                                  real_c0_phase_tiles[index]);
        if(status!=(PL_C0_WORLD_APPLIED|PL_C0_WORLD_NONRESIDENT))for(;;){}
        count++;
    }
    if(count!=5 || dirty.revision!=20 || classes[50U*32U+2U]!=0 ||
       world_tiles[51U*32U+3U]!=28 || event.tag)for(;;){}
    r[1]=count;r[2]=(uint8_t)dirty.revision;
    r[3]=classes[50U*32U+2U];r[4]=world_tiles[51U*32U+3U];
    r[5]=coord.x;r[6]=coord.y;
    anchor.world_top_row=60;anchor.physical_top_row=4;
    if(!pl_c0_name_to_world(0x3d84,&anchor,&coord) || coord.y!=78)for(;;){}
    r[7]=coord.y;
    r[0]=0xa5;
    for(;;){}
    return 0;
}