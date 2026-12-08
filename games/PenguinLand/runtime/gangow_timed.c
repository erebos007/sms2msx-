#ifdef PL_MUTABLE_BANKED
#pragma bank 7
#endif
#include "gangow_timed.h"

static void advance_animation(pl_gangow_timed *actor)
{
    /* SMS 1B1Bh: increment the byte before each unsigned comparison. */
    if (++actor->animation_clock < actor->frame_period)
        return;
    actor->animation_clock = 0;
    if (++actor->animation_frame >= actor->frame_limit)
        actor->animation_frame = 0;
}

static void resume_walk(pl_gangow_timed *actor)
{
    /* SMS 27E5h / 278Eh: preserve direction and restore walking speed. */
    actor->state = 0;
    actor->vx_fp = actor->direction ? 0x80 : -0x80;
    actor->descriptor = actor->direction ? 0x2C7B : 0x2C73;
}

/* SMS 283Bh, common entry from the walking and timed paths. */
static void enter_wait(pl_gangow_timed *actor)
{
    actor->animation_frame = 0;
    actor->animation_clock = 0;
    actor->frame_limit = 2;
    actor->frame_period = 8;
    actor->descriptor = 0x2C83;
    actor->state = 2;
    actor->timer33 = 0x40;
}

pl_gangow_timed_result pl_gangow_step_timed(pl_gangow_timed *actor)
{
    switch (actor->state) {
    case 1: /* SMS 2827h */
        if (--actor->timer33 != 0)
            return PL_GANGOW_TIMED_WALK;
        resume_walk(actor);
        return PL_GANGOW_TIMED_DONE;
    case 2: /* SMS 285Ch */
        advance_animation(actor);
        if (--actor->timer33 != 0)
            return PL_GANGOW_TIMED_DONE;
        actor->timer33 = 0x20;
        resume_walk(actor);
        return PL_GANGOW_TIMED_DONE;
    case 4: /* SMS 2929h */
        if (--actor->animation_clock != 0)
            return PL_GANGOW_TIMED_DONE;
        actor->descriptor = 0x2C8B;
        actor->animation_frame = 0;
        actor->frame_limit = 4;
        actor->frame_period = 0x10;
        actor->timer35 = 0x60;
        actor->state = 5;
        return PL_GANGOW_TIMED_DONE;
    case 5: /* SMS 294Eh, then fall through to the setup at 283Bh on expiry. */
        advance_animation(actor);
        if (--actor->timer35 != 0)
            return PL_GANGOW_TIMED_DONE;
        enter_wait(actor);
        return PL_GANGOW_TIMED_DONE;
    }
    return PL_GANGOW_TIMED_DONE;
}

/* Object_TileAt 288Ch: modulo-256 coordinate addition and AND E0h. */
static uint8_t probe(pl_gangow_ground *actor, int8_t dx, int8_t dy,
                     pl_gangow_tile_fn tile, void *ctx)
{
    return (uint8_t)(tile((uint8_t)((actor->x_fp >> 8) + dx),
                          (uint8_t)(actor->screen_y + dy), ctx) & 0xE0U);
}

/* SMS 273Eh, also reached from 2827h in the same service. */
static void walk(pl_gangow_ground *actor, uint8_t egg_y,
                 pl_gangow_tile_fn tile, void *ctx)
{
    pl_gangow_timed *t = &actor->timed;
    int8_t front = t->direction ? 8 : -9;
    int8_t back = t->direction ? -12 : 12;
    uint8_t wait;

    /* 1B07h then 1B1Bh; cast the sum to preserve 16-bit wrapping. */
    actor->x_fp = (uint16_t)(actor->x_fp + (uint16_t)t->vx_fp);
    advance_animation(t);
    if (!probe(actor, front, -1, tile, ctx)) {
        if (probe(actor, front, 1, tile, ctx))
            return;
        if ((uint8_t)(egg_y - 1U) >= actor->screen_y)
            return;
    }
    /* 2766h/27BDh: short-circuit opposite upper before lower probe. */
    wait = probe(actor, back, -1, tile, ctx) != 0;
    if (!wait)
        wait = probe(actor, back, 1, tile, ctx) == 0;
    /* 277Eh/27D5h: full direction initializer, not just speed restore. */
    t->direction = (uint8_t)!t->direction;
    t->timer33 = 0;
    actor->cooldown58 = 0x10;
    resume_walk(t);
    if (wait)
        enter_wait(t);
}

/* 26FEh-273Dh, original unsigned CP ordering, not absolute distance. */
uint8_t pl_gangow_step_ground(pl_gangow_ground *actor,
    uint8_t player_x, uint8_t player_y, uint8_t egg_x, uint8_t egg_y,
    pl_gangow_tile_fn tile, void *ctx)
{
    pl_gangow_timed *t = &actor->timed;
    uint8_t x = (uint8_t)(actor->x_fp >> 8);
    uint8_t lower;
    if (t->state == 3U || t->state > 5U)
        return 0;
    if (t->state != 0U) {
        if (pl_gangow_step_timed(t) == PL_GANGOW_TIMED_WALK)
            walk(actor, egg_y, tile, ctx);
        return 1;
    }
    lower = (uint8_t)(x - 0x20U);
    if (player_y == actor->screen_y && !actor->cooldown58 &&
        lower < player_x && (uint8_t)(lower + 0x40U) >= player_x) {
        /* 27F6h: set pursuit direction; movement begins next service. */
        t->direction = (uint8_t)(player_x >= x);
        t->vx_fp = t->direction ? 0x100 : -0x100;
        t->descriptor = t->direction ? 0x2C7B : 0x2C73;
        t->state = 1;
        t->timer33 = 0x40;
        return 1;
    }
    if (t->timer33) {
        --t->timer33;
    } else {
        lower = (uint8_t)(x - 8U);
        if (lower < egg_x && (uint8_t)(lower + 0x10U) >= egg_x) {
            enter_wait(t);
            return 1;
        }
    }
    walk(actor, egg_y, tile, ctx);
    return 1;
}
