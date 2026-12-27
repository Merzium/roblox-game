"""The Celestial Spires: pale marble, night blue, gold, and a sun that broke one afternoon."""
import math
from forge import Forge
from carving import arch, block, clump, crack, hull, placed, rune, top

MARBLE, SHADE, NIGHT, DEEP, GOLD, ICE = "DDE4F4", "AEB9D8", "3E4E8C", "2A3568", "FFD978", "9BE8FF"
PALETTE = {"P": MARBLE, "S": NIGHT, "A": GOLD, "G": ICE}


def SpireOrrery():
    """The machine that moved the sky. The sun in the middle is broken, and it still turns."""
    f = Forge("SpireOrrery", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    block(f, "P", (15, 1, 15), sides=8, chips=1, bevel=.22, level=True, wobble=.006)
    block(f, f"P:{SHADE}", (11.6, 1, 11.6), (0, 1, 0), sides=8, chips=0, bevel=.2, level=True, wobble=.006)
    block(f, f"P:{NIGHT}", (5, 1.6, 5), (0, 2, 0), sides=8, chips=1, bevel=.18, taper=.8)
    for a in (0, 90, 180, 270):  # four arms rise and let go of the sun
        with placed(f, rot=(0, a + 45, 0)):
            f.tube(f"P:{GOLD}" if a != 180 else f"P:{SHADE}", [(0, 1.8, -4.6), (0, 4.6, -3.4), (0, 7.6, -1.6), (0, 10.4, -2.4)] if a != 180 else [(0, 1.8, -4.6), (0, 4.6, -3.4), (0, 6.6, -2.2)], [.8, .55, .5, 0] if a != 180 else [.8, .55, .5], sides=5, smooth=2, angle=30)
    for a in (0, 90, 180, 270):
        with placed(f, rot=(0, a, 0)):
            rune(f, "G", ("star", "moon", "eye", "flame")[a // 90], .62, (0, 2.8, -2.36), (12, 0, 0), width=.24, thick=.2)
    f.limb("Sun", (0, 15, 0), "spin,0,1,0,0.35;beat,0,1,0,1.1,0.04")
    f.ball("G:FFE08A", 4.6, (0, 15, 0), seg=10, rings=7)
    f.limb("Shell", (0, 15, 0), "spin,0,1,0,0.35;beat,0,1,0,0.7,0.1")
    for a, b, w in ((0, 20, 1), (70, -28, .9), (140, 30, 1.05), (215, -10, .85), (290, 34, .95), (250, -52, .7)):
        with placed(f, (0, 15, 0), (0, a, 0)):
            with placed(f, rot=(b, 0, 0)):
                hull(f, f"P:{GOLD}", [(x * w, y * w, z) for x, y in ((-1.5, -.9), (1.3, -1.2), (1.6, .8), (-.6, 1.5)) for z in (-2.75,)] + [(x * .8 * w, y * .8 * w, -3.35) for x, y in ((-1.5, -.9), (1.3, -1.2), (1.6, .8), (-.6, 1.5))], bevel=.12)
    # rings: tilted once, spinning round their own axes
    def ring(name, R, r, tilt, move, color, end, planets):
        f.limb(name, (0, 15, 0), move)
        with placed(f, (0, 15, 0), tilt):
            f.ring(color, R, r, seg=max(12, int(28 * (end / 360))), sides=4, start=0, end=end)
            for a, d, c in planets:
                x, y = math.cos(math.radians(a)) * R, math.sin(math.radians(a)) * R
                f.ball(c, d, (x, y, 0), seg=8, rings=6)
    ring("RingA", 10.6, .34, (90, 0, 0), "spin,0,1,0,0.22;sway,0,0,1,0.3,0.1", f"P:{GOLD}", 360, ((20, 2.6, f"P:{NIGHT}"), (190, 1.7, f"P:{MARBLE}")))
    ring("RingB", 8.3, .3, (0, 0, 20), "spin,0,1,0,-0.4", f"P:{SHADE}", 318, ((160, 1.9, "P:7C8CD0"),))
    ring("RingC", 6.1, .26, (0, 0, 0), "spin,1,0,0,0.55", f"P:{GOLD}", 360, ((70, 1.3, f"P:{MARBLE}"),))
    return f.finish(tris=1550, solid=[((14, 1, 14), (0, .5, 0)), ((10.8, 1, 10.8), (0, 1.5, 0)), ((4.6, 1.8, 4.6), (0, 2.8, 0))])


def _crystals(f, spec):
    for i, (x, z, r, h, rx, rz) in enumerate(spec):
        c = f.crystal(f"P:{('7FB6E8', '9CC8F0', '6A94D8')[i % 3]}", r, h, (x, -.2, z), (rx, i * 37, rz), sides=6, tip=.3)
        top(f, c, "DCF2FF", .12, .1)


def SpireCrystalA():
    f = Forge("SpireCrystalA", PALETTE, seed=3, wear=.12)
    f.limb("Body", (0, 0, 0))
    _crystals(f, ((0, .3, 1.55, 12.1, 3, -4), (-1.8, -.3, 1.1, 8.2, -4, 16), (1.9, -.4, 1.15, 7.0, -8, -20), (.3, -1.7, .85, 5.2, -22, -4), (.4, 2.0, .95, 6.2, 20, 6), (-2.6, 1.1, .7, 4.0, 14, 32), (2.8, 1.2, .6, 3.4, 18, -36)))
    f.lathe("G", [(2.6, .1), (1.7, .9), (.9, 1.5)], sides=8)
    f.rock(f"P:{SHADE}", (6.6, 1.9, 5.8), (0, .5, 0), seed=3, chips=14)
    f.crystal("G", .4, 2.4, (-.9, .8, -1.9), (-26, 0, 14), sides=5)
    f.crystal("G", .34, 1.9, (1.5, .8, -1.6), (-22, 0, -24), sides=5)
    return f.finish(tris=460, solid=[((5, 1.4, 4.6), (0, .7, 0)), ((3, 10, 3), (0, 5.6, .2)), ((2, 6, 2), (-2.4, 4, -.4), (0, 0, 16)), ((2, 5, 2), (2.6, 3.6, -.8), (0, 0, -20))])


def SpireCrystalB():
    f = Forge("SpireCrystalB", PALETTE, seed=5, wear=.12)
    f.limb("Body", (0, 0, 0))
    _crystals(f, ((.2, .2, .95, 6.2, -5, 9), (-1.0, .1, .7, 4.0, 4, 26), (1.2, -.2, .66, 3.6, -8, -28), (.2, -1.0, .5, 2.6, -30, 0), (.2, 1.2, .55, 3.0, 26, -6)))
    f.rock(f"P:{SHADE}", (3.8, 1.2, 3.4), (0, .3, 0), seed=5, chips=11)
    f.crystal("G", .26, 1.5, (-.6, .5, -1.1), (-28, 0, 22), sides=5)
    return f.finish(tris=300, solid=[((3, 1, 2.8), (0, .5, 0)), ((1.8, 5, 1.8), (0, 3, 0))])


def SpireArch():
    """A moon that somebody taught to be a door."""
    f = Forge("SpireArch", PALETTE, seed=4)
    f.limb("Body", (0, 0, 0))
    for s in (-1, 1):
        block(f, f"P:{SHADE}", (4.2, 1.2, 4.2), (s * 5.4, 0, 0), chips=1, bevel=.18)
        block(f, "P", (2.7, 5, 2.7), (s * 5.4, 1.2, 0), taper=.94, chips=1, bevel=.18)
        block(f, f"P:{GOLD}", (3.2, .7, 3.2), (s * 5.35, 6.2, 0), chips=0, bevel=.14)
        for q in (0, 180):
            with placed(f, (s * 5.4, 3.8, 0), (0, q, 0)):
                rune(f, "G", "star" if s > 0 else "moon", .8, (0, 0, -1.4), (-1.5, 0, 0), width=.22, thick=.16)
    arch(f, "P", 4.1, 4.4, 2.0, 2.4, 9, (0, 6.9, 0), bevel=.17, chips=0, key=1.15, skip=())
    f.limb("Moon", (0, 14.2, 0), "sway,0,1,0,0.6,0.35")
    f.ring(f"P:{GOLD}", 1.7, .34, (0, 14.0, 0), (0, 0, 0), seg=14, sides=4, start=125, end=415)
    f.limb("Star", (0, 14.2, 0), "spin,0,1,0,0.8;bob,0,1,0,1.2,0.12")
    f.lathe("G", [(0, 13.1), (.62, 14.1), (0, 15.1)], sides=4, angle=1)
    return f.finish(tris=1000, solid=[((3.6, 1.2, 3.6), (s * 5.4, .6, 0)) for s in (-1, 1)] + [((2.7, 7, 2.7), (s * 5.4, 4.2, 0)) for s in (-1, 1)] + [((2, 4.6, 2.3), (s * 4.5, 9, 0), (0, 0, s * 26)) for s in (-1, 1)] + [((6, 2.2, 2.3), (0, 12.3, 0))])


def SpireAngel():
    """No face: they could never agree on whose it was. One wing is still up there, waiting."""
    f = Forge("SpireAngel", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{SHADE}", (5, .9, 5), sides=8, chips=1, bevel=.16)
    block(f, f"P:{NIGHT}", (3.9, 1.3, 3.9), (0, .9, 0), sides=8, chips=0, bevel=.15, taper=.92)
    f.lathe("P", [(1.75, 2.1), (1.4, 4), (1.0, 6.6), (.92, 7.8), (1.15, 9), (.6, 9.9)], sides=16, folds=6, fold=.13, squash=.85)
    f.clay("P", [((0, 9.3, 0), (1.35, .62, .8)), ((0, 10.2, 0), (.42, .7, .42)), ((0, 11.4, -.1), (.82, 1.1, .85)), ((0, 11.7, .3), (.95, 1.0, .9)), ((0, 10.6, .75), (.6, 1.0, .5))], tris=170, soft=3)
    f.ball(f"P:{GOLD}", (1.15, 1.6, .5), (0, 11.25, -.75), seg=8, rings=6)
    crack(f, "G", [(.1, 12.0), (-.1, 11.5), (.15, 11.1), (0, 10.5)], .16, (0, 0, -1.02), thick=.1)
    with f.pair():
        f.tube("P", [(1.2, 9.3, -.1), (1.7, 7.9, -.5), (.45, 7.6, -1.5)], [.42, .4, .3], sides=6, smooth=2)
    f.ring("G", 1.5, .12, (0, 12.4, .55), (-14, 0, 0), seg=16, sides=4, start=-30, end=230)
    def wing(s, feathers):
        for i, (a, l) in enumerate(feathers):
            with placed(f, (s * .7, 8.8 + i * .12, .75 + i * .06), (0, s * -14, s * -a)):
                w = 1.0
                f.plate("P" if i % 2 else f"P:{SHADE}", [(-w * .4, 0), (w * .4, 0), (w * .62, l * .6), (w * .3, l * .9), (0, l), (-w * .4, l * .72)], .34, bevel=0)
    wing(1, ((22, 5.6), (42, 6.0), (62, 5.4), (84, 4.4), (106, 3.2)))
    wing(-1, ((48, 3.0), (72, 3.6), (98, 2.6)))
    return f.finish(tris=900, solid=[((4.6, 2.2, 4.6), (0, 1.1, 0)), ((2.8, 10, 2.4), (0, 7.2, 0))])


def SpireLamp():
    """A bit of star in a golden hand."""
    f = Forge("SpireLamp", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{SHADE}", (2.6, .7, 2.6), sides=6, chips=1, bevel=.12)
    block(f, f"P:{NIGHT}", (1.5, .8, 1.5), (0, .7, 0), sides=6, chips=0, bevel=.1, taper=.7)
    f.lathe("P", [(.42, 1.4), (.3, 3), (.28, 5), (.44, 5.7)], sides=6)
    f.lathe(f"P:{GOLD}", [(.4, 5.4), (.62, 5.7), (.3, 6.1)], sides=6)
    with f.pair():
        f.tube(f"P:{GOLD}", [(0, 5.8, 0), (1.15, 6.2, 0), (1.45, 7.5, 0), (.75, 8.8, 0)], [.26, .26, .22, 0], sides=5, smooth=2)
    f.limb("Star", (0, 7.4, 0), "spin,0,1,0,0.9;bob,0,1,0,1.4,0.12")
    f.lathe("G", [(0, 6.4), (.68, 7.4), (0, 8.5)], sides=4, angle=1)
    f.limb("Ring", (0, 7.4, 0), "spin,1,0,0,0.7")
    f.ring(f"P:{GOLD}", 1.02, .08, (0, 7.4, 0), (90, 0, 0), seg=14, sides=4)
    return f.finish(tris=420, solid=[((2.2, 1.4, 2.2), (0, .7, 0)), ((.9, 5, .9), (0, 3.8, 0))])


def SpireCloud():
    """Solid enough if you believe in it."""
    f = Forge("SpireCloud", {"P": "C9D4F0", "S": SHADE, "A": GOLD, "G": ICE}, seed=3, ground=.86)
    f.limb("Body", (0, 0, 0))
    c = f.clay("P:B4C2E8", [((0, 2.2, 0), (4.4, 2.6, 3.4)), ((-3.8, 1.7, -.3), (2.9, 1.8, 2.5)), ((4.1, 1.8, .2), (2.7, 1.9, 2.4)), ((1.7, 3.0, .7), (2.7, 2.0, 2.3)), ((-1.6, 2.7, -1.1), (2.4, 1.9, 2.0)), ((-6.0, 1.2, .4), (1.4, 1.1, 1.3)), ((1.9, 1.5, -2.2), (2.2, 1.5, 1.7)), ((6.2, 1.3, -.2), (1.2, 1.0, 1.1))], tris=300, soft=2, voxel=.34)
    top(f, c, "F4F7FF", .3, .25, .3)
    return f.finish(tris=320, solid=[((9, 3.6, 5.4), (0, 2, 0)), ((13, 2, 4), (0, 1.5, 0))])


def SpireRock():
    f = Forge("SpireRock", PALETTE, seed=5)
    f.limb("Body", (0, 0, 0))
    top(f, f.rock(f"P:{SHADE}", (6, 6.8, 5), (0, 2.8, 0), seed=21, chips=14), "F4F7FF", .5, .3)
    top(f, f.rock("P:8C9AC8", (3.2, 3.2, 3), (-2.7, 1.3, -1.2), seed=5, chips=12), "F4F7FF", .5, .3)
    f.crystal(f"P:{GOLD}", .5, 2.0, (2.2, .2, -1.9), (-14, 0, -24), sides=5)
    f.crystal("G", .4, 1.6, (1.4, .1, -2.4), (-26, 0, 8), sides=5)
    return f.finish(tris=320, solid=[((4.8, 5.4, 4), (0, 2.7, 0)), ((2.6, 2.6, 2.4), (-2.7, 1.3, -1.2))])


MODELS = {k.__name__: k for k in (SpireOrrery, SpireCrystalA, SpireCrystalB, SpireArch, SpireAngel, SpireLamp, SpireCloud, SpireRock)}
