#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "egg_state12_step.h"
static uint8_t plane[32U*110U];
static void frame2858(void) {
  memset(plane,0x20,sizeof(plane));
  plane[10U*32U+12U]=0x60;
  plane[10U*32U+13U]=0x60;
}
int main(void) {
  pl_egg12_actor_state egg;
  pl_egg12_c580 ext={0,0,0,0,0};
  pl_egg12_actor_slot actors[3]={{0,0,0},{0,0,0},{0,0,0}};
  pl_egg12_world world={plane,0,0,0,0};
  pl_egg12_step_evidence ev;
  uint8_t status;
  /* H28 counterfactual: class60 under both H25 X-5/X+5 probes. */
  frame2858();egg=(pl_egg12_actor_state){0x12,0x6740,80,0};
  status=pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev);
  assert(status==PL_EGG12_STEP_STAY && egg.state==0x12);
  assert(ev.terrain.left_class==0x60 && ev.terrain.right_class==0x60);
  assert(ev.terrain.route==PL_EGG12_NONZERO);
  /* Original H23 writer class60->00; the two probes now read 00. */
  plane[10U*32U+12U]=plane[10U*32U+13U]=0x00;
  status=pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev);
  assert(status==PL_EGG12_STEP_ENTER13 && egg.state==0x13);
  assert(egg.c28c==0x5f40 && ev.terrain.route==PL_EGG12_ELIGIBLE);
  /* Same world, active actor with real 0BEE overlap blocks 15EE route. */
  egg=(pl_egg12_actor_state){0x12,0x6740,80,0};
  actors[0]=(pl_egg12_actor_slot){1,1,1};
  status=pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev);
  assert(status==PL_EGG12_STEP_STAY && egg.state==0x12);
  assert(ev.terrain.route==PL_EGG12_OVERLAP && ev.terrain.checked_slots==1);
  actors[0].overlap_known=0;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_UNRESOLVED);
  assert(egg.state==0x12);
  actors[0].active=0;
  /* An empty but unverified actor pool is NOT evidence of no overlaps. */
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,0U,&ev)==PL_EGG12_STEP_UNRESOLVED);
  assert(egg.state==0x12U);
  /* Unknown C580 geometry must not be treated as bypass/clear. */
  ext.state=0x32;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_UNRESOLVED);
  assert(egg.state==0x12);
  /* H08 C580 pushes X directly, bypassing both H25 probes and state change. */
  ext.rectangle_known=1;ext.point_inside=1;ext.vx_fp=0x0203;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_EXTERNAL_X);
  assert(egg.x_fp==0x6943 && egg.state==0x12);
  /* E0 under the egg is handled by 0744's C19C suppression, NOT solid flag. */
  egg=(pl_egg12_actor_state){0x12,0x6740,80,0};ext.state=0;
  plane[10U*32U+12U]=plane[10U*32U+13U]=0xe0;
  world.c19c=0;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_STAY);
  assert(world.saw_e0 && egg.state==0x12);
  world.c19c=4;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_ENTER13);
  assert(world.saw_e0 && egg.state==0x13);
  /* Y beyond loaded WORLD must never silently authorize egg falling. */
  egg=(pl_egg12_actor_state){0x12,0x6740,80,0};
  world.c19c=0;world.scroll_px=850;
  assert(pl_egg12_step_h28(&egg,&ext,&world,actors,1U,&ev)==PL_EGG12_STEP_UNRESOLVED);
  assert(egg.state==0x12);
  puts("PASS H28: counterfactual 60->00, actor overlap, C580, E0 and out-of-WORLD");
  return 0;
}