"""Paints the night street behind the window of the counter: rain, lamps and wet asphalt, out of focus.
   python3 tools/paint_street.py [hospital|dark|campus|station|tower|taxi|hill]        (needs numpy and pillow)
Without a word it is the street of Thomas. "hospital" is what Emma sees, "dark" the house of Sofi without light, "campus" the hostel of Mei,
"station" the last train of Leo, "tower" the radio of Nora before dawn, "taxi" the cab of Oscar, "hill" the way of Aya.
Everything is drawn here from scratch; no outside pictures are used. The drops on the glass are in game/shaders/rain.gdshader."""
import sys
import numpy as np
from PIL import Image, ImageDraw

PLACE = sys.argv[1] if len(sys.argv) > 1 else "street"
HOSPITAL = PLACE == "hospital"
W, H = 1600, 800
rng = np.random.default_rng({"street": 11, "hospital": 5, "dark": 23, "campus": 31, "station": 43, "tower": 59, "taxi": 61, "hill": 73}[PLACE])
SKY = {"tower": "3a3a5e", "hill": "1d2f4a", "station": "182238"}.get(PLACE, "1c2a44")
# How many windows are lit, and in which colours.
LIT = {"dark": 0.02, "campus": 0.42, "tower": 0.10, "hill": 0.20}.get(PLACE, 0.26)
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
    light[y] = lin(SKY) * (0.35 + 0.75 * min(y / GROUND, 1.0))
# Houses across the street, floor by floor.
x = -20
while x < W:
    w = int(rng.integers(170, 300))
    top = int(rng.integers(-60, 150))
    shape("rectangle", (x, top, x + w, GROUND), ["0f1626", "131c30", "0c1220"][rng.integers(3)], 1.0)
    for wy in range(top + 30, GROUND - 150, 62):
        for wx in range(x + 18, x + w - 34, 46):
            if rng.random() < LIT:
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
if PLACE == "campus":
    # A hostel where half of the windows still learn.
    shape("rectangle", (420, -20, 1250, GROUND), "2a2233", 1.0)
    for floor in range(6):
        for k in range(11):
            if rng.random() < 0.55:
                shape("rectangle", (450 + k * 72, 10 + floor * 78, 450 + k * 72 + 46, 10 + floor * 78 + 46), ["ffd79a", "ffe9c4", "c7b2ff", "9fe0d0"][rng.integers(4)], float(rng.uniform(0.5, 1.7)))
if PLACE == "station":
    # Rails on a bridge, and the last train is gone.
    shape("rectangle", (0, 236, W, 300), "0b0f1a", 1.0)
    for k in range(9):
        shape("rectangle", (k * 200 - 20, 300, k * 200 + 26, GROUND), "0c111d", 1.0)
    for k in range(16):
        shape("rectangle", (40 + k * 100, 206, 88 + k * 100, 222), "bfe0ff", 1.3)
    shape("rectangle", (860, 120, 1330, 196), "2f64d8", 1.9)
    shape("ellipse", (886, 128, 946, 188), "ffffff", 2.2)
if PLACE == "tower":
    for k, (y0, y1) in enumerate(((-40, 160), (160, 330), (330, GROUND))):
        shape("polygon", (980 - 8 - k * 22, y1, 980 + 8 + k * 22, y1, 980 + 4 + k * 14, y0, 980 - 4 - k * 14, y0), "11131f", 1.0)
    glow(800, GROUND, 900, 190, "ff8a5a", 0.55)
if PLACE == "hill":
    # The road climbs, lamp after lamp.
    shape("polygon", (0, GROUND, W, GROUND, W, 90, 1240, 120, 900, 260, 520, 420), "0e1626", 1.0)
    for k in range(9):
        t = k / 8
        x, y, r = 380 + 1120 * t, 470 - 400 * t ** 1.2, 11 - 5 * t
        shape("ellipse", (x - r, y - r, x + r, y + r), "ffca80", 30)
if PLACE == "taxi":
    shape("rectangle", (1010, GROUND - 74, 1400, GROUND - 18), "f2b21c", 1.7)
    shape("polygon", (1070, GROUND - 74, 1330, GROUND - 74, 1290, GROUND - 132, 1112, GROUND - 132), "c98d12", 1.2)
    shape("polygon", (1092, GROUND - 78, 1306, GROUND - 78, 1278, GROUND - 124, 1124, GROUND - 124), "1a2436", 1.0)
    shape("rectangle", (1160, GROUND - 158, 1240, GROUND - 134), "ffe9a0", 9.0)
# Shop fronts at street level.
for x0, w, tone, much in ((40, 250, "ffb060", 1.5), (420, 190, "4fd0c0", 0.8), (930, 270, "ff9440", 1.3), (1330, 210, "ff5a7a", 0.8)) if PLACE == "street" else {
        "dark": ((980, 250, "ff9440", 0.5),), "campus": ((60, 220, "ffb060", 1.1), (1310, 230, "9a7aff", 0.9)), "station": ((80, 220, "4fd0c0", 0.9), (640, 240, "ffb060", 1.3)),
        "tower": ((120, 210, "ff9440", 0.9),), "taxi": ((60, 260, "ff5a7a", 0.9), (460, 230, "ffb060", 1.2)), "hill": ((40, 210, "ffb060", 1.3),)}[PLACE] if not HOSPITAL else ((40, 230, "ffb060", 1.2), (1360, 200, "4fd0c0", 0.6)):
    shape("rectangle", (x0, GROUND - 118, x0 + w, GROUND - 14), tone, much)
    shape("rectangle", (x0 - 8, GROUND - 146, x0 + w + 8, GROUND - 122), tone, much * 0.45)
    for k in range(1, 4):
        shape("rectangle", (x0 + w * k // 4 - 3, GROUND - 118, x0 + w * k // 4 + 3, GROUND - 14), "0a0e18")
# Lamps, cars and a traffic light: bright points that turn into discs.
for x, y, r, tone, much in ((160, 150, 11, "ffca80", 30), (640, 120, 11, "ffca80", 30), (1130, 140, 11, "ffca80", 30), (1500, 120, 11, "ffca80", 30),
                            (300, 536, 9, "ffffff", 26), (356, 536, 9, "ffffff", 26), (760, 540, 8, "ff2a1c", 26), (812, 540, 8, "ff2a1c", 26),
                            (1240, 538, 9, "fff0d8", 24), (1290, 538, 9, "fff0d8", 24), (884, 330, 8, "ff3a20", 26), (1420, 380, 7, "38e08a", 18)) if PLACE == "street" else {
        "dark": ((330, 180, 11, "ffca80", 26), (1330, 160, 11, "ffca80", 26), (700, 536, 9, "ffffff", 24), (752, 536, 9, "ffffff", 24), (1180, 250, 7, "ff3a20", 14)),
        "campus": ((200, 170, 11, "ffca80", 30), (1400, 180, 11, "ffca80", 30), (760, 540, 7, "38e08a", 16), (980, 538, 9, "ff2a1c", 20)),
        "station": ((420, 262, 9, "ff2a1c", 40), (1180, 420, 11, "ffca80", 26), (300, 420, 11, "ffca80", 26), (900, 536, 9, "ffffff", 22), (950, 536, 9, "ffffff", 22)),
        "tower": ((980, -4, 9, "ff2a1c", 60), (980, 160, 9, "ff2a1c", 50), (980, 330, 9, "ff2a1c", 40), (420, 240, 10, "ffca80", 24), (1340, 260, 10, "ffca80", 24), (620, 540, 8, "ffffff", 20)),
        "taxi": ((180, 150, 11, "ffca80", 30), (760, 130, 11, "ffca80", 30), (1500, 150, 11, "ffca80", 30), (1014, 516, 9, "ff2a1c", 40), (1396, 516, 10, "fff0d8", 40), (620, 330, 8, "ff3a20", 24)),
        "hill": ((150, 140, 11, "ffca80", 28), (520, 538, 7, "ff2a1c", 24), (1540, 60, 7, "ff3a20", 20))}[PLACE] if not HOSPITAL else (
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
for x, y, tone, much in ((160, 150, "ff9a40", 0.32), (640, 120, "ff9a40", 0.32), (1130, 140, "ff9a40", 0.32), (1500, 120, "ff9a40", 0.3), (1000, 480, "ff7a30", 0.2), (160, 480, "ff9a40", 0.2)) if PLACE == "street" else {
        "dark": ((330, 180, "ff9a40", 0.25), (1330, 160, "ff9a40", 0.25)), "campus": ((200, 170, "ff9a40", 0.3), (1400, 180, "ff9a40", 0.3), (820, 240, "ffc890", 0.14)), "station": ((1090, 160, "4a7cff", 0.4), (1180, 420, "ff9a40", 0.3), (300, 420, "ff9a40", 0.3)),
        "tower": ((980, 160, "ff3a30", 0.25), (420, 240, "ff9a40", 0.25), (1340, 260, "ff9a40", 0.25)), "taxi": ((1200, 420, "ffc040", 0.45), (180, 150, "ff9a40", 0.3), (760, 130, "ff9a40", 0.3)), "hill": ((420, 430, "ff9a40", 0.3), (900, 230, "ff9a40", 0.2), (150, 140, "ff9a40", 0.3))}[PLACE] if not HOSPITAL else (
        (120, 140, "ff9a40", 0.32), (1500, 130, "ff9a40", 0.32), (815, 430, "5a9cff", 0.30), (1200, 508, "3a7bff", 0.5)):
    glow(x, y, 190, 170, tone, much)
picture = light * 1.2
picture = np.clip(picture / (1 + picture * 0.35), 0, 1) ** (1 / 2.2)
picture += rng.normal(0, 0.004, picture.shape)
Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save("game/textures/%s.webp" % PLACE, quality=88)
