#include <stdint.h>
#include "terrain_c0_event.h"
#include "terrain_c0_world.h"
static uint8_t map[PL_WORLD_CELLS];
static uint8_t classes[PL_WORLD_CELLS];
static pl_world_collision world={map,0};
static pl_pnt_dirty_queue dirty;
static pl_c0_world_adapter adapter={classes,&world,&dirty};
int main(void)
{
    volatile uint8_t *r=(volatile uint8_t *)0xd800;
    pl_c0_event event={0,0,0};
    pl_c0_transition phase;
    const uint8_t gfx[4]={0x41,0x42,0x43,0x44};
    uint8_t tick, count=0, i, flags;
    r[0]=0xe1; r[1]=0; r[2]=0; r[3]=0; r[4]=0;
    pl_pnt_dirty_reset(&dirty);
    if(!pl_c0_event_enqueue(&event,0x3a94))for(;;){}
    for(tick=1;tick<=81;tick++) {
        pl_c0_event_service(&event,&phase);
        if(!phase.changed)continue;
        flags=pl_c0_world_apply(&adapter,10,10,32,&phase,gfx);
        if(flags!=(PL_C0_WORLD_APPLIED|PL_C0_WORLD_NONRESIDENT))for(;;){}
        ++count;
    }
    r[1]=count;
    r[2]=(uint8_t)dirty.revision;
    r[3]=classes[10U*32U+10U];
    r[4]=map[11U*32U+11U];
    if(count!=5 || dirty.revision!=20 || dirty.count!=0 ||
       classes[10U*32U+10U]!=0 || map[11U*32U+11U]!=0x44 ||
       event.tag || dirty.needs_resync) for(;;){}
    for(i=0;i<4;i++){
        uint8_t x=(uint8_t)(10+(i&1)),y=(uint8_t)(10+(i>>1));
        if(classes[(uint16_t)y*32U+x]!=0 || map[(uint16_t)y*32U+x]!=gfx[i])for(;;){}
    }
    r[0]=0xa5;
    for(;;){}
    return 0;
}
