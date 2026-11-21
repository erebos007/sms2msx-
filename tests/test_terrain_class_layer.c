#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "terrain_class_layer.h"
int main(void)
{
    uint8_t source[PL_TERRAIN_SOURCE_BYTES] = {0};
    static const uint8_t expected[11] = {0,0x20,0x40,0x60,0x80,0xa0,0xc0,0xe0,0,0x70,0};
    uint8_t x,y;
    unsigned i;
    for(i=0;i<11;++i) assert(pl_terrain_level01_class_from_code((uint8_t)i)==expected[i]);
    for(i=11;i<16;++i) assert(pl_terrain_level01_class_from_code((uint8_t)i)==PL_TERRAIN_CLASS_UNKNOWN);
    assert(pl_terrain_level01_macrocode(0,0,0)==PL_TERRAIN_CLASS_UNKNOWN);
    source[0]=0x12;
    source[8]=0x67;
    source[439]=0x9a;
    for(y=0;y<2;++y) for(x=0;x<2;++x) assert(pl_terrain_level01_initial_class(source,x,y)==0x20);
    for(y=0;y<2;++y) for(x=2;x<4;++x) assert(pl_terrain_level01_initial_class(source,x,y)==0x40);
    for(y=2;y<4;++y) for(x=0;x<2;++x) assert(pl_terrain_level01_initial_class(source,x,y)==0xc0);
    for(y=2;y<4;++y) for(x=2;x<4;++x) assert(pl_terrain_level01_initial_class(source,x,y)==0xe0);
    assert(pl_terrain_level01_initial_class(source,28,108)==0x70);
    assert(pl_terrain_level01_initial_class(source,31,109)==0x00);
    assert(pl_terrain_level01_initial_class(source,32,0)==PL_TERRAIN_CLASS_UNKNOWN);
    assert(pl_terrain_level01_initial_class(source,0,110)==PL_TERRAIN_CLASS_UNKNOWN);
    assert(pl_terrain_level01_macrocode(source,16,0)==PL_TERRAIN_CLASS_UNKNOWN);
    assert(pl_terrain_level01_macrocode(source,0,55)==PL_TERRAIN_CLASS_UNKNOWN);
    puts("PASS terrain class layer: mapping, packing, 2x2, bounds");
    return 0;
}
