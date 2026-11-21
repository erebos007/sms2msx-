#!/usr/bin/env python3
"""Emit a bank-3 immutable G3 Level01 fixture with explicit RAM staging API.

This generator belongs to the synthetic SAT-movement integration probe, NOT
production gameplay. The original assets are validated by SHA-256.
"""
import argparse
import hashlib
from pathlib import Path

p = argparse.ArgumentParser()
p.add_argument('--assets', type=Path, required=True)
p.add_argument('--out', type=Path, required=True)
a = p.parse_args()
inputs = [
 ('world', 'screen4_g3_pnt_world.bin', 3520, '181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4'),
 ('patterns', 'screen4_g3_patterns.bin', 2160, 'b29b737f581f1a260e68c71d331ec7f7ed2ae1b0ceb96dd287a2ab3dcf3dbd42'),
 ('colors', 'screen4_g3_colors.bin', 2160, '099c20f4d633ec94d1564b95fa7fe25fc8fff10870b4b68a4e25b49f32762b3b'),
]
lines = ['#include <stdint.h>', '#pragma bank 3',
         'extern uint8_t row_buffer[32];',
         'extern uint8_t banked_gfx_kind;',
         'extern uint16_t banked_gfx_offset;']
for name, filename, size, digest in inputs:
    data = (a.assets / filename).read_bytes()
    actual = hashlib.sha256(data).hexdigest()
    if len(data) != size or actual != digest:
        raise SystemExit(f'{filename}: expected {size} bytes SHA256 {digest}, got {len(data)} SHA256 {actual}')
    print(name, len(data), actual)
    lines.append(f'static const uint8_t level01_{name}[{size}]={{')
    lines += ['  ' + ','.join(f'0x{x:02x}' for x in data[i:i + 24]) + ','
              for i in range(0, len(data), 24)]
    lines.append('};')
lines += [
 'void sms_banked_stage_gfx(void) {',
 ' uint8_t i; const uint8_t *src=banked_gfx_kind?level01_colors:level01_patterns;',
 ' for(i=0;i<16;++i) row_buffer[i]=src[banked_gfx_offset+i];',
 '}',
 'void sms_banked_copy_world(uint8_t *dst) {',
 ' uint16_t i; for(i=0;i<3520;++i) dst[i]=level01_world[i];',
 '}',
]
a.out.parent.mkdir(parents=True, exist_ok=True)
a.out.write_text('\n'.join(lines) + '\n')
