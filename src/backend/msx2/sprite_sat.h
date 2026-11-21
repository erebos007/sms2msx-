#ifndef SMS2MSX_MSX2_SPRITE_SAT_H
#define SMS2MSX_MSX2_SPRITE_SAT_H
#include <stdint.h>

/* V9938 Sprite Mode 2: a raw SAT Y of D8h terminates the entire list.
 * This helper is for one full-screen R#23 scrolling plane, NO R#19 HUD split.
 * The caller decides whether to clip or approximate an unrepresentable Y.
 */
#define SMS2MSX_SAT_Y_TERMINATOR 0xD8u

/* Encode absolute world top-left Y. R#23 applies to the sprite plane itself;
 * DO NOT subtract the camera or add R#23 again here.
 * Return 1 for an exact representation; return 0 for the forbidden raw D8h.
 * On failure, *raw_y is unchanged. Caller MUST NOT write D8h as an actor Y.
 */
uint8_t sms2msx_sat_fullscreen_world_y(uint16_t world_y, uint8_t *raw_y);
#endif
