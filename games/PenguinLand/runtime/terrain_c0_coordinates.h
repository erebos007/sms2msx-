#ifndef PENGUINLAND_TERRAIN_C0_COORDINATES_H
#define PENGUINLAND_TERRAIN_C0_COORDINATES_H
#include <stdint.h>
/* The SMS name-table row is physical, NOT an absolute Level01 WORLD row.
 * At the SAME effective scroll epoch, the caller supplies:
 *    physical_top_row = physical SMS name-table row representing world_top_row.
 * The banked streaming renderer must establish this relationship from its
 * own load/ring-slot ledger. It cannot be inferred from VDP R#9 alone.
 * A 2x2 C0 event is only mappable when both rows are in the 32-row window.
 * Coordinates and source address represent the top-left aligned macrocell.
 */
typedef struct {
    uint8_t world_top_row;     /* 0..86 */
    uint8_t physical_top_row;  /* 0..31 */
    uint8_t anchor_valid;      /* set ONLY after streaming ledger validation */
} pl_sms_world_anchor;
typedef struct { uint8_t x,y; } pl_c0_world_coord;
uint8_t pl_c0_name_to_world(uint16_t sms_name_addr,
                           const pl_sms_world_anchor *anchor,
                           pl_c0_world_coord *out);
#endif