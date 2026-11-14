#include "level01_stream.h"
#include "../../../src/backend/msx2/vdp.h"
#include <arch/z80.h>

#define TILE_COLUMNS 32
#define ROWS_PER_BAND 2
#define COMMANDS_PER_ROW 32

static const uint8_t *g_tilemap;
static uint8_t g_queue[PENGUINLAND_LEVEL01_MAX_QUEUE];
static uint8_t g_queue_head, g_queue_tail, g_queue_count;
static uint8_t g_active, g_active_band, g_row, g_column;
static uint8_t g_completed_band, g_completed_ready;
static uint8_t g_fault;
static uint8_t g_next_expected_band;
static uint8_t g_completed_bands;
static uint16_t g_command_count;

static uint8_t wait_ce(void)
{
    uint16_t timeout = 0xffff;
    while ((z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 1) && --timeout) {}
    return timeout != 0;
}

static uint8_t enqueue_band(uint8_t band)
{
    if (g_queue_count >= PENGUINLAND_LEVEL01_MAX_QUEUE ||
        band != g_next_expected_band ||
        band >= PENGUINLAND_LEVEL01_BAND_COUNT)
        return 0;

    g_queue[g_queue_tail] = band;
    g_queue_tail = (uint8_t)((g_queue_tail + 1) &
                             (PENGUINLAND_LEVEL01_MAX_QUEUE - 1));
    ++g_queue_count;
    ++g_next_expected_band;
    return 1;
}

static uint8_t start_next_band(void)
{
    if (g_active || !g_queue_count)
        return 0;

    g_active_band = g_queue[g_queue_head];
    g_queue_head = (uint8_t)((g_queue_head + 1) &
                             (PENGUINLAND_LEVEL01_MAX_QUEUE - 1));
    --g_queue_count;
    g_row = 0;
    g_column = 0;
    g_active = 1;
    return 1;
}

static uint8_t execute_tile(void)
{
    uint16_t map_index;
    uint16_t entry;
    uint16_t pattern;
    uint16_t sx, sy, dx, dy;

    map_index = (uint16_t)(((uint16_t)g_active_band * ROWS_PER_BAND +
                            g_row) * TILE_COLUMNS + g_column) * 2;
    entry = (uint16_t)g_tilemap[map_index] |
            ((uint16_t)g_tilemap[map_index + 1] << 8);
    pattern = entry & 0x0fff;
    if (pattern >= 90) {
        g_fault = 1;
        return 0;
    }

    sx = (pattern & 15) * 8;
    sy = 256 + (pattern >> 4) * 8;
    dx = (uint16_t)g_column * 8;
    dy = (uint16_t)(g_active_band & 15) * 16 +
         (uint16_t)g_row * 8;

    sms2msx_vdp_write_register(32, (uint8_t)sx);
    sms2msx_vdp_write_register(33, (uint8_t)(sx >> 8));
    sms2msx_vdp_write_register(34, (uint8_t)sy);
    sms2msx_vdp_write_register(35, (uint8_t)(sy >> 8));
    sms2msx_vdp_write_register(36, (uint8_t)dx);
    sms2msx_vdp_write_register(37, (uint8_t)(dx >> 8));
    sms2msx_vdp_write_register(38, (uint8_t)dy);
    sms2msx_vdp_write_register(39, (uint8_t)(dy >> 8));
    sms2msx_vdp_write_register(40, 8);
    sms2msx_vdp_write_register(41, 0);
    sms2msx_vdp_write_register(42, 8);
    sms2msx_vdp_write_register(43, 0);
    sms2msx_vdp_write_register(44, 0);
    sms2msx_vdp_write_register(45, 0);
    sms2msx_vdp_write_register(46, 0xd0);

    if (!wait_ce()) {
        g_fault = 2;
        return 0;
    }

    ++g_command_count;
    ++g_column;
    if (g_column == COMMANDS_PER_ROW) {
        g_column = 0;
        ++g_row;
    }
    if (g_row == ROWS_PER_BAND) {
        g_active = 0;
        g_completed_band = g_active_band;
        g_completed_ready = 1;
        ++g_completed_bands;
    }
    return 1;
}

void penguinland_level01_stream_init(const uint8_t *tilemap)
{
    uint8_t i;
    g_tilemap = tilemap;
    g_queue_head = g_queue_tail = g_queue_count = 0;
    for (i = 0; i < PENGUINLAND_LEVEL01_MAX_QUEUE; ++i)
        g_queue[i] = 0;
    g_active = 0;
    g_active_band = g_row = g_column = 0;
    g_completed_band = 0;
    g_completed_ready = 0;
    g_fault = 0;
    g_next_expected_band = 0;
    g_completed_bands = 0;
    g_command_count = 0;
}

uint8_t penguinland_level01_stream_request_preload(void)
{
    uint8_t band;
    if (!g_tilemap || g_next_expected_band != 0 || g_completed_bands != 0)
        return 0;
    for (band = 0; band < PENGUINLAND_LEVEL01_PRELOAD_BANDS; ++band) {
        if (!enqueue_band(band)) {
            g_fault = 3;
            return 0;
        }
    }
    return 1;
}

uint8_t penguinland_level01_stream_request_scroll_step(uint8_t step)
{
    uint8_t expected;
    if (step == 0 || step > 39 || g_fault || g_active || g_queue_count ||
        g_completed_bands != (uint8_t)(PENGUINLAND_LEVEL01_PRELOAD_BANDS +
                                       step - 1))
        return 0;
    expected = (uint8_t)(15 + step);
    return enqueue_band(expected);
}

uint8_t penguinland_level01_stream_pump(uint8_t max_commands)
{
    uint8_t executed = 0;
    if (g_fault || max_commands == 0)
        return 0;

    /* The frame scheduler may have selected S#0 for VBlank polling. */
    sms2msx_vdp_write_register(15, 2);
    while (executed < max_commands) {
        if (!g_active && !start_next_band())
            break;
        if (!execute_tile())
            break;
        ++executed;
    }
    return executed;
}

uint8_t penguinland_level01_stream_take_completed_band(uint8_t *band)
{
    if (!g_completed_ready)
        return 0;
    if (band)
        *band = g_completed_band;
    g_completed_ready = 0;
    return 1;
}

uint8_t penguinland_level01_stream_preload_complete(void)
{
    return g_completed_bands >= PENGUINLAND_LEVEL01_PRELOAD_BANDS;
}

uint8_t penguinland_level01_stream_busy(void)
{
    return g_active || g_queue_count;
}

uint8_t penguinland_level01_stream_all_complete(void)
{
    return g_completed_bands == PENGUINLAND_LEVEL01_BAND_COUNT &&
           !penguinland_level01_stream_busy();
}

uint8_t penguinland_level01_stream_fault(void)
{
    return g_fault;
}

uint16_t penguinland_level01_stream_command_count(void)
{
    return g_command_count;
}
