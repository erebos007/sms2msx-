#include "level01_cpu_stream.h"
#include "../../../src/backend/msx2/vdp.h"
#include <arch/z80.h>

#define TILE_COLUMNS 32
#define PATTERN_COUNT 90
#define LEVEL_MAP_HEIGHT 880

static const uint8_t *g_tilemap;
static const uint8_t *g_patterns;
static uint16_t g_level_height;
static uint16_t g_max_scroll;
static uint16_t g_scroll_y;
static uint16_t g_frame_count;
static uint8_t g_overruns;
static uint8_t g_first_overrun_frame;
static uint8_t g_deadline_clear;
static uint8_t g_fault;
static uint8_t g_preloaded;
static uint8_t g_speed;

/* Keep the OTIR source buffer globally visible to the inline Z80 routine. */
uint8_t penguinland_level01_cpu_line_buffer[PENGUINLAND_LEVEL01_CPU_LINE_BYTES];

/*
 * OTIR emits one byte every 21 Z80 T-states (23 including MSX M1 wait).
 * SCREEN 5 consumes packed 4-bpp bytes at a minimum 15-T-state interval.
 * The VDP decodes the low eight port bits, so C=98h addresses port 0098h.
 */
static void otir_line(void) __naked
{
#asm
    ld      hl,_penguinland_level01_cpu_line_buffer
    ld      b,128
    ld      c,098h
    otir
    ret
#endasm
}

static void build_world_scanline(uint16_t world_y)
{
    uint16_t tile_row = (uint16_t)(world_y >> 3);
    uint16_t map_index = (uint16_t)(tile_row * 64U);
    uint8_t pixel_row = (uint8_t)(world_y & 7);
    uint8_t column;
    uint8_t out = 0;

    for (column = 0; column < TILE_COLUMNS; ++column) {
        uint16_t entry = (uint16_t)g_tilemap[map_index] |
                         ((uint16_t)g_tilemap[map_index + 1] << 8);
        uint16_t pattern = entry & 0x0fff;
        uint16_t pattern_offset;

        map_index += 2;
        if (pattern >= PATTERN_COUNT) {
            penguinland_level01_cpu_line_buffer[out++] = 0;
            penguinland_level01_cpu_line_buffer[out++] = 0;
            penguinland_level01_cpu_line_buffer[out++] = 0;
            penguinland_level01_cpu_line_buffer[out++] = 0;
            continue;
        }

        pattern_offset = (uint16_t)(pattern * 32U + pixel_row * 4U);
        penguinland_level01_cpu_line_buffer[out++] = g_patterns[pattern_offset];
        penguinland_level01_cpu_line_buffer[out++] = g_patterns[pattern_offset + 1];
        penguinland_level01_cpu_line_buffer[out++] = g_patterns[pattern_offset + 2];
        penguinland_level01_cpu_line_buffer[out++] = g_patterns[pattern_offset + 3];
    }
}

static void upload_world_scanline(uint16_t world_y)
{
    uint8_t ring_y = (uint8_t)world_y;
    build_world_scanline(world_y);
    sms2msx_vdp_set_vram_write_address(
        (uint32_t)ring_y * PENGUINLAND_LEVEL01_CPU_LINE_BYTES);
    otir_line();
}

/*
 * S#2.VR is a level flag covering VBlank and the vertical borders. Wait for
 * its falling edge and then its next rising edge to enter a fresh VBlank.
 */
static void wait_vblank(void)
{
    sms2msx_vdp_write_register(15, 2);
    while (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40) {}
    while (!(z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40)) {}
}

static void wait_active_display(void)
{
    sms2msx_vdp_write_register(15, 2);
    while (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40) {}
}

void penguinland_level01_cpu_stream_init(
    const uint8_t *tilemap,
    const uint8_t *patterns,
    uint16_t level_height)
{
    g_tilemap = tilemap;
    g_patterns = patterns;
    g_level_height = level_height;
    g_max_scroll = (level_height >= PENGUINLAND_LEVEL01_CPU_SCREEN_HEIGHT)
        ? (uint16_t)(level_height - PENGUINLAND_LEVEL01_CPU_SCREEN_HEIGHT) : 0;
    g_scroll_y = 0;
    g_frame_count = 0;
    g_overruns = 0;
    g_first_overrun_frame = 0xff;
    g_deadline_clear = 1;
    g_fault = 0;
    g_preloaded = 0;
    g_speed = 0;
}

uint8_t penguinland_level01_cpu_stream_preload(void)
{
    uint16_t line;

    if (!g_tilemap || !g_patterns ||
        g_level_height < PENGUINLAND_LEVEL01_CPU_RING_LINES ||
        g_level_height > LEVEL_MAP_HEIGHT || g_fault)
        return 0;

    sms2msx_vdp_blank();
    sms2msx_vdp_write_register(23, 0);
    for (line = 0; line < PENGUINLAND_LEVEL01_CPU_RING_LINES; ++line)
        upload_world_scanline(line);

    g_scroll_y = 0;
    g_frame_count = 0;
    g_preloaded = 1;
    sms2msx_vdp_unblank();
    return 1;
}

uint8_t penguinland_level01_cpu_stream_step(uint8_t speed)
{
    uint16_t next_scroll;
    uint16_t remaining;
    uint8_t upload_count;
    uint8_t i;
    uint16_t upload_start;

    if (!g_preloaded || g_fault || speed == 0 ||
        speed > PENGUINLAND_LEVEL01_CPU_MAX_SPEED ||
        (g_speed != 0 && speed != g_speed) ||
        g_scroll_y >= g_max_scroll)
        return 0;

    if (g_speed == 0)
        g_speed = speed;

    next_scroll = (uint16_t)(g_scroll_y + speed);
    if (next_scroll > g_max_scroll)
        next_scroll = g_max_scroll;

    wait_vblank();
    sms2msx_vdp_write_register(23, (uint8_t)next_scroll);

    /*
     * Prepare the rows that will enter the viewport on the following step.
     * Near the end of a level, cap this prefetch to the remaining scroll
     * distance so no scanline beyond the map is read.
     */
    remaining = (uint16_t)(g_max_scroll - next_scroll);
    upload_count = (remaining < speed) ? (uint8_t)remaining : speed;
    upload_start = (uint16_t)(next_scroll +
                              PENGUINLAND_LEVEL01_CPU_SCREEN_HEIGHT);

    if (upload_count && upload_start >= PENGUINLAND_LEVEL01_CPU_RING_LINES) {
        wait_active_display();
        for (i = 0; i < upload_count; ++i)
            upload_world_scanline((uint16_t)(upload_start + i));

        /* S#2.VR must remain low until the complete off-screen upload ends. */
        if (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40) {
            if (g_overruns != 0xff)
                ++g_overruns;
            if (g_first_overrun_frame == 0xff)
                g_first_overrun_frame = (uint8_t)g_frame_count;
            g_deadline_clear = 0;
            g_fault = 2;
            sms2msx_vdp_blank();
            return 0;
        }
    }

    g_scroll_y = next_scroll;
    if (g_frame_count != 0xffff)
        ++g_frame_count;
    return 1;
}

void penguinland_level01_cpu_stream_stop(void)
{
    sms2msx_vdp_blank();
}

uint16_t penguinland_level01_cpu_stream_scroll_y(void)
{
    return g_scroll_y;
}

uint16_t penguinland_level01_cpu_stream_frame_count(void)
{
    return g_frame_count;
}

uint8_t penguinland_level01_cpu_stream_overruns(void)
{
    return g_overruns;
}

uint8_t penguinland_level01_cpu_stream_first_overrun_frame(void)
{
    return g_first_overrun_frame;
}

uint8_t penguinland_level01_cpu_stream_deadline_clear(void)
{
    return g_deadline_clear;
}

uint8_t penguinland_level01_cpu_stream_fault(void)
{
    return g_fault;
}
