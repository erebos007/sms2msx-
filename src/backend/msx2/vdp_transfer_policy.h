#ifndef SMS2MSX_MSX2_VDP_TRANSFER_POLICY_H
#define SMS2MSX_MSX2_VDP_TRANSFER_POLICY_H
#include "vdp_burst.h"

/* Compile-time choice, no per-transfer runtime branch. Applies ONLY to
 * fixed 8-byte RAM->VRAM transfers; larger transfers retain OTIR.
 * Select per game/backend, NOT globally and NOT based on ROM mapper.
 * CAUTION: OUTI8 has been tested in openMSX only, not real V9938 timing.
 *
 * Both paths require caller-held DI. The caller must preserve IFF state,
 * prevent concurrent VDP address changes, and schedule within VBlank.
 */
#define SMS2MSX_VDP_TRANSFER8_OTIR 0
#define SMS2MSX_VDP_TRANSFER8_OUTI 1
#ifndef SMS2MSX_VDP_TRANSFER8_STRATEGY
#define SMS2MSX_VDP_TRANSFER8_STRATEGY SMS2MSX_VDP_TRANSFER8_OTIR
#endif
#if SMS2MSX_VDP_TRANSFER8_STRATEGY != SMS2MSX_VDP_TRANSFER8_OTIR && \
    SMS2MSX_VDP_TRANSFER8_STRATEGY != SMS2MSX_VDP_TRANSFER8_OUTI
#error Unsupported SMS2MSX_VDP_TRANSFER8_STRATEGY
#endif

#if SMS2MSX_VDP_TRANSFER8_STRATEGY == SMS2MSX_VDP_TRANSFER8_OUTI
#define sms2msx_vdp_upload_fixed8_prepared(address,buffer) \
    sms2msx_vdp_upload8_ram_prepared((address),(buffer))
#else
#define sms2msx_vdp_upload_fixed8_prepared(address,buffer) \
    sms2msx_vdp_upload_ram_prepared((address),(buffer),8)
#endif

#endif
