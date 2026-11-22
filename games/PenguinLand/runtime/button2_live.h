#ifndef PL_BUTTON2_LIVE_H
#define PL_BUTTON2_LIVE_H
#include "button2_h24_world.h"
#include "terrain_mutation_world.h"
#include "pnt_frame_scheduler.h"
/* Minimal playable integration for real MSX joystick-B rising edges.
 * Player state02 is a PROVISIONAL contact-ready adapter from MSX actor;
 * it is NOT a port of SMS C400 state transitions. No egg state changes.
 * Supported visible H24 action: natural H23 class20 only. 40/80/A0
 * require further authentic response guards and are not started here.
 */
typedef struct {
 pl_b2_terrain_state b2;
 pl_terrain_world terrain;
 pl_pnt_frame_scheduler *scheduler;
 const uint8_t *art20;
 pl_h24_input queued;
 uint16_t queued_scroll_px;
 uint8_t a_last,b_last,pending;
 uint8_t edges,accepted,phases,dropped,unsupported;
 uint8_t last_action,last_status;
} pl_b2_live;
void pl_b2_live_init(pl_b2_live *ctx, uint8_t *classes,
    pl_world_collision *world,pl_pnt_dirty_queue *dirty,
    pl_pnt_frame_scheduler *scheduler,const uint8_t *art20) PL_RUNTIME_ABI;
/* Call once per game tick, even when PNT is busy. Snapshot on rising edge;
 * never lose a held/released press during a multi-frame VRAM transfer.
 * player_y is absolute WORLD pixel position, scroll_px the committed
 * camera epoch, facing_right from the current MSX actor direction.
 */
void pl_b2_live_step(pl_b2_live *ctx,uint8_t button1_down,
    uint8_t button2_down,uint8_t contact_ready,
    uint8_t player_x,uint16_t player_y,uint8_t facing_right,
    uint16_t scroll_px) PL_RUNTIME_ABI;
/* BIOS joystick1 B read and D800+40 telemetry happen in bank4. */
void pl_b2_live_step_bios(pl_b2_live *ctx,uint8_t button1_down,
    uint8_t contact_ready,uint8_t player_x,uint16_t player_y,
    uint8_t facing_right,uint16_t scroll_px) PL_RUNTIME_ABI;
void pl_b2_live_report(const pl_b2_live *ctx) PL_RUNTIME_ABI;
#endif