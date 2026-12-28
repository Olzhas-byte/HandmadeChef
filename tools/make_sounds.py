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


def chop(pitch):
    """A crisp bite of the vegetable, then the blade meets the wooden board."""
    t = time(0.26)
    bite = band(0.26, 1800, 6500) * fade(t, 0.002, 0.016)
    late = np.maximum(t - 0.028, 0)
    on = t >= 0.028
    knock = sum(a * np.sin(2 * np.pi * pitch * k * late) * np.exp(-late / d) for a, k, d in [(1, 1, 0.045), (0.55, 2.31, 0.024), (0.3, 4.1, 0.012)])
    tick = band(0.26, 900, 4000) * np.exp(-late / 0.006) * 0.5
    return ending(bite * 0.45 + on * np.minimum(late / 0.001, 1) * (knock + tick))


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
for i, pitch in enumerate([205, 228, 190]):
    save(f"chop_{i + 1}", chop(pitch), 0.75)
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
print(*sorted(p.name for p in OUT.glob("*.wav")))
