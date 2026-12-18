"""Adapt the owner's indexed crops and RGB333 converter to sprite mode 2.

The original SMS planes own geometry, transparency and cell priority. Crop
colours are matched to source indices across a form (not ZIP order), preventing
matte pixels or crop shifts from creating holes or changing animation colours.
Only the corridor directory is affected; animated spells retain their renderer.
"""
from collections import Counter, defaultdict
from functools import lru_cache
from importlib.util import module_from_spec, spec_from_file_location
from itertools import combinations, product
from pathlib import Path
import struct
import zipfile

from PIL import Image
from import_arthur import load
from levels import word, offset

# Measured active V9938 palettes in zones 0 and 1 (excluding lightning).
# The only difference is the dark grey at index 14; 15 is flash, 3 is cyan
# during spells. Entry 12 is programmed black by bitmap.asm:sprite_inks.
CORRIDOR_PALETTES = tuple(bytes.fromhex(s) for s in (
    '0000770755050500470470077005500272050005000257020000700022020000',
    '0000770755050500470470077005500272050005000257020000700020020000',
))
FORMS = (tuple(range(22)) + (81,), tuple(range(22, 44)),
         tuple(range(44, 64)), tuple(range(64, 70)), (70,), tuple(range(71, 75)))


def sms_pixels(rom, pose, mirror=False):
    t = 0x3D6D + 4 * pose
    start = offset(rom[t + 2], word(rom, t))
    size = word(rom, start) // 4
    p = word(rom, 0x3A7B + 2 * pose)
    q = word(rom, p)
    pixels = {}
    first = None
    for j in reversed(range(rom[q])):
        x, y = struct.unpack_from('bb', rom, q + 1 + 2 * j)
        tile = rom[p + 2 + j]
        if first is None:
            first = (x if not mirror else -8 - x, y, tile)
        for r in range(16):
            i = tile * 8 + r
            assert i < size
            planes = rom[start + 2 + i * 4:start + 6 + i * 4]
            for k in range(8):
                c = sum(bool(v & (128 >> k)) << n for n, v in enumerate(planes))
                if c:
                    pixels.setdefault((-1 - x - k if mirror else x + k, y + r), c)
    return first, pixels


def load_converter(path):
    spec = spec_from_file_location('owner_sms_to_msx5', Path(path))
    assert spec and spec.loader
    mod = module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class ArthurRGB:
    def __init__(self, rom, archive, converter_path):
        self.rom = rom
        self.converter = c = load_converter(converter_path)
        def rgb(raw):
            return [c.msx3_to_rgb8(r >> 4, g & 7, r & 7)
                    for r, g in zip(raw[::2], raw[1::2])]
        self.palettes = tuple(rgb(p) for p in CORRIDOR_PALETTES)
        with zipfile.ZipFile(archive) as z:
            crop_rgb = rgb(z.read('pal/arthur.pal'))
        art = load(archive, rom)
        self.desired = {}
        self.mapping = {}
        self.evidence = {}
        for group in FORMS:
            votes = defaultdict(Counter)
            for pose in group:
                _, pixels = sms_pixels(rom, pose)
                image, _, _, x0, y0 = art[pose]
                dx = x0 - min(x for x, y in pixels)
                dy = y0 - min(y for x, y in pixels)
                for (x, y), v in pixels.items():
                    # Original alpha is authoritative. The crop's white matte
                    # cannot remove a real SMS pixel. Use its opaque colours
                    # for the other source indices, and source index 2 white.
                    k = image.get((x + dx, y + dy), 0)
                    if v not in (1, 2) and k >= 11:
                        votes[v][k] += 1
            inks = {1: (0, 0, 0), 2: (255, 255, 255)}
            for v, counts in votes.items():
                inks[v] = crop_rgb[counts.most_common(1)[0][0]]
            used = set().union(*(set(sms_pixels(rom, n)[1].values()) for n in group))
            assert used <= inks.keys(), (group, used, inks)
            # Keep warm skin/beard warm and silver neutral. Perceptual distance
            # alone would turn pale skin grey in this shared 16-colour palette.
            # Derive candidate hues from measured RGB, not magic ink numbers.
            target = {}
            for v, colour in inks.items():
                if v == 1:
                    target[v] = 12
                    continue
                neutral = max(colour) == min(colour)
                eligible = [i for i in range(1, 15) if i != 3 and
                            all((max(p[i]) == min(p[i])) if neutral else
                                (p[i][0] > p[i][1] > p[i][2])
                                for p in self.palettes)]
                # Invoke the supplied converter on opaque RGB with the actual
                # permitted palette. Slot zero is reserved, even for black.
                sample = Image.new('RGBA', (2, 1))
                sample.putdata([(*colour, 255), (0, 0, 0, 0)])
                indices, _, _ = c.map_image_to_indices(sample,
                    [(0, 0, 0)] + [self.palettes[0][i] for i in eligible],
                    True, (0, 0, 0))
                target[v] = eligible[indices[0] - 1]
                assert indices[1] == 0
            for pose in group:
                self.mapping[pose] = target
                self.desired[pose] = inks
            self.evidence[group[0]] = {v: dict(k) for v, k in votes.items()}

    @lru_cache(maxsize=None)
    def error(self, colour, ink):
        return sum(self.converter.perceptual_distance(colour, p[ink]) ** 2
                   for p in self.palettes)

    @lru_cache(maxsize=None)
    def fit(self, pose, row, limit, flash=False):
        counts = Counter(v for v in row if v)
        if not counts:
            return (), (0,) * 16, 0
        mapped = self.mapping[pose]
        colours = self.desired[pose]
        if flash:
            # SMS CRAM entries 6/7 become white at full charge.
            mapped = dict(mapped)
            colours = dict(colours)
            for v in (6, 7):
                if v in mapped:
                    mapped[v] = 1
                    colours[v] = (255, 255, 255)
        choices = sorted({mapped[v] for v in counts})
        if len(choices) <= limit:
            candidates = [tuple(choices)]
        else:
            candidates = [p for p in combinations(choices, limit) if 1 not in counts or 12 in p]
        def loss(v, ink):
            # Preserve the semantic colour family through scanline reduction,
            # not just the initial palette mapping. Black outline is separate
            # from neutral fabric/metal; flash overrides remain neutral.
            want_neutral = max(colours[v]) == min(colours[v])
            rgb = self.palettes[0][ink]
            got_neutral = max(rgb) == min(rgb)
            wrong_family = ((v == 1) != (ink == 12) or
                            want_neutral != got_neutral)
            # A family error must outweigh every perceptual improvement in a
            # 16-pixel row (and the joint sprite-band search).
            return self.error(colours[v], ink) + 10**9 * wrong_family
        def nearest(v, palette):
            if v == 1:
                return 12
            return min(palette, key=lambda i: (loss(v, i), i))
        def cost(p):
            return sum(n * loss(v, nearest(v, p)) for v, n in counts.items())
        palette = min(candidates, key=lambda p: (cost(p), p))
        pixels = tuple(nearest(v, palette) if v else 0 for v in row)
        return palette, pixels, cost(palette)

    def record(self, pose, mirror, flash=False):
        first, pixels = sms_pixels(self.rom, pose, mirror)
        if not pixels:
            return b''
        attrs, masks, colours = bytearray(), bytearray(), bytearray()
        # Align the 16-pixel bands to the actual silhouette, as GNG02B did.
        # Joint 6-slot limit leaves two hardware sprites for other objects.
        lo, hi = min(y for x, y in pixels), max(y for x, y in pixels)
        for top in range(lo, hi + 1, 16):
            xs = [x for x, y in pixels if top <= y < top + 16]
            strips = []
            while xs:
                left = min(xs)
                xs = [x for x in xs if x >= left + 16]
                rows = [tuple(pixels.get((left + x, top + y), 0) for x in range(16))
                        for y in range(16)]
                strips.append((left, rows))
            opts = []
            for budgets in product(range(1, 4), repeat=len(strips)):
                fitted = [[self.fit(pose, row, n, flash) for row in rows]
                          for (_, rows), n in zip(strips, budgets)]
                slots = sum(max(len(p) for p, _, _ in f) for f in fitted)
                if slots <= 6:
                    opts.append((sum(e for f in fitted for _, _, e in f), slots, budgets, fitted))
            assert opts, (pose, top)
            loss, slots, _, fitted = min(opts, key=lambda o: o[:3])
            if loss >= 10**9:
                # Greedy 16px strips may place skin and fabric in a narrow
                # third strip, exhausting the shared band budget. Try all
                # contiguous column partitions without increasing occupancy.
                columns = sorted({x for x, y in pixels if top <= y < top + 16})

                @lru_cache(maxsize=None)
                def partition(start, remaining):
                    if start == len(columns):
                        return 0, 0, ()
                    if not remaining:
                        return None
                    left = columns[start]
                    best = None
                    for end in range(start + 1, len(columns) + 1):
                        right = columns[end - 1]
                        if right - left >= 16:
                            break
                        rows = tuple(tuple(pixels.get((left + x, top + y), 0)
                                           if left + x <= right else 0
                                           for x in range(16)) for y in range(16))
                        for n in range(1, min(3, remaining) + 1):
                            lines = tuple(self.fit(pose, row, n, flash) for row in rows)
                            used = max(len(p) for p, _, _ in lines)
                            tail = partition(end, remaining - used)
                            if tail is None:
                                continue
                            candidate = (sum(e for _, _, e in lines) + tail[0],
                                         used + tail[1], ((left, lines),) + tail[2])
                            if best is None or candidate[:2] < best[:2]:
                                best = candidate
                    return best

                alternative = partition(0, slots)
                if alternative is not None and alternative[0] < loss:
                    strips = [(left, None) for left, _ in alternative[2]]
                    fitted = [lines for _, lines in alternative[2]]
            for (left, _), lines in zip(strips, fitted):
                for layer in range(max(len(p) for p, _, _ in lines)):
                    attrs.extend(((top - first[1]) % 256, (left - first[0]) % 256))
                    bits = []
                    for pal, row, _ in lines:
                        c = pal[layer] if layer < len(pal) else 0
                        colours.append(c)
                        bits.append(sum(32768 >> x for x, v in enumerate(row) if c and v == c))
                    masks.extend(v >> 8 for v in bits)
                    masks.extend(v & 255 for v in bits)
        count = len(attrs) // 2
        assert 0 < count <= 16, (pose, count)
        return bytes([first[2], count]) + attrs + masks + colours
