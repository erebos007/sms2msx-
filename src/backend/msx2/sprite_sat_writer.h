#ifndef SMS2MSX_SPRITE_SAT_WRITER_H
#define SMS2MSX_SPRITE_SAT_WRITER_H
#include <stdint.h>

/* V9938 Sprite Mode 2 in 192-line SCREEN 4 (16x16, no magnification). */
#define SMS2MSX_SAT_MAX_SPRITES 32u
#define SMS2MSX_SAT_MAX_PER_LINE 8u
#define SMS2MSX_SAT_VISIBLE_LINES 192u
#define SMS2MSX_SAT_SPRITE_HEIGHT 16u
#define SMS2MSX_SAT_BYTES (4u * SMS2MSX_SAT_MAX_SPRITES)

/* One physical sprite; compound game actors are expanded upstream.
 * The fourth SAT byte is reserved in Sprite Mode 2: per-line colors live
 * in a SEPARATE sprite color table (16 bytes per sprite, same slot index).
 */
typedef struct {
    uint16_t world_y;
    uint8_t screen_x;
    uint8_t pattern;
    uint8_t attribute;
    uint8_t enabled;
} sms2msx_sat_actor;

typedef struct {
    uint8_t written;
    uint16_t clipped;
    uint16_t forbidden_y;
    uint16_t full_sat;
    uint16_t saturated_line;
} sms2msx_sat_pack_result;

/* Packs 128-byte RAM shadow only; NEVER performs VRAM I/O.
 * Input order defines sprite hardware priority. Drop whole sprites if their
 * 16-line raster would exceed the 8-per-line budget (conservative policy).
 * Only admit actors whose TOP is within 0..191; reject partially visible
 * actors above screen top, pending a separate explicit clipping policy.
 * Pixel camera must agree with R#23 modulo 256. The VDP scrolls sprites.
 * A D8h terminator is written at the first unused slot, if any.
 * Optional slot_to_actor contains the original input index for each written
 * SAT slot; use this correspondence to pack the separate Sprite Mode 2
 * 16-byte-per-sprite color table in exactly the same priority order.
 * Returns counters for all dropped enabled sprites.
 */
void sms2msx_sat_pack_fullscreen(
    const sms2msx_sat_actor *actors, uint16_t actor_count,
    uint16_t world_scroll, uint8_t sat[SMS2MSX_SAT_BYTES],
    uint16_t slot_to_actor[SMS2MSX_SAT_MAX_SPRITES],
    sms2msx_sat_pack_result *result);
#endif
