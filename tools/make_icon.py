"""Draw Chronicle's icon: a closed leather journal with a gold "C" and a red
ribbon bookmark, on a dark background like the game's own icons.

Writes listing/icon.png (400x400, for CurseForge) and Chronicle/Media/Icon.tga
(64x64, shown next to Chronicle in the in-game AddOns list).

    python3 tools/make_icon.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 1600                      # drawn large, then shrunk for smooth edges
rng = np.random.default_rng(1302)
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, "..")


def noise(cell, octaves=3):
    total, amp, norm = np.zeros((S, S), np.float32), 1.0, 0.0
    for _ in range(octaves):
        n = max(2, int(S / cell) + 2)
        g = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8))
        total += np.asarray(g.resize((S, S), Image.BICUBIC), np.float32) / 255 * amp
        norm += amp
        amp *= 0.5
        cell = max(1, cell / 2)
    return total / norm


def blend(base, color, alpha):
    a = np.clip(alpha, 0, 1)[..., None]
    return base * (1 - a) + np.array(color, np.float32) * a


def rounded_box(x0, y0, x1, y1, r):
    """Signed depth inside a rounded rectangle (positive inside)."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(xx - cx) - hx, np.abs(yy - cy) - hy
    return r - (np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0))


def mask(depth):
    return np.clip(depth / 2.0 + 0.5, 0, 1)


# --- Background: deep brown-black with a warm glow behind the book ----------
d = np.hypot(xx - S * 0.5, yy - S * 0.46) / (S * 0.75)
img = np.zeros((S, S, 3), np.float32) + np.array([14, 9, 6], np.float32)
img = blend(img, (70, 40, 18), np.clip(1 - d, 0, 1) ** 1.6 * 0.9)
img *= (0.9 + 0.2 * noise(60))[..., None]

# Book geometry
bx0, by0, bx1, by1 = S * 0.15, S * 0.06, S * 0.83, S * 0.88
spine_w = S * 0.08

# Shadow under the book
sh = mask(rounded_box(bx0 + 30, by0 + 50, bx1 + 50, by1 + 50, 60))
sh = np.asarray(Image.fromarray((sh * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(45)), np.float32) / 255
img = blend(img, (0, 0, 0), sh * 0.75)

# Page block peeking out on the right and bottom
pages = mask(rounded_box(bx0 + spine_w, by0 + 26, bx1 + 26, by1 + 22, 30))
lines = 0.5 + 0.5 * np.sin(yy * 0.9)
page_col = np.stack([226 - 30 * lines, 205 - 30 * lines, 160 - 28 * lines], -1)
img = img * (1 - pages[..., None]) + page_col * pages[..., None]

# Ribbon bookmark hanging out of the bottom
rx = S * 0.60
ribbon_depth = np.minimum.reduce([xx - (rx - 38), (rx + 38) - xx, yy - by1 + 40, S * 0.985 - yy])
notch = (yy - (S * 0.985 - 60)) - (60 - np.abs(xx - rx) * 1.75)  # swallowtail end
ribbon = mask(np.minimum(ribbon_depth, -notch))
rib_col = np.stack([150 + 50 * np.cos((xx - rx) / 22), 18 + 10 * np.cos((xx - rx) / 22), 24 + 8 * np.cos((xx - rx) / 22)], -1)
img = img * (1 - ribbon[..., None]) + rib_col * ribbon[..., None]

# Leather cover
cover_depth = rounded_box(bx0, by0, bx1, by1, 50)
cover = mask(cover_depth)
leather = np.zeros((S, S, 3), np.float32) + np.array([110, 58, 28], np.float32)
leather *= (0.72 + 0.4 * noise(220, 4)[..., None]) * (0.9 + 0.18 * noise(8, 2)[..., None])
leather = blend(leather, (160, 100, 55), np.clip((noise(70) - 0.6) * 4, 0, 1) * 0.35)  # scuffs
# light from the top left
leather *= (1.12 - 0.35 * ((xx - bx0) / (bx1 - bx0) * 0.4 + (yy - by0) / (by1 - by0) * 0.6))[..., None]
# raised rim and darker edge
leather = blend(leather, (40, 18, 8), np.clip(1 - cover_depth / 40, 0, 1) * 0.7)
leather = blend(leather, (190, 120, 70), np.exp(-((cover_depth - 12) / 6) ** 2) * 0.35)
# spine with raised bands
spine = np.clip(1 - (xx - bx0) / spine_w, 0, 1)
leather *= (1 - 0.35 * spine ** 0.6)[..., None]
leather = blend(leather, (20, 10, 5), np.exp(-((xx - bx0 - spine_w) / 7) ** 2) * 0.8)
for f in (0.2, 0.4, 0.6, 0.8):
    by = by0 + (by1 - by0) * f
    band = np.exp(-((yy - by) / 12) ** 2) * (xx < bx0 + spine_w)
    leather = blend(leather, (170, 110, 60), band * 0.55)
# tooled border line inset on the front cover
inset = rounded_box(bx0 + spine_w + 50, by0 + 60, bx1 - 60, by1 - 60, 30)
leather = blend(leather, (45, 22, 10), np.exp(-(inset / 6) ** 2) * 0.7)
leather = blend(leather, (175, 115, 65), np.exp(-((inset + 9) / 5) ** 2) * 0.25)
img = img * (1 - cover[..., None]) + leather * cover[..., None]

# Gold corner protectors on the front cover's outer corners
gold_lo, gold_hi = np.array([120, 80, 20], np.float32), np.array([255, 215, 120], np.float32)


def gold(alpha, shine):
    global img
    col = gold_lo + (gold_hi - gold_lo) * np.clip(shine, 0, 1)[..., None]
    img = img * (1 - alpha[..., None]) + col * alpha[..., None]


for (cx, cy) in ((bx1, by0), (bx1, by1)):
    tri = (np.abs(xx - cx) + np.abs(yy - cy)) < S * 0.13
    corner = mask(np.where(tri, 1, -1) * 3) * cover
    shine = 0.55 + 0.45 * np.cos((xx + yy) / 60) - 0.4 * ((np.abs(xx - cx) + np.abs(yy - cy)) / (S * 0.13))
    gold(corner, shine)

# A gold diamond frame (a lozenge, as on old bindings) and the letter C
mx, my = bx0 + spine_w + (bx1 - bx0 - spine_w) / 2, by0 + (by1 - by0) * 0.48
rr = S * 0.25
lozenge = np.abs(xx - mx) / 0.82 + np.abs(yy - my)
ring = mask(np.minimum(lozenge - (rr - 30), rr - lozenge) * 1.0)
gold(ring, 0.7 + 0.3 * np.cos((xx - yy) / 90))
for (dx, dy) in ((0, -rr - 40), (0, rr + 40), (-rr * 0.82 - 40, 0), (rr * 0.82 + 40, 0)):
    dot = mask(16 - np.hypot(xx - mx - dx, yy - my - dy))
    gold(dot, 0.8)

letter = Image.new("L", (S, S), 0)
font = ImageFont.truetype("/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf", int(S * 0.34))
ImageDraw.Draw(letter).text((mx, my + S * 0.01), "C", font=font, fill=255, anchor="mm")
la = np.asarray(letter, np.float32) / 255
# embossed: a dark shadow down-right, then the gold face
shadow = np.roll(np.roll(la, 10, 0), 8, 1)
img = blend(img, (30, 14, 6), shadow * 0.8)
gold(la, 0.95 - 0.6 * (yy - (my - S * 0.13)) / (S * 0.26))

# Gentle overall vignette, like a game icon
v = np.hypot(xx - S / 2, yy - S / 2) / (S * 0.72)
img *= (1 - 0.35 * np.clip(v, 0, 1) ** 2)[..., None]

out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
os.makedirs(os.path.join(root, "listing"), exist_ok=True)
out.resize((400, 400), Image.LANCZOS).save(os.path.join(root, "listing", "icon.png"))
out.resize((64, 64), Image.LANCZOS).convert("RGBA").save(os.path.join(root, "Chronicle", "Media", "Icon.tga"))
if os.environ.get("PREVIEW"):
    out.resize((800, 800), Image.LANCZOS).save(os.environ["PREVIEW"])
print("wrote listing/icon.png and Chronicle/Media/Icon.tga")
