#ifndef SMS2MSX_SCREEN4_G3_TRANSFER_POLICY_H
#define SMS2MSX_SCREEN4_G3_TRANSFER_POLICY_H
/* SCREEN 4/G3-specific compile-time default for eight-byte PNT writes.
 * Favor the measured Z80 CPU headroom of eight unrolled OUTI operations.
 * The generic MSX2 backend still defaults to OTIR (vdp_transfer_policy.h).
 * Define SMS2MSX_VDP_TRANSFER8_STRATEGY=0 before this include, or pass
 * -DSMS2MSX_VDP_TRANSFER8_STRATEGY=0, to opt out on unverified hardware.
 * In particular, this is NOT a physical V9938 throughput guarantee.
 * Does not affect longer 16/32-byte transfers, SCREEN 5 or other games.
 */
#ifndef SMS2MSX_VDP_TRANSFER8_STRATEGY
#define SMS2MSX_VDP_TRANSFER8_STRATEGY 1
#endif
#include "vdp_transfer_policy.h"
#endif
