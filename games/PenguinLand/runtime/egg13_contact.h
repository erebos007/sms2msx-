#ifndef PL_EGG13_CONTACT_H
#define PL_EGG13_CONTACT_H
#include <stdint.h>

/* Round_Setup starts MapRow at 0Ch. Scroll_Update advances it every 16 pixels. */
#define PL_EGG13_END_SCROLL_PX ((0x3dU - 0x0cU) * 16U)
#define PL_EGG13_CONTACT_CUTOFF 0xb8U
#define PL_EGG13_NO_CONTACT 0U
#define PL_EGG13_LAND 1U
#define PL_EGG13_ROUND_OUTCOME 2U

/* The caller owns the WORLD lookup and the round-outcome branch. */
static uint8_t pl_egg13_contact(uint8_t screen_y, uint8_t marker_screen_y,
                               uint8_t raw_class, uint8_t bg_anim)
{
    uint8_t klass = raw_class & 0xf0U;
    if (screen_y >= PL_EGG13_CONTACT_CUTOFF) return PL_EGG13_ROUND_OUTCOME;
    if (klass == 0U || klass == 0x90U || (klass == 0xe0U && bg_anim))
        return PL_EGG13_NO_CONTACT;
    /* The SMS adds eight in an 8-bit register before comparing. */
    return (uint8_t)(marker_screen_y + 8U) >= screen_y ?
           PL_EGG13_LAND : PL_EGG13_ROUND_OUTCOME;
}
#endif
