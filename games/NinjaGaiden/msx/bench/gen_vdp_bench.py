#!/usr/bin/env python3
"""Genere vdp_bench.asm (banc d'essai VDP, prototype 2) : code (vdp_bench_code.asm) + tables de blocs de commandes.
Usage : gen_vdp_bench.py > vdp_bench.asm"""
import sys
from pathlib import Path

PHASES = [(3, 0, 150), (3, 8, 150), (3, 16, 150), (6, 0, 150)]  # (pixels de defilement par image, sprites logiciels par image, images)

def blk(sx, sy, dx, dy, nx, ny, clr, arg, cmd):
    return bytes([sx & 255, (sx >> 8) & 1, sy & 255, (sy >> 8) & 3, dx & 255, (dx >> 8) & 1, dy & 255, (dy >> 8) & 3,
                  nx & 255, (nx >> 8) & 1, ny & 255, (ny >> 8) & 3, clr, arg, cmd])

def db(bs):
    return '\n'.join('    db ' + ','.join('$%02X' % b for b in bs[i:i + 15]) for i in range(0, len(bs), 15))

def main():
    fill = []
    for page in (0, 1):
        for j in range(16):
            fill.append(blk(0, 0, 16 * j, page * 256, 16, 212, ((j & 15) << 4) | (j & 15) if j else 0x11, 0, 0xC0))
    fill.append(blk(0, 0, 0, 512, 256, 212, 0x66, 0, 0xC0))
    fill.append(blk(0, 0, 0, 768, 16, 16, 0x99, 0, 0xC0))
    strips, sprs = [], []
    for v in (0, 1):
        w = 1 - v
        for j in range(16):
            if j == 0:
                strips.append(blk(0, 512, 240, w * 256, 16, 192, 0, 0, 0xD0))
            else:
                strips.append(blk(16 * j, v * 256, 16 * j - 16, w * 256, 16, 192, 0, 0, 0xD0))
    for v in (0, 1):
        for i in range(16):
            sprs.append(blk(0, 768, 16 + i * 14, v * 256 + 30 + (i % 4) * 8, 16, 16, 0, 0, 0x98))
    head = (Path(__file__).resolve().parent / 'vdp_bench_code.asm').read_text()
    out = head.replace('@NFILL@', str(len(fill))).replace('@NPH@', str(len(PHASES))) + 'phases:\n'
    for s, m, n in PHASES:
        out += '    db %d,%d,%d\n' % (s, m, n)
    out += 'fill_blocks:\n' + db(b''.join(fill)) + '\nstrip_blocks:\n' + db(b''.join(strips)) + '\nsprite_blocks:\n' + db(b''.join(sprs)) + '\n'
    out += '    ds $8000-$,$FF\n'
    sys.stdout.write(out)

if __name__ == '__main__':
    main()
