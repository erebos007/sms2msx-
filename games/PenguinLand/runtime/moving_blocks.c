#ifdef PL_MUTABLE_BANKED
#pragma bank 7
#endif
#include "moving_blocks.h"
#include "bg_anim.h"
#include "egg_preview.h"
#include "gangow_level.h"
#ifdef PL_ONEGG_EXPERIMENT
#include "onegg_runtime.h"
#endif
#include <string.h>

extern uint8_t input_last,player_facing_right;
extern int16_t pl_player_vx_fp,pl_player_vy_fp;
pl_moving_block pl_moving_blocks[PL_BLOCK_SLOTS];
static uint8_t push_counter;

void pl_blocks_reset(void)
{
    memset(pl_moving_blocks,0,sizeof(pl_moving_blocks));
    push_counter=0U;
}

uint8_t pl_blocks_begin(uint8_t x,uint8_t y,uint8_t state,int8_t direction)
{
    uint8_t i;
    for(i=0U;i<PL_BLOCK_SLOTS;++i) {
        pl_moving_block *block=&pl_moving_blocks[i];
        if(block->state) continue;
        block->cell_x=x;
        block->cell_y=y;
        block->x=(uint8_t)(x*8U+8U);
        block->y=(uint16_t)y*8U+16U;
        block->vy=block->fraction=0U;
        block->direction=direction;
        block->state=state;
        return 1U;
    }
    return 0U;
}

/* Original unsigned Range_Overlap and Collide_Boxes. */
static uint8_t overlap(uint8_t h,uint8_t l,uint8_t d,uint8_t e)
{
    return h<d ? l>=d : h<e;
}

static uint8_t box(uint8_t x,uint8_t y,uint8_t half,
                   uint8_t target_x,uint8_t target_y)
{
    return overlap((uint8_t)(y-16U),y,(uint8_t)(target_y-14U),target_y) &&
           overlap((uint8_t)(x-half),(uint8_t)(x+half),
                   (uint8_t)(target_x-7U),(uint8_t)(target_x+7U));
}

static uint8_t tile(const pl_b2_live *ctx,uint8_t x,uint16_t y,uint16_t scroll)
{
    uint8_t klass;
    if(y<scroll || y-scroll>=192U || y>=PL_WORLD_HEIGHT*8U) return 0U;
    klass=ctx->terrain.classes[(y>>3)*PL_WORLD_WIDTH+(x>>3)]&0xe0U;
    return klass==0xe0U && pl_bg_anim_frame ? 0U : klass;
}

static void check_push(pl_b2_live *ctx,uint8_t grounded,
                       uint8_t x,uint16_t y,uint16_t scroll)
{
    uint8_t rock_x,screen_y;
    uint16_t rock_y;
    int8_t dx;
    /* GTSTCK maps both upward/downward diagonals to horizontal input too. */
    if(grounded || input_last<2U || input_last==5U || input_last>8U ||
       y<=scroll
#ifdef PL_ONEGG_EXPERIMENT
       || pl_player_on_egg
#endif
      ) {
        push_counter=0U;
        return;
    }
    dx=player_facing_right?1:-1;
    rock_x=(uint8_t)(x+6*dx);
    rock_y=y-1U;
    if(tile(ctx,rock_x,rock_y,scroll)!=0x40U) {
        push_counter=0U;
        return;
    }
    if(push_counter>=16U || ++push_counter<16U) return;
    rock_x&=0xf0U;
    rock_y&=0xfff0U;
    if(tile(ctx,(uint8_t)(rock_x+16*dx),rock_y,scroll)) {
        push_counter=0U;
        return;
    }
    screen_y=(uint8_t)(rock_y-scroll);
    if(overlap((uint8_t)(rock_x+16*dx),(uint8_t)(rock_x+16*dx+16),
               (uint8_t)(pl_preview_egg_x-7U),(uint8_t)(pl_preview_egg_x+7U)) &&
       overlap(screen_y,(uint8_t)(screen_y+16U),
               (uint8_t)(pl_preview_egg_world_y-scroll-14U),
               (uint8_t)(pl_preview_egg_world_y-scroll)) &&
       tile(ctx,(uint8_t)(rock_x+32*dx),rock_y,scroll)) return;
    pl_blocks_begin((uint8_t)(rock_x>>3),(uint8_t)(rock_y>>3),PL_BLOCK_SLIDE_START,dx);
}

static void draw(pl_b2_live *ctx,uint8_t x,uint8_t y,uint8_t klass,uint8_t id)
{
    uint8_t art[4];
    art[0]=id; art[1]=(uint8_t)(id?id+1U:0U);
    art[2]=(uint8_t)(id?id+2U:0U); art[3]=(uint8_t)(id?id+3U:0U);
    pl_terrain_world_set2x2(&ctx->terrain,x,y,ctx->scheduler->scroll_row,klass,art);
}

static void check_above(pl_b2_live *ctx,const pl_moving_block *block,uint16_t scroll)
{
    uint8_t x=(uint8_t)(block->cell_x*8U);
    uint16_t y=(uint16_t)block->cell_y*8U-16U;
    if(tile(ctx,x,y,scroll)==0x40U &&
       (!tile(ctx,(uint8_t)(x+16U),y,scroll) ||
        !tile(ctx,(uint8_t)(x-16U),y,scroll)))
        pl_blocks_begin(block->cell_x,(uint8_t)(block->cell_y-2U),PL_BLOCK_FALL_START,0);
}

void pl_blocks_service(pl_b2_live *ctx,uint8_t grounded,
                       uint8_t player_x,uint16_t player_y,uint16_t scroll)
{
    uint8_t i;
    uint8_t egg_y=(uint8_t)(pl_preview_egg_world_y-scroll);
    if(ctx->scheduler->pending || pl_preview_round_lost || pl_preview_round_won) return;
    check_push(ctx,grounded,player_x,player_y,scroll);
    for(i=0U;i<PL_BLOCK_SLOTS;++i) {
        pl_moving_block *block=&pl_moving_blocks[i];
        uint8_t y=(uint8_t)(block->y-scroll);
        uint8_t j;
        uint16_t next;
        switch(block->state) {
        case PL_BLOCK_SLIDE_START:
            block->state=PL_BLOCK_SLIDE;
            block->timer=16U;
            check_above(ctx,block,scroll);
            /* SlideBlock_Init falls through to SlideBlock_Move. */
        case PL_BLOCK_SLIDE:
            if(block->timer==15U)
                draw(ctx,block->cell_x,block->cell_y,0U,82U);
            block->x=(uint8_t)(block->x+block->direction);
#ifndef PL_EGG_H28_START
            if(box(block->x,y,9U,pl_preview_egg_x,egg_y))
                pl_egg_vx_fp=(int16_t)block->direction*256;
#endif
            for(j=0U;j<PL_GANGOW_SLOTS;++j) {
                pl_gangow_actor *bear=&pl_level_gangow[j];
                uint8_t bear_x=(uint8_t)(bear->ground.x_fp>>8);
                uint8_t bear_y=bear->ground.screen_y;
                if(bear->active && overlap((uint8_t)(y-16U),y,
                    (uint8_t)(bear_y-13U),(uint8_t)(bear_y-2U)) &&
                    overlap((uint8_t)(block->x-9U),(uint8_t)(block->x+9U),
                            (uint8_t)(bear_x-8U),(uint8_t)(bear_x+8U))) {
                    bear->ground.x_fp+=(int16_t)block->direction*256;
                    bear->ground.timed.vx_fp=0;
                }
            }
            if(--block->timer) break;
            if(tile(ctx,block->x,block->y,scroll)) {
                draw(ctx,(uint8_t)((block->x-8U)>>3),block->cell_y,0x40U,5U);
                block->state=0U;
            } else {
                pl_player_vx_fp=-pl_player_vx_fp;
                block->state=PL_BLOCK_FALL;
            }
            break;
        case PL_BLOCK_FALL_START:
            block->state=PL_BLOCK_SHAKE;
            block->timer=64U;
            break;
        case PL_BLOCK_SHAKE:
            if(block->timer==64U)
                draw(ctx,block->cell_x,block->cell_y,0x60U,0U);
            if(--block->timer) break;
            draw(ctx,block->cell_x,block->cell_y,0U,82U);
            block->state=PL_BLOCK_FALL;
            check_above(ctx,block,scroll);
            break;
        case PL_BLOCK_FALL:
            next=(uint16_t)block->fraction+block->vy;
            block->fraction=(uint8_t)next;
            block->y+=next>>8;
            block->vy+=0x40U;
            if(block->vy>=0x700U) block->vy&=0xff00U;
            y=(uint8_t)(block->y-scroll);
            if(y>=208U) block->state=0U;
            else if(tile(ctx,block->x,block->y,scroll)) {
                draw(ctx,(uint8_t)((block->x-8U)>>3),
                    (uint8_t)(((block->y&0xfff0U)-16U)>>3),0x40U,5U);
                block->state=0U;
            } else if(box(block->x,y,8U,pl_preview_egg_x,egg_y) &&
                      overlap(y,y,(uint8_t)(egg_y-14U),egg_y)) {
                pl_preview_round_lost=1U;
            } else if(overlap(y,y,(uint8_t)(player_y-scroll-14U),
                       (uint8_t)(player_y-scroll)) &&
                      overlap((uint8_t)(block->x-8U),(uint8_t)(block->x+8U),
                              (uint8_t)(player_x-7U),(uint8_t)(player_x+7U))) {
                pl_player_vy_fp=(int16_t)block->vy;
                pl_level_player_begin_hit();
            }
            break;
        }
    }
}

uint8_t pl_blocks_touch_gangow(const pl_gangow_actor *bear,uint16_t scroll)
{
    uint8_t i;
    uint8_t bx=(uint8_t)(bear->ground.x_fp>>8),by=bear->ground.screen_y;
    for(i=0U;i<PL_BLOCK_SLOTS;++i) {
        const pl_moving_block *block=&pl_moving_blocks[i];
        uint8_t y=(uint8_t)(block->y-scroll);
        if(block->state<PL_BLOCK_SLIDE || block->state==PL_BLOCK_FALL_START ||
           y==by) continue;
        if(overlap((uint8_t)(by-13U),(uint8_t)(by-2U),(uint8_t)(y-16U),y) &&
           overlap((uint8_t)(bx-8U),(uint8_t)(bx+8U),
                   (uint8_t)(block->x-8U),(uint8_t)(block->x+8U))) return 1U;
    }
    return 0U;
}

void pl_blocks_egg_support(pl_egg12_actor_slot slots[PL_BLOCK_SLOTS],
                           uint8_t x,uint16_t y,uint16_t scroll)
{
    uint8_t i;
    for(i=0U;i<PL_BLOCK_SLOTS;++i) {
        const pl_moving_block *block=&pl_moving_blocks[i];
        uint8_t by=(uint8_t)(block->y-scroll),ey=(uint8_t)(y-scroll);
        uint8_t half=block->state==PL_BLOCK_SLIDE ? 9U:8U;
        slots[i].active=(uint8_t)(block->state!=0U);
        slots[i].overlap_known=1U;
        slots[i].overlaps=(uint8_t)(slots[i].active &&
            overlap(ey,ey,(uint8_t)(by-16U),by) &&
            overlap((uint8_t)(x-7U),(uint8_t)(x+7U),
                    (uint8_t)(block->x-half),(uint8_t)(block->x+half)));
    }
}
