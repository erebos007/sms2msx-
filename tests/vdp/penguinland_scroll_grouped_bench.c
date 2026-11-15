#include <stdint.h>
#include <arch/z80.h>
#include "penguinland_level01_assets.h"
#include "../../src/backend/msx2/vdp.h"
#include "../../games/PenguinLand/runtime/level01_stream_grouped.h"

#define RESULT ((volatile uint8_t *)0xE000)
#define PATTERNS 90
#define BANDS 55
#define COMMAND_BUDGET 4
#define SCREEN_HEIGHT 212
#define BAND_HEIGHT 16
#define END_SCROLL_Y 668
#define SCENARIO_COUNT 5
#define RECORD_SIZE 16
#define RESULT_SIZE (4 + SCENARIO_COUNT * RECORD_SIZE)
#define INVALID_BAND 0xff

/* Speeds are quarter-pixels per frame: 1, 1.5, 2, 2.25 and 2.5 px/frame. */
static const uint8_t speed_q[SCENARIO_COUNT] = {4,6,8,9,10};
static uint8_t slot_band[16];
static uint8_t scenario_fault, vblank_overruns, max_request_wait, display_active;
static uint8_t min_ready_slots, first_bad_band, next_step, pending_wait;
static uint8_t max_commands_per_frame;
static uint16_t frame_count, exposure_misses, scroll_fp, scroll_y;
static int16_t min_slack_px;

static uint8_t ready_slots(void)
{
    uint8_t i, count = 0;
    for (i = 0; i < 16; ++i)
        if (slot_band[i] != INVALID_BAND)
            ++count;
    return count;
}

static void update_min_ready(void)
{
    uint8_t ready = ready_slots();
    if (ready < min_ready_slots)
        min_ready_slots = ready;
}

/* S#0 bit 7 is the VDP vertical-retrace flag; reading S#0 clears it. */
static void wait_vblank(void)
{
    uint8_t status;
    sms2msx_vdp_write_register(15, 0);
    status = z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    do {
        status = z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    } while (!(status & 0x80));
    sms2msx_vdp_write_register(15, 2);
}

static void record_completion(uint8_t band)
{
    int16_t deadline;
    int16_t slack;
    slot_band[band & 15] = band;
    if (display_active)
        update_min_ready();

    if (display_active &&
        band >= PENGUINLAND_LEVEL01_GROUPED_PRELOAD_BANDS) {
        deadline = (int16_t)((uint16_t)band * BAND_HEIGHT -
                             (SCREEN_HEIGHT - 1));
        slack = (int16_t)(deadline - (int16_t)scroll_y);
        if (slack < min_slack_px)
            min_slack_px = slack;
    }
}

static void check_visible_bands(void)
{
    uint8_t band, first, last;
    first = (uint8_t)(scroll_y / BAND_HEIGHT);
    last = (uint8_t)((scroll_y + SCREEN_HEIGHT - 1) / BAND_HEIGHT);

    for (band = first; band <= last && band < BANDS; ++band) {
        if (slot_band[band & 15] != band) {
            if (first_bad_band == INVALID_BAND)
                first_bad_band = band;
            if (exposure_misses != 0xffff)
                ++exposure_misses;
        }
    }
}

static uint8_t slot_is_visible(uint8_t slot)
{
    uint8_t band, first, last;
    first = (uint8_t)(scroll_y / BAND_HEIGHT);
    last = (uint8_t)((scroll_y + SCREEN_HEIGHT - 1) / BAND_HEIGHT);
    for (band = first; band <= last && band < BANDS; ++band)
        if ((band & 15) == slot)
            return 1;
    return 0;
}

/*
 * One simulated display frame: synchronize to VBlank, update R#23, execute
 * the scheduler's fixed four-command budget, then account for completed bands.
 */
static void frame_step(uint8_t advance_scroll, uint8_t speed, uint8_t check_display)
{
    uint8_t executed, completed;

    wait_vblank();

    if (advance_scroll && scroll_fp < (uint16_t)(END_SCROLL_Y * 4)) {
        scroll_fp = (uint16_t)(scroll_fp + speed);
        if (scroll_fp > (uint16_t)(END_SCROLL_Y * 4))
            scroll_fp = (uint16_t)(END_SCROLL_Y * 4);
        scroll_y = (uint16_t)(scroll_fp >> 2);
        sms2msx_vdp_write_register(23, (uint8_t)scroll_y);
    }

    if (check_display && display_active) {
        uint8_t target = penguinland_level01_grouped_stream_active_or_next_band();
        uint8_t following = penguinland_level01_grouped_stream_next_after_active();
        if ((target != INVALID_BAND && slot_is_visible((uint8_t)(target & 15))) ||
            (following != INVALID_BAND && slot_is_visible((uint8_t)(following & 15)))) {
            check_visible_bands();
            sms2msx_vdp_blank();
            display_active = 0;
        }
    }

    executed = penguinland_level01_grouped_stream_pump(COMMAND_BUDGET);
    if (frame_count != 0xffff)
        ++frame_count;
    if (executed > max_commands_per_frame)
        max_commands_per_frame = executed;
    if (executed > COMMAND_BUDGET)
        scenario_fault = 5;

    if (check_display && display_active) {
        sms2msx_vdp_write_register(15, 0);
        if (z80_inp(SMS2MSX_VDP_PORT_CONTROL) & 0x80) {
            if (vblank_overruns != 0xff)
                ++vblank_overruns;
        }
    }

    if (penguinland_level01_grouped_stream_take_completed_band(&completed))
        record_completion(completed);

    if (penguinland_level01_grouped_stream_fault())
        scenario_fault = 2;

    if (check_display && display_active)
        check_visible_bands();
}

/* Request a recycled slot as soon as its previous world band has left screen. */
static void request_due_band(void)
{
    uint8_t band, slot;

    if (next_step > 39 || scroll_y < (uint16_t)next_step * BAND_HEIGHT ||
        scenario_fault)
        return;

    band = (uint8_t)(15 + next_step);
    slot = (uint8_t)(band & 15);
    if (display_active && slot_is_visible(slot)) {
        if (pending_wait != 0xff)
            ++pending_wait;
        if (pending_wait > max_request_wait)
            max_request_wait = pending_wait;
        return;
    }

    {
        uint8_t accepted = penguinland_level01_grouped_stream_request_scroll_step(next_step);
        if (accepted == 2) {
            if (pending_wait != 0xff)
                ++pending_wait;
            if (display_active && pending_wait > max_request_wait)
                max_request_wait = pending_wait;
            return;
        }
        if (accepted != 1) {
            scenario_fault = 1;
            return;
        }
    }

    slot_band[slot] = INVALID_BAND;
    if (display_active)
        update_min_ready();
    pending_wait = 0;
    ++next_step;
}

static void run_scenario(uint8_t scenario)
{
    uint8_t i, expected_pass, observed_pass;
    uint16_t commands;
    volatile uint8_t *record;
    uint16_t guard;

    scenario_fault = 0;
    display_active = 0;
    vblank_overruns = 0;
    max_request_wait = 0;
    min_ready_slots = 16;
    first_bad_band = INVALID_BAND;
    next_step = 1;
    pending_wait = 0;
    max_commands_per_frame = 0;
    frame_count = 0;
    exposure_misses = 0;
    scroll_fp = 0;
    scroll_y = 0;
    min_slack_px = 0x7fff;

    for (i = 0; i < 16; ++i)
        slot_band[i] = INVALID_BAND;

    sms2msx_vdp_blank();
    sms2msx_vdp_write_register(23, 0);
    penguinland_level01_grouped_stream_init(penguin_tilemap);
    if (!penguinland_level01_grouped_stream_request_preload())
        scenario_fault = 1;

    guard = 0;
    while (!scenario_fault &&
           !penguinland_level01_grouped_stream_preload_complete() && guard < 600) {
        frame_step(0, 0, 0);
        ++guard;
    }
    if (!penguinland_level01_grouped_stream_preload_complete() && !scenario_fault)
        scenario_fault = 4;

    /* The blank initial fill is not part of the scrolling readiness metric. */
    min_ready_slots = ready_slots();

    sms2msx_vdp_unblank();
    display_active = 1;

    guard = 0;
    while (!scenario_fault &&
           display_active && scroll_fp < (uint16_t)(END_SCROLL_Y * 4) && guard < 5000) {
        frame_step(1, speed_q[scenario], 1);
        request_due_band();
        ++guard;
    }
    if (display_active && scroll_fp < (uint16_t)(END_SCROLL_Y * 4) && !scenario_fault)
        scenario_fault = 4;

    /*
     * Stop presenting the ring before draining late bands. At an unsustainable
     * speed, a target slot may already be on screen; never overwrite it live.
     * Exposure has already been counted, so blanking now permits safe cleanup.
     */
    sms2msx_vdp_blank();
    display_active = 0;
    if (scroll_fp < (uint16_t)(END_SCROLL_Y * 4)) {
        scroll_fp = (uint16_t)(END_SCROLL_Y * 4);
        scroll_y = END_SCROLL_Y;
    }

    /* Drain the sequential queue after reaching the bottom of the level. */
    guard = 0;
    while (!scenario_fault &&
           (next_step <= 39 || penguinland_level01_grouped_stream_busy()) &&
           guard < 1000) {
        frame_step(0, 0, 0);
        request_due_band();
        ++guard;
    }
    if ((next_step <= 39 || penguinland_level01_grouped_stream_busy()) &&
        !scenario_fault)
        scenario_fault = 4;

    if (!penguinland_level01_grouped_stream_all_complete() && !scenario_fault)
        scenario_fault = 4;

    commands = penguinland_level01_grouped_stream_command_count();
    expected_pass = speed_q[scenario] <= 8 ? 1 : 0;
    observed_pass = (exposure_misses == 0 && scenario_fault == 0 &&
                     vblank_overruns == 0 && commands == 1794 &&
                     penguinland_level01_grouped_stream_all_complete()) ? 1 : 0;

    record = RESULT + 4 + scenario * RECORD_SIZE;
    record[0] = speed_q[scenario];
    record[1] = expected_pass;
    record[2] = observed_pass;
    record[3] = scenario_fault;
    record[4] = (uint8_t)frame_count;
    record[5] = (uint8_t)(frame_count >> 8);
    record[6] = (uint8_t)commands;
    record[7] = (uint8_t)(commands >> 8);
    record[8] = (uint8_t)exposure_misses;
    record[9] = (uint8_t)(exposure_misses >> 8);
    record[10] = min_ready_slots;
    record[11] = max_request_wait;
    record[12] = vblank_overruns;
    record[13] = (uint8_t)min_slack_px;
    record[14] = (uint8_t)((uint16_t)min_slack_px >> 8);
    record[15] = first_bad_band;

    sms2msx_vdp_blank();
}

void runtime_main(void)
{
    uint8_t i, all_expected = 1;

    for (i = 0; i < RESULT_SIZE; ++i)
        RESULT[i] = 0;
    RESULT[0] = 0xa5;
    RESULT[2] = SCENARIO_COUNT;
    RESULT[3] = COMMAND_BUDGET;

    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();

    /* The atlas occupies page 1; the scrolling ring occupies page 0. */
    {
        uint16_t p;
        uint8_t y, b;
        for (p = 0; p < PATTERNS; ++p) {
            uint16_t ax = (p & 15) * 4;
            uint16_t ay = (p >> 4) * 8;
            for (y = 0; y < 8; ++y) {
                sms2msx_vdp_set_vram_write_address(
                    0x8000UL + (uint32_t)(ay + y) * 128UL + ax);
                for (b = 0; b < 4; ++b)
                    sms2msx_vdp_write_vram_byte(
                        penguin_patterns[p * 32 + y * 4 + b]);
            }
        }
    }

    for (i = 0; i < SCENARIO_COUNT; ++i) {
        run_scenario(i);
        if (RESULT[4 + i * RECORD_SIZE + 2] !=
            RESULT[4 + i * RECORD_SIZE + 1])
            all_expected = 0;
    }

    RESULT[1] = all_expected ? 0x5a : 0xe3;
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
    jr      z,scroll_page3_unexpanded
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
    jr      scroll_page3_slot_ready
scroll_page3_unexpanded:
    ld      a,c
scroll_page3_slot_ready:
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
    jr      z,scroll_page2_unexpanded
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
    jr      scroll_page2_slot_ready
scroll_page2_unexpanded:
    ld      a,c
scroll_page2_slot_ready:
    ld      (0E031h),a
    ld      a,(0E030h)
    ld      b,a
    ld      a,(0E031h)
    cp      b
    jr      z,scroll_page2_ready
    ld      a,b
    ld      hl,08000h
    call    0024h
scroll_page2_ready:
    ; Keep the C runtime stack in the verified page-2 RAM slot.
    ld      sp,0BFF0h
    call    _runtime_main
scroll_main_halt:
    di
    halt
    jr      scroll_main_halt
#endasm
}
