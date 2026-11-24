#ifdef PL_MUTABLE_BANKED
#pragma bank 5 /* H32 isolated from bank4's trace-critical 343-byte margin */
#endif
#include "rock40_h32.h"
#define PL_H32_WORLD_WIDTH 32U
#define PL_H32_WORLD_HEIGHT 110U
uint8_t pl_h32_begin(pl_h32_rock *r,const uint8_t *classes,
 uint8_t macro_x,uint8_t macro_y,uint8_t guard_verified)
{
 uint8_t i;
 if(!r || !classes || !guard_verified || r->state!=PL_H32_ROCK_INACTIVE ||
    macro_x>30U || macro_y>108U || (macro_x&1U) || (macro_y&1U))return PL_H32_REJECT;
 for(i=0;i<4U;++i) {
   uint8_t x=(uint8_t)(macro_x+(i&1U));
   uint8_t y=(uint8_t)(macro_y+(i>>1));
   if(classes[(uint16_t)y*PL_H32_WORLD_WIDTH+x]!=0x40U)return PL_H32_REJECT;
 }
 /* Original H32 macro(9,9) at WORLD pixels(144,144):
  * actor first appears x151,Y160 in frame5003. */
 r->state=PL_H32_ROCK_PUSH;
 r->macro_x=macro_x;r->macro_y=macro_y;
 r->x=(uint8_t)(macro_x*8U+7U);
 r->y_fp=((uint32_t)macro_y*8UL+16UL)<<8;
 r->fall_vy=0U;
 r->removed_terrain=0U;r->gangow_hit=0U;
 return PL_H32_OK;
}
uint8_t pl_h32_remove_terrain(pl_h32_rock *r,
 pl_h32_clear_callback commit,void *context)
{
 if(!r || r->state!=PL_H32_ROCK_PUSH || r->removed_terrain || !commit)
   return PL_H32_REJECT;
 if(!commit(r->macro_x,r->macro_y,context))return PL_H32_REJECT;
 r->removed_terrain=1U;return PL_H32_OK;
}
uint8_t pl_h32_push_left(pl_h32_rock *r,uint8_t target_x)
{
 if(!r || r->state!=PL_H32_ROCK_PUSH || !r->removed_terrain ||
    target_x>=r->x)return PL_H32_REJECT;
 --r->x;
 if(r->x==target_x)r->state=PL_H32_ROCK_FALL;
 return PL_H32_OK;
}
uint8_t pl_h32_set_fall_y(pl_h32_rock *r,uint32_t new_y_fp)
{
 if(!r || r->state!=PL_H32_ROCK_FALL || new_y_fp<r->y_fp)
   return PL_H32_REJECT;
 r->y_fp=new_y_fp;return PL_H32_OK;
}
uint8_t pl_h32_step_demo_fall(pl_h32_rock *r,uint16_t screen_top_px)
{
 if(r->state!=PL_H32_ROCK_FALL)return PL_H32_REJECT;
 r->y_fp+=r->fall_vy;
 r->fall_vy+=0x0040U;
 if(r->fall_vy>=0x0700U)r->fall_vy&=0xFF00U;
 if((r->y_fp>>8)<(uint32_t)screen_top_px+208UL)return PL_H32_REJECT;
 r->state=PL_H32_ROCK_INACTIVE;
 return PL_H32_OK;
}
uint8_t pl_h32_mark_gangow_hit(pl_h32_rock *r,uint8_t contact_verified)
{
 if(!r || r->state!=PL_H32_ROCK_FALL || !contact_verified || r->gangow_hit)
   return PL_H32_REJECT;
 r->gangow_hit=1U;return PL_H32_OK;
}