#ifndef PL_EGG_STATE12_STEP_H
#define PL_EGG_STATE12_STEP_H
#include "egg_state12_world.h"
#include "egg_state12_prefilter.h"
/* H08/H25/H28: source state-12 route only, NOT state13 physics.
 * An overlap flag represents the ORIGINAL 0BEE result (known by the caller).
 * Do not derive it from terrain class or provisional actor_sim solidity.
 */
#define PL_EGG12_STEP_STAY 0U
#define PL_EGG12_STEP_ENTER13 1U
#define PL_EGG12_STEP_EXTERNAL_X 2U
#define PL_EGG12_STEP_UNRESOLVED 3U
#define PL_EGG12_STEP_INVALID 4U

typedef struct {
    uint8_t state;     /* C441 */
    uint16_t x_fp;     /* C447:C448, integer in high byte */
    uint8_t screen_y;  /* C446 */
    uint16_t c28c;    /* destination value written on success */
} pl_egg12_actor_state;

typedef struct {
    uint8_t prefilter;
    pl_egg12_decision terrain;
    uint8_t result;
} pl_egg12_step_evidence;

/* Caller supplies current C580 record/rectangle and the three C4C0/C500/C540
 * overlap witnesses. NULL/unknown witnesses cannot authorize state13.
 * Caller MUST certify that all three active/inactive actor records are
 * sourced from an authoritative runtime actor pool (actor_pool_verified=1),
 * not merely zero-initialized placeholders.
 * Run only after all WORLD mutations for the same original time epoch.
 */
uint8_t pl_egg12_step_h28(pl_egg12_actor_state *egg,
    const pl_egg12_c580 *external_actor,
    pl_egg12_world *world,
    const pl_egg12_actor_slot *slots, uint8_t actor_pool_verified,
    pl_egg12_step_evidence *evidence) PL_RUNTIME_ABI;
#endif