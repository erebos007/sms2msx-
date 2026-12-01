#ifndef PL_ONEGG_H
#define PL_ONEGG_H
#include <stdint.h>
typedef struct { uint16_t x,y,vx,vy; uint8_t state,stun,gravity,yoff,height,xoff,width,id; } pl_onegg;
/* SMS screen-space anchor and live egg hitbox (not a WORLD coordinate). */
typedef struct { uint8_t x,y,yoff,height,xoff,width,contact,contact_id; } pl_onegg_box;
typedef uint8_t (*pl_onegg_probe)(uint8_t x,uint8_t y,void *ctx);
/* 10B4: called only after Air's nonnegative Vy branch. 0=no contact,
 * 1=enter state 5, 2=request GameState=80h. */
uint8_t pl_onegg_enter(pl_onegg *p,pl_onegg_box *egg,uint16_t *egg_vx,pl_onegg_probe tile,void *ctx);
/* State 5 only: return 1 to dispatch StartJump (caller owns side effects). */
uint8_t pl_onegg_step(pl_onegg *p,pl_onegg_box *egg,uint8_t pressed,uint8_t released,pl_onegg_probe tile,void *ctx);
uint16_t pl_onegg_jump_velocity(uint8_t terrain,uint8_t modifier);
#endif
