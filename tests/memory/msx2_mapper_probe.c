#include <stdint.h>
#include <arch/z80.h>

/*
 * Non-destructive MSX2 mapper probe.
 *
 * The MSX2 BIOS startup convention maps segments 3,2,1,0 to CPU pages
 * 0,1,2,3 respectively. This probe changes only the page-2 mapper register
 * (port FEh), while executing from the ROM in page 1 and keeping its result
 * block in page 3. It saves and restores the tested byte in every segment.
 *
 * Scope: effective mapper capacity visible through the RAM slot currently
 * selected in page 2. It does not enumerate independent mapper devices in
 * other slots and does not allocate memory.
 */

#define RESULT ((volatile uint8_t *)0xC000)
#define TEST_ADDRESS ((volatile uint8_t *)0x8000)
#define MAPPER_PAGE2_PORT 0xFE
#define SEGMENT_COUNT 8

static uint8_t read_primary_slot_register(void)
{
#asm
    call 0138h
    ld l,a
    ld h,0
#endasm
}

static void write_page2_segment(uint8_t segment)
{
    z80_outp(MAPPER_PAGE2_PORT, segment);
}

static uint8_t get_slot_id(uint8_t primary_reg, uint8_t page,
                           uint8_t *expanded_flag, uint8_t *secondary_reg)
{
    uint8_t shift = (uint8_t)(page * 2);
    uint8_t primary = (uint8_t)((primary_reg >> shift) & 0x03);
    volatile uint8_t *exptbl = (volatile uint8_t *)0xFCC1;
    volatile uint8_t *slttbl = (volatile uint8_t *)0xFCC5;
    uint8_t expanded = (uint8_t)(exptbl[primary] & 0x80);
    uint8_t subreg = slttbl[primary];
    uint8_t secondary = (uint8_t)((subreg >> shift) & 0x03);

    *expanded_flag = expanded;
    *secondary_reg = subreg;

    if (expanded)
        return (uint8_t)(0x80 | (secondary << 2) | primary);

    return primary;
}

int main(void)
{
    uint8_t saved[SEGMENT_COUNT];
    uint8_t observed[SEGMENT_COUNT];
    uint8_t primary_reg;
    uint8_t expanded_flag;
    uint8_t secondary_reg;
    uint8_t page2_slot_id;
    uint8_t page3_slot_id;
    uint8_t unused_expanded;
    uint8_t unused_secondary;
    uint8_t i;
    uint8_t unique_count = 0;
    uint8_t ok = 1;

    /* The ROM executes in page 1; page 2 is the only remapped CPU page. */
#asm
    di
#endasm

    primary_reg = read_primary_slot_register();
    page2_slot_id = get_slot_id(primary_reg, 2, &expanded_flag, &secondary_reg);
    page3_slot_id = get_slot_id(primary_reg, 3, &unused_expanded, &unused_secondary);

    /* Preserve the original byte from each logical segment before writing. */
    for (i = 0; i < SEGMENT_COUNT; ++i) {
        write_page2_segment(i);
        saved[i] = *TEST_ADDRESS;
    }

    /* Distinct markers reveal segment aliasing / effective mapper capacity. */
    for (i = 0; i < SEGMENT_COUNT; ++i) {
        write_page2_segment(i);
        *TEST_ADDRESS = (uint8_t)(0x40 + i);
    }

    for (i = 0; i < SEGMENT_COUNT; ++i) {
        uint8_t j;
        uint8_t seen = 0;

        write_page2_segment(i);
        observed[i] = *TEST_ADDRESS;

        if (observed[i] != (uint8_t)(0x40 + i))
            ok = 0;

        for (j = 0; j < i; ++j) {
            if (observed[j] == observed[i])
                seen = 1;
        }
        if (!seen)
            ++unique_count;
    }

    /* Restore every saved byte, then restore the BIOS page-2 segment (1). */
    for (i = 0; i < SEGMENT_COUNT; ++i) {
        write_page2_segment(i);
        *TEST_ADDRESS = saved[i];
    }
    write_page2_segment(1);

    RESULT[0] = 0xA5;
    RESULT[1] = ok ? 0x5A : 0xE1;
    RESULT[2] = primary_reg;
    RESULT[3] = expanded_flag;
    RESULT[4] = secondary_reg;
    RESULT[5] = page2_slot_id;
    RESULT[6] = page3_slot_id;
    for (i = 0; i < SEGMENT_COUNT; ++i)
        RESULT[7 + i] = observed[i];
    RESULT[15] = unique_count;
    RESULT[16] = 0x5A;

#asm
    ei
#endasm

    for (;;) { }
    return 0;
}
