"""Generate Chronicle's aged-book texture (Chronicle/Media/BookSpread.tga).

The art is drawn at the book frame's aspect ratio (780x540 -> 1024x709) and
then squashed to 1024x512, a power-of-two size WoW can load. The game
stretches it back to the frame's shape.

    python3 tools/make_book_texture.py
"""
import os
import numpy as np
from PIL import Image

W, H = 1024, 709
OUT_W, OUT_H = 1024, 512
SCALE = W / 780.0
rng = np.random.default_rng(1302)

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def noise(cell, octaves=4, persistence=0.5):
    """Smooth value noise in [0, 1]."""
    total = np.zeros((H, W), np.float32)
    amp, norm = 1.0, 0.0
    for _ in range(octaves):
        gw, gh = max(2, int(W / cell) + 2), max(2, int(H / cell) + 2)
        grid = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
        layer = np.asarray(grid.resize((W, H), Image.BICUBIC), np.float32) / 255.0
        total += layer * amp
        norm += amp
        amp *= persistence
        cell = max(1.0, cell / 2)
    return total / norm


def edge_noise(n, cell, amp):
    pts = rng.random(int(n / cell) + 3)
    xs = np.arange(n) / cell
    i = xs.astype(int)
    t = xs - i
    t = t * t * (3 - 2 * t)
    return (pts[i] * (1 - t) + pts[i + 1] * t) * amp


def blend(base, color, alpha):
    a = np.clip(alpha, 0, 1)[..., None]
    return base * (1 - a) + np.array(color, np.float32) * a


# --- Leather cover -----------------------------------------------------------
img = np.zeros((H, W, 3), np.float32) + np.array([62, 36, 20], np.float32)
grain = noise(6, 3)
mottle = noise(120, 4)
img *= (0.75 + 0.35 * mottle[..., None]) * (0.9 + 0.2 * grain[..., None])
# worn, lighter scuffs
scuff = np.clip((noise(40, 4) - 0.62) * 4, 0, 1)
img = blend(img, (120, 82, 50), scuff * 0.45)
# dark vignette at the outer edge
d_out = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy])
img *= (0.55 + 0.45 * np.clip(d_out / 40.0, 0, 1))[..., None]

# --- Pages -------------------------------------------------------------------
def s(v):
    return v * SCALE

top, bottom = s(16), H - s(16)
left, right = s(20), W - s(20)
mid = W / 2

# Ragged page outline: distance inside the page block, with noisy edges.
rag_top = top + edge_noise(W, 9, s(5)) + edge_noise(W, 60, s(4))
rag_bot = bottom - edge_noise(W, 9, s(5)) - edge_noise(W, 60, s(4))
rag_left = left + edge_noise(H, 9, s(5)) + edge_noise(H, 60, s(4))
rag_right = right - edge_noise(H, 9, s(5)) - edge_noise(H, 60, s(4))

dist = np.minimum.reduce([
    yy - rag_top[None, :],
    rag_bot[None, :] - yy,
    xx - rag_left[:, None],
    rag_right[:, None] - xx,
])

# Page stack: a couple of slightly offset sheets peeking out under the top one.
for off, shade in ((s(5), 0.5), (s(2.5), 0.68)):
    sheet = dist + off
    img = blend(img, np.array([196, 150, 92]) * shade, (sheet > 0) & (dist <= 0))

# A few small tears / nicks along the outer edge.
for _ in range(9):
    side = rng.integers(4)
    if side == 0:
        cx, cy = rng.uniform(left + s(30), right - s(30)), top
    elif side == 1:
        cx, cy = rng.uniform(left + s(30), right - s(30)), bottom
    elif side == 2:
        cx, cy = left, rng.uniform(top + s(30), bottom - s(30))
    else:
        cx, cy = right, rng.uniform(top + s(30), bottom - s(30))
    if abs(cx - mid) < s(40):
        continue
    r = rng.uniform(s(4), s(10))
    dist = np.minimum(dist, np.hypot(xx - cx, (yy - cy) * rng.uniform(0.6, 1.6)) - r)

inside = dist > 0

parch = np.zeros((H, W, 3), np.float32) + np.array([226, 203, 154], np.float32)
blotch = noise(90, 5)
fine = noise(3, 2)
parch *= (0.8 + 0.28 * blotch[..., None]) * (0.94 + 0.09 * fine[..., None])
# uneven yellowing: big warm patches
yellow = np.clip((noise(160, 3) - 0.45) * 2.2, 0, 1)
parch = blend(parch, (205, 165, 95), yellow * 0.35)
# darker, grubby corners where thumbs have turned the pages
for cx, cy in ((left, top), (left, bottom), (right, top), (right, bottom)):
    d = np.hypot(xx - cx, yy - cy) / s(150)
    parch = blend(parch, (140, 98, 52), np.clip(1 - d, 0, 1) ** 1.5 * 0.45 * (0.6 + 0.8 * noise(18, 2)))

# Fibres: faint short streaks.
fib = noise(2, 1)
fib = np.asarray(Image.fromarray((fib * 255).astype(np.uint8)).resize((W // 8, H), Image.BILINEAR).resize((W, H), Image.BILINEAR), np.float32) / 255
parch = blend(parch, (180, 150, 100), np.clip((fib - 0.62) * 2.5, 0, 1) * 0.25)

# Burned / aged margins.
burn = np.clip(1 - dist / s(44), 0, 1) ** 1.5
burn *= 0.7 + 0.6 * noise(25, 3)
parch = blend(parch, (120, 74, 32), burn * 0.85)
scorch = np.clip(1 - dist / s(6), 0, 1)
parch = blend(parch, (58, 32, 14), scorch * 0.8)

# Foxing: small brown spots, mostly near the edges.
for _ in range(140):
    cx, cy = rng.uniform(left, right), rng.uniform(top, bottom)
    edge_bias = min(cx - left, right - cx, cy - top, bottom - cy)
    if edge_bias > s(90) and rng.random() < 0.7:
        continue
    r = rng.uniform(1.2, 4.5) * SCALE
    d = np.hypot(xx - cx, yy - cy)
    parch = blend(parch, (150, 100, 55), np.clip(1 - d / r, 0, 1) ** 0.8 * rng.uniform(0.15, 0.4))

# Water / ale blotches.
for _ in range(5):
    cx, cy = rng.uniform(left + s(40), right - s(40)), rng.uniform(top + s(40), bottom - s(40))
    r = rng.uniform(s(30), s(70))
    d = np.hypot(xx - cx, (yy - cy) * rng.uniform(0.8, 1.2)) / r + (noise(30, 2) - 0.5) * 0.5
    parch = blend(parch, (175, 135, 85), np.clip(1 - d, 0, 1) * 0.16)

# A tankard ring, low on the right page. Off by default; set TANKARD_RING = True to bring it back.
TANKARD_RING = False
if TANKARD_RING:
    cx, cy, r = s(640), s(430), s(46)
    d = np.hypot(xx - cx, yy - cy) + (noise(12, 2) - 0.5) * s(5)
    ring = np.exp(-((d - r) / s(2.2)) ** 2) * (0.6 + 0.6 * noise(20, 2))
    parch = blend(parch, (125, 82, 40), np.clip(ring, 0, 1) * 0.35)
    parch = blend(parch, (170, 130, 80), np.clip(1 - d / r, 0, 1) * 0.07)

# A fold crease across the left page.
def crease(x0, y0, x1, y1, strength):
    global parch
    dx, dy = x1 - x0, y1 - y0
    length = np.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    t = ((xx - x0) * dx + (yy - y0) * dy) / (length ** 2)
    dl = (xx - x0) * nx + (yy - y0) * ny
    along = (t > 0) & (t < 1)
    parch = blend(parch, (140, 105, 65), along * np.exp(-(dl / s(1.4)) ** 2) * strength)
    parch = blend(parch, (245, 232, 200), along * np.exp(-((dl - s(2.5)) / s(1.8)) ** 2) * strength * 0.6)

crease(s(40), s(150), s(380), s(120), 0.35)
crease(s(410), s(470), s(760), s(505), 0.25)

# Gutter: the pages curve into the spine.
gx = np.abs(xx - mid)
gutter = np.exp(-(gx / s(30)) ** 2)
parch *= (1 - 0.45 * gutter)[..., None]
parch = blend(parch, (70, 42, 20), np.exp(-(gx / s(2.2)) ** 2) * 0.8)
# a light highlight on each page's rise next to the gutter
parch = blend(parch, (250, 236, 205), np.exp(-((gx - s(36)) / s(10)) ** 2) * 0.12)

img = np.where(inside[..., None], parch, img)

# Soft shadow where the page block meets the cover.
shadow = np.clip(1 + dist / s(6), 0, 1) * (dist <= 0)
img *= (1 - 0.35 * shadow)[..., None]

out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
here = os.path.dirname(os.path.abspath(__file__))
media = os.path.join(here, "..", "Chronicle", "Media")
os.makedirs(media, exist_ok=True)
out.resize((OUT_W, OUT_H), Image.LANCZOS).convert("RGBA").save(os.path.join(media, "BookSpread.tga"))
if os.environ.get("PREVIEW"):
    out.resize((780 * 2, 540 * 2), Image.LANCZOS).save(os.environ["PREVIEW"])
print("wrote", os.path.join(media, "BookSpread.tga"))
