#ifdef PL_MUTABLE_BANKED
#pragma bank 7
#endif
#include "gangow_level.h"
#include "level01_gangow_spawns.h"
#include "actor_sim.h"
#include "bg_anim.h"
#include "egg_preview.h"
#include "round_status.h"
#include "world_collision.h"
#include <string.h>

extern pl_actor penguin;
extern uint8_t player_facing_right;
extern int16_t pl_player_vx_fp,pl_player_vy_fp;

pl_gangow_actor pl_level_gangow[PL_GANGOW_SLOTS];
uint8_t pl_gangow_player_hidden;
static const uint8_t *terrain_classes;
static uint16_t gangow_scroll,actor_scroll;
static uint8_t last_map_row;
static uint8_t push_state,push_timer,invincible;

static uint8_t terrain(uint8_t x,uint8_t y,void *ctx)
{
    uint16_t row=(gangow_scroll+y)>>3;
    uint8_t klass;
    (void)ctx;
    if(row>=PL_WORLD_HEIGHT) return 0U;
    klass=terrain_classes[row*PL_WORLD_WIDTH+(x>>3)]&0xf0U;
    return (klass==0xe0U && pl_bg_anim_frame)?0U:klass;
}

static uint8_t refresh_direction(void)
{
#asm
    ld a,r
    and 1
    xor 1
    ld l,a
    ld h,0
#endasm
}

static void spawn_row(uint8_t row,uint8_t y,uint8_t dormant)
{
    uint8_t i,j;
    for(i=0;i<sizeof(level01_gangow_spawns);i+=2U) {
        if(level01_gangow_spawns[i]!=row) continue;
        for(j=0;j<PL_GANGOW_SLOTS;++j) {
            if(pl_level_gangow[j].active) continue;
            pl_gangow_spawn(&pl_level_gangow[j],level01_gangow_spawns[i+1U],y,
                           refresh_direction(),dormant);
            break;
        }
    }
}

void pl_level_gangow_reset(const uint8_t *classes)
{
    uint8_t row;
    terrain_classes=classes;
    gangow_scroll=actor_scroll=0U;
    last_map_row=12U;
    push_state=push_timer=invincible=pl_gangow_player_hidden=0U;
    memset(pl_level_gangow,0,sizeof(pl_level_gangow));
    for(row=6U;row<=12U;++row) spawn_row(row,(uint8_t)((row+1U)*16U),row==12U);
}

static uint8_t player_hits_egg(uint8_t x,uint8_t y,uint8_t left)
{
    uint8_t egg_y=(uint8_t)(pl_preview_egg_world_y-gangow_scroll);
    uint8_t foot=(uint8_t)(y-14U),egg_top=(uint8_t)(egg_y-14U);
    uint8_t point=(uint8_t)(x+(left?-8:8));
    uint8_t egg_left=(uint8_t)(pl_preview_egg_x-7U);
    return (foot<egg_top ? y>=egg_top : foot<egg_y) &&
           point>=egg_left && point<(uint8_t)(egg_left+14U);
}

uint8_t pl_level_gangow_player_tick(uint16_t scroll)
{
    uint8_t x,y,left;
    gangow_scroll=scroll;
    if(invincible) {
        pl_gangow_player_hidden=(uint8_t)!(invincible&1U);
        if(!--invincible) pl_gangow_player_hidden=0U;
    }
    if(!push_state) return 0;
    if(push_state==6U || push_state==7U) {
        left=(uint8_t)(push_state==6U);
        pl_player_vx_fp=left?-0x100:0x100;
        penguin.vx=left?-1:1;
        pl_player_vy_fp=0;
        penguin.vy=0;
        player_facing_right=(uint8_t)!left;
        push_state=8U;
        push_timer=0x20U;
        return 1;
    }
    if(push_state==8U) {
        left=(uint8_t)(pl_player_vx_fp<0);
        x=(uint8_t)((penguin.x_fp>>8)+8);
        y=(uint8_t)((penguin.y_fp>>8)+16-scroll);
        if(--push_timer &&
           !(terrain((uint8_t)(x+(left?-6:6)),(uint8_t)(y-1U),0)&0xe0U) &&
           !player_hits_egg(x,y,left)) {
            penguin.x_fp+=pl_player_vx_fp;
            return 1;
        }
        push_state=9U;
        push_timer=0U;
        return 1;
    }
    /* State 9 enters with zero, then decrements modulo 256. */
    if(!--push_timer) {
        push_state=0U;
        invincible=0x40U;
        penguin.vx=penguin.vy=0;
        pl_player_vx_fp=pl_player_vy_fp=0;
    }
    return 1;
}

void pl_level_gangow_service(uint16_t scroll,uint8_t gameplay_active)
{
    uint8_t i,map_row=(uint8_t)(12U+(scroll>>4));
    uint8_t x=(uint8_t)((penguin.x_fp>>8)+8);
    uint8_t y=(uint8_t)((penguin.y_fp>>8)+16-scroll);
    uint8_t egg_y=(uint8_t)(pl_preview_egg_world_y-scroll);

    if(scroll!=actor_scroll) {
        uint8_t delta=(uint8_t)(scroll-actor_scroll);
        actor_scroll=scroll;
        for(i=0;i<PL_GANGOW_SLOTS;++i) pl_gangow_scroll(&pl_level_gangow[i],delta);
    }
    while(last_map_row<map_row) {
        ++last_map_row;
        if(last_map_row<55U) {
            for(i=0;i<PL_GANGOW_SLOTS;++i)
                if(pl_level_gangow[i].ground.screen_y>=0xf0U) pl_level_gangow[i].active=0U;
            spawn_row(last_map_row,0xd0U,1U);
        }
    }
    if(!gameplay_active || pl_preview_round_lost || pl_preview_round_won) return;
    for(i=0;i<PL_GANGOW_SLOTS;++i) {
        pl_gangow_effect effect=pl_gangow_tick(&pl_level_gangow[i],x,y,
            penguin.grounded,(uint8_t)(push_state||invincible),
            pl_preview_egg_x,egg_y,terrain,0);
        if(effect==PL_GANGOW_EGG_LOST) pl_preview_round_lost=1U;
#ifndef PL_EGG_H28_START
        if(effect==PL_GANGOW_EGG_PUSH_LEFT) pl_egg_vx_fp=-0x200;
        if(effect==PL_GANGOW_EGG_PUSH_RIGHT) pl_egg_vx_fp=0x200;
#endif
        if(effect==PL_GANGOW_PLAYER_TURN_LEFT) push_state=6U;
        if(effect==PL_GANGOW_PLAYER_TURN_RIGHT) push_state=7U;
        if(effect==PL_GANGOW_AWARD) pl_round_score_add(9U);
    }
}
