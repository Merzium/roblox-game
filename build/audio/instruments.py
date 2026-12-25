"""Instruments and drums. Every voice returns a mono float array; the mixer adds it to a circular buffer."""
import numpy as np

SR = 44100
rng = np.random.default_rng(7)  # fixed seed: the same command always makes the same files
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    """'F#5' -> frequency"""
    semis = STEPS[name[0]] + name.count("#") - name.count("b") + 12 * (int(name[-1]) + 1)
    return 440 * 2 ** ((semis - 69) / 12)


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def band(x, lo=0, hi=SR / 2, soft=0.25):
    """Zero-phase band filter with soft shoulders (FFT, so circular)."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-9
    g = np.ones_like(f)
    if lo:
        g *= 1 / (1 + (lo / f) ** (1 / soft))
    if hi < SR / 2:
        g *= 1 / (1 + (f / hi) ** (1 / soft))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def edge(x, a=0.002, r=0.01):
    """Short fades so no voice starts or stops with a click."""
    n, m = max(1, int(a * SR)), max(1, int(r * SR))
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def marimba(f, dur, v=1.0):
    t = t_of(1.5)
    d = 3.2 + f / 260
    x = np.sin(2 * np.pi * f * t) * np.exp(-d * t)
    x += 0.32 * v * np.sin(2 * np.pi * 3.93 * f * t) * np.exp(-d * 3.6 * t)
    x += 0.10 * v * np.sin(2 * np.pi * 9.2 * f * t) * np.exp(-d * 9 * t)
    x += 0.10 * v * band(rng.normal(size=len(t)), 300, 3000) * np.exp(-160 * t)
    return edge(x) * v


def kalimba(f, dur, v=1.0):
    t = t_of(1.8)
    x = np.sin(2 * np.pi * f * t) * np.exp(-3.4 * t) + 0.18 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-5 * t)
    x += 0.22 * v * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-17 * t)
    x += 0.07 * band(rng.normal(size=len(t)), 1500, 6000) * np.exp(-200 * t)
    return edge(x) * v


def pluck(f, dur, v=1.0, bright=1.0, ring=1.0):
    """Nylon string: harmonics that die faster the higher they are, picked near the bridge."""
    t = t_of(min(2.4, 1.0 + ring))
    x = np.zeros_like(t)
    for n in range(1, 15):
        fn = f * n * (1 + 0.00006 * n * n)
        if fn > 9000:
            break
        amp = abs(np.sin(np.pi * n * 0.19)) / n ** (1.5 - 0.35 * bright * v)
        x += amp * np.sin(2 * np.pi * fn * t + n) * np.exp(-(1.9 + 0.75 * n) / ring * t)
    return edge(x, 0.0015) * v


def bell(f, dur, v=1.0):
    """Celesta / music box."""
    t = t_of(2.6)
    x = np.sin(2 * np.pi * f * t) * np.exp(-2.1 * t)
    for r, a, d in ((2.0, 0.35, 3), (3.0, 0.16, 5), (4.24, 0.14, 8), (6.8, 0.05, 14)):
        x += a * v * np.sin(2 * np.pi * r * f * t) * np.exp(-d * t)
    return edge(x) * v


def flute(f, dur, v=1.0):
    t = t_of(dur + 0.18)
    vib = 1 + 0.0045 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.18) * 3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.sin(ph) + 0.24 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    x += 0.10 * band(rng.normal(size=len(t)), f * 0.8, f * 2.5)
    env = np.minimum(np.clip(t / 0.06, 0, 1), np.clip((t[-1] - t) / 0.16, 0, 1)) * (0.85 + 0.15 * np.exp(-6 * t))
    return x * env ** 1.3 * v * 0.8


def brass(f, dur, v=1.0):
    """Soft synth horn for the arena lead: the filter opens with the attack."""
    t = t_of(dur + 0.15)
    env = np.minimum(np.clip(t / 0.035, 0, 1), np.clip((t[-1] - t) / 0.13, 0, 1))
    x = np.zeros_like(t)
    vib = 0.004 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.2) * 4, 0, 1)
    for det in (-0.0035, 0.0035):
        ph = 2 * np.pi * np.cumsum(f * (1 + det + vib)) / SR
        for n in range(1, 16):
            if f * n > 8000:
                break
            x += np.sin(n * ph + n) / n * np.exp(-n * (0.16 + 0.55 * np.exp(-14 * t) + 0.12 * t / t[-1]))
    return x * env * v * 0.8


def pad(f, dur, v=1.0):
    """Warm pad: three detuned soft saws, slow in and out (tails overlap the next chord)."""
    t = t_of(dur + 0.9)
    env = np.minimum(np.clip(t / 0.55, 0, 1), np.clip((t[-1] - t) / 0.9, 0, 1))
    env = np.sin(env * np.pi / 2) ** 2
    x = np.zeros_like(t)
    for k, det in enumerate((-0.0042, 0.0007, 0.0039)):
        ph = 2 * np.pi * f * (1 + det) * t + k * 2.1 + 0.6 * np.sin(2 * np.pi * (0.21 + 0.05 * k) * t)
        for n in range(1, 9):
            if f * n > 5000:
                break
            x += np.sin(n * ph) / n ** 1.75
    return x * env * v * 0.33


def bass(f, dur, v=1.0):
    t = t_of(dur + 0.08)
    env = np.minimum(np.clip(t / 0.006, 0, 1), np.clip((t[-1] - t) / 0.08, 0, 1)) * (0.35 + 0.65 * np.exp(-3.2 * t))
    x = np.sin(2 * np.pi * f * t) + 0.42 * np.sin(4 * np.pi * f * t) * np.exp(-4 * t) + 0.2 * np.sin(6 * np.pi * f * t) * np.exp(-7 * t)
    return np.tanh(x * 1.1) * env * v


# ---- drums: name -> fn(velocity)
def kick(v=1.0, top=130, low=48, d=9):
    t = t_of(0.42)
    ph = 2 * np.pi * np.cumsum(low + (top - low) * np.exp(-38 * t)) / SR
    return edge(np.sin(ph) * np.exp(-d * t) + 0.12 * band(rng.normal(size=len(t)), 500, 4000) * np.exp(-220 * t)) * v


def shaker(v=1.0):
    t = t_of(0.11)
    return edge(band(rng.normal(size=len(t)), 5200, 12000) * np.minimum(t / 0.018, 1) * np.exp(-46 * t)) * v * 0.9


def hat(v=1.0):
    t = t_of(0.08)
    return edge(band(rng.normal(size=len(t)), 7500) * np.exp(-75 * t), 0.0008) * v * 0.7


def snap(v=1.0):
    t = t_of(0.2)
    n = band(rng.normal(size=len(t)), 1300, 4200)
    return edge(n * (np.exp(-55 * t) + 0.5 * np.exp(-70 * np.abs(t - 0.013))), 0.001) * v * 1.5


def snare(v=1.0):
    t = t_of(0.26)
    return edge(band(rng.normal(size=len(t)), 900, 8000) * np.exp(-19 * t) + 0.7 * np.sin(2 * np.pi * 186 * t) * np.exp(-24 * t), 0.001) * v


def wood(v=1.0, f=880):
    t = t_of(0.13)
    return edge((np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.42 * t)) * np.exp(-44 * t), 0.001) * v


def tom(v=1.0, f=92):
    t = t_of(0.55)
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.55 * np.exp(-26 * t))) / SR
    return edge(np.sin(ph) * np.exp(-7.5 * t) + 0.16 * band(rng.normal(size=len(t)), 200, 2500) * np.exp(-70 * t)) * v


def doum(v=1.0):
    return tom(v, 74)


def tek(v=1.0):
    t = t_of(0.14)
    return edge((0.6 * np.sin(2 * np.pi * 430 * t) + band(rng.normal(size=len(t)), 1800, 7000)) * np.exp(-42 * t), 0.0008) * v * 0.8


DRUMS = dict(k=kick, s=shaker, h=hat, p=snap, n=snare, w=wood, W=lambda v=1.0: wood(v, 660), t=tom, T=lambda v=1.0: tom(v, 122), D=doum, K=tek)
