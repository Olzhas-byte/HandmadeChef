"""Paints the cosy evening kitchen behind the stove, out of focus like in a photo.
   python3 tools/paint_room.py        (needs numpy and pillow)
Everything is drawn here from scratch; no outside pictures are used."""
import numpy as np
from PIL import Image, ImageDraw

W, H = 2048, 720
rng = np.random.default_rng(5)
light = np.zeros((H, W, 3), np.float32)  # linear light, may go far above 1
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def lin(hexa):
    return (np.array([int(hexa[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0).astype(np.float32) ** 2.2


def shape(kind, box, colour, strength=1.0, **more):
    mask = Image.new("L", (W, H))
    getattr(ImageDraw.Draw(mask), kind)(box, fill=255, **more)
    m = np.asarray(mask, np.float32)[..., None] / 255
    light[:] = light * (1 - m) + lin(colour) * strength * m


def glow(x, y, r, colour, strength):
    light[:] += (np.exp(-((XX - x) ** 2 + (YY - y) ** 2) / (2 * r * r)) * strength)[..., None] * lin(colour)


def lens(r):
    """A round blur: small bright things turn into discs, as behind a camera lens."""
    size = 2 * r + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    k = np.clip(r + 0.5 - np.hypot(xx, yy), 0, 1)
    k /= k.sum()
    h, w = H + size, W + size
    kf = np.fft.rfft2(k, (h, w))
    for c in range(3):
        pad = np.pad(light[..., c], r, mode="edge")
        light[..., c] = np.fft.irfft2(np.fft.rfft2(pad, (h, w)) * kf, (h, w))[2 * r:2 * r + H, 2 * r:2 * r + W]


# Dark wooden wall.
x = 0
while x < W:
    w = int(rng.integers(60, 96))
    shape("rectangle", (x, 0, x + w, H), ["4a2c1b", "54321f", "422617", "5b3823"][rng.integers(4)], float(rng.uniform(0.75, 1.1)))
    shape("rectangle", (x, 0, x + 3, H), "1a0e08")
    x += w

# The window on the left: blue dusk, trees, a few lights far away.
X0, X1, Y0, Y1 = 60, 760, -10, 470
for y in range(0, Y1):
    t = y / Y1
    light[y, X0:X1] = lin("5f86c4") * (0.75 + 0.55 * t)
for k in range(30):
    x = rng.integers(X0, X1 - 40)
    h = rng.integers(140, 330)
    shape("polygon", [(x - 46, Y1), (x + 46, Y1), (x, Y1 - h)], ["28405f", "33507a", "1f3350"][k % 3], 1.0)
for _ in range(16):
    x, y = rng.integers(X0 + 10, X1 - 10), rng.integers(250, 430)
    shape("ellipse", (x, y, x + 6, y + 6), ["ffbe6a", "ffd9a0"][rng.integers(2)], 14.0)
lens(9)
for x in range(X0, X1 + 1, 140):
    shape("rectangle", (x - 9, 0, x + 9, Y1), "20130d")
for y in (150, 320):
    shape("rectangle", (X0, y - 7, X1, y + 7), "20130d")
shape("rectangle", (X0 - 26, 0, X0 + 6, Y1 + 24), "3a2215")
shape("rectangle", (X1 - 6, 0, X1 + 26, Y1 + 24), "3a2215")
shape("rectangle", (X0 - 40, Y1, X1 + 40, Y1 + 30), "6b4128", 1.2)

# Shelves with jars, plates and copper pans.
for y, a, b in ((250, 900, 1960), (430, 900, 1960)):
    shape("rectangle", (a, y, b, y + 16), "8a5533", 1.3)
    x = a + 26
    while x < b - 70:
        w, h = int(rng.integers(34, 66)), int(rng.integers(56, 118))
        colour = ["d9a860", "b5482f", "e9dcc3", "7d8a4a", "c97a3a", "8fa9ad", "e3c07c"][rng.integers(7)]
        shape("rounded_rectangle", (x, y - h, x + w, y), colour, float(rng.uniform(0.55, 1.0)), radius=9)
        shape("rounded_rectangle", (x + 3, y - h - 12, x + w - 3, y - h + 6), ["caa05a", "4a2c1b"][rng.integers(2)], 1.0, radius=5)
        shape("rectangle", (x + 7, y - h + 16, x + 12, y - 12), "ffe9c8", 1.5)
        x += w + int(rng.integers(8, 46))
for i, x in enumerate((1010, 1130, 1260, 1700, 1820)):
    r = 34 + i * 4 % 13
    shape("rectangle", (x - 4, 446, x + 4, 500), "c97a4a", 0.8)
    shape("ellipse", (x - r, 490, x + r, 490 + 2 * r), "c96f3e", 1.1)
    shape("ellipse", (x - r * .5, 500, x + r * .1, 500 + r * .8), "ffd2a0", 1.4)
shape("rectangle", (0, 610, W, H), "3a2417", 1.0)

# Bulbs on cords, the warm light of the room.
bulbs = [(830, 120, 24), (1180, 70, 28), (1520, 130, 25), (1870, 80, 28), (420, 60, 22)]
for x, y, r in bulbs:
    glow(x, y, r * 9, "ff8a34", 0.22)
    glow(x, y, r * 3.2, "ffa040", 0.55)
    shape("rectangle", (x - 2, 0, x + 2, y - r), "0f0805")
    shape("ellipse", (x - r, y - r, x + r, y + r), "ffcf87", 9.0)
lens(12)
lens(5)

edge = 1 - 0.45 * np.clip(np.abs(XX / W - 0.5) * 2, 0, 1) ** 2.4
picture = light * 1.1 * edge[..., None]
picture = np.clip(picture / (1 + picture * 0.35), 0, 1) ** (1 / 2.2)
picture += rng.normal(0, 0.004, picture.shape)
Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save("game/textures/room.webp", quality=90)
