#ifndef PL_EGG_STATE12_H
#define PL_EGG_STATE12_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* H03/H25/H28 original SMS: egg state12, 1525/1532/15EE/1613.
 * Source-qualified actor predicate. Never mutate egg directly on Button2/C0 events.
 * Terrain callback uses original 0744 semantics, NOT G3 graphical IDs.
 */
#define PL_EGG12_NONZERO 0U
#define PL_EGG12_OVERLAP 1U
#define PL_EGG12_UNKNOWN 2U
#define PL_EGG12_ELIGIBLE 3U
#define PL_EGG12_INVALID 4U

typedef uint8_t (*pl_egg12_class_query)(uint8_t x,uint8_t y,void *context);
typedef struct {
    uint8_t active;
    uint8_t overlap_known;
    uint8_t overlaps;
} pl_egg12_actor_slot;
typedef struct {
    uint8_t left_class; /* C281: 0744(X-5,Y) */
    uint8_t right_class; /* C282: 0744(X+5,Y) */
    uint8_t checked_slots;
    uint8_t route;
} pl_egg12_decision;
/* actors points to exactly 3 source actor records C4C0/C500/C540.
 * If actors absent or an overlap is unknown, return UNKNOWN (never allow).
 */
uint8_t pl_egg12_probe(uint8_t egg_state,uint8_t x,uint8_t y,
    pl_egg12_class_query query,void *context,
    const pl_egg12_actor_slot *actors,
    pl_egg12_decision *decision) PL_RUNTIME_ABI;
/* H28 proves the zero-class branch causally enables this state13 route in
 * the tested contact, but eligibility alone is not a complete FSM. Other
 * original actor-state gates must be positively established by caller.
 */
uint8_t pl_egg12_commit_state13(uint8_t *egg_state,
    const pl_egg12_decision *decision,
    uint8_t other_source_gates_passed) PL_RUNTIME_ABI;
#endif