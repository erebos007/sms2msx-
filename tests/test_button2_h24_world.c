#include <stdint.h>
#include <string.h>
#include <assert.h>
#include <stdio.h>
#include "button2_h24_world.h"
static uint8_t classes[3520];
int main(void){
 pl_h24_input in={2,0,1,122,80,0,0,0};
 pl_h24_world_reader reader;pl_h24_result decision;
 pl_b2_terrain_state state;pl_b2_terrain_write immediate={0};
 pl_b2_terrain_write writes[PL_B2_MAX_WRITES];
 unsigned i,writes_seen=0;
 memset(classes,0,sizeof classes);
 /* Original Level01: first x14,row10=20; target x12,row10=20;
  * overhead x12,row9=00. SOURCE-ALIGNED H22/H24 contact vector.
  */
 classes[10*32+14]=0x20;
 classes[10*32+12]=0x20;
 reader.classes=classes;reader.anchor.world_top_row=0;
 reader.anchor.physical_top_row=0;reader.anchor.anchor_valid=1;
 pl_b2_init(&state);
 assert(pl_h24_begin_world(&in,&reader,&state,1,&decision,&immediate)==PL_H24_CLASS20);
 assert(decision.name_word_address==0x3a98);
 assert(state.natural20.active && state.natural20.x==12 && state.natural20.y==10);
 assert(!pl_h24_begin_world(&in,&reader,&state,1,&decision,&immediate));
 for(i=1;i<=63;++i){
  uint8_t n=pl_b2_service(&state,PL_B2_TICK_NATURAL20,writes);
  if(n) {assert(n==1 && writes[0].effect==PL_B2_EFFECT_NATURAL20);
    assert(writes[0].x==12&&writes[0].y==10);
    assert(writes[0].class_value==(writes[0].phase<=4?0x60:0));
    ++writes_seen;
  }
 }
 assert(writes_seen==6 && !state.natural20.active);
 in.button1_edge=1;assert(!pl_h24_begin_world(&in,&reader,&state,1,&decision,&immediate));
 in.button1_edge=0;in.actor_state=4;assert(!pl_h24_begin_world(&in,&reader,&state,1,&decision,&immediate));
 in.actor_state=2;reader.anchor.anchor_valid=0;
 assert(!pl_h24_begin_world(&in,&reader,&state,1,&decision,&immediate));
#ifdef PL_EGG_PLAYABLE
 /* Level 1 bottom: the top of the final class-20 platform is row 108.
  * Its opening at column 2 is diggable from the right, with camera at 736. */
 pl_b2_init(&state);
 memset(classes,0,sizeof classes);
 classes[108*32+2]=classes[108*32+4]=0x20;
 in.player_x=32;
 in.player_y=128;
 in.scroll_c15b=64;
 assert(pl_sms_make_anchor(736,64,&reader.anchor));
 assert(pl_h24_begin_world_natural20(&in,&reader,&state,&decision)==PL_H24_CLASS20);
 assert(state.natural20.x==2 && state.natural20.y==108);
 writes_seen=0;
 for(i=1;i<=23;++i)
  writes_seen+=pl_b2_service(&state,PL_B2_TICK_NATURAL20,writes);
 assert(writes_seen==6 && !state.natural20.active);
 assert(!pl_sms_make_anchor(792,120,&reader.anchor));
#endif
 puts("PASS H24 real-class WORLD bridge -> independent H23 six-phase service");
 return 0;
}