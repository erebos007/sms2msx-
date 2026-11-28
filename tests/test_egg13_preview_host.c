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
 for(n=0;n<200;n++)pl_preview_egg_tick(classes,pl_preview_egg_world_y);
 assert(pl_preview_egg_world_y==871&&pl_preview_egg_grounded);
 assert(pl_preview_egg_falls==255); /* saturating byte telemetry */
 /* Side-only contact must not stop the egg before the central probe. */
 pl_preview_egg_init();memset(classes,0,sizeof classes);
 classes[12*32+13]=0x60;
 classes[14*32+12]=0x20;
 pl_preview_egg_tick(classes,0);
 for(n=0;n<17;n++){
  assert(pl_preview_egg_state==0x13);
  pl_preview_egg_tick(classes,0);
 }
 assert(pl_preview_egg_state==0x12 && pl_preview_egg_grounded);
 assert(pl_preview_egg_probe_world_y==114 && pl_preview_egg_world_y==112);
 assert(pl_preview_egg_world_y_fp==(112UL<<8) && pl_preview_egg_vy_fp==0x440);

 /* The output alignment happens in SCREEN, then converts back to WORLD. */
 pl_preview_egg_init();
 pl_preview_egg_tick(classes,2);
 for(n=0;n<17;n++)pl_preview_egg_tick(classes,2);
 assert(pl_preview_egg_state==0x12 && pl_preview_egg_world_y==114);

 /* A lower marker threshold must affect the actual actor update. */
 pl_preview_egg_init();
 pl_preview_egg_marker_screen_y=0x68;
 pl_preview_egg_tick(classes,0);
 for(n=0;n<17;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_probe_world_y==114);
 assert(pl_preview_egg_state==0x13 && !pl_preview_egg_grounded);
 assert(pl_preview_round_lost);

 /* Class 90 is excluded. An unguarded contact below the marker loses the round. */
 pl_preview_egg_init();memset(classes,0,sizeof classes);
 classes[14*32+12]=0x90;classes[18*32+12]=0x20;
 pl_preview_egg_tick(classes,0);
 for(n=0;n<36 && !pl_preview_round_lost;n++){
  pl_preview_egg_tick(classes,0);
  assert(pl_preview_egg_state==0x13 && !pl_preview_egg_grounded);
 }
 assert(pl_preview_round_lost && pl_preview_egg_world_y>=144 && pl_preview_egg_world_y<152);
 {
    uint16_t y=pl_preview_egg_world_y;
    pl_preview_egg_tick(classes,0);
    assert(pl_preview_egg_world_y==y);
 }
 pl_preview_egg_init();memset(classes,0,sizeof classes);
 assert(!pl_preview_round_lost);
 pl_preview_egg_tick(classes,0);
 for(n=0;n<50 && !pl_preview_round_lost;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_round_lost && pl_preview_egg_world_y>=0xb8);
 /* At max camera 688, WORLD 872 is SCREEN B8. The display clamp
  * must not swallow that cutoff. */
 pl_preview_egg_init();
 pl_preview_egg_tick(classes,0);
 pl_preview_egg_world_y=870U;
 pl_preview_egg_world_y_fp=870UL<<8;
 pl_preview_egg_vy_fp=0x100U;
 pl_preview_egg_tick(classes,688U);
 assert(!pl_preview_round_lost && !pl_preview_egg_grounded);
 assert(pl_preview_egg_world_y==871U);
 pl_preview_egg_tick(classes,688U);
 assert(pl_preview_round_lost && !pl_preview_egg_grounded);
 assert(pl_preview_egg_probe_world_y==872U && pl_preview_egg_world_y==871U);
 puts("PASS center probe, marker guard, round loss, SCREEN alignment and WORLD bound");return 0;
}
