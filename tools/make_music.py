#!/usr/bin/env python3
"""Writes the music of the game note by note and plays it on sampled instruments into game/music.
Needs numpy, ffmpeg, fluidsynth and the sound font FluidR3 GM (MIT, see docs/credits.md):
    apt-get install fluidsynth fluid-soundfont-gm
Usage: python3 tools/make_music.py [evening kitchen midnight supper]

One tune goes through all four pieces: by day it walks, at night it thinks, at the last supper everybody plays it."""
import pathlib, struct, subprocess, sys, tempfile, wave
import numpy as np

RATE = 44100
OUT = pathlib.Path(__file__).parent.parent / "game" / "music"
FONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
TICKS = 480
rng = np.random.default_rng(12)

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note(name):
    """"F#4" -> 66"""
    pitch = NAMES[name[0]] + name.count("#") - name[1:].count("b")
    return pitch + 12 * (int(name[-1]) + 1)


# Chords without their root: that one belongs to the bass. [bass, fifth or another good low note, voices]
CHORDS = {
    "F": ["F2", "C3", "A3 C4 D4 G4"], "Dm": ["D2", "A2", "F3 A3 C4 E4"], "Gm": ["G2", "D3", "Bb3 D4 F4 A4"], "C": ["C2", "G2", "Bb3 D4 E4 A4"],
    "Am": ["A2", "E2", "G3 C4 E4 A4"], "D": ["D2", "A2", "F#3 C4 E4 A4"], "D-": ["D2", "A2", "F#3 C4 Eb4 A4"], "Cs": ["C2", "G2", "Bb3 D4 F4 G4"],
    "C7": ["C2", "G2", "Bb3 C4 E4 G4"], "Bb": ["Bb2", "F2", "A3 C4 D4 F4"], "Bbm": ["Bb2", "F2", "G3 Bb3 Db4 F4"], "A": ["A2", "E2", "G3 C#4 E4 A4"], "As": ["A2", "E2", "G3 D4 E4 A4"],
}
PART_A = ["F", "Dm", "Gm", "C", "Am", "D-", "Gm", "Cs C7"]
PART_B = ["Bb", "Bbm", "Am", "D", "Gm", "C", "F", "Cs"]
# The tune, bar by bar: beat, note, length in beats.
TUNE_A = [
    "0 C5 .8, 1 D5 .45, 1.5 F5 1.3, 3 A5 .9", "0 G5 1.4, 1.5 F5 .45, 2 E5 1.8", ".5 D5 .45, 1 F5 .45, 1.5 A5 .9, 2.5 Bb5 .45, 3 A5 .9", "0 G5 1.4, 1.5 E5 .45, 2 D5 1.8",
    "0 C5 .8, 1 D5 .45, 1.5 E5 1.3, 3 G5 .9", "0 F#5 1.4, 1.5 Eb5 .45, 2 D5 1.8", ".5 Bb4 .45, 1 D5 .45, 1.5 F5 .45, 2 A5 .9, 3 G5 .9", "0 F5 1.8, 2 E5 1.6"]
TUNE_B = [
    "0 D5 1.4, 1.5 F5 .45, 2 A5 .9, 3 C6 .9", "0 Bb5 1.4, 1.5 G5 .45, 2 F5 1.8", "0 E5 .8, 1 G5 .45, 1.5 C6 2.2", "0 A5 1.4, 1.5 F#5 .45, 2 E5 1.8",
    ".5 F5 .45, 1 A5 .45, 1.5 Bb5 .45, 2 D6 .9, 3 C6 .9", "0 A5 1.4, 1.5 G5 .45, 2 E5 1.8", "0 C5 .8, 1 D5 .45, 1.5 F5 2.3", ""]


class Piece:
    def __init__(self, bpm, swing=0.5):
        self.bpm, self.swing, self.bars, self.events = bpm, swing, 0, []

    def add(self, channel, beat, pitch, length, loud, loose=0.012):
        """A note. Eighths swing, and nobody plays like a machine."""
        whole = np.floor(beat)
        part = beat - whole
        part = part / 0.5 * self.swing if part < 0.5 else self.swing + (part - 0.5) / 0.5 * (1 - self.swing)
        at = max(whole + part + rng.normal(0, loose) * self.bpm / 60, 0)
        self.events.append((at, channel, note(pitch) if isinstance(pitch, str) else pitch, length, int(np.clip(loud + rng.normal(0, 4), 8, 120))))

    def chords(self, start, names):
        """[(first beat, beats, chord)] of these bars."""
        out = []
        for i, bar in enumerate(names):
            two = bar.split()
            out += [(start + i * 4 + k * 4 / len(two), 4 / len(two), CHORDS[one]) for k, one in enumerate(two)]
        return out

    def tune(self, channel, start, bars, loud, up=0, stretch=1.0, keep=1.0):
        for i, bar in enumerate(bars):
            for one in filter(None, (s.strip() for s in bar.split(","))):
                beat, name, length = one.split()
                if keep < 1.0 and rng.random() > keep:
                    continue
                self.add(channel, start + (i * 4 + float(beat)) * stretch, note(name) + up, float(length) * stretch, loud + (5 if float(beat) % 1 == 0 else 0))

    def midi(self, instruments, passes):
        """A MIDI file that plays the piece so many times over."""
        long = self.bars * 4
        raw = []
        for channel, (program, volume, side, room) in instruments.items():
            for message in ([0xC0 | channel, program], [0xB0 | channel, 7, volume], [0xB0 | channel, 10, side], [0xB0 | channel, 91, room], [0xB0 | channel, 93, 0]):
                raw.append((0, 0, bytes(message)))
        for turn in range(passes):
            for at, channel, pitch, length, loud in self.events:
                on = int((at + turn * long) * TICKS)
                raw.append((on, 2, bytes([0x90 | channel, pitch, loud])))
                raw.append((max(on + int(length * TICKS), on + 20), 1, bytes([0x80 | channel, pitch, 0])))
        raw.sort(key=lambda one: one[:2])
        track, now = bytearray(b"\x00\xff\x51\x03" + int(60e6 / self.bpm).to_bytes(3, "big")), 0
        for at, _, message in raw:
            gap, now = at - now, at
            parts = [gap & 0x7F]
            while gap := gap >> 7:
                parts.append(gap & 0x7F | 0x80)
            track += bytes(reversed(parts)) + message
        track += b"\x00\xff\x2f\x00"
        return b"MThd" + struct.pack(">IHHH", 6, 0, 1, TICKS) + b"MTrk" + struct.pack(">I", len(track)) + bytes(track)


def drums(piece, start, bars, loud, full=False):
    """Brushes: a swish on every beat, a tap on two and four."""
    for bar in range(bars):
        at = start + bar * 4
        for beat in range(4):
            piece.add(9, at + beat, 42 if beat % 2 else 51, 0.2, loud - 12)
            if rng.random() < 0.75:
                piece.add(9, at + beat + 0.5, 42, 0.1, loud - 24)
        for beat in (1, 3):
            piece.add(9, at + beat, 38, 0.2, loud - (4 if full else 12))
        piece.add(9, at, 36, 0.2, loud - 8)
        if full or bar % 2:
            piece.add(9, at + 2.5, 36, 0.2, loud - 16)


def walk(piece, channel, start, names, loud, busy=0.4):
    line = piece.chords(start, names)
    for i, (at, beats, chord) in enumerate(line):
        piece.add(channel, at, chord[0], min(beats, 2) * 0.92, loud)
        if beats > 2:
            piece.add(channel, at + 2, chord[1], 0.95 if rng.random() < busy else 1.8, loud - 8)
            if rng.random() < busy:
                # A half step into the next chord.
                ahead = note(line[(i + 1) % len(line)][2][0])
                piece.add(channel, at + 3.5, ahead - 1, 0.42, loud - 14)


def evening():
    """The menu. Warm electric piano, a vibraphone, brushes: the shop window at dusk."""
    piece = Piece(78, 0.60)
    for part, (names, tune) in enumerate([(PART_A, TUNE_A), (PART_B, TUNE_B), (PART_A, TUNE_A)]):
        start = part * 32
        for at, beats, chord in piece.chords(start, names):
            voices = chord[2].split()
            for i, one in enumerate(voices):
                piece.add(0, at + i * 0.03, one, beats * 0.55, 50 - i * 2)
            if beats > 2:
                for one in voices[1:]:
                    piece.add(0, at + 2.5, one, 0.9, 38)
        walk(piece, 1, start, names, 66)
        drums(piece, start, 8, 46)
        # The third time the tune is only remembered.
        piece.tune(2, start, tune, 60, 0, 1.0, 1.0 if part < 2 else 0.55)
    piece.bars = 24
    return piece, {0: (4, 96, 50, 60), 1: (32, 104, 64, 18), 2: (11, 82, 84, 78), 9: (40, 74, 64, 36)}


def kitchen():
    """Work at the board: a guitar with a light step, a clarinet that drops in now and then."""
    piece = Piece(104)
    for part, (names, tune) in enumerate([(PART_A, None), (PART_A, TUNE_A), (PART_B, TUNE_B), (PART_A, None)]):
        start = part * 32
        for at, beats, chord in piece.chords(start, names):
            voices = chord[2].split()
            for k, step in enumerate((0, 1.5, 3) if beats > 2 else (0, 1.5)):
                for i, one in enumerate(voices):
                    piece.add(0, at + step + i * 0.012, one, 0.9 if step != 1.5 else 1.2, 56 - k * 5 - i)
            piece.add(1, at, chord[0], 1.4, 66)
            if beats > 2:
                piece.add(1, at + 1.5, chord[1], 0.45, 50)
                piece.add(1, at + 2, chord[1], 1.4, 60)
                piece.add(1, at + 3.5, chord[0], 0.42, 46)
        for bar in range(8):
            for k in range(8):
                piece.add(9, start + bar * 4 + k * 0.5, 82, 0.1, 40 if k % 2 == 0 else 27)
            for beat in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2.5)):
                piece.add(9, start + bar * 4 + beat, 37, 0.1, 42)
        if tune:
            piece.tune(2, start, tune, 58, -12)
        else:
            # Small answers instead of the tune.
            for bar in (1, 3, 5) if part == 0 else (3, 5, 7):
                voices = names[bar].split()[-1]
                for k, one in enumerate(CHORDS[voices][2].split()[1:]):
                    piece.add(3, start + bar * 4 + 1.5 + k * 0.5, note(one) + 12, 0.6 + (k == 2) * 1.2, 46)
    piece.bars = 32
    return piece, {0: (24, 98, 46, 40), 1: (32, 98, 64, 14), 2: (71, 72, 80, 62), 3: (11, 64, 88, 80), 9: (0, 66, 70, 26)}


def midnight():
    """The counter at night: a piano that leaves room for words, strings far behind it."""
    piece = Piece(63)
    names = ["Dm", "Bb", "Gm", "As A", "Dm", "Bb", "Gm", "C", "F", "Dm", "Bb", "Bbm", "F", "D-", "Gm", "As A"]
    song = {0: "1 A4 .9, 2 C5 .9, 3 D5 .9", 1: "0 F5 3.4", 2: ".5 D5 .9, 1.5 F5 .9, 2.5 A5 1.4", 3: "0 G5 1.8, 2 E5 1.8", 4: "1 A4 .9, 2 C5 .9, 3 D5 .9", 5: "0 F5 1.8, 2 D5 1.8", 6: "1 Bb4 .9, 2 D5 .9, 3 F5 .9", 7: "0 E5 3.6",
            8: "0 C5 .9, 1 D5 .45, 1.5 F5 1.4, 3 A5 .9", 9: "0 G5 1.4, 1.5 F5 .45, 2 E5 1.9", 10: "1 D5 .9, 2 F5 .9, 3 A5 .9", 11: "0 G5 1.8, 2 F5 1.8", 12: "0 C5 .9, 1 D5 .45, 1.5 F5 2.4", 13: "2 Eb5 .9, 3 D5 .9", 14: "0 D5 1.8, 2 Bb4 1.8", 15: "0 A4 3.4"}
    for at, beats, chord in piece.chords(0, names):
        voices = [note(one) for one in chord[2].split()]
        low = note(chord[0])
        piece.add(0, at, low if low > 40 else low + 12, beats * 0.95, 44)
        steps = [voices[0], voices[1], voices[2], voices[3], voices[2], voices[1]] if beats > 2 else voices[:3]
        for k, one in enumerate(steps):
            piece.add(0, at + 0.5 + k * 0.5, one, 1.2, 30 + (k == 0) * 4, 0.02)
        for one in voices[:3]:
            piece.add(1, at, one, beats * 1.02, 34)
        piece.add(1, at, low, beats * 1.02, 32)
    piece.tune(2, 0, [song.get(i, "") for i in range(16)], 50)
    # The second time round a vibraphone answers in the gaps.
    piece.bars = 16
    for bar, name in ((1, "C6"), (5, "A5"), (7, "D6"), (12, "A5"), (15, "E6")):
        piece.add(3, bar * 4 + 2.5, name, 1.5, 34)
    return piece, {0: (0, 92, 54, 74), 1: (49, 54, 64, 90), 2: (0, 104, 72, 74), 3: (11, 66, 92, 96)}


def supper():
    """The last supper: everybody at one table, and everybody knows the tune."""
    piece = Piece(96, 0.60)
    for part, (names, tune) in enumerate([(PART_A, TUNE_A), (PART_A, TUNE_A), (PART_B, TUNE_B), (PART_A, TUNE_A)]):
        start = part * 32
        for at, beats, chord in piece.chords(start, names):
            voices = chord[2].split()
            for step in (0, 1.5, 3) if beats > 2 else (0, 1.5):
                for i, one in enumerate(voices):
                    piece.add(0, at + step + i * 0.01, one, 0.7 if step else 1.2, 54 - i * 2 - int(step) * 3)
            if part:
                for one in voices[:3]:
                    piece.add(4, at, note(one), beats * 1.0, 42)
        walk(piece, 1, start, names, 72, 0.6)
        drums(piece, start, 8, 56, part > 0)
        piece.tune([2, 3, 2, 3][part], start, tune, 66, [-12, 0, -12, 0][part])
        if part == 3:
            piece.tune(2, start, tune, 56, -12)
    piece.bars = 32
    return piece, {0: (0, 92, 48, 50), 1: (32, 104, 64, 18), 2: (71, 84, 80, 56), 3: (59, 58, 40, 64), 4: (48, 56, 64, 80), 9: (40, 82, 64, 36)}


def play(name, piece, instruments):
    """Three times over; the middle one is kept, so its start already hears the end of the one before."""
    long = piece.bars * 4 * 60 / piece.bpm
    with tempfile.TemporaryDirectory() as folder:
        song, sound = pathlib.Path(folder, "a.mid"), pathlib.Path(folder, "a.wav")
        song.write_bytes(piece.midi(instruments, 3))
        subprocess.run(["fluidsynth", "-ni", "-g", "0.5", "-r", str(RATE), "-o", "synth.reverb.room-size=0.55", "-o", "synth.reverb.level=0.7", "-F", str(sound), FONT, str(song)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(str(sound)) as file:
            data = np.frombuffer(file.readframes(file.getnframes()), "<i2").reshape(-1, 2) / 32768
    n = int(round(long * RATE))
    one = data[n:2 * n].copy()
    soft = int(0.08 * RATE)
    into = np.linspace(0, 1, soft)[:, None]
    one[:soft] = one[:soft] * into + data[2 * n:2 * n + soft] * (1 - into)
    # Softer on top and nothing below what a phone can play; as a ring, so the seam stays closed.
    pitch = np.fft.rfftfreq(n, 1 / RATE)[:, None]
    one = np.fft.irfft(np.fft.rfft(one, axis=0) / (1 + (pitch / 8500) ** 4) / (1 + (55 / np.maximum(pitch, 1)) ** 4), n, axis=0)
    # All pieces equally loud, and never near the top.
    one *= 0.085 / np.sqrt((one ** 2).mean())
    top = 0.70
    one = np.where(np.abs(one) > 0.5, np.sign(one) * (0.5 + (top - 0.5) * np.tanh((np.abs(one) - 0.5) / (top - 0.5))), one)
    OUT.mkdir(exist_ok=True)
    # The number of the stream is fixed, or the file would change with every run.
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", "-serial_offset", "7", "-map_metadata", "-1", str(OUT / f"{name}.ogg")], input=one.astype("<f4").tobytes(), check=True)
    return one


if __name__ == "__main__":
    ALL = {"evening": evening, "kitchen": kitchen, "midnight": midnight, "supper": supper}
    for name in sys.argv[1:] or ALL:
        rng = np.random.default_rng(12)
        one = play(name, *ALL[name]())
        print(f"{name}: {len(one) / RATE:.1f} s, peak {np.abs(one).max():.2f}, seam {np.abs(one[0] - one[-1]).max():.3f}, {(OUT / f'{name}.ogg').stat().st_size // 1024} KB")
