#!/usr/bin/env python3
"""v15 : extrait les blocs d'animation de tuiles qui echappent au miroir existant (source non alignee sur 4, ou banque sans miroir).
Usage : anim_extract.py <dossier_bin> <anim_overlay.bin> <anim_tab.inc>
        anim_extract.py --selftest
Lit la table $20BC (8 stages x 4 actes -> enregistrement de 6 octets : images, FT, DT, banque), decode chaque image (destination, source,
nombre de tuiles), fusionne les intervalles par banque, convertit chaque intervalle a son vrai decalage (meme fonction que preconv.conv)
et ecrit la zone miroir (adresses $8000 et suivantes, 2 banques Konami) et la table d'alias (banque, debut, ecart maximal, delta)."""
import sys
from pathlib import Path
import numpy as np

SHADOW_BANKS = [6, 8, 9, 10, 11, 12, 13, 14, 15]
TAB_BASE = 0x20BC
OVL_MAX = 0x4000


def conv(data: bytes) -> bytes:
    a = np.frombuffer(data, np.uint8).reshape(-1, 4).astype(np.uint16)
    sh = np.arange(7, -1, -1, dtype=np.uint16)
    bit = lambda p: (a[:, p:p + 1] >> sh) & 1
    pix = (bit(3) << 3) | (bit(2) << 2) | (bit(1) << 1) | bit(0)
    out = (pix[:, 0::2] << 4) | pix[:, 1::2]
    return out.astype(np.uint8).tobytes()


def sim_row(row):
    """Simule cr_byte x 4 de l'etage 2 sur une rangee de 4 octets (d, e, b, c)."""
    d, e, b, c = row
    st = {'A': 0, 'cy': 0}

    def rl(v):
        n = ((v << 1) | st['cy']) & 255
        st['cy'] = (v >> 7) & 1
        return n

    def rla():
        n = ((st['A'] << 1) | st['cy']) & 255
        st['cy'] = (st['A'] >> 7) & 1
        st['A'] = n

    out = []
    for _ in range(4):
        for _ in range(2):
            c = rl(c); rla()
            b = rl(b); rla()
            e = rl(e); rla()
            d = rl(d); rla()
        out.append(st['A'])
    return bytes(out)


def selftest():
    rng = np.random.default_rng(1)
    for _ in range(2000):
        row = bytes(rng.integers(0, 256, 4, dtype=np.uint8).tolist())
        if sim_row(row) != conv(row):
            sys.exit('selftest : conv() differe de cr_byte pour la rangee %s' % row.hex())
    print('selftest : conv() identique a cr_byte sur 2000 rangees aleatoires')


class Rom:
    def __init__(self, d):
        d = Path(d)
        self.fixe = (d / 'fixe.bin').read_bytes()
        self.banks = {b: (d / ('banque%02d.bin' % b)).read_bytes() for b in range(2, 16)}

    def byte(self, bank, a):
        if a < 0x8000:
            b, o = self.fixe, a
        else:
            b, o = self.banks.get(bank, b''), a - 0x8000
        return b[o] if 0 <= o < len(b) else None

    def word(self, bank, a):
        lo, hi = self.byte(bank, a), self.byte(bank, a + 1)
        return None if lo is None or hi is None else lo | (hi << 8)


def merge(ivs):
    out = []
    for a, b in sorted(ivs):
        if out and a <= out[-1][1]:
            out[-1][1] = max(out[-1][1], b)
        else:
            out.append([a, b])
    return out


def collect(rom):
    recs = {}
    for st in range(8):
        for ac in range(4):
            recs.setdefault(rom.word(0, TAB_BASE + 8 * st + 2 * ac), []).append((st, ac))
    need = {}
    for ptr, users in sorted(recs.items()):
        r = rom.fixe[ptr:ptr + 6]
        n, ft, dt, bank = r[0], r[1] | (r[2] << 8), r[3] | (r[4] << 8), r[5]
        if n == 0 or not 2 <= bank <= 15:
            continue
        for f in range(n):
            src = rom.word(bank, ft + 4 * f + 2)
            d = rom.word(bank, dt + 2 * f)
            cnt = rom.byte(bank, d) if d is not None else None
            if src is None or not cnt or not 0x8000 <= src < 0xC000:
                continue
            if (src & 3) == 0 and bank in SHADOW_BANKS:
                continue
            need.setdefault(bank, set()).add((src, src + 32 * cnt))
    return recs, need


def main(bindir, ovl_out, tab_out):
    rom = Rom(bindir)
    recs, need = collect(rom)
    overlay = bytearray()
    table = []
    for bank in sorted(need):
        for a, b in merge(need[bank]):
            if (b - a) % 32 or b > 0xC000:
                sys.exit('intervalle %02d:%04X-%04X invalide' % (bank, a, b))
            data = rom.banks[bank][a - 0x8000:b - 0x8000]
            ofs = len(overlay)
            overlay += conv(data)
            table.append((bank, a, b - a - 32, (0x8000 + ofs - a) & 0xFFFF))
    if len(overlay) > OVL_MAX:
        sys.exit('zone miroir trop grande : %d octets' % len(overlay))
    if len(table) > 8:
        sys.exit('trop d intervalles : %d' % len(table))
    Path(ovl_out).write_bytes(bytes(overlay))
    lines = ['AL_TAB:']
    for bank, a, span, delta in table:
        lines.append('    db %d' % bank)
        lines.append('    dw $%04X, $%04X, $%04X' % (a, span, delta))
    lines.append('    db $FF')
    Path(tab_out).write_text('\n'.join(lines) + '\n')
    print('anim_extract : %d enregistrements, %d intervalles, zone miroir %d octets' % (len(recs), len(table), len(overlay)))
    for bank, a, span, delta in table:
        print('anim_extract : banque %2d %04X-%04X (%d tuiles) delta=%04X' % (bank, a, a + span + 31, span // 32 + 1, delta))


if __name__ == '__main__':
    if len(sys.argv) == 2 and sys.argv[1] == '--selftest':
        selftest()
    elif len(sys.argv) == 4:
        selftest()
        main(sys.argv[1], sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)
