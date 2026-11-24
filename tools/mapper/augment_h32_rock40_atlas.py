#!/usr/bin/env python3
"""Opt-in four-tile extension of the existing 110-pattern Level01 SCREEN4 atlas.

Run after normal Button2 atlas generation and before bank3 C staging. Reads
private original SMS ROM locally, checks its SHA through derive_h32_rock40_art,
and adds original H32 cleared-rock graphic words 033C..033F with HFLIP.
Do not run on default builds; H32 variant has 114 patterns/912 bytes per G3 section.
"""
import argparse
import json
from pathlib import Path

from derive_h32_rock40_art import convert, sha

BASE_COUNT = 110
NEW_COUNT = 114
OLD_SECTION = BASE_COUNT * 8
NEW_SECTION = NEW_COUNT * 8

def extend_sectioned(source, four_tiles):
    if len(source) != 3 * OLD_SECTION or len(four_tiles) != 32:
        raise ValueError('Three 880-byte G3 sections and 4 tiles required')
    sections = [source[k * OLD_SECTION:(k + 1) * OLD_SECTION]
                for k in range(3)]
    if sections[0] != sections[1] or sections[1] != sections[2]:
        raise ValueError('G3 sections differ; refuse extension')
    output = b''.join(section + four_tiles for section in sections)
    assert len(output) == 3 * NEW_SECTION
    for k in range(3):
        assert output[k * NEW_SECTION:k * NEW_SECTION + OLD_SECTION] == sections[k]
    return output

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--sms-rom', type=Path, required=True)
    ap.add_argument('--assets', type=Path, required=True)
    a = ap.parse_args()
    patterns, colors, loss = convert(a.sms_rom.read_bytes())
    root = a.assets
    meta = root / 'level01_c0_graphics_map.json'
    report = json.loads(meta.read_text())
    if report.get('verified_initial_macrocells') != 880 or report.get('extended_patterns') != 110:
        raise ValueError('Existing 110-pattern Button2 atlas is required')
    pattern_file = root / 'screen4_g3_patterns_extended.bin'
    color_file = root / 'screen4_g3_colors_extended.bin'
    new_patterns = extend_sectioned(pattern_file.read_bytes(), patterns)
    new_colors = extend_sectioned(color_file.read_bytes(), colors)
    report['extended_patterns'] = NEW_COUNT
    report['h32_rock_removed_sms_words'] = ['033C','033D','033E','033F']
    report['h32_rock_removed_msx_tiles'] = [110,111,112,113]
    report['h32_rock_removed_horizontal_flip'] = True
    report['h32_rock_removed_g3_lossy_pixels'] = loss
    report['patterns_sha256'] = sha(new_patterns)
    report['colors_sha256'] = sha(new_colors)
    pattern_file.write_bytes(new_patterns)
    color_file.write_bytes(new_colors)
    meta.write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps({'pattern_count': NEW_COUNT,
                      'section_bytes': NEW_SECTION,
                      'empty_visual_ids': [110,111,112,113],
                      'converted_pixel_losses': loss,
                      'patterns_sha256': sha(new_patterns),
                      'colors_sha256': sha(new_colors)}, indent=2))

if __name__ == '__main__':
    main()
