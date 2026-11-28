#ifndef PENGUINLAND_ACTOR_SIM_H
#define PENGUINLAND_ACTOR_SIM_H
#include <stdint.h>
#if defined(PL_MUTABLE_BANKED) && defined(PL_EGG_PLAYABLE)
#define PL_ACTOR_ABI __banked
#else
#define PL_ACTOR_ABI
#endif
/* Provisional renderer-independent actor primitives, not yet SMS physics. */
#define PL_ACTOR_SIZE 16
/* The caller must report out-of-world cells as solid. */
typedef uint8_t (*pl_solid_fn)(uint16_t tile_x, uint16_t tile_y, void *ctx);
typedef struct {
    int32_t x_fp; /* top-left, 8.8 */
    int32_t y_fp;
    int8_t vx;    /* integer pixels/frame, provisional */
    int8_t vy;
    uint8_t grounded;
} pl_actor;
void pl_actor_init(pl_actor *a, uint16_t x, uint16_t y) PL_ACTOR_ABI;
void pl_actor_step(pl_actor *a, pl_solid_fn solid, void *ctx) PL_ACTOR_ABI;
/* Returns 1 on atomic player+egg translation of one pixel. */
uint8_t pl_actor_push_egg(pl_actor *player, pl_actor *egg,
                          int8_t direction, pl_solid_fn solid, void *ctx) PL_ACTOR_ABI;
#endif
