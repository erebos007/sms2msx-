#ifndef PENGUINLAND_TERRAIN_CLASS_LAYER_H
#define PENGUINLAND_TERRAIN_CLASS_LAYER_H
#include <stdint.h>
/* Original Level 01: 16 x 55 packed 2x2 macrocells, 440 source bytes.
 * Initial terrain class only; this is NOT a solidity predicate.
 * Class 0xff means unknown / unsupported macrocode.
 */
#define PL_TERRAIN_MACRO_WIDTH 16U
#define PL_TERRAIN_MACRO_HEIGHT 55U
#define PL_TERRAIN_SOURCE_BYTES 440U
#define PL_TERRAIN_CLASS_UNKNOWN 0xffU
uint8_t pl_terrain_level01_macrocode(const uint8_t *packed, uint8_t mx, uint8_t my);
uint8_t pl_terrain_level01_class_from_code(uint8_t code);
uint8_t pl_terrain_level01_initial_class(const uint8_t *packed, uint8_t tx, uint8_t ty);
#endif
