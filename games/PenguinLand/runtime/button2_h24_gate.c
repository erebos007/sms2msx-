#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_h24_gate.h"
#include "terrain_c0_coordinates.h"
uint8_t pl_h24_screen_y_07ff_exact(uint16_t address,uint8_t c15b_scroll)
{
    uint16_t delta=(uint16_t)(address-0x3800U);
    uint8_t offset=(uint8_t)((delta>>3)&0xf8U);
    uint8_t scroll=(uint8_t)(c15b_scroll&0xf0U);
    if(offset<scroll) return (uint8_t)(offset-scroll+0xe0U);
    return (uint8_t)(offset-scroll);
}
uint8_t pl_h24_button2_gate(const pl_h24_input *in,
    pl_h24_read_high read_high,pl_h24_screen_y_07ff screen_y,
    void *ctx,pl_h24_result *out)
{
    uint16_t first,probe,above;
    uint8_t klass,top,y;
    if (!out) return PL_H24_NONE;
    out->action=PL_H24_NONE;
    out->source_class=0;
    out->name_word_address=out->first_high=out->neighbor_high=out->overhead_high=0;
    if(!in || !read_high || !screen_y || in->actor_state!=2U ||
       !in->button2_edge || in->button1_edge ||
       in->player_y>=192U || in->scroll_c15b>=224U) return PL_H24_NONE;
    first=pl_sms_name_address_0766((uint8_t)(in->player_x&0xf0U),
                                in->player_y,in->scroll_c15b);
    if(first==PL_SMS_NAME_INVALID) return PL_H24_NONE;
    first=(uint16_t)(first+1U);
    out->first_high=first;
    klass=(uint8_t)(read_high(first,ctx)&0xe0U);
    if(!klass) return PL_H24_NONE;
    if(klass==0xa0U){
        out->action=PL_H24_A0;
        out->source_class=klass;
        out->name_word_address=(uint16_t)(first-1U);
        return out->action;
    }
    probe=(uint16_t)(first+(in->field21?4U:(uint16_t)0xfffcU));
    if(((first^probe)&0x0040U)!=0U)
        probe=(uint16_t)(probe+(in->field21?(uint16_t)0xffc0U:0x40U));
    out->neighbor_high=probe;
    if((probe&0x3fU)<4U || (probe&0x3fU)>=0x3cU) return PL_H24_NONE;
    klass=(uint8_t)(read_high(probe,ctx)&0xe0U);
    if(!klass) return PL_H24_NONE;
    above=(uint16_t)(probe-0x40U);
    if((above>>8)<0x38U) above=(uint16_t)(above+0x0700U);
    out->overhead_high=above;
    y=screen_y(above,in->scroll_c15b,ctx);
    if(y<0xc8U){
        top=(uint8_t)(read_high(above,ctx)&0xe0U);
        if(top && !(top==0xe0U && in->c19c))return PL_H24_NONE;
    }
    out->name_word_address=(uint16_t)(probe-1U);
    out->source_class=klass;
    switch(klass) {
     case 0x20U:out->action=PL_H24_CLASS20;break;
     case 0x40U:out->action=PL_H24_CLASS40;break;
     case 0x60U:out->action=PL_H24_RET60;break;
     case 0x80U:out->action=PL_H24_CLASS80;break;
     default:break;
    }
    return out->action;
}