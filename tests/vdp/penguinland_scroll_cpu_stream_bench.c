#include <stdint.h>
#include <arch/z80.h>
#include "penguinland_level01_assets.h"
#include "../../src/backend/msx2/vdp.h"
#include "../../games/PenguinLand/runtime/level01_cpu_stream.h"

#define RESULT ((volatile uint8_t *)0xE000)
#define SCREEN_HEIGHT 212
#define SCREEN_WIDTH_BYTES 128
#define RING_LINES 256
#define LEVEL_HEIGHT 880
#define END_SCROLL_Y (LEVEL_HEIGHT - SCREEN_HEIGHT)
#define SCENARIO_COUNT 2
#define RECORD_SIZE 12
#define DIAGNOSTIC_OFFSET (4 + SCENARIO_COUNT * RECORD_SIZE)
#define DIAGNOSTIC_SIZE 12
#define RESULT_SIZE (DIAGNOSTIC_OFFSET + DIAGNOSTIC_SIZE)
#define INVALID 0xff

/* Original target: 2 px/frame; stress case: 4 px/frame. */
static const uint8_t speed_px[SCENARIO_COUNT] = {2, 4};
static uint8_t expected_line[SCREEN_WIDTH_BYTES];
static uint16_t errors;
static uint16_t first_bad_world;
static uint16_t first_bad_byte;

/*
 * Independent test-side renderer for final-ring readback. The production
 * scanline generation and OTIR transfer live in runtime/level01_cpu_stream.c.
 */
static void build_expected_scanline(uint16_t world_y)
{
    uint16_t map_offset = (uint16_t)((world_y >> 3) << 6);
    uint16_t atlas_row = (uint16_t)((world_y & 7) << 2);
    uint8_t column;
    uint8_t out = 0;

    for (column = 0; column < 32; ++column) {
        uint16_t entry = (uint16_t)penguin_tilemap[map_offset] |
                         ((uint16_t)penguin_tilemap[map_offset + 1] << 8);
        uint16_t pattern = entry & 0x0fff;
        map_offset += 2;

        if (pattern < 90) {
            uint16_t offset = (uint16_t)(pattern << 5) + atlas_row;
            expected_line[out++] = penguin_patterns[offset];
            expected_line[out++] = penguin_patterns[offset + 1];
            expected_line[out++] = penguin_patterns[offset + 2];
            expected_line[out++] = penguin_patterns[offset + 3];
        } else {
            expected_line[out++] = 0;
            expected_line[out++] = 0;
            expected_line[out++] = 0;
            expected_line[out++] = 0;
        }
    }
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

        build_expected_scanline(world_y);
        sms2msx_vdp_set_vram_read_address((uint32_t)slot * SCREEN_WIDTH_BYTES);
        for (i = 0; i < SCREEN_WIDTH_BYTES; ++i) {
            uint8_t got = sms2msx_vdp_read_vram_byte();
            if (got != expected_line[i]) {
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
    uint8_t completed = 1;
    uint16_t guard = 0;
    uint16_t frames;
    uint8_t overruns;
    uint8_t deadline_clear;
    uint8_t first_overrun;
    uint16_t scroll_y;
    volatile uint8_t *record;

    errors = 0;
    first_bad_world = 0xffff;
    first_bad_byte = 0xffff;

    penguinland_level01_cpu_stream_init(
        penguin_tilemap, penguin_patterns, LEVEL_HEIGHT);
    if (!penguinland_level01_cpu_stream_preload())
        completed = 0;

    while (completed &&
           penguinland_level01_cpu_stream_scroll_y() < END_SCROLL_Y &&
           guard < 5000) {
        if (!penguinland_level01_cpu_stream_step(speed))
            completed = 0;
        ++guard;
    }

    scroll_y = penguinland_level01_cpu_stream_scroll_y();
    frames = penguinland_level01_cpu_stream_frame_count();
    overruns = penguinland_level01_cpu_stream_overruns();
    first_overrun = penguinland_level01_cpu_stream_first_overrun_frame();
    deadline_clear = penguinland_level01_cpu_stream_deadline_clear();

    if (scroll_y != END_SCROLL_Y ||
        penguinland_level01_cpu_stream_fault() != 0 ||
        guard >= 5000)
        completed = 0;

    penguinland_level01_cpu_stream_stop();
    if (completed)
        verify_final_ring();

    record = RESULT + 4 + scenario * RECORD_SIZE;
    {
        uint8_t pass = (completed && overruns == 0 && errors == 0 &&
                        deadline_clear) ? 1 : 0;
        record[0] = speed;
        record[1] = pass;
        record[2] = overruns;
        record[3] = deadline_clear;
        record[4] = (uint8_t)frames;
        record[5] = (uint8_t)(frames >> 8);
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
    uint8_t r_pass;
    uint8_t r_overruns;
    uint8_t r_deadline;
    uint8_t r_frames_lo;
    uint8_t r_frames_hi;
    uint8_t r_errors_lo;
    uint8_t r_errors_hi;
    uint8_t predicate_mask;
    volatile uint8_t *diagnostic = RESULT + DIAGNOSTIC_OFFSET;

    for (i = 0; i < RESULT_SIZE; ++i)
        RESULT[i] = 0;
    RESULT[0] = 0xa5;
    RESULT[2] = SCENARIO_COUNT;
    RESULT[3] = SCREEN_WIDTH_BYTES;

    sms2msx_vdp_set_screen5();
    for (i = 0; i < SCENARIO_COUNT; ++i)
        run_scenario(i);

    /*
     * Probe the absolute result-memory addresses with Z80 loads/stores.
     * Keep this diagnostic until the completion-marker path has remained
     * stable across subsequent runtime refactors.
     */
#asm
    ld      a,(0E005h)
    ld      (0E01Ch),a
    ld      a,(0E006h)
    ld      (0E01Dh),a
    ld      a,(0E007h)
    ld      (0E01Eh),a
    ld      a,(0E008h)
    ld      (0E01Fh),a
    ld      a,(0E009h)
    ld      (0E020h),a
    ld      a,(0E00Ah)
    ld      (0E021h),a
    ld      a,(0E00Bh)
    ld      (0E022h),a
#endasm

    r_pass = diagnostic[0];
    r_overruns = diagnostic[1];
    r_deadline = diagnostic[2];
    r_frames_lo = diagnostic[3];
    r_frames_hi = diagnostic[4];
    r_errors_lo = diagnostic[5];
    r_errors_hi = diagnostic[6];

    predicate_mask = 0;
    if (r_pass != 0) predicate_mask |= 0x01;
    if (r_overruns == 0) predicate_mask |= 0x02;
    if (r_deadline == 1) predicate_mask |= 0x04;
    if (r_frames_lo == 0x4e) predicate_mask |= 0x08;
    if (r_frames_hi == 0x01) predicate_mask |= 0x10;
    if (r_errors_lo == 0) predicate_mask |= 0x20;
    if (r_errors_hi == 0) predicate_mask |= 0x40;

    target_pass = (predicate_mask == 0x7f) ? 1 : 0;
    diagnostic[7] = predicate_mask;
    diagnostic[8] = target_pass;
    diagnostic[9] = RESULT[1];
    diagnostic[10] = RESULT[16];
    diagnostic[11] = RESULT[17];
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
