#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_state12_step.h"
uint8_t pl_egg12_step_h28(pl_egg12_actor_state *egg,
    const pl_egg12_c580 *external_actor,
    pl_egg12_world *world,
    const pl_egg12_actor_slot *slots, uint8_t actor_pool_verified,
    pl_egg12_step_evidence *evidence)
{
    uint8_t pre,route;
    uint16_t original_x;
    if(evidence) {
        evidence->prefilter=PL_EGG12_PREFILTER_INVALID;
        evidence->terrain.left_class=evidence->terrain.right_class=0U;
        evidence->terrain.checked_slots=0U;
        evidence->terrain.route=PL_EGG12_INVALID;
        evidence->result=PL_EGG12_STEP_INVALID;
    }
    if(!egg||!world||!world->classes||!external_actor||!evidence||
       egg->state!=0x12U)return PL_EGG12_STEP_INVALID;
    original_x=egg->x_fp;
    pre=pl_egg12_prefilter_c580(egg->state,&egg->x_fp,external_actor);
    evidence->prefilter=pre;
    if(pre==PL_EGG12_PREFILTER_UNKNOWN) return evidence->result=PL_EGG12_STEP_UNRESOLVED;
    if(pre==PL_EGG12_PREFILTER_SKIP) return evidence->result=
          (uint8_t)(egg->x_fp!=original_x?PL_EGG12_STEP_EXTERNAL_X:PL_EGG12_STEP_STAY);
    if(pre!=PL_EGG12_PREFILTER_TERRAIN)return PL_EGG12_STEP_INVALID;
    if(!actor_pool_verified || !slots)
        return evidence->result=PL_EGG12_STEP_UNRESOLVED;
    route=pl_egg12_probe_world(egg->state,(uint8_t)(egg->x_fp>>8),
                               egg->screen_y,world,slots,&evidence->terrain);
    if(route==PL_EGG12_UNKNOWN)return evidence->result=PL_EGG12_STEP_UNRESOLVED;
    if(route!=PL_EGG12_ELIGIBLE)return evidence->result=
           (uint8_t)(route==PL_EGG12_INVALID?PL_EGG12_STEP_INVALID:PL_EGG12_STEP_STAY);
    /* H28: only the source 1532 Z branch + all known-clear 0BEE overlaps
     * enters 15EE→1613. Do not trigger by the H23 mutation event itself. */
    if(!pl_egg12_commit_state13(&egg->state,&evidence->terrain,1U))
        return evidence->result=PL_EGG12_STEP_INVALID;
    /* 1607..1610: L=original fraction, H=(integer_x-8)&FF. */
    egg->c28c=(uint16_t)(original_x-0x0800U);
    return evidence->result=PL_EGG12_STEP_ENTER13;
}