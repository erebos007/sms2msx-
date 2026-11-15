#ifndef PENGUINLAND_LEVEL01_CPU_STREAM_H
#define PENGUINLAND_LEVEL01_CPU_STREAM_H

#include <stdint.h>

#define PENGUINLAND_LEVEL01_CPU_SCREEN_HEIGHT 212
#define PENGUINLAND_LEVEL01_CPU_RING_LINES 256
#define PENGUINLAND_LEVEL01_CPU_LINE_BYTES 128
#define PENGUINLAND_LEVEL01_CPU_MAX_SPEED 4

/*
 * Initialize the SCREEN 5 scanline streamer with the compact 32-column
 * tilemap and packed 90-pattern atlas. level_height is expressed in pixels.
 */
void penguinland_level01_cpu_stream_init(
    const uint8_t *tilemap,
    const uint8_t *patterns,
    uint16_t level_height);

/*
 * Blank the display, prefill all 256 rows of the page-0 ring, reset R#23,
 * and unblank. Call after SCREEN 5 and the page-1 atlas have been configured.
 */
uint8_t penguinland_level01_cpu_stream_preload(void);

/*
 * Advance the vertical scroll by speed pixels (1..4, measured cases 2 and 4).
 * The function synchronizes to VBlank, updates R#23, then prepares newly
 * exposed off-screen ring rows during active display using OTIR.
 * The speed is latched on the first step and must remain constant until
 * reinitialization. Returns 1 on success; 0 indicates an invalid request,
 * cadence change or latched fault.
 */
uint8_t penguinland_level01_cpu_stream_step(uint8_t speed);

void penguinland_level01_cpu_stream_stop(void);
uint16_t penguinland_level01_cpu_stream_scroll_y(void);
uint16_t penguinland_level01_cpu_stream_frame_count(void);
uint8_t penguinland_level01_cpu_stream_overruns(void);
uint8_t penguinland_level01_cpu_stream_first_overrun_frame(void);
uint8_t penguinland_level01_cpu_stream_deadline_clear(void);
uint8_t penguinland_level01_cpu_stream_fault(void);

#endif
