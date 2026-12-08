#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "cameel_actors.h"
#include <string.h>

static uint8_t overlaps(uint8_t start,uint8_t end,uint8_t other_start,uint8_t other_end)
{
    /* 0C88h compares unsigned bytes, with distinct near/far endpoints. */
    return start<other_start ? end>=other_start : start<other_end;
}

static uint8_t hits(const pl_cameel_actor *brick,const pl_cameel_hitbox *target)
{
    uint8_t x=(uint8_t)(brick->x_fp>>8),y=(uint8_t)(brick->y_fp>>8);
    uint8_t tx=(uint8_t)(target->x+target->x_offset);
    uint8_t ty=(uint8_t)(target->y+target->y_offset);

    /* 0B8Ch probes Y first, then X. Projectile box is (-2,-4), 4x4. */
    return overlaps((uint8_t)(y-4U),y,ty,(uint8_t)(ty+target->height)) &&
           overlaps((uint8_t)(x-2U),(uint8_t)(x+2U),tx,(uint8_t)(tx+target->width));
}

static uint8_t offscreen(const pl_cameel_actor *actor)
{
    return actor->x_fp<0x0800U || actor->y_fp>=0xc000U;
}

static void shift_actor(pl_cameel_actor *actor,uint16_t distance)
{
    if(!actor->active) return;
    if(actor->y_fp<distance) actor->active=0U;
    else actor->y_fp-=distance;
}

void pl_cameel_actors_reset(pl_cameel_actors *actors)
{
    memset(actors,0,sizeof(*actors));
    pl_cameel_timer_init(&actors->timer);
}

void pl_cameel_actors_scroll(pl_cameel_actors *actors,uint8_t pixels)
{
    uint16_t distance=(uint16_t)pixels<<8;
    shift_actor(&actors->bird,distance);
    shift_actor(&actors->brick,distance);
}

static void update_bird(pl_cameel_actors *actors)
{
    pl_cameel_actor *bird=&actors->bird;
    uint8_t x;
    if(!bird->active) return;
    if(offscreen(bird)) {
        bird->active=0U;
        return;
    }
    if(++actors->animation_clock==12U) {
        actors->animation_clock=0U;
        actors->animation_frame=(uint8_t)((actors->animation_frame+1U)&3U);
    }
    bird->x_fp-=0x00a0U; /* FF60h */
    x=(uint8_t)(bird->x_fp>>8);
    if(!actors->released &&
       overlaps(x,(uint8_t)(x+4U),(uint8_t)(actors->target_x-4U),
                (uint8_t)(actors->target_x+4U))) {
        actors->released=1U;
    }
}

static uint8_t update_brick(pl_cameel_actors *actors,
    const pl_cameel_hitbox *player,const pl_cameel_hitbox *egg)
{
    pl_cameel_actor *brick=&actors->brick;
    if(!brick->active) return 0;
    if(hits(brick,player) || offscreen(brick)) {
        brick->active=0U;
        return 0;
    }
    if(!actors->released) {
        brick->x_fp-=0x00a0U;
        return 0;
    }
    brick->y_fp+=0x0040U;
    if(egg->y<(uint8_t)(brick->y_fp>>8)) brick->y_fp+=0x0040U;
    actors->egg_probe_phase=(uint8_t)~actors->egg_probe_phase;
    return actors->egg_probe_phase==0U && hits(brick,egg);
}

uint8_t pl_cameel_actors_tick(pl_cameel_actors *actors,
    const pl_cameel_hitbox *player,const pl_cameel_hitbox *egg,
    uint16_t egg_vx)
{
    uint8_t egg_hit;
    /* Objects_Update orders C740 before C780; Round_TimedSpawn follows. */
    update_bird(actors);
    egg_hit=update_brick(actors,player,egg);
    if(pl_cameel_timer_tick(&actors->timer,1U,egg_vx,actors->bird.active)) {
        actors->bird.x_fp=actors->brick.x_fp=0xf800U;
        actors->bird.y_fp=0x1000U;
        actors->brick.y_fp=0x1800U;
        actors->bird.active=actors->brick.active=1U;
        actors->animation_clock=actors->animation_frame=0U;
        actors->released=actors->egg_probe_phase=0U;
        actors->target_x=egg->x;
    }
    return egg_hit;
}

#ifdef PL_EGG_PLAYABLE
#include "actor_sim.h"
#include "egg_preview.h"

extern pl_actor penguin;
pl_cameel_actors pl_level_cameel;
static uint16_t previous_scroll;

void pl_level_cameel_reset(void)
{
    pl_cameel_actors_reset(&pl_level_cameel);
    previous_scroll=0U;
}

void pl_level_cameel_service(uint16_t scroll,uint8_t gameplay_active)
{
    uint8_t scroll_step=(uint8_t)(scroll-previous_scroll);
    pl_cameel_hitbox player,egg;
    uint16_t egg_vx=0U;

    previous_scroll=scroll;
    if(scroll_step) pl_cameel_actors_scroll(&pl_level_cameel,scroll_step);
    if(!gameplay_active || pl_preview_round_lost || pl_preview_round_won) return;
    player.x=(uint8_t)((penguin.x_fp>>8)+8);
    player.y=(uint8_t)((penguin.y_fp>>8)+16-scroll);
    player.x_offset=249U;
    player.y_offset=242U;
    player.width=player.height=14U;
    egg=player;
    egg.x=pl_preview_egg_x;
    egg.y=(uint8_t)(pl_preview_egg_world_y-scroll);
#ifndef PL_EGG_H28_START
    egg_vx=(uint16_t)pl_egg_vx_fp;
#endif
    if(pl_cameel_actors_tick(&pl_level_cameel,&player,&egg,egg_vx))
        pl_preview_round_lost=1U;
}
#endif
