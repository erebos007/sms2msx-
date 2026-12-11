#ifdef PL_MUTABLE_BANKED
#pragma bank 7
#endif
#include "gangow_level.h"
#include "level01_gangow_spawns.h"
#include "actor_sim.h"
#include "bg_anim.h"
#include "egg_preview.h"
#include "round_status.h"
#include "moving_blocks.h"
#include "round_bonus.h"
#include "world_collision.h"
#include "playable_gameplay.h"
#include <string.h>

extern pl_actor penguin;
extern uint8_t player_facing_right;
extern int16_t pl_player_vx_fp,pl_player_vy_fp;

pl_gangow_actor pl_level_gangow[PL_GANGOW_SLOTS];
uint8_t pl_gangow_player_hidden;
uint8_t pl_player_reaction_frame;
pl_map_hazard pl_level_rock,pl_level_bomb;
static uint8_t bomb_edit_pending,bomb_edit_x,bomb_edit_y;
static const uint8_t *terrain_classes;
static uint16_t gangow_scroll,actor_scroll;
static uint8_t last_map_row;
static uint8_t push_state,push_timer,invincible;
void pl_level_player_begin_hit(void)
{
    push_state=10U;
}

static uint8_t terrain(uint8_t x,uint8_t y,void *ctx)
{
#ifdef PL_MUTABLE_BANKED
    /* sccz80 widens both coordinates to stack words. Read their low
     * bytes and form floor(world_y/8)*32 without a shift helper. */
#asm
    ld hl,4
    add hl,sp
    ld l,(hl)
    ld h,0
    ld de,(_gangow_scroll)
    add hl,de
    ld a,h
    cp 3
    jr c,pl_gangow_terrain_in_bounds
    jr nz,pl_gangow_terrain_empty
    ld a,l
    cp 70h
    jr nc,pl_gangow_terrain_empty
pl_gangow_terrain_in_bounds:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    ex de,hl
    ld hl,6
    add hl,sp
    ld a,(hl)
    rrca
    rrca
    rrca
    and 31
    ld l,a
    ld h,0
    add hl,de
    ld de,(_terrain_classes)
    add hl,de
    ld a,(hl)
    and 0f0h
    ld l,a
    ld h,0
    cp 0e0h
    jr nz,pl_gangow_terrain_done
    ld a,(_pl_bg_anim_frame)
    or a
    jr z,pl_gangow_terrain_done
pl_gangow_terrain_empty:
    ld hl,0
pl_gangow_terrain_done:
#endasm
#else
    uint16_t row=(gangow_scroll+y)>>3;
    uint8_t klass;
    (void)ctx;
    if(row>=PL_WORLD_HEIGHT) return 0U;
    klass=terrain_classes[row*PL_WORLD_WIDTH+(x>>3)]&0xf0U;
    return (klass==0xe0U && pl_bg_anim_frame)?0U:klass;
#endif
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

static void init_hazard(pl_map_hazard *actor,uint8_t x,uint8_t y,uint8_t code,uint8_t dormant)
{
    if(actor->active) return;
    memset(actor,0,sizeof(*actor));
    actor->active=1U;
    actor->x_fp=(uint16_t)x<<8;
    actor->y=y;
    if(code==9U) {
        actor->dormant=dormant;
        actor->timer=0x20U;
    } else {
        /* Rock_Init leaves the scroll gate at its cleared value. */
        actor->timer=0x80U;
    }
}

static void spawn_row(uint8_t row,uint8_t y,uint8_t dormant)
{
    uint8_t i,j;
    const uint8_t *spawns=pl_round_number==2U?level02_gangow_spawns:level01_gangow_spawns;
    uint8_t size=pl_round_number==2U?sizeof(level02_gangow_spawns):sizeof(level01_gangow_spawns);
    for(i=0;i<size;i+=3U) {
        uint8_t code;
        if(spawns[i]!=row) continue;
        code=spawns[i+2U];
        if(code==8U || code==9U) {
            init_hazard(code==8U?&pl_level_rock:&pl_level_bomb,
                        spawns[i+1U],y,code,dormant);
            continue;
        }
        for(j=0;j<PL_GANGOW_SLOTS;++j) {
            if(pl_level_gangow[j].active) continue;
            pl_gangow_spawn(&pl_level_gangow[j],spawns[i+1U],y,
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
    pl_player_reaction_frame=0U;
    memset(pl_level_gangow,0,sizeof(pl_level_gangow));
    memset(&pl_level_rock,0,sizeof(pl_level_rock));
    memset(&pl_level_bomb,0,sizeof(pl_level_bomb));
    bomb_edit_pending=0U;
    pl_round_bonus_reset();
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
        pl_player_reaction_frame=left?0x28U:0x27U;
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
        pl_player_reaction_frame=(uint8_t)(0x21U+left);
        return 1;
    }
    if(push_state==10U) {
        push_state=11U;
        push_timer=0U;
        pl_player_reaction_frame=(uint8_t)(0x21U+player_facing_right);
        return 1;
    }
    if(push_state==11U && !(terrain((uint8_t)((penguin.x_fp>>8)+8),
                                    (uint8_t)((penguin.y_fp>>8)+16-scroll),0)&0xe0U)) {
        penguin.y_fp+=pl_player_vy_fp;
        pl_player_vy_fp+=0x20;
        if(pl_player_vy_fp>=0x0700) pl_player_vy_fp=(int16_t)(pl_player_vy_fp&0xff00);
    }
    /* States 9 and 11 enter with zero, then decrement modulo 256. */
    if(!--push_timer) {
        if(push_state==11U) penguin.y_fp=(int32_t)scroll*256L-0x1000L;
        push_state=0U;
        pl_player_reaction_frame=0U;
        invincible=0x40U;
        penguin.vx=penguin.vy=0;
        pl_player_vx_fp=pl_player_vy_fp=0;
    } else if(!(push_timer&7U)) {
        pl_player_reaction_frame+=2U;
        if(pl_player_reaction_frame>=0x27U) pl_player_reaction_frame-=6U;
    }
    return 1;
}

static uint8_t range_overlap(uint8_t start,uint8_t end,uint8_t low,uint8_t high)
{
    return start<low ? end>=low : start<high;
}

static uint8_t touches_hazard(const pl_map_hazard *actor,uint8_t rock,
    uint8_t x,uint8_t y,uint8_t bear)
{
    uint8_t hx=(uint8_t)(actor->x_fp>>8),hy=actor->y;
    uint8_t left=(uint8_t)(x-(bear?8U:7U));
    uint8_t top=(uint8_t)(y-(bear?13U:14U));
    return actor->active &&
           range_overlap((uint8_t)(hy-(rock?16U:12U)),(uint8_t)(hy-(rock?8U:0U)),
                         top,(uint8_t)(y-(bear?2U:0U))) &&
           range_overlap((uint8_t)(hx-(rock?8U:4U)),(uint8_t)(hx+(rock?8U:4U)),
                         left,(uint8_t)(x+(bear?8U:7U)));
}

uint8_t pl_level_rock_at_point(uint8_t x,uint8_t y)
{
    uint8_t rx=(uint8_t)(pl_level_rock.x_fp>>8),ry=pl_level_rock.y;
    return pl_level_rock.active &&
           range_overlap(x,x,(uint8_t)(rx-8U),(uint8_t)(rx+8U)) &&
           range_overlap(y,y,(uint8_t)(ry-16U),(uint8_t)(ry-8U));
}

static void shift_hazard(pl_map_hazard *actor,uint8_t pixels)
{
    if(!actor->active) return;
    if(actor->y<pixels) actor->active=0U;
    else {
        actor->y-=pixels;
        if(actor->y<0xc8U) actor->dormant=0U;
    }
}

static void update_rock(void)
{
    pl_map_hazard *rock=&pl_level_rock;
    if(!rock->active) return;
    if(rock->wait) {
        --rock->wait;
        return;
    }
    if(rock->y>=0xd1U) {
        rock->active=0U;
        return;
    }
    rock->x_fp+=rock->phase?0x0080U:0xff80U;
    if(!--rock->timer) {
        rock->timer=0x80U;
        rock->wait=0x10U;
        rock->phase^=1U;
    }
}

static void update_bomb(uint8_t player_x,uint8_t player_y,uint8_t egg_y)
{
    pl_map_hazard *bomb=&pl_level_bomb;
    if(!bomb->active) return;
    bomb->animation_frame=(uint8_t)(bomb->timer<0x10U);
    if(bomb->dormant) return;
    if(bomb->y>=0xe1U) {
        bomb->active=0U;
        return;
    }
    if(bomb->wait) {
        --bomb->y;
        if(++bomb->timer==0x20U) bomb->wait=0U;
        return;
    }
    bomb->y+=2U;
    bomb->timer-=2U;
    if(!bomb->timer) {
        uint8_t x=(uint8_t)((bomb->x_fp>>8)-4U),y=(uint8_t)(bomb->y-12U);
        bomb->wait=1U;
        if((terrain(x,y,0)&0xe0U)==0x40U) {
            bomb_edit_x=(uint8_t)((x>>3)&0xfeU);
            bomb_edit_y=(uint8_t)(((gangow_scroll+y)>>3)&0xfeU);
            bomb_edit_pending=1U;
        }
        return;
    }
    bomb->phase^=1U;
    if(bomb->phase) {
        if(!push_state && !invincible && touches_hazard(bomb,0U,player_x,player_y,0U))
            push_state=10U;
    } else if(touches_hazard(bomb,0U,pl_preview_egg_x,egg_y,0U)) {
        pl_preview_round_lost=1U;
    }
}

void pl_level_apply_hazard_terrain(pl_terrain_world *adapter,uint8_t scroll_row)
{
    uint8_t blank[4];
    if(!bomb_edit_pending) return;
    memset(blank,0,sizeof(blank));
    pl_terrain_world_set2x2(adapter,bomb_edit_x,bomb_edit_y,scroll_row,0U,blank);
    bomb_edit_pending=0U;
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
        shift_hazard(&pl_level_rock,delta);
        shift_hazard(&pl_level_bomb,delta);
        for(i=0;i<PL_GANGOW_SLOTS;++i) pl_gangow_scroll(&pl_level_gangow[i],delta);
    }
    while(last_map_row<map_row) {
        ++last_map_row;
        if(last_map_row<55U) {
            if(pl_level_bomb.y>=0xe1U) pl_level_bomb.active=0U;
            for(i=0;i<PL_GANGOW_SLOTS;++i)
                if(pl_level_gangow[i].ground.screen_y>=0xf0U) pl_level_gangow[i].active=0U;
            spawn_row(last_map_row,0xd0U,1U);
        }
    }
    if(!gameplay_active || pl_preview_round_lost || pl_preview_round_won) return;
    update_rock();
    update_bomb(x,y,egg_y);
    pl_round_bonus_service(scroll,1U);
    for(i=0;i<PL_GANGOW_SLOTS;++i) {
        pl_gangow_actor *bear=&pl_level_gangow[i];
        pl_gangow_effect effect;
        if(bear->active && !bear->dormant && bear->ground.timed.state!=3U &&
            pl_blocks_touch_gangow(bear,scroll)) pl_gangow_splash(bear);
        /* Gangow_TouchPenguin accepts only Penguin_Walk (state 2).
         * The egg remains vulnerable during the dig animation. */
        effect=pl_gangow_tick(bear,x,y,
            (uint8_t)(penguin.grounded && !pl_player_dig_frame),
            (uint8_t)(push_state||invincible),
            pl_preview_egg_x,egg_y,terrain,0);
        {
            uint8_t bx=(uint8_t)(bear->ground.x_fp>>8),by=bear->ground.screen_y;
            if(bear->active && !bear->dormant && bear->ground.timed.state!=3U &&
               (touches_hazard(&pl_level_rock,1U,bx,by,1U) ||
                touches_hazard(&pl_level_bomb,0U,bx,by,1U))) pl_gangow_splash(bear);
        }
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
