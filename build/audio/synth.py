#!/usr/bin/env python3
"""Renders the whole soundtrack: python3 build/audio/synth.py [cue ...]  -> assets/audio/*.ogg + cues.md
Music is written into a circular buffer (tails wrap to the start), so a loop has no seam by construction."""
import re, subprocess, sys
from pathlib import Path
import numpy as np
import instruments as I
from instruments import SR, hz, band, rng
from score import CUES
from sfx import SFX

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "sus": (0, 5, 7)}
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def chord(name):
    root, q = re.match(r"([A-G]#?)(.*)", name).groups()
    r = NAMES.index(root)
    # voice every tone inside G3..F#4 so the chords connect with small steps
    tones = sorted(55 + (r + i - 7) % 12 for i in QUAL[q])
    return r, tones


def midi(m):
    return 440 * 2 ** ((m - 69) / 12)


class Track:
    def __init__(self, seconds):
        self.n = round(seconds * SR)
        self.buses = {}

    def add(self, bus, x, at, gain=1.0, pan=0.0):
        buf = self.buses.setdefault(bus, np.zeros((2, self.n)))
        i = np.arange(len(x)) + int(at * SR)
        for ch, g in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(buf[ch], i % self.n, x * gain * g * 1.2)


def reverb(x, seconds=1.9):
    """Stereo room by circular convolution with decaying noise."""
    t = np.arange(int(seconds * SR)) / SR
    out = np.zeros_like(x)
    for ch in (0, 1):
        ir = rng.normal(size=len(t)) * np.exp(-4.6 * t / seconds * 1.5) * np.clip((t - 0.018) * 80, 0, 1)
        ir = band(ir, 260, 4800)
        ir /= np.sqrt(np.sum(ir**2))
        full = np.zeros(x.shape[1])
        full[: len(ir)] = ir
        out[ch] = np.fft.irfft(np.fft.rfft(x[ch] * 0.75 + x[1 - ch] * 0.25) * np.fft.rfft(full), x.shape[1])
    return out


def render(cue):
    beat = 60 / cue["bpm"]
    bars = sum(len(s[0].split()) for s in cue["sections"])
    tr, bar0 = Track(bars * 4 * beat), 0
    inst = {k: getattr(I, cue[k]) for k in ("lead", "second", "arp")}
    for chords, melody, feel in cue["sections"]:
        lines = [b.split() for b in melody.replace("\n", " ").split("|")]
        prog = chords.split()
        assert len(lines) == len(prog), "melody and chords differ in length"
        for b, names in enumerate(prog):
            t0 = (bar0 + b) * 4 * beat
            parts = names.split("/")
            span = 4 / len(parts)
            for k, name in enumerate(parts):
                root, tones = chord(name)
                at = t0 + k * span * beat
                for j, m in enumerate(tones):
                    tr.add("pad", I.pad(midi(m), span * beat), at, 0.5, (-0.6, 0.5, 0.1, -0.2)[j])
                low = 28 + (root - 4) % 12  # E1..D#2, doubled an octave up so phones hear it
                pattern = [(0, 1.5, 1), (1.5, .5, .6), (2, 1.5, .85), (3.5, .5, .6)] if cue["bpm"] < 110 else [(i / 2, .45, 1 if i % 4 == 0 else .65) for i in range(8)]
                if feel == "break" and cue["bpm"] < 110:
                    pattern = [(0, 3, .9)]
                for p, d, v in pattern:
                    if p < span:
                        f = midi(low + (12 if (p in (1.5, 3.5) or low < 31) else 0))
                        tr.add("bass", I.bass(f, d * beat, v), at + p * beat)
                # broken chord: up, over the octave and back
                order = [0, 1, 2, len(tones) - 1, 0, 2, 1, 2]
                step = 0.5 if cue["bpm"] < 110 else 0.25
                for i in range(int(span / step)):
                    if feel == "break" and i % 2 and cue["bpm"] < 110:
                        continue
                    j = order[i % 8]
                    m = tones[j] + (12 if i % 8 in (0, 3, 4, 7) or cue["arp"] in ("bell", "kalimba") else 0)
                    v = (0.9 if i % 4 == 0 else 0.6) * rng.uniform(0.85, 1.05)
                    tr.add("arp", inst["arp"](midi(m), step * beat, v), at + i * step * beat + rng.uniform(0, 0.008), 1, 0.45 if i % 2 else -0.45)
            pos = 0.0
            for tok in lines[b]:
                note, d = tok.split(":")
                d = float(d)
                if note != "-":
                    v = (1.0 if pos % 2 == 0 else 0.82) * rng.uniform(0.92, 1.04)
                    at = t0 + pos * beat + rng.uniform(0, 0.006)
                    tr.add("lead", inst["lead"](hz(note), d * beat, v), at, 1, 0.08)
                    if feel == "full" and (pos % 1 == 0):
                        # second voice: the chord tone below the melody, an octave up on bells
                        m = round(69 + 12 * np.log2(hz(note) / 440))
                        _, tones = chord(parts[min(len(parts) - 1, int(pos / span))])
                        below = max(x + 12 * o for x in tones for o in range(-1, 4) if x + 12 * o < m - 2)
                        tr.add("second", inst["second"](midi(below), d * beat, v * 0.8), at, 1, -0.35)
                pos += d
            assert abs(pos - 4) < 1e-6, f"bar {bar0 + b + 1}: {pos} beats"
            grid = cue["drums"][("main", "full", "break").index(feel)]
            for i in range(16):
                c = grid[i % len(grid)]
                if c in I.DRUMS:
                    swing = 0.012 if i % 2 else 0
                    v = (1 if i % 4 == 0 else 0.72) * rng.uniform(0.85, 1.05)
                    pan = {"s": 0.4, "h": -0.35, "w": 0.5, "W": -0.5, "t": -0.3, "T": 0.3}.get(c, 0)
                    tr.add("drums", I.DRUMS[c](v), t0 + i * beat / 4 + swing, 1, pan)
        bar0 += len(prog)
    mix, send = np.zeros((2, tr.n)), np.zeros((2, tr.n))
    for bus, gain in cue["mix"].items():
        buf = tr.buses[bus]
        x = buf * gain / np.sqrt(np.mean(buf**2) + 1e-12) * 0.12  # bus RMS is the fader, whatever the instrument
        mix += x
        send += x * {"bass": 0.0, "drums": 0.35, "pad": 0.8}.get(bus, 1)
    mix += reverb(send) * cue["verb"] * 1.6
    return np.stack([band(ch, 34, 15000) + 0.6 * band(ch, 1400, 15000) for ch in mix])  # presence lift for phone speakers


def write(name, x, lufs=None):
    """Encode; for music measure the loudness first and apply one static gain (a dynamic normaliser would break the seam)."""
    wav = x.T.astype("<f4").tobytes()
    base = ["ffmpeg", "-hide_banner", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[0]), "-i", "-"]
    if lufs is not None:
        log = subprocess.run(base + ["-af", "ebur128=peak=true", "-f", "null", "-"], input=wav, capture_output=True).stderr.decode()
        gain = 10 ** ((lufs - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])) / 20)
        x = soft_limit(x * gain)
        wav = x.T.astype("<f4").tobytes()
    subprocess.run(base + ["-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], input=wav, capture_output=True, check=True)


def soft_limit(x, ceil=0.8):
    """Memoryless knee above `ceil`: sample-wise, so it cannot create a seam."""
    a = np.abs(x)
    return np.where(a > ceil, np.sign(x) * (ceil + (0.9 - ceil) * np.tanh((a - ceil) / (0.9 - ceil))), x)


if __name__ == "__main__":
    only = sys.argv[1:]
    OUT.mkdir(parents=True, exist_ok=True)
    for name, cue in CUES.items():
        if not only or name in only:
            write("music_" + name, render(cue), -18)
            print("music", name)
    if not only or "sfx" in only:
        for name, (fn, level) in SFX.items():
            x = np.atleast_2d(fn())
            n = int(0.05 * SR)
            loud = max(np.sqrt(np.mean(x[:, i : i + n] ** 2)) for i in range(0, x.shape[1], n // 2))
            write("sfx_" + name, soft_limit(x * level / loud))
        print("sfx", len(SFX))
