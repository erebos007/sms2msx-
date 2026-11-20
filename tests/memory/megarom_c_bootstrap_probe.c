/* Minimal z88dk +msx -subtype=rom bootstrap under a mapped 128 KiB image.
 * Tests only C CRT startup/INIT and accessible page 3 RAM, not banked calls.
 */
#include <stdint.h>
int main(void) {
    volatile uint8_t *p = (volatile uint8_t *)0xC000;
    p[0]=0xA5;
    p[1]=0x5A;
    p[2]=0xCC;
    for (;;) { }
    return 0;
}
