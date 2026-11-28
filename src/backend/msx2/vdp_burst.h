#ifndef SMS2MSX_VDP_BURST_H
#define SMS2MSX_VDP_BURST_H
#include <stdint.h>
/* Z80 / V9938: write <=255 bytes from stable ordinary RAM to VRAM.
 * "prepared" requires interrupts already disabled by caller (DI).
 * VDP control port and data port are shared resources: NO BIOS ISR,
 * concurrent VDP command or nested VDP write during the transaction.
 * Buffer must reside in accessible RAM, not a bank-switched ROM window.
 * Zero length is a no-op (OTIR with B=0 would transfer 256 bytes).
 * Caller chooses VBlank timing, target VRAM base, and later EI.
 */
void sms2msx_vdp_upload_ram_prepared(uint32_t address,
                                     const uint8_t *buffer, uint8_t length);
#ifdef PL_EGG_PLAYABLE
/* Caller sets R#14 once and holds DI. Length must be nonzero. The transfer
 * must fit in the selected page; the upper address bits are ignored. */
void sms2msx_vdp_upload_page_prepared(uint16_t address,const uint8_t *buffer,uint8_t length);
#endif
/* Convenience for an isolated call while IFF1 is known enabled.
 * Performs unconditional DI/EI: NEVER call within an existing DI region,
 * an interrupt handler or a critical section expecting IFF1 to remain 0.
 */
void sms2msx_vdp_upload_ram_atomic(uint32_t address,
                                   const uint8_t *buffer, uint8_t length);
/* Experimental fixed-length fast path; requires caller-held DI. */
void sms2msx_vdp_upload8_ram_prepared(uint32_t address, const uint8_t *buffer);
#endif
