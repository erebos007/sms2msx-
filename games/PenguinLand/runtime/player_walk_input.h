#ifndef PENGUINLAND_PLAYER_WALK_INPUT_H
#define PENGUINLAND_PLAYER_WALK_INPUT_H

#include <stdint.h>
#include "runtime_bank_policy.h"

typedef struct {
    int16_t vx_fp;
    uint8_t run_counter;
    uint8_t run_flag;
    uint8_t facing_right;
} pl_walk_input_state;

void pl_walk_input_step(pl_walk_input_state *state,
                        uint8_t left, uint8_t right,
                        uint8_t previous_horizontal);
void pl_player_walk_service(uint8_t left, uint8_t right) PL_RUNTIME_ABI;

extern int16_t pl_player_vx_fp;
extern uint8_t pl_player_run_counter;
extern uint8_t pl_player_run_flag;
extern uint8_t pl_player_horizontal_previous;

#endif
