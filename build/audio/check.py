#!/usr/bin/env python3
"""Measures the encoded files and writes assets/audio/cues.md. Exits 1 when a file misses its target."""
import re, subprocess, sys
import numpy as np
from score import CUES
from sfx import SFX
from synth import OUT, SR, NAMES

USE = dict(click="any button", open="panel opens", close="panel closes", coin="small collect", coins="big collect", feed="not used",
           grow="placed or stage up", evolve="evolution (hit at 1.0 s)", discover="rare find, new collection entry", mutation="new look of an entity", plant="planting", gather="gathering",
           alarm="your sanctuary is being robbed", steal="steal completed", recovered="entity recovered", unlock="area or land unlocked", error="refused action",
           quest="quest done", event="event starts", hit="event target hit", travel="portal", shield="shield up",
           dash="power: dash", leap="power: second jump", glide="power: wind of the glide (loops)", sense="power: sense", veil="power: veil",
           hop="an entity jumps away", warn="about to jump or to look", stones="the seal rises", seal1="first stone lit", seal2="second stone", seal3="third stone; further ones play it higher",
           lost="too late: seal or trial", tick="last seconds; power not ready", eye="the eye opens", seen="caught by the eye", won="an entity is won", chest="chest opens",
           memory="memory found", memory_call="song of a memory nearby", ring="trial ring (pitch climbs)", medal="trial finished", level="player level", rank="new look of the player",
           power="new power", pick="picking up (pitch climbs with the chain)", heart="heartbeat of a thief", land="landing",
           absorb="picking up: the entity spirals into the player", reveal="entrance: Legendary, Mythic", reveal_divine="entrance: Divine, Celestial", reveal_forbidden="entrance: Forbidden", reveal_secret="entrance: Secret (light breaks at 1.6 s)",
           **{"voice_" + o: f"voice of {o} entities" for o in ("infernal", "celestial", "void", "ancient", "machine", "nightmare")})
MODES = {"G major": "G A B C D E F#", "E dorian": "E F# G A B C# D", "E phrygian dominant": "E F G# A B C D G", "E minor / C lydian": "E F# G A B C D", "E minor": "E F# G A B C D D#"}


def decode(f):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-f", "f32le", "-ar", str(SR), "-ac", "2", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2)


def loud(f):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(f), "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True).stderr.decode()
    return tuple(float(re.findall(p, log)[-1]) for p in (r"I:\s+(-?[\d.]+) LUFS", r"Peak:\s+(-?[\d.]+) dBFS", r"LRA:\s+(-?[\d.]+) LU"))


def seam(x):
    """Step at the loop point against the 99.9th percentile step, and the level just before against just after."""
    m = x.mean(1)
    step = abs(m[0] - m[-1]) / np.percentile(np.abs(np.diff(m)), 99.9)
    n = SR // 5
    r = lambda a: 10 * np.log10(np.mean(a**2) + 1e-12)
    # high band energy in a 10 ms window across the seam: a click shows as a spike over its neighbours
    w = np.concatenate([m[-n:], m[:n]])
    hf = np.diff(w, 3) ** 2
    k = SR // 100
    e = np.array([hf[i : i + k].mean() for i in range(0, len(hf) - k, k)])
    mid = len(e) // 2
    return step, r(m[:n]) - r(m[-n:]), 10 * np.log10(e[mid - 1 : mid + 1].max() / np.percentile(e, 95))


def in_key(x, mode):
    m = x.mean(1)[: SR * 40]
    S = np.abs(np.fft.rfft(m * np.hanning(len(m)))) ** 2
    f = np.fft.rfftfreq(len(m), 1 / SR)
    ok = (f > 110) & (f < 1400)
    pc = np.round(69 + 12 * np.log2(f[ok] / 440)).astype(int) % 12
    c = np.bincount(pc, S[ok], 12)
    return c[[NAMES.index(n) for n in mode.split()]].sum() / c.sum()


rows, bad = [], []
for name, cue in CUES.items():
    x = decode(OUT / f"music_{name}.ogg")
    bars = sum(len(s[0].split()) for s in cue["sections"])
    want = bars * 240 / cue["bpm"]
    (i, pk, lra), (step, jump, click), key = loud(OUT / f"music_{name}.ogg"), seam(x), in_key(x, MODES[cue["key"]])
    if abs(i + 18) > 0.6 or pk > -0.8 or step > 1 or click > 6 or abs(len(x) / SR - want) > 0.001 or key < 0.93:
        bad.append(name)
    rows.append(f"| music_{name} | {cue['use']} | {cue['key']} | {cue['bpm']} | {bars} bars, {len(x)/SR:.1f} s, loop | {i:.1f} | {pk:.1f} | step {step:.2f}, click {click:+.1f} dB | 0 |")
    print(f"{name:8} {len(x)/SR:6.2f}s I={i:.1f} TP={pk:.1f} LRA={lra:.1f} seam step={step:.2f} level={jump:+.1f}dB click={click:+.1f}dB in-key={key:.3f}")
for name in SFX:
    x = decode(OUT / f"sfx_{name}.ogg")
    i, pk, _ = loud(OUT / f"sfx_{name}.ogg")
    ends = max(abs(x[0]).max(), abs(x[-1]).max())
    if pk > -0.8 or (ends > 0.02 and name != "glide"):  # the wind loops
        bad.append(name)
    rows.append(f"| sfx_{name} | {USE[name]} | E minor | - | {len(x)/SR:.2f} s | {'-' if i < -60 else f'{i:.1f}'} | {pk:.1f} | - | 0 |")
    print(f"{name:10} {len(x)/SR:5.2f}s I={i:.1f} TP={pk:.1f} ends={ends:.4f}")
(OUT / "cues.md").write_text("""# Cue sheet

Synthesised from code, no samples: `python3 build/audio/synth.py` then `python3 build/audio/check.py` (writes this file).
One family: G major / E minor, 96 BPM, the arena at 128 (4:3). Every track quotes the lobby motif D-G-A-B.
**Id 0 = not uploaded.** Upload each file in the Creator Dashboard (39 uploads), then put the ids in `src/client/Fx/SoundIds.luau`.
Until then SFX fall back to Roblox's built-in sounds and music stays silent.

| File | Use | Key | BPM | Length | LUFS | True peak dBFS | Loop seam | Asset id |
|---|---|---|---|---|---|---|---|---|
""" + "\n".join(rows) + "\n")
print("BAD:", bad or "none")
sys.exit(bool(bad))
