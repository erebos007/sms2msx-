#include <stdint.h>
#include <arch/z80.h>
#include "penguinland_level01_assets.h"
#include "../../src/backend/msx2/vdp.h"

#define RESULT ((volatile uint8_t *)0xE000)
#define SCREEN_HEIGHT 212
#define SCREEN_WIDTH_BYTES 128
#define RING_LINES 256
#define END_SCROLL_Y 668
#define SCENARIO_COUNT 2
#define RECORD_SIZE 12
#define RESULT_SIZE (4 + SCENARIO_COUNT * RECORD_SIZE)
#define INVALID 0xff

/* Integer scroll speeds: original target 2 px/frame, then a 4 px/frame stress case. */
static const uint8_t speed_px[SCENARIO_COUNT] = {2, 4};
uint8_t penguin_line_buffer[SCREEN_WIDTH_BYTES];
static uint16_t errors;
static uint16_t first_bad_world;
static uint16_t first_bad_byte;
static uint8_t first_bad_frame;
static uint8_t vblank_overruns;
static uint16_t frame_count;

/*
 * OTIR emits one byte every 21 Z80 T-states (23 including MSX M1 wait).
 * V9938 SCREEN 5 requires >=15 T-states between CPU VRAM requests.
 * The low I/O address byte remains #98; the VDP decodes the low 8 port bits.
 */
void penguin_otir_line(void) __naked
{
#asm
    ld      hl,_penguin_line_buffer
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

    for (column = 0; column < 32; ++column) {
        uint16_t entry = (uint16_t)penguin_tilemap[map_index] |
                         ((uint16_t)penguin_tilemap[map_index + 1] << 8);
        uint16_t pattern = entry & 0x0fff;
        uint16_t pattern_offset;

        map_index += 2;
        if (pattern >= 90) {
            penguin_line_buffer[out++] = 0;
            penguin_line_buffer[out++] = 0;
            penguin_line_buffer[out++] = 0;
            penguin_line_buffer[out++] = 0;
            continue;
        }

        pattern_offset = (uint16_t)(pattern * 32U + pixel_row * 4U);
        penguin_line_buffer[out++] = penguin_patterns[pattern_offset];
        penguin_line_buffer[out++] = penguin_patterns[pattern_offset + 1];
        penguin_line_buffer[out++] = penguin_patterns[pattern_offset + 2];
        penguin_line_buffer[out++] = penguin_patterns[pattern_offset + 3];
    }
}

/* One 256-pixel SCREEN 5 scanline = 128 packed 4-bpp bytes. */
static void upload_world_scanline(uint16_t world_y)
{
    uint8_t ring_y = (uint8_t)world_y;
    build_world_scanline(world_y);
    sms2msx_vdp_set_vram_write_address((uint32_t)ring_y * SCREEN_WIDTH_BYTES);
    penguin_otir_line();
}

static void wait_vblank(void)
{
    uint8_t status;

    /*
     * First leave any current VBlank/border interval, then wait for the next
     * S#0.F edge. This prevents a latched F flag from being mistaken for a
     * fresh frame boundary.
     */
    sms2msx_vdp_write_register(15, 2);
    while (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40) {}
    sms2msx_vdp_write_register(15, 0);
    do {
        status = z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    } while (!(status & 0x80));
}

static void wait_active_display(void)
{
    sms2msx_vdp_write_register(15, 2);
    while (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x40) {}
}

static void verify_final_ring(void)
{
    uint16_t base_world = (uint16_t)(END_SCROLL_Y + SCREEN_HEIGHT - RING_LINES);
    uint16_t slot;

    errors = 0;
    first_bad_world = 0xffff;
    first_bad_byte = 0xffff;

    for (slot = 0; slot < RING_LINES; ++slot) {
        uint8_t world_delta = (uint8_t)(slot - (uint8_t)base_world);
        uint16_t world_y = (uint16_t)(base_world + world_delta);
        uint8_t i;

        build_world_scanline(world_y);
        sms2msx_vdp_set_vram_read_address((uint32_t)slot * SCREEN_WIDTH_BYTES);
        for (i = 0; i < SCREEN_WIDTH_BYTES; ++i) {
            uint8_t got = sms2msx_vdp_read_vram_byte();
            if (got != penguin_line_buffer[i]) {
                if (first_bad_world == 0xffff) {
                    first_bad_world = world_y;
                    first_bad_byte = i;
                }
                if (errors != 0xffff)
                    ++errors;
            }
        }
    }
}

static void run_scenario(uint8_t scenario)
{
    uint8_t speed = speed_px[scenario];
    uint8_t first_overrun = INVALID;
    uint8_t deadline_clear = 1;
    uint16_t scroll_y = 0;
    uint16_t frame = 0;
    uint16_t line;
    uint8_t i;
    uint8_t completed = 1;

    vblank_overruns = 0;
    frame_count = 0;
    errors = 0;
    first_bad_world = 0xffff;
    first_bad_byte = 0xffff;

    sms2msx_vdp_blank();
    sms2msx_vdp_write_register(23, 0);

    /* Preload the complete 256-line hardware ring while the display is blank. */
    for (line = 0; line < RING_LINES; ++line)
        upload_world_scanline(line);

    sms2msx_vdp_unblank();

    while (scroll_y < END_SCROLL_Y) {
        uint16_t next_scroll;
        uint16_t upload_start;

        /* Scroll position changes only at the VBlank boundary. */
        wait_vblank();
        next_scroll = (uint16_t)(scroll_y + speed);
        if (next_scroll > END_SCROLL_Y)
            next_scroll = END_SCROLL_Y;
        scroll_y = next_scroll;
        sms2msx_vdp_write_register(23, (uint8_t)scroll_y);
        ++frame;

        /*
         * The 256-line ring has 44 lines below the 212-line viewport.
         * Refill only rows that are not currently visible. Prepare them
         * during active display; they become visible only after the next R#23
         * update. This removes line synthesis and VRAM transfer from VBlank.
         */
        if (scroll_y < END_SCROLL_Y) {
            upload_start = (uint16_t)(scroll_y + SCREEN_HEIGHT);
            if (upload_start >= RING_LINES) {
                /* Start the off-screen transfer after active display begins. */
                wait_active_display();
                for (i = 0; i < speed; ++i)
                    upload_world_scanline((uint16_t)(upload_start + i));

                /*
                 * S#0.F is cleared by reading it. If it is already set here,
                 * the upload crossed the next frame boundary.
                 */
                if (sms2msx_vdp_read_status(0) & 0x80) {
                    if (vblank_overruns != 0xff)
                        ++vblank_overruns;
                    if (first_overrun == INVALID)
                        first_overrun = (uint8_t)(frame - 1);
                    deadline_clear = 0;
                    completed = 0;
                    sms2msx_vdp_blank();
                    break;
                }
            }
        }
    }

    if (completed) {
        sms2msx_vdp_blank();
        verify_final_ring();
    }

    frame_count = frame;
    {
        volatile uint8_t *record = RESULT + 4 + scenario * RECORD_SIZE;
        uint8_t pass = (completed && vblank_overruns == 0 && errors == 0 &&
                        deadline_clear && scroll_y == END_SCROLL_Y) ? 1 : 0;
        record[0] = speed;
        record[1] = pass;
        record[2] = vblank_overruns;
        record[3] = deadline_clear;
        record[4] = (uint8_t)frame_count;
        record[5] = (uint8_t)(frame_count >> 8);
        record[6] = (uint8_t)errors;
        record[7] = (uint8_t)(errors >> 8);
        record[8] = first_overrun;
        record[9] = (uint8_t)first_bad_world;
        record[10] = (uint8_t)(first_bad_world >> 8);
        record[11] = (uint8_t)first_bad_byte;
    }
}

void runtime_main(void)
{
    uint8_t i;
    uint8_t target_pass;

    for (i = 0; i < RESULT_SIZE; ++i)
        RESULT[i] = 0;
    RESULT[0] = 0xa5;
    RESULT[2] = SCENARIO_COUNT;
    RESULT[3] = SCREEN_WIDTH_BYTES;

    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();
    for (i = 0; i < SCENARIO_COUNT; ++i)
        run_scenario(i);

    target_pass = RESULT[5] && RESULT[6] == 0 && RESULT[7] == 1 &&
                  RESULT[8] == 0x4e && RESULT[9] == 0x01 &&
                  RESULT[10] == 0 && RESULT[11] == 0;
    RESULT[1] = target_pass ? 0x5a : 0xe3;

    for (;;) {}
}

void main(void) __naked {
#asm
    di
    ; Decode page-3's BIOS-selected slot ID (primary + optional secondary).
    call    0138h
    and     0C0h
    rrca
    rrca
    rrca
    rrca
    rrca
    rrca
    ld      c,a
    ld      hl,0FCC1h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    bit     7,a
    jr      z,cpu_scroll_page3_unexpanded
    ld      hl,0FCC5h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    rrca
    rrca
    rrca
    rrca
    and     0Ch
    or      080h
    or      c
    jr      cpu_scroll_page3_slot_ready
cpu_scroll_page3_unexpanded:
    ld      a,c
cpu_scroll_page3_slot_ready:
    ld      (0E030h),a

    ; Decode the currently selected page-2 slot.
    call    0138h
    and     030h
    rrca
    rrca
    rrca
    rrca
    ld      c,a
    ld      hl,0FCC1h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    bit     7,a
    jr      z,cpu_scroll_page2_unexpanded
    ld      hl,0FCC5h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    rrca
    rrca
    and     0Ch
    or      080h
    or      c
    jr      cpu_scroll_page2_slot_ready
cpu_scroll_page2_unexpanded:
    ld      a,c
cpu_scroll_page2_slot_ready:
    ld      (0E031h),a
    ld      a,(0E030h)
    ld      b,a
    ld      a,(0E031h)
    cp      b
    jr      z,cpu_scroll_page2_ready
    ld      a,b
    ld      hl,08000h
    call    0024h
cpu_scroll_page2_ready:
    ld      sp,0BFF0h
    call    _runtime_main
cpu_scroll_main_halt:
    di
    halt
    jr      cpu_scroll_main_halt
#endasm
}
