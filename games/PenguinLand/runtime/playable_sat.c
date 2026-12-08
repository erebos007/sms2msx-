#ifdef PL_MUTABLE_BANKED
#ifdef PL_EGG_PLAYABLE
#pragma bank 6
#else
#pragma bank 4
#endif
#endif
#include <stdint.h>
#include "playable_sat.h"
#include "actor_sim.h"
#include "../../../src/backend/msx2/sprite_sat_writer.h"
#ifdef PL_EGG_PLAYABLE
#include "egg_preview.h"
#include "cameel_actors.h"
#include "level01_source_sprites.h"
#include "vdp_burst.h"
#include "../../../src/backend/msx2/sprite_sat.h"
#include <string.h>
#endif
extern uint8_t sat_shadow[SMS2MSX_SAT_BYTES];
extern uint8_t color_shadow[PL_PLAYABLE_SPRITES*16U];
extern uint16_t packed_indices[];
extern sms2msx_sat_actor actors[PL_PLAYABLE_SPRITES];
extern sms2msx_sat_pack_result packed;
extern uint16_t dropped_d8,color_updates;
extern uint8_t color_first,penguin_frame;
extern pl_sprite_color_length color_length;
extern pl_actor penguin;
#ifdef PL_EGG_PLAYABLE
extern uint8_t player_facing_right;
extern uint16_t frame_count,pl_player_scroll_px;
uint8_t pl_sprite_r6;
static uint8_t previous_patterns[PL_PLAYABLE_SPRITES]={255,255,255,255,255,255,255,255,255,255,255};

static void upload_patterns(uint32_t address,const uint8_t *patterns,uint16_t size)
{
    while(size) {
        uint8_t chunk=(uint8_t)(size>128U ? 128U : size);
        sms2msx_vdp_upload_ram_atomic(address,patterns,chunk);
        address+=chunk;
        patterns+=chunk;
        size-=chunk;
    }
}

void pl_upload_source_sprites(void)
{
    upload_patterns(0xA000UL,pl_left_sprite_patterns,sizeof(pl_left_sprite_patterns));
    upload_patterns(0xB000UL,pl_right_sprite_patterns,sizeof(pl_right_sprite_patterns));
}

void pl_prepare_actors(uint16_t scroll)
{
    uint8_t i,pattern,pose=0U;
    uint8_t r6=player_facing_right ? PL_SPRITE_R6_RIGHT : PL_SPRITE_R6_LEFT;
    const uint8_t *indices=player_facing_right ? pl_right_sprite_indices : pl_left_sprite_indices;
    const uint8_t *colors=player_facing_right ? pl_right_sprite_colors : pl_left_sprite_colors;
    uint8_t x=(uint8_t)(penguin.x_fp/256L);
    uint16_t y=(uint16_t)(penguin.y_fp/256L);

    if(pl_sprite_r6!=r6) {
        pl_sprite_r6=r6;
        memset(previous_patterns,255U,sizeof(previous_patterns));
    }
    if(!penguin.grounded) pose=3U;
    else if(penguin.vx) pose=(uint8_t)(1U+penguin_frame);
    /* SMS offsets use a foot anchor, 8 px right and 16 px down
     * from the provisional collision box. */
    for(i=0;i<8;++i) {
        actors[i].screen_x=(uint8_t)(x+(i&2U ? 12U : -4));
        actors[i].world_y=(uint16_t)(y+(i&4U ? 8U : -8));
        actors[i].enabled=(uint8_t)((i&4U) || y>=8U);
        actors[i].pattern=indices[pose*8U+i];
        actors[i].attribute=0;
    }
    for(i=8;i<10;++i) {
        actors[i].screen_x=(uint8_t)(pl_preview_egg_x-8U);
        actors[i].world_y=(uint16_t)(pl_preview_egg_world_y-17U);
        actors[i].pattern=indices[24U+i];
        actors[i].attribute=0;
        actors[i].enabled=(uint8_t)(pl_preview_egg_world_y>=17U);
    }
    /* Object 2 copies the egg X. Its marker Y is a SCREEN anchor,
     * and ForceField_Follow advances one image every eight services. */
    actors[10].screen_x=(uint8_t)(pl_preview_egg_x-8U);
    actors[10].world_y=scroll+pl_preview_egg_marker_screen_y-8U;
    actors[10].pattern=indices[34U+(((frame_count-1U)>>3)&1U)];
    actors[10].attribute=0;
    actors[10].enabled=(uint8_t)(pl_preview_egg_marker_screen_y>=8U);
    for(i=11U;i<19U;++i) {
        uint8_t part=(uint8_t)(i-11U);
        uint16_t bird_y=pl_player_scroll_px+(pl_level_cameel.bird.y_fp>>8);
        actors[i].screen_x=(uint8_t)((pl_level_cameel.bird.x_fp>>8)+(part&2U?4:-12));
        actors[i].world_y=bird_y-(part&4U?8U:24U);
        actors[i].enabled=pl_level_cameel.bird.active;
        actors[i].pattern=indices[36U+pl_level_cameel.animation_frame*8U+part];
        actors[i].attribute=0;
    }
    for(i=19U;i<21U;++i) {
        uint16_t brick_y=pl_player_scroll_px+(pl_level_cameel.brick.y_fp>>8);
        actors[i].screen_x=(uint8_t)((pl_level_cameel.brick.x_fp>>8)-8U);
        actors[i].world_y=brick_y-8U;
        actors[i].enabled=(uint8_t)(pl_level_cameel.brick.active && brick_y>=8U);
        actors[i].pattern=indices[68U+i-19U];
        actors[i].attribute=0;
    }
    packed.written=0;
    for(i=0;i<PL_PLAYABLE_SPRITES;++i) {
        uint8_t raw_y;
        uint8_t *slot;
        uint16_t world_y=actors[i].world_y;
        /* V9938 wraps negative top edges so a partially visible sprite
         * can still cover the first lines (the Cameel starts at Y16). */
        int16_t screen_y=(int16_t)(world_y-scroll);
        if(!actors[i].enabled || screen_y<=-16 ||
           screen_y>=(int16_t)SMS2MSX_SAT_VISIBLE_LINES) continue;
        if(!sms2msx_sat_fullscreen_world_y(world_y,&raw_y)) {
            ++dropped_d8;
            continue;
        }
        slot=sat_shadow+packed.written*4U;
        slot[0]=raw_y;
        slot[1]=actors[i].screen_x;
        slot[2]=actors[i].pattern;
        slot[3]=0;
        ++packed.written;
    }
    sat_shadow[packed.written*4U]=SMS2MSX_SAT_Y_TERMINATOR;
    color_first=255;
    color_length=0;
    for(i=0;i<packed.written;++i) {
        pattern=sat_shadow[i*4U+2U];
        if(pattern!=previous_patterns[i]) {
            memcpy(color_shadow+i*16U,colors+pattern*4U,16U);
            if(color_first==255U) color_first=i;
            color_length=(uint16_t)((i-color_first+1U)*16U);
        }
        previous_patterns[i]=pattern;
    }
    for(i=packed.written;i<PL_PLAYABLE_SPRITES;++i) previous_patterns[i]=255U;
    if(color_length) ++color_updates;
}
#else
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
    actors[1].enabled=0;
    actors[2].enabled=0;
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
#endif
