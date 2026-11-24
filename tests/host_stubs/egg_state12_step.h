#ifndef EGG_STATE12_STEP_H
#define EGG_STATE12_STEP_H
#include <stdint.h>
#define PL_EGG12_STEP_UNRESOLVED 3U
#define PL_EGG12_PREFILTER_TERRAIN 1U
#define PL_EGG12_INVALID 255U
#define PL_EGG12_UNKNOWN 254U
typedef struct {uint8_t state;uint16_t x_fp;uint8_t screen_y;uint16_t c28c;} pl_egg12_actor_state;
typedef struct {uint8_t state,rectangle_known,field33,point_inside;uint16_t vx_fp;} pl_egg12_c580;
typedef struct {uint8_t active,overlap_known,overlaps;} pl_egg12_actor_slot;
typedef struct {uint8_t left_class,right_class,route;} pl_egg12_decision;
typedef struct {uint8_t prefilter;pl_egg12_decision terrain;uint8_t result;} pl_egg12_step_evidence;
typedef struct {const uint8_t *classes;uint16_t scroll_px;uint8_t c19c,saw_e0,invalid_read;} pl_egg12_world;
uint8_t pl_egg12_step_h28(pl_egg12_actor_state *,const pl_egg12_c580 *,pl_egg12_world *,const pl_egg12_actor_slot *,uint8_t,pl_egg12_step_evidence *);
#endif