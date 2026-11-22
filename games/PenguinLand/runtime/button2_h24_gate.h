#ifndef PENGUINLAND_BUTTON2_H24_GATE_H
#define PENGUINLAND_BUTTON2_H24_GATE_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* H24 SMS source-level decision procedure (0EB2h..0F2Ah).
 * An attribute callback reads an SMS name high-byte at an SMS VRAM byte
 * address; it does NOT read an MSX tile ID. The caller must enforce a
 * coherent software-scroll epoch, and supply the exact 07FFh Y result.
 */
typedef uint8_t (*pl_h24_read_high)(uint16_t address, void *ctx);
typedef uint8_t (*pl_h24_screen_y_07ff)(uint16_t address,
                                          uint8_t c15b,void *ctx);
#define PL_H24_NONE 0U
#define PL_H24_A0 1U
#define PL_H24_CLASS20 2U
#define PL_H24_CLASS40 3U
#define PL_H24_CLASS80 4U
#define PL_H24_RET60 5U

typedef struct {
 uint8_t actor_state;   /* MUST be authentic player state 02h */
 uint8_t button1_edge, button2_edge;
 uint8_t player_x, player_y; /* integer SMS pixel coordinates */
 uint8_t field21;      /* actor IY+21h, 0=left, nonzero=right */
 uint8_t scroll_c15b;  /* SMS software scroll, 0..223 */
 uint8_t c19c;         /* original E0h overhead exemption flag */
} pl_h24_input;
typedef struct {
 uint8_t action,source_class;
 uint16_t name_word_address; /* low byte of 2-byte SMS name entry */
 uint16_t first_high,neighbor_high,overhead_high;
} pl_h24_result;
/* Original SMS 07FFh high-attribute-address to screen-Y helper. */
uint8_t pl_h24_screen_y_07ff_exact(uint16_t high_addr,uint8_t c15b_scroll) PL_RUNTIME_ABI;
/* Returns one of PL_H24_*; any failure produces NONE and does not
 * invoke a mutation. H19/H23 action/lifetime gates are caller-owned. */
uint8_t pl_h24_button2_gate(const pl_h24_input *in,
    pl_h24_read_high read_high,pl_h24_screen_y_07ff screen_y,
    void *ctx,pl_h24_result *out) PL_RUNTIME_ABI;
#endif