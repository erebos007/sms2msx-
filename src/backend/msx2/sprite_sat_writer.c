#include "sprite_sat_writer.h"
#include "sprite_sat.h"
#include <string.h>

void sms2msx_sat_pack_fullscreen(
    const sms2msx_sat_actor *actors, uint16_t actor_count,
    uint16_t world_scroll, uint8_t sat[SMS2MSX_SAT_BYTES],
    uint16_t slot_to_actor[SMS2MSX_SAT_MAX_SPRITES],
    sms2msx_sat_pack_result *result)
{
    sms2msx_sat_pack_result r = {0,0,0,0,0};
    uint8_t line_load[SMS2MSX_SAT_VISIBLE_LINES];
    uint16_t i;
    if (!result) return;
    *result=r;
    if (!sat || (!actors && actor_count)) return;
    memset(sat, 0, SMS2MSX_SAT_BYTES);
    memset(line_load, 0, sizeof(line_load));
    for (i=0; i<SMS2MSX_SAT_MAX_SPRITES; ++i)
        sat[i * 4u] = SMS2MSX_SAT_Y_TERMINATOR;

    for (i=0; i<actor_count; ++i) {
        uint16_t screen_y;
        uint8_t raw_y;
        uint16_t first, end, line;
        uint8_t blocked=0;
        if (!actors[i].enabled) continue;
        if (actors[i].world_y < world_scroll) {
            ++r.clipped;
            continue;
        }
        screen_y = actors[i].world_y - world_scroll;
        if (screen_y >= SMS2MSX_SAT_VISIBLE_LINES) {
            ++r.clipped;
            continue;
        }
        if (!sms2msx_sat_fullscreen_world_y(actors[i].world_y, &raw_y)) {
            ++r.forbidden_y;
            continue;
        }
        if (r.written >= SMS2MSX_SAT_MAX_SPRITES) {
            ++r.full_sat;
            continue;
        }
        first=(uint16_t)screen_y;
        end=first+SMS2MSX_SAT_SPRITE_HEIGHT;
        if (end>SMS2MSX_SAT_VISIBLE_LINES) end=SMS2MSX_SAT_VISIBLE_LINES;
        for (line=first;line<end;++line) {
            if (line_load[line] >= SMS2MSX_SAT_MAX_PER_LINE) {
                blocked=1;
                break;
            }
        }
        if (blocked) {
            ++r.saturated_line;
            continue;
        }
        for (line=first;line<end;++line) ++line_load[line];
        sat[(uint16_t)r.written * 4u] = raw_y;
        sat[(uint16_t)r.written * 4u+1u] = actors[i].screen_x;
        sat[(uint16_t)r.written * 4u+2u] = actors[i].pattern;
        sat[(uint16_t)r.written * 4u+3u] = actors[i].attribute;
        if (slot_to_actor) slot_to_actor[r.written] = i;
        ++r.written;
    }
    *result=r;
}
