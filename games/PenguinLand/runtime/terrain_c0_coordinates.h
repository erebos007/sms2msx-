#ifndef PENGUINLAND_TERRAIN_C0_COORDINATES_H
#define PENGUINLAND_TERRAIN_C0_COORDINATES_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Original SMS ROM 0766h: the 32-row VRAM name table is addressed by a
 * SCROLLED 28-row ring (0xE0=224 pixels), not by a 32-row ring. The caller
 * must use the same C15Bh software-scroll epoch as the 0744h query;
 * displayed VDP R#9 may lag software scroll by one update.
 */
#define PL_SMS_NAME_BASE 0x3800U
#define PL_SMS_SCROLLED_ROWS 28U
#define PL_SMS_NAME_INVALID 0xffffU
/* Level01 WORLD is 32x110, 8x8 cells; scroll top row 0..86. */
typedef struct {
    uint8_t world_top_row;
    uint8_t physical_top_row; /* 0..27, from software C15Bh / 8 */
    uint8_t anchor_valid;
} pl_sms_world_anchor;
typedef struct {uint8_t x,y;} pl_c0_world_coord;
/* Byte-exact 0766h address arithmetic for valid 0744h inputs.
 * 0744h itself rejects Y>=C0h before invoking 0766h. */
uint16_t pl_sms_name_address_0766(uint8_t x_pixel, uint8_t y_pixel,
                                  uint8_t c15b_scroll) PL_RUNTIME_ABI;
/* Construct an epoch-consistent scrolling anchor from absolute WORLD scroll.
 * Reject mismatched C15B, including the original SMS 224-pixel wrap. */
uint8_t pl_sms_make_anchor(uint16_t absolute_scroll_px,uint8_t c15b_scroll,
                            pl_sms_world_anchor *out) PL_RUNTIME_ABI;
/* Input is the aligned top-left SMS name-word byte address from H05/H06.
 * Reject name rows outside 0766's reachable ring, incomplete 2x2 blocks,
 * and stale/missing scroll anchors instead of corrupting WORLD. */
uint8_t pl_c0_name_to_world(uint16_t sms_name_addr,
                            const pl_sms_world_anchor *anchor,
                            pl_c0_world_coord *out) PL_RUNTIME_ABI;
#endif
