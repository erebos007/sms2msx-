#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include <stdint.h>
#include "playable_sat.h"
#include "actor_sim.h"
#include "../../../src/backend/msx2/sprite_sat_writer.h"
#ifdef PL_EGG_PLAYABLE
#include "egg_preview.h"
#endif
#ifdef PL_H32_TEST
#include "rock40_h32.h"
extern pl_h32_rock pl_h32_rock_actor;
#endif
extern uint8_t sat_shadow[SMS2MSX_SAT_BYTES];
extern uint8_t color_shadow[48];
extern uint16_t packed_indices[];
extern sms2msx_sat_actor actors[3];
extern sms2msx_sat_pack_result packed;
extern uint16_t dropped_d8,color_updates;
extern uint8_t color_first,color_length,penguin_frame;
extern pl_actor penguin;
static uint8_t prev_count=255, prev_indices[3]={255,255,255};
static const uint8_t actor_palettes[3]={0x0e,0x0f,0x06};
void pl_prepare_actors(uint16_t scroll)
{
    uint8_t i,j;
    uint16_t y;
    actors[0].world_y=(uint16_t)(penguin.y_fp/256L);
    actors[0].screen_x=(uint8_t)(penguin.x_fp/256L);
    actors[0].pattern=(uint8_t)(penguin_frame*4U);
    actors[0].attribute=0; actors[0].enabled=1;
    #ifdef PL_EGG_PLAYABLE
    actors[1].world_y=pl_preview_egg_world_y;
    actors[1].screen_x=pl_preview_egg_x;
    actors[1].pattern=8; /* the appended provisional 16x16 egg pattern */
    actors[1].attribute=0;actors[1].enabled=1;
#else
    actors[1].enabled=0;
#endif
#ifdef PL_H32_TEST
    actors[2].world_y=(uint16_t)(pl_h32_rock_actor.y_fp>>8);
    actors[2].screen_x=pl_h32_rock_actor.x;
#ifdef PL_EGG_PLAYABLE
    actors[2].pattern=12U; /* provisional rock sprite after the egg */
#else
    actors[2].pattern=8U; /* provisional rock sprite after two penguin frames */
#endif
    actors[2].attribute=0U;
    actors[2].enabled=(uint8_t)(pl_h32_rock_actor.state==PL_H32_ROCK_PUSH ||
                                pl_h32_rock_actor.state==PL_H32_ROCK_FALL);
#else
    actors[2].enabled=0;
#endif
    for(i=0;i<3;++i) packed_indices[i]=255;
    sms2msx_sat_pack_fullscreen(actors,3,scroll,sat_shadow,packed_indices,&packed);
    dropped_d8+=packed.forbidden_y;
    color_first=255;
    color_length=0;
    for(i=0;i<packed.written;++i) {
        if(packed_indices[i]!=prev_indices[i] && color_first==255) color_first=i;
        prev_indices[i]=(uint8_t)packed_indices[i];
        for(j=0;j<16;++j) color_shadow[(uint16_t)i*16U+j]=actor_palettes[packed_indices[i]];
    }
    for(i=packed.written;i<3;++i) prev_indices[i]=255;
    prev_count=packed.written;
    if(color_first!=255) {
        color_length=(uint8_t)((packed.written-color_first)*16u);
        ++color_updates;
    }
}