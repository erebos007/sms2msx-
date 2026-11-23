#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_preview.h"
#include "egg_state12_step.h"
uint8_t pl_preview_egg_x,pl_preview_egg_y,pl_preview_egg_state;
uint8_t pl_preview_egg_outcome,pl_preview_egg_falls;
static pl_egg12_actor_state egg;
static pl_egg12_world w;
static pl_egg12_c580 external;
static pl_egg12_actor_slot actors[3];
static pl_egg12_step_evidence proof;
static uint8_t fall_clock;
void pl_preview_egg_init(void)
{
    uint8_t i;
    egg.state=0x12U;
    egg.x_fp=0x6740U; /* H28: source egg X=103.25 (8.8) */
    egg.screen_y=80U; /* Level01 H28 source Y=80, scroll epoch 0 */
    egg.c28c=0;
    /* The current MSX playable runtime HAS NO external C580 or three
     * temporary SMS actor slots. This is a verified fact about this engine,
     * not a claim about actors present in the original game. */
    external.state=0;external.rectangle_known=0;
    external.field33=0;external.point_inside=0;external.vx_fp=0;
    for(i=0;i<3;++i){actors[i].active=0;actors[i].overlap_known=1;actors[i].overlaps=0;}
    w.classes=0;w.scroll_px=0;w.c19c=0;w.saw_e0=0;w.invalid_read=0;
    pl_preview_egg_x=103;pl_preview_egg_y=80;
    pl_preview_egg_state=0x12;pl_preview_egg_outcome=0;pl_preview_egg_falls=0;
    fall_clock=0;
}
void pl_preview_egg_tick(const uint8_t *classes,uint16_t scroll_px)
{
    if(!classes)return;
    w.classes=classes;w.scroll_px=scroll_px;w.c19c=0;
    if(egg.state==0x12U){
        /* Run original H08/H25/H28 terrain gate once per actor update.
         * There is no Button2->egg shortcut. Actor pool certification is
         * scoped solely to this preview's empty temporary-actor pool. */
        if(scroll_px>pl_preview_egg_y){pl_preview_egg_outcome=PL_EGG12_STEP_UNRESOLVED;return;}
        egg.screen_y=(uint8_t)(pl_preview_egg_y-scroll_px);
        pl_preview_egg_outcome=pl_egg12_step_h28(&egg,&external,&w,actors,1U,&proof);
        pl_preview_egg_state=egg.state;
    } else if(egg.state==0x13U){
        /* Provisional visible gravity for an early vertical slice; NOT
         * claimed to reproduce original state13 movement/physics. */
        if(++fall_clock>=3U){
            uint16_t foot=(uint16_t)pl_preview_egg_y+9U;
            uint8_t left,right;
            fall_clock=0;
            if(foot>=880U)return;
            left=classes[(foot>>3)*32U+((pl_preview_egg_x-5U)>>3)];
            right=classes[(foot>>3)*32U+((pl_preview_egg_x+5U)>>3)];
            /* Preview-only actor/terrain contact approximation: do not
             * infer universal solidity or claim original state13 physics. */
            if(!((left|right)&0xE0U)){
                ++pl_preview_egg_y;++pl_preview_egg_falls;
            }
        }
    }
    pl_preview_egg_x=(uint8_t)(egg.x_fp>>8);
}