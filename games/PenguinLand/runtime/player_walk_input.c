#if defined(PL_MUTABLE_BANKED) && defined(PL_EGG_PLAYABLE)
#pragma bank 4
#elif defined(PL_MUTABLE_BANKED)
#pragma bank 6
#endif

#include "player_walk_input.h"
#include "actor_sim.h"

extern pl_actor penguin;
extern uint8_t player_facing_right;
extern uint8_t pl_player_side_blocked(uint16_t x,uint16_t y) PL_RUNTIME_ABI;

int16_t pl_player_vx_fp;
uint8_t pl_player_run_counter;
uint8_t pl_player_run_flag;
uint8_t pl_player_horizontal_previous;

void pl_walk_input_step(pl_walk_input_state *state,
                        uint8_t left, uint8_t right,
                        uint8_t previous_horizontal)
{
    uint8_t horizontal=(uint8_t)(left|right);

    /* Penguin_WalkInput 134Dh: running starts after 80 consecutive
     * services with a horizontal direction held on this and the prior
     * input sample. The counter saturates at 4Fh. */
    if (horizontal && previous_horizontal) {
        ++state->run_counter;
        if (state->run_counter==0x50U) {
            --state->run_counter;
            state->run_flag=1U;
        }
    } else {
        state->run_counter=0U;
        state->run_flag=0U;
    }

    /* The source tests left first when both bits are present. */
    if (left) {
        state->facing_right=0U;
        state->vx_fp-=0x10;
        if (state->vx_fp<(int16_t)-0x0100)
            state->vx_fp=(int16_t)-0x0100;
    } else if (right) {
        state->facing_right=1U;
        state->vx_fp+=0x10;
        if (state->vx_fp>(int16_t)0x0100)
            state->vx_fp=(int16_t)0x0100;
    } else if (state->vx_fp<0) {
        state->vx_fp+=0x10;
    } else if (state->vx_fp>0) {
        state->vx_fp-=0x10;
    }
}

void pl_player_walk_service(uint8_t left, uint8_t right)
{
    pl_walk_input_state walk;
    int32_t old_x,next_x;
    uint16_t x=(uint16_t)((uint32_t)penguin.x_fp>>8);
    uint16_t y=(uint16_t)((uint32_t)penguin.y_fp>>8);

    walk.vx_fp=pl_player_vx_fp;
    walk.run_counter=pl_player_run_counter;
    walk.run_flag=pl_player_run_flag;
    walk.facing_right=player_facing_right;
    pl_walk_input_step(&walk,left,right,pl_player_horizontal_previous);
    pl_player_horizontal_previous=(uint8_t)(left|right);
    pl_player_vx_fp=walk.vx_fp;
    pl_player_run_counter=walk.run_counter;
    pl_player_run_flag=walk.run_flag;
    player_facing_right=walk.facing_right;

    /* Object_ProbeSide precedes Object_MoveX. A blocked probe clears
     * Vx before either the integer or fractional position changes. */
    if (pl_player_vx_fp &&
        pl_player_side_blocked((uint16_t)(x+(pl_player_vx_fp<0 ? 2U : 14U)),y))
        pl_player_vx_fp=0;
    old_x=penguin.x_fp;
    next_x=old_x+pl_player_vx_fp;
    penguin.vx=(int8_t)((next_x>>8)-(old_x>>8));
    penguin.x_fp=(old_x&~255L)+(next_x&255L);
}
