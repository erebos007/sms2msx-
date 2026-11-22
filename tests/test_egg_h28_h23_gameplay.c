#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "button2_terrain.h"
#include "egg_state12_step.h"
static uint8_t classes[32U*110U];
static void write_macro(uint8_t cls) {
  unsigned i;
  for(i=0;i<4;i++)classes[(10U+(i>>1))*32U+12U+(i&1U)]=cls;
}
static void scenario(uint8_t block_actor) {
  pl_b2_terrain_state mutations;
  pl_b2_terrain_write writes[PL_B2_MAX_WRITES];
  pl_egg12_world world={classes,0,0,0,0};
  pl_egg12_c580 external={0,0,0,0,0};
  pl_egg12_actor_slot actors[3]={{0,0,0},{0,0,0},{0,0,0}};
  pl_egg12_actor_state egg={0x12U,0x6740U,80U,0U};
  pl_egg12_step_evidence ev;
  uint8_t count,phase=0U;
  unsigned service;
  memset(classes,0x20,sizeof(classes));
  write_macro(0x20U);
  actors[1].active=block_actor;
  actors[1].overlap_known=1;
  actors[1].overlaps=block_actor;
  pl_b2_init(&mutations);
  assert(pl_b2_request_natural20(&mutations,0x20U,12U,10U,1U));
  for(service=1;service<=63;service++) {
    count=pl_b2_service(&mutations,PL_B2_TICK_NATURAL20,writes);
    if(count) {
      assert(count==1 && writes[0].effect==PL_B2_EFFECT_NATURAL20);
      assert(writes[0].phase==++phase);
      assert(service==(unsigned)(3U+12U*(phase-1U)));
      write_macro(writes[0].class_value);
    }
    if(egg.state==0x12U) {
      uint8_t decision=pl_egg12_step_h28(&egg,&external,&world,actors,1U,&ev);
      if(service<51U) {
        assert(decision==PL_EGG12_STEP_STAY && egg.state==0x12U);
      } else if(block_actor) {
        assert(decision==PL_EGG12_STEP_STAY && egg.state==0x12U);
        assert(ev.terrain.route==PL_EGG12_OVERLAP);
      } else {
        assert(decision==PL_EGG12_STEP_ENTER13 && egg.state==0x13U);
        assert(egg.c28c==0x5F40U && ev.terrain.route==PL_EGG12_ELIGIBLE);
      }
    }
  }
  assert(phase==6 && classes[10U*32U+12U]==0);
  assert(egg.state==(block_actor?0x12U:0x13U));
}
int main(void) {
  scenario(0U);
  scenario(1U);
  puts("PASS H23/H28 integrated: stage5 conditional egg transition, overlap forbids transition");
  return 0;
}