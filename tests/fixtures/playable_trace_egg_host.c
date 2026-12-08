#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "playable_trace.h"
#include "egg_preview.h"
#include "egg_state12_step.h"
static int activate;
uint8_t pl_egg12_step_h28(pl_egg12_actor_state *e,const pl_egg12_c580 *a,pl_egg12_world *w,const pl_egg12_actor_slot *s,uint8_t verified,pl_egg12_step_evidence *p){
 (void)a;(void)w;(void)s;(void)verified;
 p->prefilter=0;p->terrain.route=3;p->terrain.left_class=0x20;p->terrain.right_class=0;
 if(activate){e->state=0x13;return 1;}return 0;
}
static uint16_t u16(const volatile uint8_t *p){return (uint16_t)(p[0]|(uint16_t)p[1]<<8);}
int main(void){
 uint8_t classes[3520]={0};pl_actor p={.x_fp=126*256L,.y_fp=80*256L,.vx=-2,.vy=0};
 pl_b2_live b={0};unsigned n;
 pl_preview_egg_init();assert(pl_preview_egg_world_y==80);
 activate=1;pl_preview_egg_tick(classes,0);assert(pl_preview_egg_state==0x13);
 pl_trace_capture(&p,7,0,&b,0);
 assert(pl_trace_snapshot[0]==0xa7&&pl_trace_snapshot[1]==2&&pl_trace_snapshot[2]%2==0);
 assert(u16(pl_trace_snapshot+3)==1);
 assert(pl_trace_snapshot[37]==0x13);
 assert(u16(pl_trace_snapshot+38)==0x6740);
 assert(pl_trace_events[2]==3); /* state 12 -> 13 */
 /* Simulate a fully committed logical 2x2 mutation, NOT merely phase. */
 b.terrain.classes=classes;
 b.last_status=PL_TERRAIN_APPLY_OK;
 classes[10*32+12]=classes[10*32+13]=0x60;
 classes[11*32+12]=classes[11*32+13]=0x60;
 b.accepted=1;b.last_action=0x20;b.b_last=1;b.phases=1;b.b2.natural20.x=12;b.b2.natural20.y=10;
 pl_trace_capture(&p,7,0,&b,0);
 assert(pl_trace_snapshot[10]==3); /* H24 accept, terrain mutation */
 assert(pl_trace_events[12+2]==1&&pl_trace_events[24+2]==2);
 assert(pl_trace_events[24+6]==0x60);
 classes[10*32+12]=classes[10*32+13]=0;
 classes[11*32+12]=classes[11*32+13]=0;
 b.phases=5;pl_trace_capture(&p,0,0,&b,0);
 assert(pl_trace_events[36+6]==0); /* phase5 verified class00 */
 /* A phase with a partial class block is not an observed commit. */
 classes[10*32+12]=0x60;
 b.phases=6;pl_trace_capture(&p,0,0,&b,0);
 assert(pl_trace_events[48+6]==0xff);
 classes[10*32+12]=0;
 for(n=0;n<240&&!pl_preview_round_won;n++){
  uint16_t y=pl_preview_egg_world_y;
  pl_preview_egg_tick(classes,y<784U?y:784U);
 }
 assert(pl_preview_round_won && !pl_preview_round_lost);
 assert(pl_preview_egg_grounded && pl_preview_egg_world_y==960U);
 assert(pl_preview_egg_y==(uint8_t)960U); /* legacy byte is diagnostic only */
 pl_trace_capture(&p,0,0,&b,784U);
 assert(pl_trace_snapshot[10]&8); /* contact event */
 /* Center contact uses the mutable WORLD class and returns to state 12. */
 pl_preview_egg_init();activate=1;pl_preview_egg_tick(classes,0);
 memset(classes,0,sizeof classes);classes[14*32+12]=0x20;
 for(n=0;n<17;n++)pl_preview_egg_tick(classes,0);
 assert(pl_preview_egg_grounded&&pl_preview_egg_world_y==112);
 assert(pl_preview_egg_state==0x12);
 pl_trace_reset();
 for(n=0;n<64;n++) assert(pl_trace_snapshot[n]==0);
 for(n=0;n<192;n++) assert(pl_trace_events[n]==0);
 pl_preview_egg_init();memset(&b,0,sizeof b);
 pl_trace_capture(&p,0,0,&b,0);
 assert(u16(pl_trace_snapshot+3)==1 && pl_trace_events[5]==0x12);
 assert(pl_trace_events[12+11]==0);
 puts("PASS: trace event layout, H24/H23, egg Y>255 bounded, center contact");
 return 0;
}
