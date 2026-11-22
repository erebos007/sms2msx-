#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "button2_h24_gate.h"
struct fixture {uint8_t first,neighbor,above,y;unsigned reads;};
static uint8_t read_at(uint16_t address,void *ptr){
 struct fixture *f=(struct fixture*)ptr;
 f->reads++;
 if(address==0x3a9dU)return f->first;
 if(address==0x3a99U)return f->neighbor;
 if(address==0x3a59U)return f->above;
 return 0;
}
static uint8_t constant_read(uint16_t address,void *ptr){
 (void)address;(void)ptr;return 0x20;
}
static uint8_t anywhere(uint16_t address,uint8_t scroll,void *ptr){
 (void)address;(void)scroll;(void)ptr;return 0xc8;
}
static uint8_t screen(uint16_t address,uint8_t scroll,void *ptr){
 struct fixture *f=(struct fixture*)ptr;
 assert(address==0x3a59U); assert(scroll==0U);
 return f->y;
}
int main(void){
 pl_h24_input in={2,0,1,122,80,0,0,0};
 pl_h24_result r;struct fixture f={0x20,0x20,0,80,0};
 assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_CLASS20);
 assert(r.first_high==0x3a9d && r.neighbor_high==0x3a99 &&
        r.name_word_address==0x3a98 && r.overhead_high==0x3a59);
 in.button1_edge=1;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));in.button1_edge=0;
 in.button2_edge=0;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));in.button2_edge=1;
 in.actor_state=4;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));in.actor_state=2;
 f.first=0;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));
 f.first=0xa0;assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_A0);assert(r.name_word_address==0x3a9c);
 f.first=0x20;f.neighbor=0;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));
 f.neighbor=0x40;f.above=0x60;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));
 f.above=0xe0;in.c19c=1;assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_CLASS40);
 in.c19c=0;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));
 f.y=200;assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_CLASS40);
 f.neighbor=0x60;assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_RET60);
 f.neighbor=0x80;assert(pl_h24_button2_gate(&in,read_at,screen,&f,&r)==PL_H24_CLASS80);
 f.neighbor=0xc0;assert(!pl_h24_button2_gate(&in,read_at,screen,&f,&r));
 /* Cross-row compensation must reject extreme two 8x8 name columns. */
 in.player_x=0;in.player_y=80;in.field21=0;in.c19c=1;
 assert(!pl_h24_button2_gate(&in,constant_read,anywhere,0,&r));
 assert((r.neighbor_high&0x3fU)>=0x3cU);
 in.player_x=240;in.field21=1;
 assert(!pl_h24_button2_gate(&in,constant_read,anywhere,0,&r));
 assert((r.neighbor_high&0x3fU)<4U);
 /* 07FFh byte arithmetic for all software scroll bytes/name rows. */
 {unsigned scroll,row;
  for(scroll=0;scroll<224;scroll++)for(row=0;row<28;row++){
   int sy=(int)row*8-(int)(scroll&0xf0U);
   if(sy<0)sy+=224;
   assert(pl_h24_screen_y_07ff_exact((uint16_t)(0x3801U+64U*row),
                                    (uint8_t)scroll)==(uint8_t)sy);
  }
 }
 puts("PASS H24 first/neighbor/overhead, row-crossing, 07FF scan, actor/edge gates");
 return 0;
}