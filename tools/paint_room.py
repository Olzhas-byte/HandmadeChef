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


def leaves(x, y, spread, count, long, tones, down=0.0):
    """A plant: a bunch of pointed leaves round one place."""
    for _ in range(count):
        turn = rng.uniform(-np.pi, 0) if down == 0 else rng.uniform(0, np.pi) * down + rng.uniform(-np.pi, 0) * (1 - down)
        far = rng.uniform(0.1, 1) * spread
        cx, cy = x + np.cos(turn) * far, y + np.sin(turn) * far
        dx, dy = np.cos(turn) * long, np.sin(turn) * long + long * 0.25
        shape("polygon", [(cx, cy), (cx + dx * .5 - dy * .22, cy + dy * .5 + dx * .22), (cx + dx, cy + dy), (cx + dx * .5 + dy * .22, cy + dy * .5 - dx * .22)],
              tones[rng.integers(len(tones))], float(rng.uniform(0.6, 1.3)))


def candle(x, y, w, h):
    """A candle in a glass."""
    shape("rounded_rectangle", (x - w, y - h, x + w, y), "5a3a24", 0.8, radius=8)
    shape("rectangle", (x - w * .62, y - h * .55, x + w * .62, y - 3), "e0a060", 0.55)
    shape("ellipse", (x - w * .28, y - h * .95, x + w * .28, y - h * .5), "ffd890", 4.0)
    glow(x, y - h * .6, w * 3.0, "ff8a30", 0.16)


# Only the upper part of this picture is seen above the table: rows 20 to 330.
# Dark wooden wall.
x = 0
while x < W:
    w = int(rng.integers(58, 92))
    shape("rectangle", (x, 0, x + w, H), ["2a1a12", "301e14", "24160f", "35221a"][rng.integers(4)], float(rng.uniform(0.7, 1.1)))
    shape("rectangle", (x, 0, x + 3, H), "0d0705")
    x += w

# A tall window into the night: far lights of the city.
X0, X1, Y1 = 560, 1330, 268
for y in range(0, Y1):
    light[y, X0:X1] = lin("26344a") * (0.55 + 0.6 * y / Y1)
for k in range(26):
    x, h = int(rng.integers(X0, X1 - 60)), int(rng.integers(40, 190))
    shape("rectangle", (x, Y1 - h, x + int(rng.integers(34, 80)), Y1), ["141a26", "1a2231", "10151f"][k % 3], 1.0)
for _ in range(70):
    x, y, r = rng.integers(X0 + 10, X1 - 10), rng.integers(30, 250), rng.integers(2, 5)
    shape("ellipse", (x - r, y - r, x + r, y + r), ["ffb45a", "ffd9a0", "ff8f3c", "9fc4ff"][rng.integers(4)], float(rng.uniform(2, 11)))
lens(11)
for x in range(X0, X1 + 1, 192):
    shape("rectangle", (x - 11, 0, x + 11, Y1), "140c08")
shape("rectangle", (X0, 96, X1, 108), "140c08")
shape("rectangle", (X0 - 34, Y1, X1 + 34, Y1 + 26), "4a2f1f", 1.0)

# On the left a shelf with bottles and a lantern.
shape("rectangle", (0, 262, 560, 276), "4d3120", 1.0)
x = 14
while x < 520:
    w, h = int(rng.integers(20, 38)), int(rng.integers(60, 130))
    colour = ["3d2416", "5b2f1a", "2d3a26", "5a4326", "3a3f45"][rng.integers(5)]
    shape("rounded_rectangle", (x, 262 - h, x + w, 262), colour, float(rng.uniform(0.7, 1.4)), radius=8)
    shape("rectangle", (x + w * .34, 262 - h - 26, x + w * .66, 262 - h + 6), colour, 1.0)
    shape("rectangle", (x + 5, 262 - h + 12, x + 9, 250), "d9a266", 0.7)
    x += w + int(rng.integers(8, 40))
for x, y in ((96, 60), (300, 44), (468, 78)):
    glow(x, y, 80, "ff8a34", 0.10)
    shape("rectangle", (x - 1, 0, x + 1, y - 14), "0f0805")
    shape("ellipse", (x - 13, y - 13, x + 13, y + 13), "ffc070", 7.0)
leaves(640, 40, 130, 90, 62, ["2f4a22", "456a2c", "1f3317", "5a7d35"], 0.8)
leaves(700, 236, 46, 46, 60, ["2f4a22", "456a2c", "1f3317"])
shape("polygon", [(668, 236), (734, 236), (726, 268), (676, 268)], "6b4028", 1.0)
candle(806, 268, 22, 62)
candle(592, 268, 18, 48)
candle(1290, 268, 18, 50)

# A brick column.
B0, B1 = 1400, 1600
shape("rectangle", (B0, 0, B1, H), "2c1a13", 1.0)
for row in range(0, 24):
    y = row * 25
    for k in range(-1, 5):
        x = B0 + k * 52 + (26 if row % 2 else 0)
        a, b = max(x + 3, B0), min(x + 49, B1)
        if b > a:
            shape("rectangle", (a, y + 3, b, y + 22), ["7a4531", "86503a", "6a3a29", "935c42"][rng.integers(4)], float(rng.uniform(0.55, 1.0)))
light[:, B0:B1] *= (0.45 + 0.75 * np.exp(-((XX[:, B0:B1] - B0 - 60) / 90) ** 2) * np.exp(-((YY[:, B0:B1] - 60) / 170) ** 2))[..., None]

# A table with candles and plates by the wall.
glow(1840, 170, 190, "ff7a28", 0.16)
shape("rectangle", (1650, 236, 2048, 252), "8a5530", 1.2)
shape("rectangle", (1660, 252, 2048, 330), "2e1c12", 1.0)
for i in range(3):
    shape("rounded_rectangle", (1722, 226 - i * 9, 1796, 234 - i * 9), "cdbfae", 0.8, radius=4)
candle(1822, 236, 16, 40)
candle(1862, 236, 20, 60)
candle(1915, 236, 24, 84)
candle(1972, 236, 20, 54)
leaves(2030, 150, 60, 50, 60, ["2f4a22", "456a2c", "1f3317"])
lens(6)

# A brass lamp over the table, closer to us and so sharper.
glow(1490, 92, 210, "ff9a40", 0.26)
shape("rectangle", (1487, 0, 1493, 20), "120a06")
shape("pieslice", (1370, -22, 1610, 178), "8a5a2c", 0.9, start=180, end=360)
shape("pieslice", (1384, -14, 1500, 164), "e0a860", 0.9, start=180, end=262)
shape("ellipse", (1370, 66, 1610, 92), "ffbf6a", 3.2)
shape("ellipse", (1440, 70, 1540, 90), "ffe2b0", 9.0)

# The neon sign: a cook's hat, drawn with one glowing line.
def neon(points, wide, tone, much):
    mask = Image.new("L", (W, H))
    pen = ImageDraw.Draw(mask)
    pen.line(points, fill=255, width=wide, joint="curve")
    light[:] += (np.asarray(mask, np.float32) / 255)[..., None] * lin(tone) * much


def hat(cx, cy, s):
    line = [(-.55, .75), (-.60, .10)]
    for ox, oy, r, a, b in ((-.62, -.22, .36, 100, 285), (0, -.52, .42, 195, 345), (.62, -.22, .36, 255, 440)):
        line += [(ox + r * np.cos(np.radians(t)), oy + r * np.sin(np.radians(t))) for t in np.linspace(a, b, 24)]
    line += [(.60, .10), (.55, .75), (-.55, .75)]
    return [(cx + x * s, cy + y * s) for x, y in line], [(cx - .52 * s, cy + .48 * s), (cx + .52 * s, cy + .48 * s)]


glow(1660, 176, 62, "ff7a1c", 0.42)
for part in hat(1660, 176, 40):
    neon(part, 9, "ff8a1e", 2.6)
    neon(part, 4, "ffd98a", 5.0)
lens(3)
for part in hat(1660, 176, 40):
    neon(part, 3, "ffc870", 1.6)

edge = 1 - 0.30 * np.clip(np.abs(XX / W - 0.5) * 2, 0, 1) ** 2.4
picture = light * 1.25 * edge[..., None]
picture = np.clip(picture / (1 + picture * 0.35), 0, 1) ** (1 / 2.2)
picture += rng.normal(0, 0.004, picture.shape)
Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save("game/textures/room.webp", quality=90)
