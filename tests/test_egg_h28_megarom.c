#include <stdint.h>
#include "egg_state12_step.h"
/* ROM test only. Not included in the production gameplay build. */
static uint8_t classes[32U*110U];
static pl_egg12_c580 external_actor;
static pl_egg12_actor_slot actors[3];
static pl_egg12_world world;
static pl_egg12_actor_state egg;
static pl_egg12_step_evidence ev;
static volatile uint8_t *const result=(volatile uint8_t*)0xD800;
static void reset_egg(void) {
  egg.state=0x12; egg.x_fp=0x6740; egg.screen_y=80; egg.c28c=0;
}
int main(void) {
  uint16_t i;
  uint8_t r;
  for(i=0;i<3520U;++i) classes[i]=0;
  for(i=0;i<16U;++i) result[i]=0;
  external_actor.state=0;external_actor.rectangle_known=0;
  external_actor.point_inside=0;external_actor.field33=0;external_actor.vx_fp=0;
  for(i=0;i<3U;++i) {
    actors[i].active=0;actors[i].overlap_known=0;actors[i].overlaps=0;
  }
  world.classes=classes;world.scroll_px=0;world.c19c=0;
  world.saw_e0=0;world.invalid_read=0;
  /* STAY: two original H28 class60 probes. */
  classes[10U*32U+12U]=0x60;classes[10U*32U+13U]=0x60;
  reset_egg();r=pl_egg12_step_h28(&egg,&external_actor,&world,actors,1,&ev);
  result[1]=r;result[2]=egg.state;
  result[3]=ev.terrain.left_class;result[4]=ev.terrain.right_class;
  /* ENTER13: both source class bytes are zero and pool is verified clear. */
  classes[10U*32U+12U]=classes[10U*32U+13U]=0;
  reset_egg();r=pl_egg12_step_h28(&egg,&external_actor,&world,actors,1,&ev);
  result[5]=r;result[6]=egg.state;result[7]=(uint8_t)egg.c28c;
  result[8]=(uint8_t)(egg.c28c>>8);
  /* UNRESOLVED: no authoritative actor pool; never infer state13. */
  reset_egg();r=pl_egg12_step_h28(&egg,&external_actor,&world,actors,0,&ev);
  result[9]=r;result[10]=egg.state;
  /* STAY: known active actor with original 0BEE overlap witness. */
  actors[0].active=1;actors[0].overlap_known=1;actors[0].overlaps=1;
  reset_egg();r=pl_egg12_step_h28(&egg,&external_actor,&world,actors,1,&ev);
  result[11]=r;result[12]=egg.state;
  result[13]=(uint8_t)((result[1]==0 && result[2]==0x12 &&
     result[3]==0x60 && result[4]==0x60 && result[5]==1 &&
     result[6]==0x13 && result[7]==0x40 && result[8]==0x5f &&
     result[9]==3 && result[10]==0x12 && result[11]==0 &&
     result[12]==0x12)?0x5a:0xe1);
  result[0]=0xa5;
  for(;;) {
#asm
    halt
#endasm
  }
  return 0;
}