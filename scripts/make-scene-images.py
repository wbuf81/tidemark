#!/usr/bin/env python3
"""Makes Resources/scenes from four 1344x756 pictures: stars, nebula, earth, station.

    scripts/make-scene-images.py STARS NEBULA EARTH STATION

Prints the numbers SpaceScenes.swift needs. Needs Pillow and numpy.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "Resources/scenes/"
SCALE = 0.6  # about the size they are drawn at, so they don't shimmer


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(float)


def black(a, point):
    """Takes the grey out of the blacks: the pictures are added to what is behind them."""
    return np.clip((a - point) * 255 / (255 - point), 0, 255)


def save(a, name, scale=SCALE):
    im = Image.fromarray(a.round().astype("uint8"))
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    im.save(OUT + name, quality=88, subsampling=0)
    print(name, im.size)


def smooth(v, r):
    k = np.hanning(2 * r + 1)
    return np.convolve(np.pad(v, r, mode="edge"), k / k.sum(), "valid")


stars, nebula, earth, station = sys.argv[1:5]

save(black(load(stars), 8) * 1.0, "stars.jpg", 1)

# The gas: each column moved so its edge is level, then the ends blended into each other so it repeats.
a = black(load(nebula), 13)
h, w, _ = a.shape
light = np.asarray(Image.fromarray(a.max(2).astype("uint8")).filter(ImageFilter.GaussianBlur(14))).astype(float)
# Read from the foot up, so the wisps above don't count, and smoothed enough that the gas isn't sheared.
edge = smooth(np.array([h - np.argmax((light[::-1, x] < 30) & (np.arange(h) > h * 0.3)) for x in range(w)], float), 260)
level = int(round(edge.mean()))
tall = round(h * 1.4)  # more gas below, so it can be drawn small and still fill a full card
flat = np.zeros((tall, w, 3))
for x in range(w):
    up = int(round(edge[x])) - level
    ys = np.arange(tall) + up
    ys = np.where(ys < h, ys, 2 * h - 2 - ys)  # mirrored at the foot
    flat[:, x] = a[np.maximum(ys, 0), x]
fade = 220
t = np.linspace(0, 1, fade)[None, :, None]
tile = flat[:, : w - fade].copy()
tile[:, :fade] = flat[:, :fade] * t + flat[:, w - fade :] * (1 - t)
tile = 255 * (1 - np.exp(-tile * 1.9 / 255)) / (1 - np.exp(-1.9))  # brighter, without clipping
save(tile, "nebula.jpg")
lum = ((tile / 255) ** 2.2 @ [0.2126, 0.7152, 0.0722])[level:level + 420]
print("nebula: luminance median, 95th, 99th:", np.percentile(lum, [50, 95, 99]).round(3))
print("nebula: edge from", edge.min().round(), "to", edge.max().round())
print("nebula: level at", level / tall, "of its height")

# The planet: a circle fitted to its limb, and both ends faded along its radii so turned copies add up to one.
a = black(load(earth), 5)
xs, ys = [], []
for x in range(40, w - 10, 8):
    col = a[:, x, 2] - a[:, x, 1]
    col = np.convolve(col, np.ones(5) / 5, "same")
    hit = np.argmax(col > 14)
    if hit:
        xs.append(x), ys.append(hit)
xs, ys = np.array(xs, float), np.array(ys, float)
for _ in range(4):
    m = np.c_[xs, ys, np.ones_like(xs)]
    c = np.linalg.lstsq(m, xs**2 + ys**2, rcond=None)[0]
    cx, cy = c[0] / 2, c[1] / 2
    r = (c[2] + cx**2 + cy**2) ** 0.5
    off = np.abs(np.hypot(xs - cx, ys - cy) - r)
    keep = off < max(3 * np.median(off), 2)
    xs, ys = xs[keep], ys[keep]
gy, gx = np.mgrid[0:h, 0:w]
angle = np.arctan2(gx - cx, cy - gy)
top = cy - r - 40
lo, hi = np.arctan2(34 - cx, cy - top), np.arctan2(w - 1 - cx, cy - top)
band = 0.07
ramp = np.clip((angle - lo) / band, 0, 1) * np.clip((hi - angle) / band, 0, 1)
save(a * ramp[..., None], "earth.jpg")
print(f"earth: centre {cx / w:.4f} of its width, {cy / h:.4f} of its height; radius {r / h:.4f} of its height; "
      f"repeats every {hi - lo - band:.4f} rad; middle {(lo + hi) / 2:.4f}; {len(xs)} points, off by {np.median(off):.1f} px")

# The station, cut out: the black joined to the picture's edge goes, the black inside it stays.
im = Image.open(station).convert("RGB")
mask = im.convert("L").point(lambda v: 255 if v > 30 else 0).convert("L")
ImageDraw.floodfill(mask, (0, 0), 128)
mask = mask.point(lambda v: 0 if v == 128 else 255)
box = mask.getbbox()
im.putalpha(mask.filter(ImageFilter.GaussianBlur(0.7)))
im = im.crop(box)
im = im.resize((200, round(200 * im.height / im.width)), Image.LANCZOS)
im.save(OUT + "station.png", optimize=True)
print("station.png", im.size, box)
