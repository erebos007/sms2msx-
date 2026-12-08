#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_state12.h"
uint8_t pl_egg12_probe(uint8_t egg_state,uint8_t x,uint8_t y,
    pl_egg12_class_query query,void *context,
    const pl_egg12_actor_slot *actors,pl_egg12_decision *decision)
{
    uint8_t i,first,second;
    if(decision) {
        decision->left_class=decision->right_class=decision->checked_slots=0U;
        decision->route=PL_EGG12_INVALID;
    }
    if(!decision||!query||egg_state!=0x12U) return PL_EGG12_INVALID;
    /* 07A6 uses 8-bit arithmetic and returns C281 OR C282. */
    first=(uint8_t)(query((uint8_t)(x-5U),y,context)&0xF0U);
    second=(uint8_t)(query((uint8_t)(x+5U),y,context)&0xF0U);
    decision->left_class=first;
    decision->right_class=second;
    if(((first|second)&0xE0U)!=0U && !(first==0x90U && second==0x90U)) {
        decision->route=PL_EGG12_NONZERO;
        return decision->route;
    }
    /* Original 15EE..1605 tests three active actors using 0BEE carry.
     * Missing actor/overlap evidence does not mean an empty actor pool. */
    if(!actors) {
        decision->route=PL_EGG12_UNKNOWN;
        return decision->route;
    }
    for(i=0U;i<3U;++i) {
        if(!actors[i].active) continue;
        if(!actors[i].overlap_known) {
            decision->route=PL_EGG12_UNKNOWN;
            return decision->route;
        }
        ++decision->checked_slots;
        if(actors[i].overlaps) {
            decision->route=PL_EGG12_OVERLAP;
            return decision->route;
        }
    }
    decision->route=PL_EGG12_ELIGIBLE;
    return decision->route;
}
uint8_t pl_egg12_commit_state13(uint8_t *egg_state,
    const pl_egg12_decision *decision,uint8_t other_source_gates_passed)
{
    if(!egg_state||!decision||!other_source_gates_passed||
       *egg_state!=0x12U||decision->route!=PL_EGG12_ELIGIBLE)
        return 0U;
    *egg_state=0x13U;
    return 1U;
}
