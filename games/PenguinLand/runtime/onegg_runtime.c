#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "onegg_runtime.h"
#include "onegg.h"
#include "actor_sim.h"
#include "egg_preview.h"
extern pl_actor penguin;
extern uint16_t pl_player_scroll_px;
extern int16_t pl_player_vx_fp, pl_player_vy_fp;
extern uint8_t pl_onegg_tile_class(uint8_t x,uint8_t screen_y);
uint8_t pl_player_on_egg;
uint8_t pl_onegg_stun,pl_onegg_jump_modifier;
uint8_t pl_onegg_contact,pl_onegg_contact_id;
static uint8_t probe(uint8_t x,uint8_t y,void *ctx) {
    (void)ctx; return pl_onegg_tile_class(x,y);
}
static uint16_t player_screen_y_fp(void)
{
    return (uint16_t)(penguin.y_fp+0x1000L-(int32_t)pl_player_scroll_px*256L);
}

int16_t pl_player_start_jump_velocity(void)
{
    uint8_t x=(uint8_t)((uint16_t)(penguin.x_fp+0x800L)>>8);
    uint8_t screen_y=(uint8_t)(player_screen_y_fp()>>8);
    /* 0E66: foot anchor minus 40, using the original byte wrap. */
    uint8_t terrain=pl_onegg_tile_class(x,(uint8_t)(screen_y-40U));

    return (int16_t)pl_onegg_jump_velocity(terrain,pl_onegg_jump_modifier);
}

static void load_player(pl_onegg *p) {
    p->x=(uint16_t)(penguin.x_fp+0x800L);
    p->y=player_screen_y_fp();
    p->vx=(uint16_t)pl_player_vx_fp; p->vy=(uint16_t)pl_player_vy_fp;
    p->state=pl_player_on_egg?5:3; p->stun=pl_onegg_stun; p->gravity=0x20;
    /* Penguin_Init: live SMS hitbox is constant in this rolling-egg slice. */
    p->yoff=0xf2; p->height=14; p->xoff=0xf9; p->width=14; p->id=0;
}
static void load_egg(pl_onegg_box *e) {
    e->x=pl_preview_egg_x;
    e->y=(uint8_t)(pl_preview_egg_world_y-pl_player_scroll_px);
    /* Egg_Init: +17 F2, +18 0E, +19 F9, +20 0E.
       Egg_SetHitbox 1820 modifies Vx, not these four fields. */
    e->yoff=0xf2; e->height=14; e->xoff=0xf9; e->width=14;
    e->contact=pl_onegg_contact; e->contact_id=pl_onegg_contact_id;
}
static void store_player(const pl_onegg *p) {
    penguin.x_fp=(int32_t)p->x-0x800L;
    penguin.y_fp=(int32_t)p->y-0x1000L+(int32_t)pl_player_scroll_px*256L;
    pl_player_vx_fp=(int16_t)p->vx; pl_player_vy_fp=(int16_t)p->vy;
    penguin.vx=(int8_t)(p->vx>>8); penguin.vy=(int8_t)(p->vy>>8);
    penguin.grounded=0; pl_player_on_egg=(p->state==5);
    pl_onegg_stun=p->stun;
}
uint8_t pl_onegg_runtime_enter(int32_t old_x) {
    pl_onegg p; pl_onegg_box e; uint16_t ev; uint8_t result;
    if(penguin.grounded || pl_player_vy_fp<0 || pl_preview_egg_state!=0x12U) return 0;
    load_player(&p); load_egg(&e);
    /* Current WalkInput service precomputes X fraction. Original 10B4
       checks contact before Object_MoveX; use the pre-service X. */
    p.x=(uint16_t)(old_x+0x800L); ev=(uint16_t)pl_egg_vx_fp;
    result=pl_onegg_enter(&p,&e,&ev,probe,0);
    pl_onegg_contact=e.contact; pl_onegg_contact_id=e.contact_id;
    if(result) {
        store_player(&p); pl_egg_vx_fp=(int16_t)ev;
        if(result==2) pl_preview_round_lost=1;
    }
    return result;
}
uint8_t pl_onegg_runtime_service(uint8_t trig,uint8_t previous) {
    pl_onegg p; pl_onegg_box e;
    if(!pl_player_on_egg) return 0;
    load_player(&p); load_egg(&e);
    if(pl_onegg_step(&p,&e,(uint8_t)(trig&&!previous),(uint8_t)(!trig&&previous),probe,0)) {
        /* 0E66: normal (non-run) StartJump subset, animation/audio not ported. */
        p.state=3;
        p.vy=(uint16_t)pl_player_start_jump_velocity();
    }
    pl_onegg_contact=e.contact; pl_onegg_contact_id=e.contact_id;
    store_player(&p); return 1;
}
