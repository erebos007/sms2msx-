#ifndef PENGUINLAND_LEVEL01_STREAM_GROUPED_H
#define PENGUINLAND_LEVEL01_STREAM_GROUPED_H

#include <stdint.h>

#define PENGUINLAND_LEVEL01_GROUPED_BAND_COUNT 55
#define PENGUINLAND_LEVEL01_GROUPED_PRELOAD_BANDS 16
#define PENGUINLAND_LEVEL01_GROUPED_MAX_QUEUE 16

/* Initialise the Level 1 streaming scheduler with the compact 32x110 tilemap. */
void penguinland_level01_grouped_stream_init(const uint8_t *tilemap);

/* Queue the mandatory initial world bands 0..15. Returns 1 on acceptance. */
uint8_t penguinland_level01_grouped_stream_request_preload(void);

/*
 * Queue the band needed at a 16-pixel scroll step (1..39).
 * Step n loads world band 15+n into physical ring slot (15+n)&15.
 * Requests may queue behind the active band, in strict world-band order.
 */
uint8_t penguinland_level01_grouped_stream_request_scroll_step(uint8_t step);

/* Execute at most max_commands HMMM copies. Call once per frame. */
uint8_t penguinland_level01_grouped_stream_pump(uint8_t max_commands);

/* Consume the one-band completion event, if any. */
uint8_t penguinland_level01_grouped_stream_take_completed_band(uint8_t *band);

uint8_t penguinland_level01_grouped_stream_preload_complete(void);
uint8_t penguinland_level01_grouped_stream_busy(void);
uint8_t penguinland_level01_grouped_stream_all_complete(void);
uint8_t penguinland_level01_grouped_stream_fault(void);
uint16_t penguinland_level01_grouped_stream_command_count(void);

uint8_t penguinland_level01_grouped_stream_active_or_next_band(void);
uint8_t penguinland_level01_grouped_stream_next_after_active(void);

#endif
