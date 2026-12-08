#ifndef PL_MOVING_BLOCKS_H
#define PL_MOVING_BLOCKS_H

#include "button2_live.h"
#include "egg_state12_step.h"
#include "gangow_actor.h"

#define PL_BLOCK_SLOTS 3U
#define PL_BLOCK_SLIDE_START 0x21U
#define PL_BLOCK_SLIDE 0x22U
#define PL_BLOCK_FALL_START 0x23U
#define PL_BLOCK_SHAKE 0x24U
#define PL_BLOCK_FALL 0x25U

typedef struct {
    uint16_t y,vy;
    uint8_t x,fraction,state,timer,cell_x,cell_y;
    int8_t direction;
} pl_moving_block;

extern pl_moving_block pl_moving_blocks[PL_BLOCK_SLOTS];

/* Bank 7 owns the shared pool for Penguin_Air and Penguin_Dig. */
void pl_blocks_reset(void);
uint8_t pl_blocks_begin(uint8_t x,uint8_t y,uint8_t state,int8_t direction);
void pl_blocks_service(pl_b2_live *ctx,uint8_t grounded,
    uint8_t player_x,uint16_t player_y,uint16_t scroll) PL_RUNTIME_ABI;
uint8_t pl_blocks_touch_gangow(const pl_gangow_actor *bear,uint16_t scroll);
void pl_blocks_egg_support(pl_egg12_actor_slot slots[PL_BLOCK_SLOTS],
    uint8_t x,uint16_t y,uint16_t scroll) PL_RUNTIME_ABI;

#endif
