#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "button2_terrain.h"
#include "terrain_mutation_world.h"
#include "pnt_frame_scheduler.h"
static uint8_t graphics[PL_WORLD_CELLS],classes[PL_WORLD_CELLS],ring[1024];
static pl_world_collision world={graphics,0};
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_terrain_world adapter={classes,&world,&dirty};
static void flush(void)
{
  while(dirty.count){uint16_t addr;
    assert(pl_pnt_frame_prepare(&scheduler,&dirty,&world,50)==PL_PNT_TX_DIRTY);
    addr=scheduler.transfer.vram_address;
    assert(addr>=PL_WORLD_PNT_BASE && addr<PL_WORLD_PNT_BASE+1024);
    ring[addr-PL_WORLD_PNT_BASE]=scheduler.transfer.bytes[0];
    assert(pl_pnt_frame_commit(&scheduler,&dirty,&world));
  }
}
static void apply(pl_b2_terrain_write *e,const uint8_t *visual)
{ assert(pl_terrain_world_set2x2(&adapter,e->x,e->y,50,e->class_value,visual)==3);flush(); }
int main(void)
{
  pl_b2_terrain_state s;pl_b2_terrain_write e,w[PL_B2_MAX_WRITES];
  static const uint8_t t80[4]={13,14,15,16},tA0[4]={17,18,19,20};
  static const uint8_t t40[4]={5,6,7,8},t60[4]={25,26,27,28};
  static const uint8_t t00[4]={25,26,27,28};
  unsigned n,updates=0;
  memset(graphics,0,sizeof(graphics));memset(classes,0,sizeof(classes));
  pl_pnt_dirty_reset(&dirty);pl_pnt_frame_scheduler_init(&scheduler,50);pl_b2_init(&s);
  assert(pl_b2_request(&s,0x80,22,72,1,&e));apply(&e,t80);
  assert(pl_b2_request(&s,0xa0,18,72,1,&e));apply(&e,tA0);
  for(n=0;n<32;n++){
    uint8_t count=pl_b2_service(&s,PL_B2_TICK_OVERLAYS,w);
    if(n<31)assert(!count);
    else {assert(count==2);apply(&w[0],t80);apply(&w[1],tA0);}
  }
  assert(pl_b2_request(&s,0x40,10,66,1,&e));
  assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==0);
  assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==1);
  assert(w[0].class_value==0x60);apply(&w[0],t60);
  for(n=0;n<62;n++)assert(!pl_b2_service(&s,PL_B2_TICK_ACTORS,w));
  assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==1);
  assert(w[0].class_value==0);apply(&w[0],t00);
  assert(!pl_b2_restore_actor40(&s,0,0,&e));
  assert(pl_b2_restore_actor40(&s,0,1,&e));apply(&e,t40);
  assert(classes[66*32+10]==0x40 && graphics[66*32+10]==5);
  /* H23 is separate from C0, at the source-mapped natural target. */
  assert(pl_b2_request_natural20(&s,0x20,12,70,1));
  for(n=1;n<=63;n++){
    uint8_t count=pl_b2_service(&s,PL_B2_TICK_NATURAL20,w);
    if(count){uint8_t tiles[4]={25,26,27,28};
      assert(count==1 && w[0].effect==PL_B2_EFFECT_NATURAL20);
      apply(&w[0],tiles);++updates;
    }
  }
  assert(updates==6 && classes[70*32+12]==0x00);
  assert(dirty.count==0 && dirty.revision==52);
  puts("PASS H19+H23 class plane and PNT WORLD transactions");
  return 0;
}