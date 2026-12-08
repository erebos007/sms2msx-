#if defined(PL_MUTABLE_BANKED) && defined(PL_EGG_PLAYABLE)
#pragma bank 6
#endif
#include "actor_sim.h"
#ifdef PL_EGG_PLAYABLE
extern uint8_t pl_player_floor_support(uint16_t x, uint16_t y);
extern uint16_t pl_player_scroll_px;
#endif
#if !defined(PL_EGG_PLAYABLE) || !defined(PL_NO_EGG_PUSH)
/* 16x16 conservative boxes over 8x8 terrain. VDP-independent. */
static uint8_t occupied(int32_t x, int32_t y, pl_solid_fn solid, void *ctx)
{
    uint16_t x0, x1, y0, y1, tx, ty;
    if (x<0 || y<0) return 1;
    x0=(uint16_t)(x/8); x1=(uint16_t)((x+PL_ACTOR_SIZE-1)/8);
    y0=(uint16_t)(y/8); y1=(uint16_t)((y+PL_ACTOR_SIZE-1)/8);
    for (ty=y0; ty<=y1; ++ty)
        for (tx=x0; tx<=x1; ++tx)
            if (solid(tx,ty,ctx)) return 1;
    return 0;
}
#endif
void pl_actor_init(pl_actor *a, uint16_t x, uint16_t y)
{
    a->x_fp=(int32_t)x*256L; a->y_fp=(int32_t)y*256L;
    a->vx=0; a->vy=0; a->grounded=0;
}
void pl_actor_step(pl_actor *a, pl_solid_fn solid, void *ctx)
{
    int16_t n;
    int8_t dx=a->vx, dy=a->vy;
#ifdef PL_EGG_PLAYABLE
    uint8_t was_grounded=a->grounded;
    int32_t px=(a->x_fp>>8)+dx,py=a->y_fp>>8;
    /* WalkInput already probed both side points at the current anchor. */
    a->grounded=0;
#else
    int32_t px=a->x_fp/256L, py=a->y_fp/256L;
    a->grounded=0;
    n=dx<0 ? -(int16_t)dx : dx;
    while (n--) {
        int32_t nx=px+(dx>0 ? 1 : -1);
        if(occupied(nx,py,solid,ctx)) {
            a->vx=0;
            break;
        }
        px=nx;
    }
#endif
    n=dy<0 ? -(int16_t)dy : dy;
    while (n--) {
        int32_t ny=py+(dy>0 ? 1 : -1);
#ifdef PL_EGG_PLAYABLE
        if (dy>0 ? pl_player_floor_support((uint16_t)px,(uint16_t)(py+PL_ACTOR_SIZE))
                 : (ny<0 ||
                    solid(((uint16_t)px+3U)>>3,(uint16_t)ny>>3,ctx) ||
                    solid(((uint16_t)px+13U)>>3,(uint16_t)ny>>3,ctx))) {
#else
        if (occupied(px,ny,solid,ctx)) {
#endif
            if (dy>0) a->grounded=1;
            a->vy=0; break;
        }
        py=ny;
    }
    /* An actor with zero vertical velocity remains grounded on contact. */
#ifdef PL_EGG_PLAYABLE
    if (dy>=0 && pl_player_floor_support((uint16_t)px,(uint16_t)(py+PL_ACTOR_SIZE)))
        a->grounded=1;
    /* Penguin_Air 11E9h rounds the screen-space foot Y on landing. */
    if(a->grounded && !was_grounded) {
        int32_t screen_foot=py+PL_ACTOR_SIZE-pl_player_scroll_px;
        if(screen_foot>=0)
            py=(screen_foot&~15L)+pl_player_scroll_px-PL_ACTOR_SIZE;
    }
    a->x_fp=px*256L+(uint8_t)a->x_fp;
    a->y_fp=py*256L+(uint8_t)a->y_fp;
#else
    if (dy>=0 && occupied(px,py+1,solid,ctx)) a->grounded=1;
    a->x_fp=px*256L+(a->x_fp%256L);
    a->y_fp=py*256L+(a->y_fp%256L);
#endif
}
#ifndef PL_NO_EGG_PUSH
static uint8_t intersect(int32_t x1,int32_t y1,int32_t x2,int32_t y2)
{
    return (x1<x2+PL_ACTOR_SIZE && x2<x1+PL_ACTOR_SIZE &&
            y1<y2+PL_ACTOR_SIZE && y2<y1+PL_ACTOR_SIZE);
}
uint8_t pl_actor_push_egg(pl_actor *player, pl_actor *egg,
                          int8_t direction, pl_solid_fn solid, void *ctx)
{
    int32_t px=player->x_fp/256L, py=player->y_fp/256L;
    int32_t ex=egg->x_fp/256L, ey=egg->y_fp/256L;
    if (direction!=1 && direction!=-1) return 0;
    if (!intersect(px+direction,py,ex,ey)) return 0;
    if (occupied(px+direction,py,solid,ctx)) return 0;
    if (occupied(ex+direction,ey,solid,ctx)) return 0;
    /* Atomic: commit only after both hitboxes have been tested. */
    egg->x_fp+=(int32_t)direction*256L;
    player->x_fp+=(int32_t)direction*256L;
    return 1;
}

#endif /* PL_NO_EGG_PUSH */
