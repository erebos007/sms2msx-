#include "terrain_class_layer.h"
/* H01: original ROM descriptor high-nibble classes, NOT physics. */
static const uint8_t class_for_macrocode[11] = {
    0x00, 0x20, 0x40, 0x60, 0x80, 0xa0,
    0xc0, 0xe0, 0x00, 0x70, 0x00
};
uint8_t pl_terrain_level01_macrocode(const uint8_t *packed, uint8_t mx, uint8_t my)
{
    uint16_t index;
    uint8_t byte;
    if (!packed || mx >= PL_TERRAIN_MACRO_WIDTH || my >= PL_TERRAIN_MACRO_HEIGHT)
        return PL_TERRAIN_CLASS_UNKNOWN;
    index = (uint16_t)my * PL_TERRAIN_MACRO_WIDTH + mx;
    byte = packed[index >> 1];
    return (uint8_t)((index & 1U) ? (byte & 0x0fU) : (byte >> 4));
}
uint8_t pl_terrain_level01_class_from_code(uint8_t code)
{
    return code < sizeof(class_for_macrocode) ?
        class_for_macrocode[code] : PL_TERRAIN_CLASS_UNKNOWN;
}
uint8_t pl_terrain_level01_initial_class(const uint8_t *packed, uint8_t tx, uint8_t ty)
{
    uint8_t code;
    if (tx >= 32U || ty >= 110U) return PL_TERRAIN_CLASS_UNKNOWN;
    code = pl_terrain_level01_macrocode(packed, (uint8_t)(tx >> 1), (uint8_t)(ty >> 1));
    return pl_terrain_level01_class_from_code(code);
}
