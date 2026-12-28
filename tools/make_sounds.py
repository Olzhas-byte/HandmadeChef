#!/usr/bin/env python3
"""Makes every sound of the game from plain formulas into game/sounds. Needs numpy.
Usage: python3 tools/make_sounds.py"""
import pathlib, wave
import numpy as np

RATE = 32000
OUT = pathlib.Path(__file__).parent.parent / "game" / "sounds"
rng = np.random.default_rng(7)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(seconds, low, high):
    """Noise between two pitches; its end flows into its start, so it can be looped."""
    n = int(RATE * seconds)
    wave_ = np.fft.rfft(rng.standard_normal(n))
    pitch = np.fft.rfftfreq(n, 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(pitch, 1)) ** 4) / (1 + (pitch / high) ** 4)
    out = np.fft.irfft(wave_ * keep, n)
    return out / np.abs(out).max()


def fade(t, attack, decay):
    return np.minimum(t / attack, 1) * np.exp(-t / decay)


def save(name, sound, peak):
    sound = sound / np.abs(sound).max() * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


def ending(sound):
    n = int(RATE * 0.01)
    sound[-n:] *= np.linspace(1, 0, n)
    return sound


def bubble(low, high, seconds):
    """Water closing over something: the pitch runs up while the sound dies."""
    t = time(seconds)
    pitch = low + (high - low) * (t / seconds) ** 0.7
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * fade(t, 0.004, seconds / 4.5)


def plop(low):
    drop = bubble(low, low * 2.3, 0.22)
    return ending(drop + band(0.22, 700, 3500) * fade(time(0.22), 0.002, 0.02) * 0.35)


def loop(seconds, count, low, high):
    """Many bubbles thrown over a ring of time: no seam when it starts again."""
    n = int(RATE * seconds)
    out = np.zeros(n)
    for _ in range(count):
        pitch = np.exp(rng.uniform(np.log(low), np.log(high)))
        one = bubble(pitch, pitch * rng.uniform(1.3, 2.0), rng.uniform(0.05, 0.14)) * rng.uniform(0.15, 1.0) ** 2
        np.add.at(out, (rng.integers(n) + np.arange(len(one))) % n, one)
    return out


def bars(notes, step, length):
    """Soft wooden bars, one after another."""
    t = time(step * (len(notes) - 1) + length)
    out = np.zeros(len(t))
    for i, note in enumerate(notes):
        late = np.maximum(t - i * step, 0)
        pitch = 440 * 2 ** ((note - 69) / 12)
        out += (t >= i * step) * np.minimum(late / 0.003, 1) * (np.sin(2 * np.pi * pitch * late) * np.exp(-late / 0.34)
            + 0.22 * np.sin(2 * np.pi * pitch * 3.93 * late) * np.exp(-late / 0.06))
    return ending(out)


OUT.mkdir(parents=True, exist_ok=True)
for i, low in enumerate([330, 420, 270]):
    save(f"plop_{i + 1}", plop(low), 0.6)
t = time(0.14)
save("thud", ending(np.sin(2 * np.pi * 150 * t) * fade(t, 0.002, 0.03) + band(0.14, 300, 1600) * fade(t, 0.002, 0.018) * 0.5), 0.5)
save("boil", loop(5.0, 520, 170, 900) + band(5.0, 90, 420) * 0.35, 0.6)
save("gas", band(4.0, 260, 1500), 0.4)
t = time(0.05)
save("tap", ending(np.sin(2 * np.pi * 620 * t) * fade(t, 0.002, 0.010)), 0.4)
save("cream", ending(bubble(150, 330, 0.2) + band(0.2, 300, 1200) * fade(time(0.2), 0.02, 0.05) * 0.3), 0.5)
t = time(0.34)
grains = np.zeros(len(t))
for start in rng.uniform(0, 0.24, 46):
    grains += (t >= start) * np.exp(-np.maximum(t - start, 0) / 0.003) * rng.uniform(0.2, 1)
save("sprinkle", ending(band(0.34, 2600, 8000) * grains), 0.35)
t = time(1.3)
save("spill", ending(band(1.3, 1500, 7000) * fade(t, 0.05, 0.35)), 0.5)
save("praise", bars([72, 76, 79, 84], 0.13, 1.3), 0.55)
save("order", bars([79, 84], 0.12, 0.9), 0.4)
# Frying: a steady hiss with drops of water snapping in the fat.
hiss = band(5.0, 2200, 7000) * 0.35
for start in rng.integers(0, len(hiss), 300):
    n = int(RATE * rng.uniform(0.002, 0.012))
    snap = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 4)) * rng.uniform(0.1, 1.0) ** 3
    np.add.at(hiss, (start + np.arange(n)) % len(hiss), snap * 0.9)
save("sizzle", hiss, 0.5)
t = time(0.22)
crack = band(0.22, 1500, 7000) * (np.exp(-t / 0.006) + (t > 0.05) * np.exp(-np.maximum(t - 0.05, 0) / 0.01) * 0.8)
save("egg", ending(crack + (t > 0.09) * np.sin(2 * np.pi * 190 * t) * np.exp(-np.maximum(t - 0.09, 0) / 0.03) * 0.5), 0.5)


# --- The knife and each vegetable: they must be told apart with closed eyes ------------------------

def crackle(seconds, count, low, high, spread, length=0.0022):
    """Fibres breaking one after another: many tiny snaps, crowded at the beginning."""
    n = int(RATE * seconds)
    out = np.zeros(n)
    for _ in range(count):
        start = int(min(rng.exponential(spread), seconds * 0.8) * RATE)
        size = min(int(RATE * length * rng.uniform(1.5, 6)), n - start)
        out[start:start + size] += rng.standard_normal(size) * np.exp(-np.arange(size) / (size / 4)) * rng.uniform(0.15, 1) ** 2
    pitch = np.fft.rfftfreq(n, 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(pitch, 1)) ** 4) / (1 + (pitch / high) ** 4)
    out = np.fft.irfft(np.fft.rfft(out) * keep, n)
    return out / np.abs(out).max()


def ring(t, pitch, decay):
    return np.sin(2 * np.pi * pitch * t) * np.exp(-t / decay)


def board(t, late, pitch, loud):
    """The edge stops on the wooden board, `late` seconds after the start."""
    after = np.maximum(t - late, 0)
    on = (t >= late) * np.minimum(after / 0.001, 1)
    return on * loud * (ring(after, pitch, 0.042) + 0.5 * ring(after, pitch * 2.31, 0.022) + 0.25 * ring(after, pitch * 4.1, 0.010))


for i in range(4):
    t = time(0.30)
    # Carrot: a dry snap of the whole root, bright splinters, a firm knock.
    snap = ring(t, 620 + 45 * i, 0.012) + 0.7 * ring(t, 1480 - 60 * i, 0.007)
    save(f"hard_{i + 1}", ending(crackle(0.30, 60, 1300, 8500, 0.013) * 0.85 + snap * 0.45 + board(t, 0.040, 200 + 14 * i, 0.75)), 0.8)
    # Cucumber: light and juicy, a crunch without a snap, a soft tap.
    juice = bubble(520 + 60 * i, 980 + 70 * i, 0.30) * 0.10
    save(f"crisp_{i + 1}", ending(crackle(0.30, 90, 2300, 6200, 0.019, 0.0016) * 0.75 + juice + board(t, 0.034, 235 + 12 * i, 0.38)), 0.62)
    # Tomato: no crunch at all, flesh giving way with little wet bubbles.
    flesh = band(0.30, 260, 1500) * fade(t, 0.012, 0.045) * 0.55
    wet = np.zeros(len(t))
    for low, start in zip(rng.uniform(260, 620, 4), rng.uniform(0.0, 0.09, 4)):
        one, at = bubble(low, low * 1.9, 0.07), int(start * RATE)
        wet[at:at + len(one)] += one
    save(f"soft_{i + 1}", ending(flesh + wet * 0.30 + board(t, 0.060, 175 + 10 * i, 0.30)), 0.55)
for i in range(3):
    t = time(0.09)
    save(f"tick_{i + 1}", ending(crackle(0.09, 12, 1600, 7500, 0.006)), 0.30)
    # The skin of a tomato gives in.
    save(f"pop_{i + 1}", ending(bubble(300 + 40 * i, 820 + 60 * i, 0.09) * 0.8 + band(0.09, 900, 4200) * fade(t, 0.001, 0.006) * 0.6), 0.42)
t = time(0.24)
save("dough", ending(band(0.24, 120, 700) * fade(t, 0.02, 0.04) * 0.6 + board(t, 0.045, 165, 0.6)), 0.5)


# --- The counter at night ---------------------------------------------------------------------------

t = time(1.9)
bell = np.zeros(len(t))
for start, loud in ((0.0, 1.0), (0.17, 0.55), (0.36, 0.30)):
    late = np.maximum(t - start, 0)
    for pitch, much, decay in ((2093, 1.0, 0.50), (3310, 0.55, 0.32), (5240, 0.30, 0.18), (6890, 0.16, 0.10)):
        bell += (t >= start) * loud * much * np.minimum(late / 0.002, 1) * np.sin(2 * np.pi * pitch * late) * np.exp(-late / decay)
save("bell", ending(bell), 0.32)
t = time(0.45)
china = sum(much * ring(t, pitch, decay) for pitch, much, decay in ((1240, 1.0, 0.09), (2870, 0.6, 0.06), (4310, 0.35, 0.035)))
save("plate", ending(board(t, 0.0, 130, 1.0) + china * 0.28), 0.5)
t = time(0.5)
save("fork", ending(sum(much * ring(t, pitch, decay) for pitch, much, decay in ((3150, 1.0, 0.11), (5480, 0.7, 0.08), (7900, 0.35, 0.04)))), 0.35)
# Rain: a soft even hiss, a deeper murmur of the street, and single drops on the glass.
rain = band(6.0, 900, 5200) * 0.5 + band(6.0, 90, 380) * 0.5
for start in rng.integers(0, len(rain), 260):
    one = bubble(rng.uniform(900, 2100), rng.uniform(1500, 3000), 0.03) * rng.uniform(0.05, 0.5) ** 2
    np.add.at(rain, (start + np.arange(len(one))) % len(rain), one)
save("rain", rain, 0.55)
print(*sorted(p.name for p in OUT.glob("*.wav")))
# A phone that lies on wood and trembles: two long buzzes with a rattle of the glass.
t = time(1.5)
on = ((t < 0.5) | ((t > 0.75) & (t < 1.25))).astype(float)
on = np.convolve(on, np.ones(400) / 400, mode="same")
hum = np.sign(np.sin(2 * np.pi * 158 * t)) * 0.5 + np.sin(2 * np.pi * 158 * t) + 0.35 * np.sin(2 * np.pi * 474 * t + 0.4)
rattle = band(1.5, 1400, 5200) * np.maximum(np.sin(2 * np.pi * 79 * t), 0) ** 6
save("phone", ending(on * (hum * 0.5 + rattle * 0.9)), 0.30)


# Leo's chorus: plucked strings, each one a noise that runs round and round and loses its edge (Karplus and Strong).
def pluck(note, seconds):
    period = int(round(RATE / (440 * 2 ** ((note - 69) / 12))))
    ring_ = np.convolve(rng.uniform(-1, 1, period), np.ones(3) / 3, mode="same")
    n = int(RATE * seconds)
    out = np.empty(n)
    for start in range(0, n, period):
        part = min(period, n - start)
        out[start:start + part] = ring_[:part]
        ring_ = 0.9965 * 0.5 * (ring_ + np.roll(ring_, 1))
    return out


step = 0.27
# A minor, F, C, G: broken chords with a small tune on top.
chords = [(45, 52, 57, 60, 64, 72), (41, 53, 57, 60, 65, 69), (48, 52, 55, 60, 64, 67), (43, 50, 55, 59, 62, 71)]
order = [0, 2, 3, 5, 4, 3, 5, 2]
song = np.zeros(int(RATE * (step * 33 + 2.6)))
for bar, chord in enumerate(chords):
    for i, string in enumerate(order):
        start = int(RATE * (step * (bar * 8 + i) + rng.uniform(0, 0.012)))
        one = pluck(chord[string], 2.4) * (1.0 if i % 4 == 0 else 0.62)
        song[start:start + len(one)] += one[:len(song) - start]
for i, note in enumerate((45, 57, 60, 64)):
    start = int(RATE * (step * 32 + i * 0.03))
    one = pluck(note, 2.5) * 0.9
    song[start:start + len(one)] += one[:len(song) - start]
end = int(RATE * 1.2)
song[-end:] *= np.linspace(1, 0, end) ** 2
save("guitar", song, 0.5)
