"""Reconstruct the maximum-detail pose sheet from the packed MSX cartridge."""

from PIL import Image, ImageDraw, ImageFont
import struct, sys
from pathlib import Path

if len(sys.argv) != 4:
    sys.exit("export_arthur.py cartridge.rom game.pal output_prefix")
rom = Path(sys.argv[1]).read_bytes()
src = rom[16 * 16384 : 17 * 16384]
assert len(rom) == 524288
w = lambda i: int.from_bytes(src[i : i + 2], "little")
dest = sys.argv[3]
pal = Path(sys.argv[2]).read_bytes()
assert len(pal) == 32
colors = [
    tuple(round(v * 255 / 7) for v in (r >> 4, g, r & 7)) + (255,)
    for r, g in zip(pal[::2], pal[1::2])
]
sheet = Image.new("RGBA", (640, 576))
for n in range(82):
    p = w(0x3A7B + n * 2)
    q = w(p)
    b = 0x3D6D + n * 4
    o = src[b + 2] * 16384 + w(b) % 16384
    L = int.from_bytes(rom[o : o + 2], "little") // 4
    v = rom[o + 2 : o + 2 + 4 * L]
    for j in reversed(range(src[q])):
        x, y = struct.unpack_from("bb", src, q + 1 + 2 * j)
        t = src[p + 2 + j] * 8
        for r in range(16):
            i = t + r
            for k in range(8):
                if not v[i] >> (7 - k) & 1:
                    continue
                c = v[2 * L + i]
                if L <= 160 and 16 <= i < 32 and v[3 * L + i - 16] >> (7 - k) & 1:
                    c = v[3 * L + 32 + i - 16]
                if c:
                    sheet.putpixel(
                        (n % 10 * 64 + x + 32 + k, n // 10 * 64 + y + 52 + r), colors[c]
                    )
sheet.save(dest + ".png")
out = Image.new("RGB", (1920, 1824), "#141927")
d = ImageDraw.Draw(out)


def font(n):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", n)


d.text((24, 16), "ARTHUR   /   GHOULS ’N GHOSTS", font=font(36), fill="white")
d.text(
    (1890, 27),
    "MSX2  SCREEN 5     •     v1.2     /     82 POSES     /     ×3",
    anchor="ra",
    font=font(22),
    fill="#b9cdf3",
)
for i in range(82):
    x = i % 10 * 192
    y = i // 10 * 192
    d.rounded_rectangle((x + 4, y + 86, x + 187, y + 273), 8, fill="#293449")
    d.text((x + 13, y + 92), f"{i:02X}", font=font(16), fill="#acc5e9")
    t = sheet.crop((x // 3, y // 3, x // 3 + 64, y // 3 + 64)).resize(
        (192, 192), Image.Resampling.NEAREST
    )
    out.paste(t, (x, y + 82), t)
out.save(dest + "-x3.png")
