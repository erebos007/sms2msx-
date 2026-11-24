#ifndef PL_PLAYABLE_TRACE_H
#define PL_PLAYABLE_TRACE_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#include "actor_sim.h"
#include "button2_live.h"
/* Compile-time opt-in; no VRAM, filesystem, BIOS or ISR writes. Read the
 * volatile symbols through their linker-map addresses in openMSX.
 * Snapshot V1/V2: 64 bytes, event ring 16 x 12 bytes. V2 stores the
 * H23 post-commit WORLD class (V1 only inferred it from phase).
 */
extern volatile uint8_t pl_trace_snapshot[64];
extern volatile uint8_t pl_trace_events[192];
void pl_trace_reset(void) PL_RUNTIME_ABI;
void pl_trace_capture(const pl_actor *player, uint8_t stick,
    uint8_t button1, const pl_b2_live *b2, uint16_t scroll_px) PL_RUNTIME_ABI;
#endif
