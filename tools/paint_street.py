"""Paints the night street behind the window of the counter: rain, lamps and wet asphalt, out of focus.
   python3 tools/paint_street.py [hospital]        (needs numpy and pillow)
"hospital" is what Emma sees: the lit building where she works.
Everything is drawn here from scratch; no outside pictures are used. The drops on the glass are in game/shaders/rain.gdshader."""
import sys
import numpy as np
from PIL import Image, ImageDraw

HOSPITAL = "hospital" in sys.argv
W, H = 1600, 800
rng = np.random.default_rng(5 if HOSPITAL else 11)
light = np.zeros((H, W, 3), np.float32)
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
GROUND = 560


def lin(hexa):
    return (np.array([int(hexa[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0).astype(np.float32) ** 2.2


def shape(kind, box, colour, strength=1.0):
    mask = Image.new("L", (W, H))
    getattr(ImageDraw.Draw(mask), kind)(box, fill=255)
    m = np.asarray(mask, np.float32)[..., None] / 255
    light[:] = light * (1 - m) + lin(colour) * strength * m


def glow(x, y, rx, ry, colour, strength):
    light[:] += (np.exp(-((XX - x) / rx) ** 2 - ((YY - y) / ry) ** 2) * strength)[..., None] * lin(colour)


def lens(r):
    size = 2 * r + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    k = np.clip(r + 0.5 - np.hypot(xx, yy), 0, 1)
    k /= k.sum()
    h, w = H + size, W + size
    kf = np.fft.rfft2(k, (h, w))
    for c in range(3):
        pad = np.pad(light[..., c], r, mode="edge")
        light[..., c] = np.fft.irfft2(np.fft.rfft2(pad, (h, w)) * kf, (h, w))[2 * r:2 * r + H, 2 * r:2 * r + W]


for y in range(H):
    light[y] = lin("1c2a44") * (0.35 + 0.75 * min(y / GROUND, 1.0))
# Houses across the street, floor by floor.
x = -20
while x < W:
    w = int(rng.integers(170, 300))
    top = int(rng.integers(-60, 150))
    shape("rectangle", (x, top, x + w, GROUND), ["0f1626", "131c30", "0c1220"][rng.integers(3)], 1.0)
    for wy in range(top + 30, GROUND - 150, 62):
        for wx in range(x + 18, x + w - 34, 46):
            if rng.random() < 0.26:
                shape("rectangle", (wx, wy, wx + 26, wy + 38), ["ffb95e", "ffd79a", "ff9a4a", "a8c4ff"][rng.integers(4)], float(rng.uniform(0.25, 1.3)))
    x += w
if HOSPITAL:
    # One long building with cold even light: floors that never sleep, and the entrance for ambulances.
    shape("rectangle", (330, 20, 1290, GROUND), "18243a", 1.0)
    for floor in range(5):
        for k in range(17):
            lit = rng.random()
            if lit < 0.62:
                shape("rectangle", (356 + k * 54, 56 + floor * 74, 356 + k * 54 + 38, 56 + floor * 74 + 40), "cfe6ff" if lit < 0.5 else "ffe2b0", float(rng.uniform(0.35, 1.5)))
    shape("rectangle", (620, GROUND - 100, 1010, GROUND - 8), "dff0ff", 1.9)
    shape("rectangle", (600, GROUND - 134, 1030, GROUND - 108), "3f8dff", 2.6)
# Shop fronts at street level.
for x0, w, tone, much in ((40, 250, "ffb060", 1.5), (420, 190, "4fd0c0", 0.8), (930, 270, "ff9440", 1.3), (1330, 210, "ff5a7a", 0.8)) if not HOSPITAL else ((40, 230, "ffb060", 1.2), (1360, 200, "4fd0c0", 0.6)):
    shape("rectangle", (x0, GROUND - 118, x0 + w, GROUND - 14), tone, much)
    shape("rectangle", (x0 - 8, GROUND - 146, x0 + w + 8, GROUND - 122), tone, much * 0.45)
    for k in range(1, 4):
        shape("rectangle", (x0 + w * k // 4 - 3, GROUND - 118, x0 + w * k // 4 + 3, GROUND - 14), "0a0e18")
# Lamps, cars and a traffic light: bright points that turn into discs.
for x, y, r, tone, much in ((160, 150, 11, "ffca80", 30), (640, 120, 11, "ffca80", 30), (1130, 140, 11, "ffca80", 30), (1500, 120, 11, "ffca80", 30),
                            (300, 536, 9, "ffffff", 26), (356, 536, 9, "ffffff", 26), (760, 540, 8, "ff2a1c", 26), (812, 540, 8, "ff2a1c", 26),
                            (1240, 538, 9, "fff0d8", 24), (1290, 538, 9, "fff0d8", 24), (884, 330, 8, "ff3a20", 26), (1420, 380, 7, "38e08a", 18)) if not HOSPITAL else (
        (120, 140, 11, "ffca80", 30), (1500, 130, 11, "ffca80", 30), (1180, 508, 10, "3a7bff", 60), (1222, 508, 10, "3a7bff", 60), (1150, 540, 8, "ffffff", 24), (1262, 540, 8, "ff2a1c", 22),
        (420, 536, 9, "ffffff", 24), (474, 536, 9, "ffffff", 24), (300, 340, 8, "ff3a20", 24)):
    shape("ellipse", (x - r, y - r, x + r, y + r), tone, much)
# Wet asphalt: the street upside down, drawn out and dimmed.
for y in range(GROUND, H):
    back = GROUND - 1 - int((y - GROUND) * 2.1) % GROUND
    light[y] = light[back] * 0.42 * (1 - 0.5 * (y - GROUND) / (H - GROUND)) + lin("0d1322") * 0.4
soft = light[GROUND:].copy()
for k in range(1, 40):
    soft += np.roll(light[GROUND:], k, 0) + np.roll(light[GROUND:], -k, 0)
light[GROUND:] = soft / 79 * 1.3
lens(17)
lens(7)
for x, y, tone, much in ((160, 150, "ff9a40", 0.32), (640, 120, "ff9a40", 0.32), (1130, 140, "ff9a40", 0.32), (1500, 120, "ff9a40", 0.3), (1000, 480, "ff7a30", 0.2), (160, 480, "ff9a40", 0.2)) if not HOSPITAL else (
        (120, 140, "ff9a40", 0.32), (1500, 130, "ff9a40", 0.32), (815, 430, "5a9cff", 0.30), (1200, 508, "3a7bff", 0.5)):
    glow(x, y, 190, 170, tone, much)
picture = light * 1.2
picture = np.clip(picture / (1 + picture * 0.35), 0, 1) ** (1 / 2.2)
picture += rng.normal(0, 0.004, picture.shape)
Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save("game/textures/%s.webp" % ("hospital" if HOSPITAL else "street"), quality=88)
