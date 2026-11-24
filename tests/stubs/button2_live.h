#ifndef PL_BUTTON2_LIVE_H
#define PL_BUTTON2_LIVE_H
#include <stdint.h>
#define PL_TERRAIN_APPLY_OK 1U
typedef struct {uint8_t x,y;} pl_natural20_probe;
typedef struct {pl_natural20_probe natural20;} pl_b2_state_stub;
typedef struct {const uint8_t *classes;} pl_terrain_stub;
typedef struct {pl_b2_state_stub b2;pl_terrain_stub terrain;uint8_t accepted,phases,b_last,last_action,last_status;} pl_b2_live;
#endif