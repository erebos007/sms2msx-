#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "button2_live.h"
static uint8_t tiles[PL_WORLD_CELLS],classes[PL_WORLD_CELLS];
static pl_world_collision world={tiles,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_b2_live live;
static uint8_t gfx[24]={106,107,108,109,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,25,26,27,28};
static void reset(void) {
 memset(tiles,0,sizeof tiles);memset(classes,0,sizeof classes);
 classes[10*32+14]=0x20;classes[10*32+15]=0x20;
 classes[10*32+12]=0x20;classes[10*32+13]=0x20;
 classes[11*32+12]=0x20;classes[11*32+13]=0x20;
 pl_pnt_dirty_reset(&dirty);pl_pnt_frame_scheduler_init(&scheduler,0);
 pl_b2_live_init(&live,classes,&world,&dirty,&scheduler,gfx);
}
static void tick(unsigned a,unsigned b,unsigned ready) {
 pl_b2_live_step(&live,(uint8_t)a,(uint8_t)b,(uint8_t)ready,122,80,0,0);
}
int main(void) {
 unsigned i;
 reset();tick(1,1,1);assert(live.edges==1 && live.accepted==0 && live.dropped==1);
 tick(0,1,1);assert(live.edges==1);tick(0,0,1);
 tick(0,1,0);assert(live.edges==2 && live.accepted==0);
 reset();
 /* Mid-transfer event must be queued and fired once after commit. */
 scheduler.pending=1;tick(0,1,1);
 assert(live.pending==1 && live.accepted==0 && live.edges==1);
 tick(0,1,1);assert(live.edges==1 && live.pending==1);
 scheduler.pending=0;tick(0,1,1);
 assert(live.pending==0 && live.accepted==1 && live.last_action==PL_H24_CLASS20);
 for(i=0;i<63;i++)tick(0,1,1);
 assert(live.phases==6 && classes[10*32+12]==0 && live.b2.natural20.active==0);
 assert(tiles[10*32+12]==25 && tiles[11*32+13]==28);
 tick(0,1,1);assert(live.accepted==1 && live.edges==1);
 tick(0,0,1);tick(0,1,1);
 assert(live.edges==2 && live.accepted==1);
 reset();tick(0,1,1);assert(live.accepted==1);
 /* H19 class40 is not safe to activate without its state25 restore gate. */
 reset();classes[10*32+12]=0x40;classes[10*32+13]=0x40;
 tick(0,1,1);
 assert(live.accepted==0 && live.phases==0 &&
        live.b2.actors[0].state==PL_B2_ACTOR_FREE);
 /* Retain the original position/facing while the row upload commits. */
 reset();scheduler.pending=1;tick(0,1,1);scheduler.pending=0;
 scheduler.scroll_row=1;
 pl_b2_live_step(&live,0,0,1,160,88,1,8);
 assert(live.pending==0 && live.dropped==0 && live.accepted==1);
 for(i=0;i<63;i++)pl_b2_live_step(&live,0,0,1,160,88,1,8);
 assert(live.phases==6 && classes[10*32+12]==0);
 assert(classes[10*32+14]==0x20 && tiles[10*32+12]==25);
 puts("PASS ButtonB edges, A priority, queued PNT, H24/H23 phases and scrolling press");
 return 0;
}
