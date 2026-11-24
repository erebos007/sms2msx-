#ifndef PL_H32_ROCK40_H
#define PL_H32_ROCK40_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* H32, original SMS witness frames 5003..5039. The source-verified path
 * is physical push (Button1+LEFT), NOT H19's Button2 class40 path.
 * Actor contacts/eligibility, fall law and scoring delay are not guessed. */
#define PL_H32_ROCK_INACTIVE 0U
#define PL_H32_ROCK_PUSH 0x22U
#define PL_H32_ROCK_FALL 0x25U
#define PL_H32_OK 1U
#define PL_H32_REJECT 0U
typedef struct {
 uint8_t state;
 uint8_t macro_x,macro_y;  /* WORLD cell origin; 2x2, aligned */
 uint8_t x;                /* original actor's integer anchor */
 uint32_t y_fp;            /* WORLD 8.8 actor anchor; MSX extension */
 uint16_t fall_vy;         /* positive 8.8 velocity for the H32 replay */
 uint8_t removed_terrain;
 uint8_t gangow_hit;
} pl_h32_rock;
/* Caller MUST provide independently proved SMS player/rock push guard.
 * This does not infer approval from class40 or generic solidity. */
uint8_t pl_h32_begin(pl_h32_rock *r,const uint8_t *classes,
 uint8_t macro_x,uint8_t macro_y,uint8_t guard_verified) PL_RUNTIME_ABI;
/* Caller invokes an existing WORLD/PNT 2x2 mutation transaction and returns
 * success only once the logical WORLD/PNT edits are queued; physical VRAM
 * may update across VBlanks. No direct VDP writes or H19 restoration. */
typedef uint8_t (*pl_h32_clear_callback)(uint8_t x,uint8_t y,void *context);
uint8_t pl_h32_remove_terrain(pl_h32_rock *r,
 pl_h32_clear_callback commit,void *context) PL_RUNTIME_ABI;
/* One verified actor service. Rightward/other pushes not generalized.
 * Target coordinate comes from the original source transition guard;
 * H32 observed target x=136, not a universal x-coordinate. */
uint8_t pl_h32_push_left(pl_h32_rock *r,uint8_t target_x) PL_RUNTIME_ABI;
/* 25h fall trajectory MUST be supplied by source-verified integrator.
 * Caller owns actor/Gangow contact and score; do not guess them here. */
uint8_t pl_h32_set_fall_y(pl_h32_rock *r,uint32_t new_y_fp) PL_RUNTIME_ABI;
/* Positive, empty-terrain H32 replay only. Caller provides SCREEN origin.
 * Returns OK when the post-integration SCREEN cull clears the actor. */
uint8_t pl_h32_step_demo_fall(pl_h32_rock *r,uint16_t screen_top_px) PL_RUNTIME_ABI;
uint8_t pl_h32_mark_gangow_hit(pl_h32_rock *r,uint8_t contact_verified) PL_RUNTIME_ABI;
#endif