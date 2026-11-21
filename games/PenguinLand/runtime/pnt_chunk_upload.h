#ifndef PENGUINLAND_PNT_CHUNK_UPLOAD_H
#define PENGUINLAND_PNT_CHUNK_UPLOAD_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Pure-VRAM-work slicer for prepared PNT transactions. Never changes WORLD,
 * queue revision, mapper, camera or interrupt state. Caller commits the
 * original scheduler transfer ONLY after the final acknowledged chunk.
 * Any WORLD mutation while a transaction is pending is the scheduler's
 * responsibility: its commit must reject a stale revision.
 */
#define PL_PNT_CHUNK_BYTES 8U
#define PL_PNT_MAX_TRANSFER_BYTES 32U

typedef struct {
    uint16_t base;
    uint8_t size;
    uint8_t sent;
    uint8_t in_flight;
    uint8_t active;
    uint8_t chunk_bytes; /* immutable until completed or aborted */
    uint8_t bytes[PL_PNT_MAX_TRANSFER_BYTES];
} pl_pnt_chunk_upload;

void pl_pnt_chunk_reset(pl_pnt_chunk_upload *p) PL_RUNTIME_ABI;
/* size must be 1,8,16,24 or 32; copying snapshots allows caller's
 * prepared buffer to be reused only AFTER scheduler commit. */
uint8_t pl_pnt_chunk_begin(pl_pnt_chunk_upload *p, uint16_t addr,
                            const uint8_t *bytes, uint8_t size) PL_RUNTIME_ABI;
/* Optional recovery pacing: 8-, 16- or 32-byte chunks. Affects PNT only;
 * physical VBlank budget must be verified for the actual SAT workload.
 */
uint8_t pl_pnt_chunk_begin_limited(pl_pnt_chunk_upload *p, uint16_t addr,
                            const uint8_t *bytes, uint8_t size,
                            uint8_t chunk_bytes) PL_RUNTIME_ABI;
/* returns the next chunk; calling twice without acknowledgement is safe. */
uint8_t pl_pnt_chunk_peek(pl_pnt_chunk_upload *p, uint16_t *addr,
                           const uint8_t **bytes, uint8_t *size) PL_RUNTIME_ABI;
/* Call only when VDP transfer successfully completed (address+data).
 * Returns 1 only once the entire snapshot has been transferred.
 */
uint8_t pl_pnt_chunk_ack(pl_pnt_chunk_upload *p) PL_RUNTIME_ABI;
/* Abandon partial transaction; scheduler must re-prepare/recover if needed. */
void pl_pnt_chunk_abort(pl_pnt_chunk_upload *p) PL_RUNTIME_ABI;
#endif
