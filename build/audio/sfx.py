"""One-shot sounds in the key of the music (G major pentatonic; warnings use E minor). Level = RMS of the loudest 50 ms."""
import numpy as np
import instruments as I
from instruments import SR, hz, band, rng, t_of, edge


def lay(total, *events):
    """events: (at, sound, gain[, pan]) -> stereo"""
    out = np.zeros((2, int(total * SR)))
    for at, x, g, *pan in events:
        p = pan[0] if pan else 0
        i = int(at * SR)
        n = min(len(x), out.shape[1] - i)
        out[0, i : i + n] += x[:n] * g * np.cos((p + 1) * np.pi / 4)
        out[1, i : i + n] += x[:n] * g * np.sin((p + 1) * np.pi / 4)
    fade = int(0.04 * SR)
    out[:, -fade:] *= np.linspace(1, 0, fade)
    return out


def noise(sec, lo, hi, env):
    t = t_of(sec)
    return edge(band(rng.normal(size=len(t)), lo, hi) * env(t))


def sweep(sec, f0, f1, env, h2=0.3):
    t = t_of(sec)
    ph = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (t / t[-1])) / SR
    return edge((np.sin(ph) + h2 * np.sin(2 * ph)) * env(t))


def wind(sec):
    """A loop: the end is folded into the start so that the seam is not heard."""
    n, k = int(sec * SR), int(0.5 * SR)
    out = []
    for _ in range(2):
        x = band(rng.normal(size=n + k), 250, 1500)
        x *= 1 + 0.25 * np.sin(2 * np.pi * np.arange(n + k) / n)
        u = np.linspace(0, np.pi / 2, k)
        x[:k] = x[:k] * np.sin(u) + x[n:] * np.cos(u)
        out.append(x[:n])
    return np.stack(out)


def whoosh(sec, f0, f1, peak=0.5):
    """Filtered noise whose centre moves: overlapping bands, faded one into the next."""
    t = t_of(sec)
    u, out, src = t / t[-1], np.zeros(len(t)), rng.normal(size=len(t))
    for k in range(8):
        c = f0 * (f1 / f0) ** (k / 7)
        out += band(src, c * 0.7, c * 1.4) * np.exp(-(((u - k / 7) * 7) ** 2))
    return edge(out * np.sin(np.pi * u ** (np.log(0.5) / np.log(peak))) ** 2)


def arp(notes, gap, voice, g=1.0, start=0.0, dur=0.3):
    return [(start + i * gap, voice(hz(n), dur, 1.0), g * (0.8 + 0.2 * i / max(1, len(notes) - 1)), (i % 3 - 1) * 0.3) for i, n in enumerate(notes)]


def growl(sec, f, wob, hi, env):
    """Rough low voice: detuned saws under a moving formant."""
    t = t_of(sec)
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.06 * np.sin(2 * np.pi * wob * t))) / SR
    x = sum(np.sin(k * ph * d) / k for k in range(1, 9) for d in (1, 1.012))
    return edge(band(np.tanh(x * 1.6), 70, hi) * env(t), .02, .05)


def choir(sec, notes, env, breath=.12):
    """Airy vowel: soft partials around 700 and 1100 Hz with vibrato."""
    t, x = t_of(sec), 0
    for n in notes:
        for d in (-.004, .005):
            f = hz(n) * (1 + d + .006 * np.sin(2 * np.pi * (4.6 + d * 90) * t))
            ph = 2 * np.pi * np.cumsum(f) / SR
            x = x + sum(np.sin(k * ph) * np.exp(-((hz(n) * k - 850) / 700) ** 2) for k in range(1, 7))
    return edge((x / np.max(np.abs(x)) + breath * band(rng.normal(size=len(t)), 700, 4000)) * env(t), .05, .12)


swell = lambda sec, peak: (lambda t: np.sin(np.pi * np.clip(t / sec, 0, 1) ** (np.log(.5) / np.log(peak))) ** 1.3)
boom = lambda f: I.kick(1, f * 3, f, 5)
dec = lambda k: (lambda t: np.exp(-k * t))
coin = lambda f: edge(sum(a * np.sin(2 * np.pi * f * r * t_of(0.5)) * np.exp(-d * t_of(0.5)) for r, a, d in ((1, 1, 11), (2.76, .45, 16), (5.4, .2, 26))))

SFX = {
    "click": (lambda: lay(.13, (.004, I.wood(1, 1180), 1), (.004, I.marimba(hz("G5"), .1), .4)), .2),
    "open": (lambda: lay(.5, (0, whoosh(.2, 500, 2400), .5), *arp(["D5", "G5"], .06, I.marimba, 1, .03)), .17),
    "close": (lambda: lay(.42, (0, whoosh(.18, 2200, 500), .45), *arp(["G5", "D5"], .06, I.marimba, 1, .02)), .16),
    "coin": (lambda: lay(.5, (0, coin(hz("B6")), .7), (.055, coin(hz("E7")), 1)), .17),
    "coins": (lambda: lay(1.3, *[(i * .052, coin(hz(n)), .5 + .04 * i, (i % 5 - 2) * .25) for i, n in enumerate("G6 B6 D7 G6 E7 B6 D7 G7 E7 B7 G7 D7".split())], (.62, I.bell(hz("G6"), 1), .8), (0, I.shaker(1), .8)), .15),
    "feed": (lambda: lay(.55, (0, sweep(.12, 330, 190, dec(14)), 1), (.03, noise(.1, 900, 4200, dec(40)), 1.4), (.15, sweep(.1, 300, 170, dec(16)), .8), (.17, noise(.08, 1100, 4800, dec(45)), 1.2), (.26, I.kalimba(hz("D6"), .3), .5)), .2),
    "grow": (lambda: lay(1.1, (0, sweep(.42, 180, 620, lambda t: np.sin(np.pi * np.clip(t / .42, 0, 1)) ** 1.2), .55), *arp(["G4", "B4", "D5", "G5", "B5"], .075, I.marimba, 1, .06), (.44, I.bell(hz("D6"), .8), .6), (.4, I.snap(1), .35)), .2),
    # charge 1 s -> hit -> chord: lines up with Fx evolve timing
    "evolve": (lambda: lay(3.6, (0, whoosh(1.03, 260, 5200, .85), 1.5), (0, sweep(.98, 130, 780, lambda t: (t / .98) ** 2), .45),
                *arp("E4 G4 B4 E5 G5 B5 D6 F#6".split(), .115, I.kalimba, .5, .05), (1.0, I.tom(1, 62), 1.5), (1.0, noise(.9, 900, 9000, dec(5)), 1.2),
                *[(1.02, I.bell(hz(n), 2), .75, p) for n, p in (("G4", -.4), ("B4", .4), ("D5", -.2), ("G5", .2), ("B5", 0))],
                *arp("D6 G6 B6 D7".split(), .09, I.bell, .5, 1.22), *[(1.02, I.brass(hz(n), 1.3), .28, p) for n, p in (("G4", -.5), ("D5", .5), ("B4", 0))]), .24),
    "discover": (lambda: lay(2.4, *arp("D5 G5 A5 B5 D6".split(), .1, I.bell, .9), *[(.52, I.bell(hz(n), 2), .7, p) for n, p in (("G5", -.4), ("B5", .4), ("D6", 0), ("G6", 0))], (.5, noise(1, 5000, 13000, dec(4)), .5)), .2),
    "mutation": (lambda: lay(2.2, (0, whoosh(.5, 400, 6000, .8), .9), *[(.45 + i * .07, I.bell(hz(n), 1), .8, (i % 3 - 1) * .5) for i, n in enumerate("E5 G#5 B5 D#6 F#6 B6".split())], (.45, I.tom(1, 80), .8)), .21),
    "plant": (lambda: lay(.6, (0, I.kick(1, 210, 70, 14), 1), (.02, noise(.16, 500, 3000, dec(26)), 1.1), (.13, I.marimba(hz("G4"), .3), .6), (.2, I.marimba(hz("D5"), .3), .6)), .2),
    "gather": (lambda: lay(.4, (0, noise(.12, 1500, 6500, dec(30)), 1), (.03, sweep(.09, 420, 900, dec(12)), .9), (.1, I.kalimba(hz("B5"), .2), .7)), .18),
    "alarm": (lambda: lay(1.3, *[(i * .3 + k * .15, I.brass(hz(n), .13), 1) for i in range(4) for k, n in enumerate(("B5", "E5"))], *[(i * .3, I.tom(1, 110), .5) for i in range(4)]), .22),
    "steal": (lambda: lay(1.2, (0, whoosh(.32, 700, 3800, .7), 1), *arp("E4 G4 A4 A#4 B4".split(), .085, I.pluck, 1.1, .05), (.52, I.pluck(hz("E5"), .4), 1.1), (.52, I.snap(1), .5)), .2),
    "recovered": (lambda: lay(1.6, *arp("D5 G5 B5".split(), .09, I.marimba, 1), *[(.3, I.brass(hz(n), .7), .42, p) for n, p in (("G4", -.4), ("B4", .4), ("D5", 0))], (.3, I.bell(hz("G6"), 1), .6), (.3, I.snare(1), .3)), .2),
    "unlock": (lambda: lay(2.6, (0, I.tom(1, 60), 1.2), (0, whoosh(.7, 200, 2600, .8), .7), *[(.55, I.brass(hz(n), 1.3), .4, p) for n, p in (("G4", -.5), ("D5", .5), ("G5", 0))],
                *arp("G5 B5 D6 G6 B6".split(), .08, I.bell, .7, .55), (.55, I.tom(1, 74), 1)), .22),
    "error": (lambda: lay(.4, (0, I.marimba(hz("E4"), .2), 1), (.1, I.marimba(hz("D#4"), .2), 1), (0, I.wood(1, 330), .4)), .17),
    "quest": (lambda: lay(1.8, *arp("G5 D5 G5 B5".split(), .11, I.marimba, 1), *[(.46, I.bell(hz(n), 1.4), .7, p) for n, p in (("D6", -.3), ("G6", .3), ("B5", 0))], (.46, I.snap(1), .5)), .2),
    "event": (lambda: lay(2.4, *[(i * .2, I.tom(1, f), .9) for i, f in enumerate((74, 74, 92))], *[(.6, I.brass(hz(n), 1.2), .45, p) for n, p in (("E4", -.5), ("B4", .5), ("E5", 0))], (.6, I.brass(hz("G5"), 1.2), .4), (.6, noise(1.2, 3000, 11000, dec(3.5)), .4)), .22),
    "hit": (lambda: lay(.35, (0, I.kick(1, 260, 90, 16), 1), (0, noise(.09, 1200, 6000, dec(40)), .9), (.03, I.marimba(hz("G5"), .2), .5)), .2),
    "travel": (lambda: lay(1.1, (0, whoosh(.9, 300, 4200, .6), 1.2), *arp("G5 D6 A5 E6 B5 G6".split(), .08, I.bell, .4, .15)), .17),
    "shield": (lambda: lay(1.3, (0, sweep(.6, 220, 440, lambda t: np.sin(np.pi * t / .6)), .6), (.1, whoosh(.5, 600, 2600), .7), *[(.3, I.bell(hz(n), 1), .6, p) for n, p in (("D5", -.4), ("A5", .4))]), .18),
    "absorb": (lambda: lay(1.0, (0, whoosh(.7, 5000, 400, .7), 1.1), *arp("B6 G6 E6 D6 B5".split(), .1, I.bell, .4), (.66, I.kalimba(hz("G5"), .4), 1), (.66, I.bell(hz("D6"), .4), .5)), .19),
    # entrances: legendary, divine, forbidden, secret (its light breaks at 1.6 s, like UI/Reveal)
    "reveal": (lambda: lay(2.8, (0, whoosh(.36, 200, 3800, .85), 1), (.3, boom(46), 1.7), *[(.32, I.brass(hz(n), 1.6), .4, p) for n, p in (("E4", -.5), ("B4", .5), ("E5", -.2), ("G5", .2))],
                *arp("E5 G5 B5 E6 G6 B6".split(), .08, I.bell, .5, .34), (.3, noise(1.6, 3500, 12000, dec(3)), .5)), .23),
    "reveal_divine": (lambda: lay(3.6, (.05, choir(3.2, ("G4", "B4", "D5", "F#5"), swell(3.2, .25)), 1), (.05, I.bell(hz("G4"), 2), 1.2), *arp("G5 B5 D6 F#6 A6 B6 D7".split(), .13, I.bell, .5, .2), (0, noise(2.6, 6000, 14000, swell(2.6, .2)), .25)), .2),
    "reveal_forbidden": (lambda: lay(3.4, *[(i * .09, noise(.12, 700, 7000, dec(30)), 1.6, (-1) ** i * .6) for i in range(4)], (.36, boom(36), 2), (.3, growl(2.6, 58, 5, 900, swell(2.6, .2)), 1), (.36, choir(2.6, ("E4", "F4", "B4"), swell(2.6, .3)), .7)), .24),
    "reveal_secret": (lambda: lay(5.6, (0, growl(1.9, 41, 2, 420, swell(1.9, .85)), 1), (.1, whoosh(1.55, 120, 7000, .9), 1.1), (1.6, boom(32), 2.4), (1.6, noise(2.4, 2500, 13000, dec(2)), .8),
                (1.62, choir(3.6, ("E4", "B4", "E5", "G5", "D6"), swell(3.6, .2)), 1.3), *arp("E5 B5 D6 G6 F#6 B6 E7".split(), .17, I.bell, .55, 1.8)), .24),
    # voices
    "voice_infernal": (lambda: lay(1.1, (0, growl(.9, 74, 9, 1100, swell(.9, .3)), 1), (.05, noise(.9, 1800, 6000, lambda t: (rng.random(len(t)) > .9985) * 6.), 1), (0, whoosh(.8, 300, 1600), .5)), .16),
    "voice_celestial": (lambda: lay(1.3, (0, choir(1.2, ("D5", "A5"), swell(1.2, .35)), 1), (.1, I.bell(hz("D6"), .8), .4)), .14),
    "voice_void": (lambda: lay(1.3, (0, growl(1.2, 52, 1.6, 500, swell(1.2, .7)), 1), (.1, whoosh(1, 2600, 260, .7), .9)), .16),
    "voice_ancient": (lambda: lay(1.1, *[(i * .13, I.tom(1, f), .9) for i, f in enumerate((96, 74, 60))], (.02, growl(.8, 62, 3, 420, swell(.8, .4)), .7), (.0, noise(.5, 300, 1400, dec(8)), .7)), .17),
    "voice_machine": (lambda: lay(.9, *[(i * .11, I.wood(1, f), .9, (-1) ** i * .4) for i, f in enumerate((620, 830, 620))], (.33, sweep(.34, 180, 520, swell(.34, .6), .6), .6), (.3, noise(.4, 2500, 9000, dec(9)), .6)), .15),
    "voice_nightmare": (lambda: lay(1.2, (0, growl(1.0, 98, 13, 1500, swell(1.0, .25)), .7), (.08, choir(1.0, ("D#5", "E5", "A5"), swell(1.0, .4), .5), .8)), .15),
    # powers
    "dash": (lambda: lay(.5, (0, whoosh(.34, 900, 4800, .25), 1.3), (0, sweep(.16, 240, 620, dec(12)), .5), (.05, I.snap(1), .25)), .19),
    "leap": (lambda: lay(.45, (0, whoosh(.24, 1400, 6200, .3), .9), (0, sweep(.2, 300, 900, dec(9)), .6), (.07, I.kalimba(hz("D6"), .3), .5)), .17),
    "glide": (lambda: wind(3), .1),
    "sense": (lambda: lay(2, (0, sweep(.5, 200, 420, dec(5)), .8), *[(.12 + i * .22, I.bell(hz(n), 1.4), .8 - .2 * i, p) for i, (n, p) in enumerate((("G5", 0), ("G5", -.6), ("G5", .6)))], (.1, whoosh(1.2, 300, 3600, .3), .5)), .18),
    "veil": (lambda: lay(1.3, (0, whoosh(.9, 4200, 260, .35), 1), (.05, choir(1.1, ("E4", "B4"), swell(1.1, .3)), .5), (.3, I.bell(hz("E6"), .8), .3)), .16),
    # challenges
    "hop": (lambda: lay(.45, (0, sweep(.18, 260, 760, dec(9)), 1), (.02, noise(.22, 500, 3400, dec(16)), 1.2)), .19),
    "warn": (lambda: lay(.4, (0, I.pluck(hz("B5"), .15), 1), (.11, I.pluck(hz("B5"), .2), 1)), .18),
    "stones": (lambda: lay(1.1, *[(i * .13, boom(58 + 7 * i), .7) for i in range(4)], (0, noise(.8, 200, 1500, dec(4)), .8)), .19),
    **{f"seal{i}": (lambda n=n: lay(1.2, (0, I.bell(hz(n), 1), 1), (0, I.marimba(hz(n), .5), .8), (0, noise(.12, 3000, 9000, dec(30)), .3)), .19) for i, n in ((1, "E5"), (2, "G5"), (3, "B5"))},
    "lost": (lambda: lay(.9, *arp(["B4", "G4", "E4"], .13, I.marimba, 1), (.3, boom(52), .6)), .18),
    "tick": (lambda: lay(.12, (0, I.wood(1), 1)), .16),
    "eye": (lambda: lay(.9, (0, growl(.7, 70, 7, 1100, dec(5)), .8), (0, whoosh(.3, 400, 3200, .7), .8), (.16, I.brass(hz("F4"), .35), .5)), .2),
    "seen": (lambda: lay(1, *[(k * .11, I.brass(hz(n), .22), 1) for k, n in enumerate(("F5", "E5"))], (0, boom(60), 1)), .22),
    "won": (lambda: lay(1.7, *arp("G5 B5 D6 G6".split(), .08, I.marimba, 1), *[(.34, I.bell(hz(n), 1.2), .7, p) for n, p in (("B5", -.4), ("D6", .4), ("G6", 0))], (.32, I.snap(1), .5)), .21),
    # hidden things and races
    "chest": (lambda: lay(1.5, (0, I.wood(1), 1.1), (.05, sweep(.3, 140, 300, dec(6)), .7), (.2, noise(.7, 5000, 12000, dec(6)), .4), *arp("D5 G5 B5 D6 G6".split(), .06, I.kalimba, .8, .2)), .2),
    "memory": (lambda: lay(3, (0, choir(2.6, ("G4", "D5", "B5"), swell(2.6, .3)), .7), *arp("B5 A5 D6 G6".split(), .2, I.bell, .8)), .18),
    "memory_call": (lambda: lay(1.5, (0, I.bell(hz("B5"), .6), .7), (.22, I.bell(hz("A5"), .6), .7), (.44, I.bell(hz("D6"), 1), .9)), .13),
    "ring": (lambda: lay(.9, (0, I.bell(hz("G5"), .7), 1), (0, I.kalimba(hz("G6"), .4), .5), (0, whoosh(.22, 800, 5000, .4), .5)), .2),
    "medal": (lambda: lay(2.6, *arp("G4 B4 D5 G5".split(), .1, I.brass, .6), *[(.42, I.brass(hz(n), 1.4), .42, p) for n, p in (("G4", -.5), ("B4", .5), ("D5", -.2), ("G5", .2))], (.42, I.bell(hz("G6"), 1.6), .6), (.42, I.tom(1, 74), 1)), .22),
    # growing
    "level": (lambda: lay(1.7, *arp("G4 D5 G5 B5 D6".split(), .07, I.marimba, 1), (.36, I.bell(hz("G6"), 1.2), .7), (.36, I.bell(hz("D6"), 1.2), .6), (0, whoosh(.45, 300, 5200, .85), .5)), .2),
    "rank": (lambda: lay(3, (0, whoosh(.5, 200, 5200, .85), .9), (.46, boom(48), 1.6), *[(.48, I.brass(hz(n), 1.6), .42, p) for n, p in (("G4", -.5), ("D5", .5), ("G5", 0))], *arp("G5 B5 D6 G6 B6".split(), .09, I.bell, .6, .5)), .22),
    "power": (lambda: lay(2.2, (0, sweep(.6, 160, 660, lambda t: (t / .6) ** 1.5), .7), (.58, I.tom(1, 70), 1.3), *[(.6, I.bell(hz(n), 1.4), .7, p) for n, p in (("E5", -.4), ("B5", .4), ("E6", 0))]), .21),
    # hands and body
    "pick": (lambda: lay(.4, (0, I.kalimba(hz("G5"), .3), 1), (0, sweep(.09, 380, 760, dec(20)), .6)), .18),
    "heart": (lambda: lay(.5, (0, I.kick(1, 90, 48, 16), 1), (.17, I.kick(1, 80, 44, 16), .7)), .2),
    "land": (lambda: lay(.3, (0, I.kick(1, 130, 60, 26), .8), (0, noise(.12, 300, 1800, dec(28)), 1)), .15),
}
