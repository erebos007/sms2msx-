#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "onegg.h"
static uint8_t overlap(uint8_t h,uint8_t l,uint8_t d,uint8_t e)
{
    return h>=d ? h<e : l>=d;
}
static uint8_t contact(const pl_onegg *p,pl_onegg_box *egg)
{
    uint8_t x=(uint8_t)(p->x>>8), y=(uint8_t)(p->y>>8);
    uint8_t top=(uint8_t)(egg->y+egg->yoff), left=(uint8_t)(egg->x+egg->xoff);
    /* 0BEE/0BF4: byte sums, then asymmetric Range_Overlap. */
    uint8_t foot=(uint8_t)(y+p->yoff+p->height);
    uint8_t edge=(uint8_t)(x+p->xoff);
    egg->contact=(uint8_t)(overlap(foot,foot,top,(uint8_t)(top+egg->height)) &&
        overlap(edge,(uint8_t)(edge+p->width),left,(uint8_t)(left+egg->width)));
    if(egg->contact) egg->contact_id=p->id;
    return egg->contact;
}
uint8_t pl_onegg_enter(pl_onegg *p,pl_onegg_box *egg,uint16_t *egg_vx,pl_onegg_probe tile,void *ctx)
{
    uint8_t y=(uint8_t)(egg->y-8U);
    if(!contact(p,egg)) return 0;
    p->vy=0;
    if(egg->y<8U) y=(uint8_t)(y+32U);
    if((tile((uint8_t)(egg->x-16U),y,ctx)&0xe0U) &&
       (tile((uint8_t)(egg->x+16U),y,ctx)&0xe0U)) return 2;
    if(egg->x<(uint8_t)(p->x>>8)) {p->vx=0x0100U;*egg_vx=0xff00U;}
    else {p->vx=0xff00U;*egg_vx=0x0100U;}
    p->state=5;
    return 1;
}
uint8_t pl_onegg_step(pl_onegg *p,pl_onegg_box *egg,uint8_t pressed,uint8_t released,pl_onegg_probe tile,void *ctx)
{
    uint8_t x,y,a;
    if(pressed) return 1;
    x=(uint8_t)((p->x>>8)+((p->vx&0x8000U)?6:-6));
    y=(uint8_t)(p->y>>8);
    a=tile(x,(uint8_t)(y-1U),ctx);
    (void)tile(x,(uint8_t)(y-13U),ctx);
    if(a&0xe0U) p->vx=0;
    p->x=(uint16_t)(p->x+p->vx);
    if(p->stun) --p->stun;
    else {
        p->y=(uint16_t)(p->y+p->vy);
        p->vy=(uint16_t)(p->vy+p->gravity);
        if(p->vy&0x8000U) {if(released) p->vy=(uint16_t)((p->vy>>1)|0x8000U);}
        else if(p->vy>=0x0700U) p->vy&=0xff00U;
    }
    if(!contact(p,egg)) {p->state=3;p->vx=0;}
    return 0;
}

uint16_t pl_onegg_jump_velocity(uint8_t terrain,uint8_t modifier)
{
    if(terrain&0xe0U) return 0xfd80U;
    return modifier?0xfc00U:0xfc80U;
}
