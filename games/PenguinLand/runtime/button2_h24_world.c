#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_h24_world.h"
/* Name table 3800h..3EFFh contains 28 rows of 32 two-byte name words.
 * Read only high bytes, and preserve the provenance of the scroll epoch.
 */
static uint8_t from_world(uint16_t address,void *context)
{
 pl_h24_world_reader *w=(pl_h24_world_reader*)context;
 uint16_t offset;
 uint8_t physical,delta,x,y;
 if(!w || !w->classes || w->anchor.anchor_valid!=1U ||
    address<0x3800U || address>=0x3f00U || !(address&1U) ||
    w->anchor.physical_top_row>=28U) {
    if(w)w->invalid_read=1U;
    return 0U;
 }
 offset=(uint16_t)(address-0x3800U);
 physical=(uint8_t)(offset>>6);
 x=(uint8_t)((offset&0x3fU)>>1);
 if(physical>=28U){w->invalid_read=1U;return 0U;}
 delta=(uint8_t)((physical+28U-w->anchor.physical_top_row)%28U);
 if(delta>=28U || (uint16_t)w->anchor.world_top_row+delta>=110U){
    w->invalid_read=1U;return 0U;
 }
 y=(uint8_t)(w->anchor.world_top_row+delta);
 return w->classes[(uint16_t)y*32U+x];
}
static uint8_t y_07ff(uint16_t address,uint8_t scroll,void *context)
{
 (void)context;
 return pl_h24_screen_y_07ff_exact(address,scroll);
}
#ifdef PL_EGG_PLAYABLE
uint8_t pl_h24_live_target(const pl_h24_input *in,pl_h24_world_reader *reader,
                          pl_c0_world_coord *target)
{
 pl_h24_result decision;
 uint8_t action;
 reader->invalid_read=0U;
 action=pl_h24_button2_gate(in,from_world,y_07ff,reader,&decision);
 if(!action || reader->invalid_read ||
    !pl_c0_name_to_world(decision.name_word_address,&reader->anchor,target))
    return PL_H24_NONE;
 return action;
}
#endif
uint8_t pl_h24_begin_world(const pl_h24_input *in,
    pl_h24_world_reader *reader,pl_b2_terrain_state *b2,
    uint8_t branch_guard_passed,pl_h24_result *decision,
    pl_b2_terrain_write *immediate)
{
 pl_c0_world_coord target;
 uint8_t action,exact_class;
 if(!reader||!reader->classes||!decision||!b2 ||
    reader->anchor.anchor_valid!=1U)return PL_H24_NONE;
 reader->invalid_read=0U;
 action=pl_h24_button2_gate(in,from_world,y_07ff,reader,decision);
 if(reader->invalid_read || !action || action==PL_H24_RET60 ||
    !pl_c0_name_to_world(decision->name_word_address,&reader->anchor,&target))
    return PL_H24_NONE;
 exact_class=reader->classes[(uint16_t)target.y*32U+target.x];
 /* H24 masks E0h, so newly created 90/B0 classes share a branch, but
  * H10/H11 prohibit restarting an overlay without its own cooldown gate.
  */
 if(action==PL_H24_CLASS20 && exact_class==0x20U) {
    return pl_b2_request_natural20(b2,exact_class,target.x,target.y,
                                  branch_guard_passed)?action:PL_H24_NONE;
 }
 if(action==PL_H24_CLASS40 && exact_class==0x40U) {
    return pl_b2_request(b2,exact_class,target.x,target.y,
                         branch_guard_passed,immediate)?action:PL_H24_NONE;
 }
 if(action==PL_H24_CLASS80 && exact_class==0x80U) {
    return pl_b2_request(b2,exact_class,target.x,target.y,
                         branch_guard_passed,immediate)?action:PL_H24_NONE;
 }
 if(action==PL_H24_A0 && exact_class==0xa0U) {
    return pl_b2_request(b2,exact_class,target.x,target.y,
                         branch_guard_passed,immediate)?action:PL_H24_NONE;
 }
 return PL_H24_NONE;
}

uint8_t pl_h24_begin_world_natural20(const pl_h24_input *in,
    pl_h24_world_reader *reader,pl_b2_terrain_state *b2,
    pl_h24_result *decision)
{
 pl_c0_world_coord target;
 uint8_t action;
 if(!in||!reader||!reader->classes||!decision||!b2||
    reader->anchor.anchor_valid!=1U)return PL_H24_NONE;
 reader->invalid_read=0U;
 action=pl_h24_button2_gate(in,from_world,y_07ff,reader,decision);
 if(action!=PL_H24_CLASS20 || reader->invalid_read ||
    !pl_c0_name_to_world(decision->name_word_address,&reader->anchor,&target) ||
    reader->classes[(uint16_t)target.y*32U+target.x]!=0x20U)
     return PL_H24_NONE;
 return pl_b2_request_natural20(b2,0x20U,target.x,target.y,1U)?
        PL_H24_CLASS20:PL_H24_NONE;
}
