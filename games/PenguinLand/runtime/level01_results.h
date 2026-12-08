#ifndef PL_LEVEL01_RESULTS_H
#define PL_LEVEL01_RESULTS_H

#include <stdint.h>

#define PL_LEVEL01_RESULT_BYTES 48U
#ifdef PL_REAL_LEVEL01_C0_ASSETS
/* The complete collision plane can span the old D800 address. */
extern volatile uint8_t pl_level01_results[PL_LEVEL01_RESULT_BYTES];
#else
#define pl_level01_results ((volatile uint8_t *)0xD800)
#endif

#endif
