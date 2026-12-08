#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_preview.h"
#include "egg_state12_step.h"
#include "egg13_vertical.h"
#include "egg13_contact.h"
#include "world_collision.h"
#include "bg_anim.h"
#ifdef PL_EGG_PLAYABLE
#include "gangow_level.h"
#endif
uint8_t pl_preview_egg_x,pl_preview_egg_y,pl_preview_egg_state;
uint8_t pl_preview_egg_outcome,pl_preview_egg_falls;
uint16_t pl_preview_egg_world_y,pl_preview_egg_x_fp;
uint8_t pl_preview_egg_grounded;
uint8_t pl_preview_egg_marker_screen_y;
uint8_t pl_preview_round_lost,pl_preview_round_won;
uint8_t pl_preview_egg_left_class,pl_preview_egg_right_class;
uint16_t pl_preview_egg_probe_world_y;
static pl_egg12_actor_state egg;
static pl_egg12_world w;
static pl_egg12_c580 external;
static pl_egg12_actor_slot actors[3];
static pl_egg12_step_evidence proof;
/* Original entry Vy is zero at 1613h; WORLD Y uses 24-bit-range 8.8.
 * Y fraction at natural SMS entry and C297 pause have NOT been measured. */
uint32_t pl_preview_egg_world_y_fp;
uint16_t pl_preview_egg_vy_fp;
#ifdef PL_EGG_PLAYABLE
uint8_t pl_preview_egg_roll_high(void)
{
    return (uint8_t)(egg.c28c>>8);
}
#endif
void pl_preview_egg_init(void)
{
    uint8_t i;
    egg.state=0x12U;
#if defined(PL_EGG_PLAYABLE) && !defined(PL_EGG_H28_START)
    egg.x_fp=0xb800U; /* Level 1 entry, anchor X=184. */
#else
    egg.x_fp=0x6740U; /* H28 contact fixture, X=103.25. */
#endif
    egg.screen_y=80U; /* Level01 H28 source Y=80, scroll epoch 0 */
#if defined(PL_EGG_PLAYABLE) && !defined(PL_EGG_H28_START)
    egg.c28c=0x5000U; /* Egg_Init sets C28C/C28D to 00h/50h. */
#else
    egg.c28c=0;
#endif
    /* The current MSX playable runtime HAS NO external C580 or three
     * temporary SMS actor slots. This is a verified fact about this engine,
     * not a claim about actors present in the original game. */
    external.state=0;external.rectangle_known=0;
    external.field33=0;external.point_inside=0;external.vx_fp=0;
    for(i=0;i<3;++i){actors[i].active=0;actors[i].overlap_known=1;actors[i].overlaps=0;}
    w.classes=0;w.scroll_px=0;w.c19c=0;w.saw_e0=0;w.invalid_read=0;
    pl_preview_egg_x=(uint8_t)(egg.x_fp>>8);pl_preview_egg_y=80;
    pl_preview_egg_world_y=80U;pl_preview_egg_x_fp=egg.x_fp;
    pl_preview_egg_grounded=0U;
    pl_preview_egg_marker_screen_y=0x80U;
    pl_preview_round_lost=pl_preview_round_won=0U;
    pl_preview_egg_left_class=pl_preview_egg_right_class=0xffU;
    pl_preview_egg_probe_world_y=80U;
    pl_preview_egg_state=0x12;pl_preview_egg_outcome=0;pl_preview_egg_falls=0;
    pl_preview_egg_world_y_fp=(uint32_t)80U<<8;
    pl_preview_egg_vy_fp=0U;
#if defined(PL_EGG_PLAYABLE) && !defined(PL_EGG_H28_START)
    pl_egg_vx_fp=0;
#endif
}
void pl_preview_egg_tick(const uint8_t *classes,uint16_t scroll_px)
{
    if(!classes || pl_preview_round_lost || pl_preview_round_won)return;
    w.classes=classes;w.scroll_px=scroll_px;w.c19c=pl_bg_anim_frame;
    if(egg.state==0x12U){
        /* Run original H08/H25/H28 terrain gate once per actor update.
         * There is no Button2->egg shortcut. Actor pool certification is
         * scoped solely to this preview's empty temporary-actor pool. */
        if(scroll_px>pl_preview_egg_world_y ||
           (uint16_t)(pl_preview_egg_world_y-scroll_px)>=192U) {
            pl_preview_egg_outcome=PL_EGG12_STEP_UNRESOLVED;return;
        }
        egg.screen_y=(uint8_t)(pl_preview_egg_world_y-scroll_px);
        pl_preview_egg_outcome=pl_egg12_step_h28(&egg,&external,&w,actors,1U,&proof);
        if(egg.state==0x13U && pl_preview_egg_state!=0x13U) {
            /* ROM 1613h sets Vy to zero without clearing the Y fraction. */
            pl_preview_egg_vy_fp=0U;
            pl_preview_egg_grounded=0U;
        }
#if defined(PL_EGG_PLAYABLE) && !defined(PL_EGG_H28_START)
        if (egg.state==0x12U && pl_preview_egg_outcome!=PL_EGG12_STEP_EXTERNAL_X)
            pl_egg_roll_x(&egg.x_fp,&egg.c28c,pl_preview_egg_world_y);
        else if (egg.state==0x13U)
            pl_egg_vx_fp=0; /* Egg_StartFall, normal non-running branch. */
#endif
        pl_preview_egg_state=egg.state;
        /* A prefilter SKIP/UNKNOWN did not query the WORLD at all.
         * Never expose its zero-initialized evidence as a real class read. */
        if(proof.prefilter==PL_EGG12_PREFILTER_TERRAIN &&
           proof.terrain.route!=PL_EGG12_INVALID &&
           proof.terrain.route!=PL_EGG12_UNKNOWN) {
            pl_preview_egg_left_class=proof.terrain.left_class;
            pl_preview_egg_right_class=proof.terrain.right_class;
            pl_preview_egg_probe_world_y=pl_preview_egg_world_y;
        } else {
            pl_preview_egg_left_class=pl_preview_egg_right_class=0xffU;
        }
    } else if(egg.state==0x13U){
        if(!pl_preview_egg_grounded) {
            uint32_t candidate_fp=pl_egg13_integrate_y(
                         pl_preview_egg_world_y_fp,&pl_preview_egg_vy_fp);
            uint16_t next_y=(uint16_t)(candidate_fp>>8);
            uint16_t fallen=next_y-pl_preview_egg_world_y;

            pl_preview_egg_left_class=pl_preview_egg_right_class=0xffU;

            pl_preview_egg_probe_world_y=next_y;

            /* Visible post-map tiles below the B8h cutoff have class zero. */
            if(next_y>=scroll_px) {
                uint16_t screen_y=next_y-scroll_px;
                uint8_t route=PL_EGG13_ROUND_OUTCOME;
#ifdef PL_EGG_PLAYABLE
                if(screen_y<256U && pl_level_rock_at_point(pl_preview_egg_x,(uint8_t)screen_y)) {
                    route=(uint8_t)(pl_preview_egg_marker_screen_y+8U)>=screen_y ?
                          PL_EGG13_LAND : PL_EGG13_ROUND_OUTCOME;
                } else
#endif
                if(screen_y<PL_EGG13_CONTACT_CUTOFF) {
                    uint8_t klass=0U;
                    if((next_y>>3)<PL_WORLD_HEIGHT)
                        klass=classes[(next_y>>3)*PL_WORLD_WIDTH+(pl_preview_egg_x>>3)];
                    route=pl_egg13_contact((uint8_t)screen_y,
                                           pl_preview_egg_marker_screen_y,klass,w.c19c);
                }
                if(route==PL_EGG13_ROUND_OUTCOME) {
                    /* Egg_Broken at 16EDh selects loss before MapRow 3Dh,
                     * else 171Eh sets EndingFlag and aligns the resting egg. */
                    if(scroll_px>=PL_EGG13_END_SCROLL_PX) {
                        pl_preview_round_won=1U;
                        route=PL_EGG13_LAND;
                    } else {
                        pl_preview_round_lost=1U;
                    }
                }
                if(route==PL_EGG13_LAND) {
                    egg.state=pl_preview_egg_state=0x12U;
                    egg.screen_y=(uint8_t)(screen_y&0xf0U);
                    next_y=scroll_px+egg.screen_y;
                    candidate_fp=(uint32_t)next_y<<8;
                    pl_preview_egg_grounded=1U;
                }
            }
            pl_preview_egg_falls=(uint8_t)(fallen>=255U-pl_preview_egg_falls ?
                                  255U : pl_preview_egg_falls+fallen);
            pl_preview_egg_world_y=next_y;
            pl_preview_egg_world_y_fp=candidate_fp;
            pl_preview_egg_y=(uint8_t)next_y;
        }
    }
    pl_preview_egg_x_fp=egg.x_fp;
    pl_preview_egg_x=(uint8_t)(egg.x_fp>>8);
}
