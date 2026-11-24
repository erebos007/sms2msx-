#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "egg_preview.h"
#include "egg_state12_step.h"
uint8_t pl_egg12_step_h28(pl_egg12_actor_state *e,const pl_egg12_c580 *ex,
  pl_egg12_world *w,const pl_egg12_actor_slot *slots,uint8_t verified,pl_egg12_step_evidence *proof){
 (void)ex;(void)w;(void)slots;(void)verified;
 proof->prefilter=PL_EGG12_PREFILTER_TERRAIN;
 proof->terrain.route=1;proof->terrain.left_class=0;
 proof->terrain.right_class=0;
 e->state=0x13;return 1;
}
int main(void){
 static uint8_t classes[3520];int n;
 pl_preview_egg_init();
 pl_preview_egg_tick(classes,0);assert(pl_preview_egg_state==0x13);
 assert(pl_preview_egg_vy_fp==0);
 for(n=0;n<10;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_world_y_fp==((91UL<<8)+0x40));
 assert(pl_preview_egg_vy_fp==0x280);
 for(n=0;n<200;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_world_y==871&&pl_preview_egg_grounded);
 assert(pl_preview_egg_falls==255); /* saturating byte telemetry */
 pl_preview_egg_init();memset(classes,0,sizeof classes);
 classes[12*32+12]=0x60; /* row 12 starts Y96 */
 pl_preview_egg_tick(classes,0);
 for(n=0;n<50;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_grounded&&pl_preview_egg_world_y==87);
 /* The fast 7px update must not tunnel through a one-row obstacle. */
 pl_preview_egg_init();memset(classes,0,sizeof classes);
 classes[14*32+12]=0x20;pl_preview_egg_tick(classes,0);
 for(n=0;n<60;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_grounded && pl_preview_egg_world_y==103);
 puts("PASS source-backed Y8.8, collision sweep, no WORLD wrap");return 0;
}