"""The Celestial Spires: pale marble, night blue, gold, and a sun that broke one afternoon."""
import math
from forge import Forge
from carving import arch, block, boulder, hull, placed, rune, top, vein

MARBLE, SHADE, NIGHT, GOLD, ICE = "DDE4F4", "AEB9D8", "4C5FA8", "FFD978", "9BE8FF"
PALETTE = {"P": MARBLE, "S": NIGHT, "A": GOLD, "G": ICE}


def SpireOrrery():
    """The machine that moved the sky. The sun in the middle is broken, and it still turns."""
    f = Forge("SpireOrrery", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    block(f, "P", (15, 1, 15), sides=8, chips=1, bevel=.22, level=True, wobble=.006)
    block(f, f"P:{SHADE}", (11.6, 1, 11.6), (0, 1, 0), sides=8, chips=0, bevel=.2, level=True, wobble=.006)
    block(f, f"P:{NIGHT}", (5, 1.6, 5), (0, 2, 0), sides=8, chips=1, bevel=.18, taper=.8)
    for i in range(6):  # a cup of golden claws; one is only stone now, and shorter
        with placed(f, rot=(0, i * 60 + 30, 0)):
            pts, r = [(0, 1.8, -4.5), (0, 3.8, -4.9), (0, 6.6, -6.4), (0, 9.8, -9.2)], [.85, .7, .6, 0]
            f.tube(f"P:{GOLD}" if i != 4 else f"P:{SHADE}", pts if i != 4 else pts[:3], r if i != 4 else r[:3], sides=4, smooth=2, angle=30)
    for a in (0, 90, 180, 270):
        with placed(f, rot=(0, a, 0)):
            rune(f, "G", ("star", "moon", "eye", "flame")[a // 90], .62, (0, 2.8, -2.3), (12, 0, 0), width=.24, thick=.2)
    f.lathe("G", [(1.5, 3.5), (.7, 4.6), (0, 7.6)], sides=6)
    f.limb("Sun", (0, 16.3, 0), "spin,0,1,0,0.35;beat,0,1,0,0.9,0.05")
    f.ball("G:FFD67A", 5.4, (0, 16.3, 0), seg=10, rings=7)
    for a, b, w in ((-20, 30, .95), (62, -30, .9), (125, 24, 1), (190, -14, .9), (255, 34, .9)):
        with placed(f, (0, 16.3, 0), (0, a, 0)):
            with placed(f, rot=(b, 0, 0)):
                plate = ((-1.9, -1.0), (1.4, -1.4), (2.0, .9), (-.7, 1.8))
                hull(f, "P:C8873C", [(x * w * k, y * w * k, z) for z, k in ((-2.7, 1), (-3.75, .85)) for x, y in plate], bevel=.2)
    def ring(name, R, r, tilt, move, color, end, planets):
        f.limb(name, (0, 16.3, 0), move)
        with placed(f, (0, 16.3, 0), tilt):
            f.ring(color, R, r, seg=max(10, int(20 * (end / 360))), sides=4, start=0, end=end, flat=1.5, angle=30)
            for a, d, c in planets:
                x, y = math.cos(math.radians(a)) * R, math.sin(math.radians(a)) * R
                f.ball(c, d, (x, y, 0), seg=7, rings=4)
    ring("RingA", 10.7, .36, (90, 0, 0), "spin,0,1,0,0.22;sway,0,0,1,0.3,0.1", f"P:{GOLD}", 360, ((20, 3.0, "P:5468B4"), (190, 2.0, f"P:{MARBLE}")))
    ring("RingB", 9.2, .34, (0, 0, 20), "spin,0,1,0,-0.4", f"P:{SHADE}", 318, ((160, 2.2, "P:8C9CE0"),))
    ring("RingC", 6.6, .3, (0, 0, 0), "spin,1,0,0,0.55", f"P:{GOLD}", 360, ((70, 1.5, f"P:{MARBLE}"),))
    return f.finish(tris=1800, solid=[((14, 1, 14), (0, .5, 0)), ((10.8, 1, 10.8), (0, 1.5, 0)), ((4.6, 1.8, 4.6), (0, 2.8, 0))])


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
        block(f, f"P:{SHADE}", (4.2, 1.2, 4.2), (s * 5.4, 0, 0), chips=0, bevel=.18)
        block(f, "P", (2.7, 5, 2.7), (s * 5.4, 1.2, 0), taper=.94, chips=1, bevel=.18)
        block(f, f"P:{GOLD}", (3.2, .7, 3.2), (s * 5.35, 6.2, 0), chips=0, bevel=.14)
        for q in (0, 180):
            with placed(f, (s * 5.4, 3.8, 0), (0, q, 0)):
                rune(f, "G", "star" if s > 0 else "moon", .8, (0, 0, -1.4), (-1.5, 0, 0), width=.22, thick=.16)
    arch(f, "P", 4.1, 4.4, 2.0, 2.4, 9, (0, 6.9, 0), bevel=.17, chips=0, key=1.15, skip=())
    f.limb("Moon", (0, 14.2, 0), "sway,0,1,0,0.6,0.35")
    f.ring(f"P:{GOLD}", 1.75, .42, (0, 14.1, 0), seg=12, sides=4, start=128, end=412)
    f.limb("Star", (0, 14.2, 0), "spin,0,1,0,0.8;bob,0,1,0,1.2,0.12")
    f.lathe("G", [(0, 13.1), (.62, 14.1), (0, 15.1)], sides=4, angle=1)
    return f.finish(tris=1150, solid=[((3.6, 1.2, 3.6), (s * 5.4, .6, 0)) for s in (-1, 1)] + [((2.7, 7, 2.7), (s * 5.4, 4.2, 0)) for s in (-1, 1)] + [((2, 4.6, 2.3), (s * 4.5, 9, 0), (0, 0, s * 26)) for s in (-1, 1)] + [((6, 2.2, 2.3), (0, 12.3, 0))])


def SpireAngel():
    """No face: they could never agree on whose it was. One wing is still up there, waiting."""
    f = Forge("SpireAngel", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{SHADE}", (5, .9, 5), sides=8, chips=1, bevel=.16)
    block(f, f"P:{NIGHT}", (3.9, 1.3, 3.9), (0, .9, 0), sides=8, chips=0, bevel=.15, taper=.92)
    f.lathe("P", [(1.75, 2.1), (1.4, 4), (1.0, 6.6), (.92, 7.8), (1.15, 9), (.6, 9.9)], sides=16, folds=5, fold=.14, squash=.85)
    f.clay("P", [((0, 9.3, 0), (1.35, .62, .8)), ((0, 10.2, 0), (.42, .7, .42)), ((0, 11.4, -.1), (.82, 1.1, .85)), ((0, 11.7, .3), (.95, 1.0, .9)), ((0, 10.6, .75), (.6, 1.0, .5))], tris=170, soft=3)
    mask = f.ball(f"P:{GOLD}", (1.3, 1.8, .7), (0, 11.25, -.72), seg=8, rings=5)
    vein(f, "G", [mask], [(.12, 12.0), (-.12, 11.6), (.16, 11.2), (-.02, 10.6)], .2, lift=.03)
    with f.pair():
        f.tube("P", [(1.2, 9.3, -.1), (1.7, 7.9, -.5), (.45, 7.6, -1.5)], [.5, .52, .36], sides=5, smooth=2)
    f.ring("G", 1.5, .12, (0, 12.4, .55), (-14, 0, 0), seg=12, sides=3, start=-30, end=230)
    def wing(s, feathers):
        for i, (a, l) in enumerate(feathers):
            with placed(f, (s * .7, 8.8 + i * .12, .75 + i * .06), (0, s * -14, s * -a)):
                w = 1.0
                f.plate("P" if i % 2 else f"P:{SHADE}", [(-w * .4, 0), (w * .4, 0), (w * .62, l * .6), (w * .3, l * .9), (0, l), (-w * .4, l * .72)], .34, bevel=0)
    wing(1, ((22, 5.6), (42, 6.0), (62, 5.4), (84, 4.4), (106, 3.2)))
    wing(-1, ((48, 3.0), (72, 3.6), (98, 2.6)))
    return f.finish(tris=1100, solid=[((4.6, 2.2, 4.6), (0, 1.1, 0)), ((2.8, 10, 2.4), (0, 7.2, 0))])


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
    return f.finish(tris=480, solid=[((2.2, 1.4, 2.2), (0, .7, 0)), ((.9, 5, .9), (0, 3.8, 0))])


def SpireCloud():
    """Solid enough if you believe in it."""
    f = Forge("SpireCloud", {"P": "C9D4F0", "S": SHADE, "A": GOLD, "G": ICE}, seed=3, ground=.86)
    f.limb("Body", (0, 0, 0))
    c = f.clay("P:CBD6F4", [((0, 2.2, 0), (4.4, 2.6, 3.4)), ((-3.8, 1.7, -.3), (2.9, 1.8, 2.5)), ((4.1, 1.8, .2), (2.7, 1.9, 2.4)), ((1.7, 3.0, .7), (2.7, 2.0, 2.3)), ((-1.6, 2.7, -1.1), (2.4, 1.9, 2.0)), ((-6.0, 1.2, .4), (1.4, 1.1, 1.3)), ((1.9, 1.5, -2.2), (2.2, 1.5, 1.7)), ((6.2, 1.3, -.2), (1.2, 1.0, 1.1))], tris=360, soft=1, voxel=.3)
    top(f, c, "F4F7FF", .2)
    return f.finish(tris=380, solid=[((9, 3.6, 5.4), (0, 2, 0)), ((13, 2, 4), (0, 1.5, 0))])


def SpireRock():
    f = Forge("SpireRock", PALETTE, seed=5, wear=.1)
    f.limb("Body", (0, 0, 0))
    top(f, boulder(f, f"P:{SHADE}", (6, 6.2, 5), (0, -.2, 0), seed=21, corners=13, bevel=.22, sharp=36, edge=1.08), "F4F7FF", .5)
    top(f, boulder(f, "P:8C9AC8", (3.4, 3.1, 3), (-2.7, -.2, -1.2), seed=5, corners=10, bevel=.14, sharp=36, edge=1.08), "F4F7FF", .5)
    f.crystal(f"P:{GOLD}", .5, 2.2, (1.7, -.2, -1.8), (-20, 0, -24), sides=5)
    f.crystal("G", .4, 1.8, (.9, -.2, -2.1), (-30, 0, 4), sides=5)
    return f.finish(tris=420, solid=[((4.8, 5.4, 4), (0, 2.7, 0)), ((2.6, 2.6, 2.4), (-2.7, 1.3, -1.2))])


MODELS = {k.__name__: k for k in (SpireOrrery, SpireCrystalA, SpireCrystalB, SpireArch, SpireAngel, SpireLamp, SpireCloud, SpireRock)}
