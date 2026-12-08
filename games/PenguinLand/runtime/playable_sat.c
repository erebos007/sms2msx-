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
static uint8_t sat_count;

/* Player art always has four layers per band, including empty masks.
 * Clip their shared Y once and write the SAT without an actor copy. */
static void pack_player_band(uint16_t world_y,uint8_t x,
    const uint8_t *masks,const uint8_t *high,const uint8_t *palettes,const uint8_t *palette_high)
{
    int16_t screen_y=(int16_t)(world_y-sat_scroll);
    uint8_t raw_y=(uint8_t)(world_y-1U);
    uint8_t *entry,i;
    uint16_t *colors;
    if(screen_y<=-16 || screen_y>=192) return;
    if(raw_y==SMS2MSX_SAT_Y_TERMINATOR) {
        dropped_d8+=4U;
        return;
    }
    entry=sat_shadow+4U*packed.written;
    colors=packed_colors+packed.written;
    for(i=0U;i<4U;++i) {
        *entry++=raw_y;
        *entry++=(uint8_t)(x+(i&2U ? 16U : 0U));
        *entry++=*masks++;
        *entry++=*high++;
        *colors++=(uint16_t)*palettes++|((uint16_t)*palette_high++<<8);
    }
    packed.written+=4U;
}

/* The sccz80 actor layout is six bytes: world Y, X, mask, palette, enabled.
 * Pack in priority order. A signed screen Y of -15..191 is visible.
 * The SAT stores world Y minus one because R#23 also scrolls sprites. */
static void pack_visible_sprites(void)
{
#asm
    push ix
    push iy
    ld ix,_actors+48
    ld iy,_packed_colors
    ld a,(_packed)
    ld c,a
    ld b,0
    add iy,bc
    add iy,bc
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld de,_sat_shadow
    add hl,de
    ex de,hl
    ld a,(_sat_count)
    ld b,a
pl_sat_pack_next:
    ld a,(ix+5)
    or a
    jr z,pl_sat_pack_skip
    ld a,(ix+3)
    cp 255
    jr z,pl_sat_pack_skip
    ld l,(ix+0)
    ld h,(ix+1)
    push de
    ld de,(_sat_scroll)
    or a
    sbc hl,de
    pop de
    ld a,h
    or a
    jr z,pl_sat_pack_positive
    inc a
    jr nz,pl_sat_pack_skip
    ld a,l
    cp 241
    jr c,pl_sat_pack_skip
    jr pl_sat_pack_visible
pl_sat_pack_positive:
    ld a,l
    cp 192
    jr nc,pl_sat_pack_skip
pl_sat_pack_visible:
    ld a,(ix+0)
    dec a
    cp 0d8h
    jr z,pl_sat_pack_forbidden
    ld (de),a
    inc de
    ld a,(ix+2)
    ld (de),a
    inc de
    ld a,(ix+3)
    ld (de),a
    inc de
    xor a
    ld (de),a
    inc de
    ld a,(ix+4)
    ld (iy+0),a
    ld (iy+1),0
    inc iy
    inc iy
    inc c
    jr pl_sat_pack_skip
pl_sat_pack_forbidden:
    ld hl,(_dropped_d8)
    inc hl
    ld (_dropped_d8),hl
pl_sat_pack_skip:
    push bc
    ld bc,6
    add ix,bc
    pop bc
    djnz pl_sat_pack_next
    ld a,c
    ld (_packed),a
    cp 32
    jr z,pl_sat_pack_done
    ld a,0d8h
    ld (de),a
pl_sat_pack_done:
    pop iy
    pop ix
#endasm
}

void pl_prepare_actors(uint16_t scroll)
{
    uint8_t i,pose=0U,count=11U,table;
    uint16_t palette,*previous_colors=cached_colors[pl_sprite_active_page];
    uint8_t budget=0U,last_change=255U;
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
    if((penguin.grounded && ground_frame!=1U && !pose) ||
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
    for(i=8;i<10;++i) {
        uint8_t index=(uint8_t)(232U+pl_preview_egg_frame*2U+i);
        actors[i].screen_x=(uint8_t)(pl_preview_egg_x-8U);
        actors[i].world_y=(uint16_t)(pl_preview_egg_world_y-17U);
        actors[i].pattern=indices[index];
        actors[i].attribute=color_ids[index];
        actors[i].enabled=(uint8_t)(pl_preview_egg_world_y>=17U &&
            (!pl_ending_active || pl_ending_egg_visible));
    }
    /* Object 2 copies the egg X. Its marker Y is a SCREEN anchor,
     * and ForceField_Follow advances one image every eight services. */
    actors[10].screen_x=(uint8_t)(pl_preview_egg_x-8U);
    actors[10].world_y=scroll+pl_preview_egg_marker_screen_y-8U;
    actors[10].pattern=indices[18U+(((frame_count-1U)>>3)&1U)];
    actors[10].attribute=color_ids[18U+(((frame_count-1U)>>3)&1U)];
    actors[10].enabled=(uint8_t)(!pl_ending_active && pl_preview_egg_marker_screen_y>=8U);
    if(pl_ending_active) {
        for(i=0U;i<3U;++i) {
            const pl_ending_actor *bear=&pl_ending_bears[i];
            uint8_t part,index;
            if(!bear->active) continue;
            index=(uint8_t)(212U+bear->animation*2U+pl_ending_bears_react*8U);
            for(part=0U;part<2U;++part) {
                sms2msx_sat_actor *sprite=&actors[count++];
                sprite->screen_x=(uint8_t)((bear->x_fp>>8)-8U);
                sprite->world_y=scroll+168U;
                sprite->enabled=1U;
                sprite->pattern=indices[index+part];
                sprite->attribute=color_ids[index+part];
            }
        }
    } else {
        if(pl_level_rock.active) {
            uint8_t part;
            for(part=0U;part<2U;++part) {
                sms2msx_sat_actor *sprite;
                if(indices[54U+part]==255U) continue;
                sprite=&actors[count++];
                sprite->screen_x=(uint8_t)((pl_level_rock.x_fp>>8)-8U);
                sprite->world_y=pl_player_scroll_px+pl_level_rock.y-17U;
                sprite->enabled=1U;
                sprite->pattern=indices[54U+part];
                sprite->attribute=color_ids[54U+part];
            }
        }
        if(pl_level_bomb.active) {
            uint8_t part;
            const uint8_t *frame=indices+56U+pl_level_bomb.animation_frame*4U;
            const uint8_t *colors=color_ids+56U+pl_level_bomb.animation_frame*4U;
            for(part=0U;part<4U;++part) {
                sms2msx_sat_actor *sprite;
                if(frame[part]==255U) continue;
                sprite=&actors[count++];
                sprite->screen_x=(uint8_t)((pl_level_bomb.x_fp>>8)-8U);
                sprite->world_y=pl_player_scroll_px+pl_level_bomb.y-(part&2U?16U:32U);
                sprite->enabled=1U;
                sprite->pattern=frame[part];
                sprite->attribute=colors[part];
            }
        }
        if(pl_level_cameel.bird.active) {
            uint8_t part;
            uint8_t bird_x=(uint8_t)(pl_level_cameel.bird.x_fp>>8);
            uint16_t bird_y=pl_player_scroll_px+(pl_level_cameel.bird.y_fp>>8);
            const uint8_t *frame=indices+20U+pl_level_cameel.animation_frame*8U;
            const uint8_t *colors=color_ids+20U+pl_level_cameel.animation_frame*8U;
            for(part=0U;part<8U;++part) {
                sms2msx_sat_actor *sprite=&actors[count++];
                sprite->screen_x=(uint8_t)(bird_x+(part&2U?4:-12));
                sprite->world_y=bird_y-(part&4U?8U:24U);
                sprite->enabled=1U;
                sprite->pattern=frame[part];
                sprite->attribute=colors[part];
            }
        }
        if(pl_level_cameel.brick.active) {
            uint8_t part;
            uint16_t brick_y=pl_player_scroll_px+(pl_level_cameel.brick.y_fp>>8);
            for(part=0U;part<2U;++part) {
                sms2msx_sat_actor *sprite=&actors[count++];
                sprite->screen_x=(uint8_t)((pl_level_cameel.brick.x_fp>>8)-8U);
                sprite->world_y=brick_y-8U;
                sprite->enabled=1U;
                sprite->pattern=indices[52U+part];
                sprite->attribute=color_ids[52U+part];
            }
        }
        for(i=0U;i<PL_BLOCK_SLOTS && count<PL_PLAYABLE_SPRITES;++i) {
            const pl_moving_block *block=&pl_moving_blocks[i];
            uint8_t part;
            if(block->state!=PL_BLOCK_SLIDE && block->state!=PL_BLOCK_SHAKE &&
               block->state!=PL_BLOCK_FALL) continue;
            for(part=64U;part<66U && count<PL_PLAYABLE_SPRITES;++part) {
                sms2msx_sat_actor *sprite=&actors[count++];
                sprite->screen_x=(uint8_t)(block->x-8U);
                sprite->world_y=block->y-17U;
                sprite->enabled=1U;
                sprite->pattern=indices[part];
                sprite->attribute=color_ids[part];
            }
        }
        for(i=0U;i<PL_GANGOW_SLOTS && count<PL_PLAYABLE_SPRITES;++i) {
            const pl_gangow_actor *bear=&pl_level_gangow[i];
            uint16_t bear_y=pl_player_scroll_px+bear->ground.screen_y;
            uint8_t bear_x=(uint8_t)(bear->ground.x_fp>>8),part;
            int16_t screen_y=(int16_t)(bear_y-scroll);
            const pl_gangow_timed *timed=&bear->ground.timed;
            uint8_t offset;
            const uint8_t *frame,*colors;
            if(!bear->active || screen_y<1 || screen_y>=216) continue;
            offset=(uint8_t)(66U+4U*(timed->descriptor-0x2c73U)+8U*timed->animation_frame);
            frame=indices+offset;
            colors=color_ids+offset;
            for(part=0U;part<8U && count<PL_PLAYABLE_SPRITES;++part) {
                sms2msx_sat_actor *sprite;
                if(frame[part]==255U) continue;
                sprite=&actors[count++];
                sprite->screen_x=(uint8_t)(bear_x+(part&2U?0:-16));
                sprite->world_y=bear_y-(part&4U?8U:24U);
                sprite->enabled=1U;
                sprite->pattern=frame[part];
                sprite->attribute=colors[part];
            }
        }
        for(i=0U;i<PL_ROUND_BONUS_SLOTS && count<PL_PLAYABLE_SPRITES;++i) {
            const pl_round_bonus *bonus=&pl_round_bonuses[i];
            uint8_t part;
            if(bonus->state!=2U) continue;
            for(part=210U;part<212U && count<PL_PLAYABLE_SPRITES;++part) {
                sms2msx_sat_actor *sprite;
                if(indices[part]==255U) continue;
                sprite=&actors[count++];
                sprite->screen_x=(uint8_t)(bonus->x-8U);
                sprite->world_y=bonus->y-4U;
                sprite->enabled=1U;
                sprite->pattern=indices[part];
                sprite->attribute=color_ids[part];
            }
        }
        {
            static const uint8_t time_x[4]={176U,192U,216U,224U};
            uint8_t t=(uint8_t)(pl_round_time_fp>>8),digit;
            if(t>99U) t=99U;
            for(digit=0U;digit<4U && count<PL_PLAYABLE_SPRITES;++digit) {
                uint8_t index;
                sms2msx_sat_actor *sprite=&actors[count++];
                if(digit<2U) index=(uint8_t)(228U+digit);
                else index=(uint8_t)(230U+(digit==2U ? t/10U : t%10U));
                sprite->screen_x=time_x[digit];
                sprite->world_y=scroll+183U;
                sprite->enabled=1U;
                sprite->pattern=indices[index];
                sprite->attribute=color_ids[index];
            }
        }
    }
    sat_count=count-8U;
    pack_visible_sprites();
    pl_sprite_cache_resolve(sat_shadow,packed.written);
    pl_color_run_count=0U;
    pl_sprite_stage_page=pl_sprite_active_page;
    if(packed.written==cached_count[pl_sprite_active_page] &&
       !memcmp(packed_colors,previous_colors,2U*packed.written)) return;

    /* Count a restart as two sprite-color entries. Limit updates to the
     * active page so they fit alongside the largest SAT and a PNT row. */
    for(i=0U;i<packed.written;++i) {
        if(packed_colors[i]==previous_colors[i]) continue;
        budget+=(uint8_t)(last_change!=255U && i==last_change+1U?1U:3U);
        last_change=i;
        if(budget>18U) {
            pl_sprite_stage_page^=1U;
            previous_colors=cached_colors[pl_sprite_stage_page];
            break;
        }
    }
    cached_count[pl_sprite_stage_page]=packed.written;
    for(i=0;i<packed.written;++i) {
        palette=packed_colors[i];
        if(palette!=previous_colors[i]) {
            uint8_t run=pl_color_run_count;
            memcpy(color_shadow+i*16U,pl_sprite_palettes+palette*16U,16U);
            if(run && pl_color_run_size[run-1U]<15U &&
               i==pl_color_run_first[run-1U]+pl_color_run_size[run-1U]) {
                ++pl_color_run_size[run-1U];
            } else {
                pl_color_run_first[run]=i;
                pl_color_run_size[run]=1U;
                ++pl_color_run_count;
            }
        }
        previous_colors[i]=palette;
    }
    for(i=packed.written;i<PL_PLAYABLE_SPRITES;++i) previous_colors[i]=65535U;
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
