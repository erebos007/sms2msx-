#ifdef PL_MUTABLE_BANKED
#ifdef PL_EGG_PLAYABLE
#pragma bank 2
#else
#pragma bank 4
#endif
#endif
#include <stdint.h>
#include "playable_sat.h"
#include "actor_sim.h"
#include "../../../src/backend/msx2/sprite_sat_writer.h"
#ifdef PL_EGG_PLAYABLE
#include "playable_gameplay.h"
#include "egg_preview.h"
#include "cameel_actors.h"
#include "gangow_level.h"
#include "moving_blocks.h"
#include "round_bonus.h"
#include "ending.h"
#include "round_status.h"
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
extern uint8_t penguin_frame;
extern pl_actor penguin;
#ifdef PL_EGG_PLAYABLE
extern uint8_t player_facing_right;
extern uint16_t frame_count,pl_player_scroll_px;
uint8_t pl_sprite_stage_page,pl_sprite_active_page;
uint8_t pl_color_run_count,pl_color_run_first[18],pl_color_run_size[18];
static uint16_t cached_colors[2][PL_PLAYABLE_SPRITES];
static uint16_t packed_colors[PL_PLAYABLE_SPRITES];
static uint8_t cached_count[2];
static const uint8_t zero_mask_high[8]={0};
static uint16_t sat_scroll;
static uint8_t *sat_cursor;

/* Player art has up to four layers per band. Clip their shared Y once
 * and write the SAT without an actor copy. */
static void pack_player_band(uint16_t world_y,uint8_t x,
    const uint8_t *masks,const uint8_t *high,const uint8_t *palettes,const uint8_t *palette_high)
{
    int16_t screen_y=(int16_t)(world_y-sat_scroll);
    uint8_t raw_y=(uint8_t)(world_y-1U);
    uint8_t *entry,i;
    uint16_t *colors;
    if(screen_y<=-16 || screen_y>=192) return;
    if(raw_y==SMS2MSX_SAT_Y_TERMINATOR) {
        for(i=0U;i<4U;++i)
            if(high[i]!=255U) ++dropped_d8;
        return;
    }
    entry=sat_shadow+4U*packed.written;
    colors=packed_colors+packed.written;
    for(i=0U;i<4U;++i) {
        if(high[i]==255U) continue;
        *entry++=raw_y;
        *entry++=(uint8_t)(x+(i&2U ? 16U : 0U));
        *entry++=masks[i];
        *entry++=high[i];
        *colors++=(uint16_t)palettes[i]|((uint16_t)palette_high[i]<<8);
        ++packed.written;
    }
}

/* Each call emits a 1-, 2-, 4- or 8-layer source group directly.
 * Bits 4/5/6 select empty-layer accounting, a vertical pair or a 2x2 group.
 * The remaining descriptor budget preserves the original priority cutoff. */
#define LAYER_SKIP_EMPTY 16U
#define LAYER_VERTICAL 32U
#define LAYER_GRID 64U
static uint8_t pack_layers(uint16_t y,uint8_t x,
    const uint8_t *masks,const uint8_t *colors,uint8_t layout,uint8_t slots)
{
#asm
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld iy,(_sat_cursor)
    ld c,(ix+0)
    ld b,0
pl_layers_next:
    ld a,c
    or a
    jp z,pl_layers_done
    ld a,(ix+2)
    and 15
    cp b
    jp z,pl_layers_done
    ld e,b
    ld d,0
    ld l,(ix+6)
    ld h,(ix+7)
    add hl,de
    ld a,(hl)
    cp 255
    jr nz,pl_layers_mask
    bit 4,(ix+2)
    jp nz,pl_layers_advance
    jp pl_layers_consume
pl_layers_mask:
    ld l,(ix+10)
    ld h,(ix+11)
    ld de,16
    bit 6,(ix+2)
    jr z,pl_layers_vertical
    bit 2,b
    jr z,pl_layers_clip
    add hl,de
    jr pl_layers_clip
pl_layers_vertical:
    bit 5,(ix+2)
    jr z,pl_layers_clip
    bit 1,b
    jr z,pl_layers_clip
    add hl,de
pl_layers_clip:
    ld e,l
    ld d,h
    push af
    ld hl,(_sat_scroll)
    ex de,hl
    or a
    sbc hl,de
    ld a,h
    or a
    jr z,pl_layers_positive
    inc a
    jr nz,pl_layers_hidden
    ld a,l
    cp 241
    jr c,pl_layers_hidden
    jr pl_layers_visible
pl_layers_positive:
    ld a,l
    cp 192
    jr nc,pl_layers_hidden
pl_layers_visible:
    add hl,de
    ld a,l
    dec a
    cp 0d8h
    jr z,pl_layers_forbidden
    ld (iy+0),a
    ld a,(ix+8)
    bit 6,(ix+2)
    jr z,pl_layers_x
    bit 1,b
    jr z,pl_layers_x
    add a,16
pl_layers_x:
    ld (iy+1),a
    pop af
    ld (iy+2),a
    ld (iy+3),0
    ld de,4
    add iy,de
    ld e,b
    ld d,0
    ld l,(ix+4)
    ld h,(ix+5)
    add hl,de
    ld a,(hl)
    push af
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    pop af
    ld (hl),a
    inc hl
    ld (hl),0
    ld hl,_packed
    inc (hl)
    jp pl_layers_consume
pl_layers_forbidden:
    ld hl,(_dropped_d8)
    inc hl
    ld (_dropped_d8),hl
pl_layers_hidden:
    pop af
pl_layers_consume:
    dec c
pl_layers_advance:
    inc b
    jp pl_layers_next
pl_layers_done:
    ld (_sat_cursor),iy
    ld l,c
    ld h,0
    pop iy
    pop ix
#endasm
}

/* Compare the two-byte software palette IDs and copy only modified
 * lines. C is the length of the current contiguous run, or zero. */
static void stage_color_runs(uint16_t *previous)
{
#asm
    push ix
    push iy
    ld hl,6
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld iy,_packed_colors
    ld bc,0
pl_colors_stage_next:
    ld a,(_packed)
    cp b
    jp z,pl_colors_stage_tail
    ld a,(iy+0)
    cp (ix+0)
    jr nz,pl_colors_stage_diff
    ld a,(iy+1)
    cp (ix+1)
    jr nz,pl_colors_stage_diff
    ld c,0
    jr pl_colors_stage_advance
pl_colors_stage_diff:
    ld l,(iy+0)
    ld h,(iy+1)
    ld (ix+0),l
    ld (ix+1),h
    push bc
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,_pl_sprite_palettes
    add hl,de
    push hl
    ld l,b
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,_color_shadow
    add hl,de
    ex de,hl
    pop hl
    ld bc,16
    ldir
    pop bc
    ld a,c
    or a
    jr z,pl_colors_stage_new_run
    cp 15
    jr z,pl_colors_stage_new_run
    inc c
    ld a,(_pl_color_run_count)
    dec a
    jr pl_colors_stage_size
pl_colors_stage_new_run:
    ld a,(_pl_color_run_count)
    ld e,a
    ld d,0
    ld hl,_pl_color_run_first
    add hl,de
    ld (hl),b
    inc a
    ld (_pl_color_run_count),a
    dec a
    ld c,1
pl_colors_stage_size:
    ld e,a
    ld d,0
    ld hl,_pl_color_run_size
    add hl,de
    ld (hl),c
pl_colors_stage_advance:
    inc ix
    inc ix
    inc iy
    inc iy
    inc b
    jp pl_colors_stage_next
pl_colors_stage_tail:
    ld a,b
    cp 32
    jr z,pl_colors_stage_done
    ld (ix+0),255
    ld (ix+1),255
    inc ix
    inc ix
    inc b
    jr pl_colors_stage_tail
pl_colors_stage_done:
    pop iy
    pop ix
#endasm
}

/* A new upload run costs two extra palette entries in the budget. */
static uint8_t color_budget_exceeded(const uint16_t *previous)
{
#asm
    push ix
    push iy
    ld hl,6
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld iy,_packed_colors
    ld a,(_packed)
    ld b,a
    ld c,0
    ld d,0
    or a
    jr z,pl_colors_budget_fit
pl_colors_budget_next:
    ld a,(iy+0)
    cp (ix+0)
    jr nz,pl_colors_budget_diff
    ld a,(iy+1)
    cp (ix+1)
    jr nz,pl_colors_budget_diff
    ld d,0
    jr pl_colors_budget_step
pl_colors_budget_diff:
    ld a,c
    inc a
    bit 0,d
    jr nz,pl_colors_budget_running
    add a,2
pl_colors_budget_running:
    cp 19
    jr nc,pl_colors_budget_full
    ld c,a
    ld d,1
pl_colors_budget_step:
    inc ix
    inc ix
    inc iy
    inc iy
    djnz pl_colors_budget_next
pl_colors_budget_fit:
    ld hl,0
    jr pl_colors_budget_done
pl_colors_budget_full:
    ld hl,1
pl_colors_budget_done:
    pop iy
    pop ix
#endasm
}

void pl_prepare_actors(uint16_t scroll)
{
    uint8_t i,pose=0U,slots=21U,table;
    uint16_t *previous_colors=cached_colors[pl_sprite_active_page];
    uint8_t ground_frame=pl_player_ground_frame;
    const uint8_t *indices,*color_ids,*high=zero_mask_high,*color_high=zero_mask_high;
    uint8_t x=(uint8_t)(penguin.x_fp/256L);
    uint16_t y=(uint16_t)(penguin.y_fp/256L);

    if(!frame_count) {
        memset(cached_colors,255U,sizeof(cached_colors));
        memset(cached_count,255U,sizeof(cached_count));
    }
    if(!penguin.grounded) pose=3U;
    else if(ground_frame==7U) pose=1U;
    else if(ground_frame==9U) pose=2U;
    table=(uint8_t)((pose&2U)+player_facing_right);
    indices=pl_sprite_indices[table]+(pose&1U)*8U;
    color_ids=pl_sprite_color_ids[table]+(pose&1U)*8U;
    if(pl_player_reaction_frame || pl_player_dig_frame ||
       (penguin.grounded && ground_frame!=1U && !pose) ||
       (!penguin.grounded && pl_player_air_phase)) {
        /* Table 4 holds left/right pairs for 0Bh,0Dh,0Fh,03h,05h,13h,15h. */
        uint8_t pair,offset;
        switch(ground_frame) {
        case 11U: pair=0U; break;
        case 13U: pair=1U; break;
        case 15U: pair=2U; break;
        case 3U: pair=3U; break;
        default: pair=4U; break;
        }
        if(!penguin.grounded) pair=(pl_player_air_phase==2U ? 6U : 5U);
        offset=(uint8_t)(player_facing_right*8U+pair*16U);
        if(pl_player_dig_frame)
            offset=(uint8_t)(112U+(pl_player_dig_frame-0x1bU+player_facing_right)*8U);
        if(pl_player_reaction_frame)
            offset=(uint8_t)(160U+(pl_player_reaction_frame-0x21U)*8U);
        indices=pl_sprite_indices_4+offset;
        color_ids=pl_sprite_color_ids_4+offset;
        high=pl_sprite_player_mask_high+offset;
        color_high=pl_sprite_player_color_high+offset;
    }
    /* SMS offsets use a foot anchor, 8 px right and 16 px down
     * from the provisional collision box. */
    packed.written=0;
    sat_scroll=scroll;
    if(!pl_gangow_player_hidden) {
        if(y>=8U) pack_player_band(y-8U,(uint8_t)(x-4U),indices,high,color_ids,color_high);
        pack_player_band(y+8U,(uint8_t)(x-4U),indices+4U,high+4U,color_ids+4U,color_high+4U);
    }
    indices=pl_sprite_indices_0;
    color_ids=pl_sprite_color_ids_0;
    sat_cursor=sat_shadow+4U*packed.written;
    if(pl_preview_egg_world_y>=17U && (!pl_ending_active || pl_ending_egg_visible)) {
        uint8_t index=(uint8_t)(240U+pl_preview_egg_frame*2U);
        pack_layers(pl_preview_egg_world_y-17U,pl_preview_egg_x-8U,
            indices+index,color_ids+index,2U,2U);
    }
    if(!pl_ending_active && pl_preview_egg_marker_screen_y>=8U) {
        uint8_t index=(uint8_t)(18U+(((frame_count-1U)>>3)&1U));
        pack_layers(scroll+pl_preview_egg_marker_screen_y-8U,pl_preview_egg_x-8U,
            indices+index,color_ids+index,1U,1U);
    }
    if(pl_ending_active) {
        for(i=0U;i<3U;++i) {
            const pl_ending_actor *bear=&pl_ending_bears[i];
            uint8_t index;
            if(!bear->active) continue;
            index=(uint8_t)(212U+bear->animation*2U+pl_ending_bears_react*8U);
            pack_layers(scroll+168U,(uint8_t)((bear->x_fp>>8)-8U),
                indices+index,color_ids+index,2U,2U);
        }
    } else {
        if(pl_level_rock.active)
            slots=pack_layers(pl_player_scroll_px+pl_level_rock.y-17U,
                (uint8_t)((pl_level_rock.x_fp>>8)-8U),indices+54U,color_ids+54U,
                LAYER_SKIP_EMPTY|2U,slots);
        if(pl_level_bomb.active) {
            uint8_t index=(uint8_t)(56U+pl_level_bomb.animation_frame*4U);
            slots=pack_layers(pl_player_scroll_px+pl_level_bomb.y-32U,
                (uint8_t)((pl_level_bomb.x_fp>>8)-8U),indices+index,color_ids+index,
                LAYER_SKIP_EMPTY|LAYER_VERTICAL|4U,slots);
        }
        if(pl_level_cameel.bird.active) {
            uint8_t index=(uint8_t)(20U+pl_level_cameel.animation_frame*8U);
            slots=pack_layers(pl_player_scroll_px+(pl_level_cameel.bird.y_fp>>8)-24U,
                (uint8_t)((pl_level_cameel.bird.x_fp>>8)-12U),indices+index,color_ids+index,
                LAYER_GRID|8U,slots);
        }
        if(pl_level_cameel.brick.active)
            slots=pack_layers(pl_player_scroll_px+(pl_level_cameel.brick.y_fp>>8)-8U,
                (uint8_t)((pl_level_cameel.brick.x_fp>>8)-8U),indices+52U,color_ids+52U,2U,slots);
        for(i=0U;i<PL_BLOCK_SLOTS && slots;++i) {
            const pl_moving_block *block=&pl_moving_blocks[i];
            if(block->state!=PL_BLOCK_SLIDE && block->state!=PL_BLOCK_SHAKE &&
               block->state!=PL_BLOCK_FALL) continue;
            slots=pack_layers(block->y-17U,block->x-8U,indices+64U,color_ids+64U,2U,slots);
        }
        for(i=0U;i<PL_GANGOW_SLOTS && slots;++i) {
            const pl_gangow_actor *bear=&pl_level_gangow[i];
            uint16_t bear_y=pl_player_scroll_px+bear->ground.screen_y;
            int16_t screen_y=(int16_t)(bear_y-scroll);
            const pl_gangow_timed *timed=&bear->ground.timed;
            uint8_t offset;
            if(!bear->active || screen_y<1 || screen_y>=216) continue;
            offset=(uint8_t)(66U+4U*(timed->descriptor-0x2c73U)+8U*timed->animation_frame);
            slots=pack_layers(bear_y-24U,(uint8_t)((bear->ground.x_fp>>8)-16U),
                indices+offset,color_ids+offset,LAYER_SKIP_EMPTY|LAYER_GRID|8U,slots);
        }
        for(i=0U;i<PL_ROUND_BONUS_SLOTS && slots;++i) {
            const pl_round_bonus *bonus=&pl_round_bonuses[i];
            if(bonus->state!=2U) continue;
            slots=pack_layers(bonus->y-4U,bonus->x-8U,indices+210U,color_ids+210U,
                LAYER_SKIP_EMPTY|2U,slots);
        }
        {
            static const uint8_t time_x[4]={176U,192U,216U,224U};
            uint8_t t=(uint8_t)(pl_round_time_fp>>8),digit;
            if(t>99U) t=99U;
            for(digit=0U;digit<4U && slots;++digit) {
                uint8_t index;
                if(digit<2U) index=(uint8_t)(228U+digit);
                else index=(uint8_t)(230U+(digit==2U ? t/10U : t%10U));
                slots=pack_layers(scroll+183U,time_x[digit],indices+index,color_ids+index,1U,slots);
            }
        }
    }
    if(packed.written<PL_PLAYABLE_SPRITES) *sat_cursor=SMS2MSX_SAT_Y_TERMINATOR;
    pl_sprite_cache_resolve(sat_shadow,packed.written);
    pl_color_run_count=0U;
    pl_sprite_stage_page=pl_sprite_active_page;
    if(packed.written==cached_count[pl_sprite_active_page] &&
       !memcmp(packed_colors,previous_colors,2U*packed.written)) return;

    if(color_budget_exceeded(previous_colors)) {
        pl_sprite_stage_page^=1U;
        previous_colors=cached_colors[pl_sprite_stage_page];
    }
    cached_count[pl_sprite_stage_page]=packed.written;
    stage_color_runs(previous_colors);
    if(pl_color_run_count) ++color_updates;
}

void pl_upload_staged_sprites(void)
{
    uint16_t base=pl_sprite_stage_page?0xAC00U:0xA800U;
    uint8_t n=packed.written,i;
    /* This page is inactive during gameplay. Use paced atomic uploads
     * while the VDP may be drawing from the other page. */
    sms2msx_vdp_upload_ram_atomic(base+0x200U,sat_shadow,
        (uint8_t)((n<PL_PLAYABLE_SPRITES?n+1U:n)*4U));
    for(i=0U;i<pl_color_run_count;++i) {
        uint16_t offset=(uint16_t)pl_color_run_first[i]<<4;
        sms2msx_vdp_upload_ram_atomic(base+offset,color_shadow+offset,
            (uint8_t)(pl_color_run_size[i]<<4));
    }
}
#else
extern uint8_t color_first,color_length;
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
