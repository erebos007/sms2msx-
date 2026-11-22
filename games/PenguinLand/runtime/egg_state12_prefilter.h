#ifndef PL_EGG_STATE12_PREFILTER_H
#define PL_EGG_STATE12_PREFILTER_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Source H08: state12 prefix at 14F0h..1524h, interacting actor C580.
 * Point-in-rectangle (0C37) is caller-supplied; source extents are not
 * guessed here. Result is a branch decision, not an egg collision policy.
 */
#define PL_EGG12_PREFILTER_TERRAIN 0U
#define PL_EGG12_PREFILTER_SKIP 1U
#define PL_EGG12_PREFILTER_UNKNOWN 2U
#define PL_EGG12_PREFILTER_INVALID 3U
typedef struct {
    uint8_t state; /* original (C581) */
    uint8_t field33; /* original (C5B3) */
    uint8_t rectangle_known;
    uint8_t point_inside;
    uint16_t vx_fp; /* (IX+0Fh) fraction, (IX+10h) integer, 8.8 */
} pl_egg12_c580;
/* Source prefix may modify egg X directly while skipping terrain tests.
 * egg_x_fp is fractional-low / integer-high 16-bit wrapping value.
 */
uint8_t pl_egg12_prefilter_c580(uint8_t egg_state,uint16_t *egg_x_fp,
    const pl_egg12_c580 *actor) PL_RUNTIME_ABI;
#endif