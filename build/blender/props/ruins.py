"""The Whispering Ruins: wet stone, moss that eats everything slowly, jade light underneath."""
import math
from forge import Forge
from carving import arch, block, boulder, clump, drip, hull, placed, rune, top, vein

STONE, PALE, DEEP, MOSS, LEAF, BARK, JADE = "8790A2", "AAB2BE", "626B80", "5E8C5A", "86B870", "745A4E", "4FE0B4"
GOLD = "FFD978"
PALETTE = {"P": STONE, "S": BARK, "A": MOSS, "G": JADE}


def _leaves(f, size, pos, tris, seed, **o):
    top(f, clump(f, "P:4C7A54", size, pos, tris=tris, seed=seed, **o), LEAF, .3)


def RuinTreeA():
    """Tall, broad, older than the temple it stands on."""
    f = Forge("RuinTreeA", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    f.clay(f"P:{BARK}", [[(0, .5, 0), (-.5, 6, .2), 1.75, 1.15], [(-.5, 6, .2), (.4, 12, 0), 1.15, .95], [(.4, 12, 0), (0, 17, 0), .95, .5], [(0, 9, 0), (4.2, 13, -.8), .7, .42], [(-.2, 8, 0), (-4.2, 11.6, 1.0), .66, .42],
                 [(0, 1.4, 0), (3.2, .1, -1.0), 1.0, .4], [(0, 1.4, 0), (-2.9, .1, -1.5), 1.0, .4], [(0, 1.4, 0), (-.9, .1, 3.2), 1.0, .4]],
           cut=[((-.3, 4.6, -1.5), (.55, 1.0, .8))], tris=210, soft=3, rough=.15)
    f.ball("G", (.9, 1.6, .5), (-.25, 4.6, -.75), seg=6, rings=5)
    _leaves(f, (12, 7.6, 11), (.4, 18.2, 0), 200, 3)
    _leaves(f, (7.8, 5.4, 7), (5.2, 14.2, -1.2), 120, 5)
    _leaves(f, (7.2, 5.0, 6.8), (-5, 12.8, 1.2), 120, 7)
    for x, y, z, l in ((3.4, 13, -3.2, 3.4), (-6.4, 12, -.6, 2.6), (7, 13.2, .8, 2.8)):
        drip(f, "P:86B870", x, y, z, l, .22, 4)
    return f.finish(tris=1000, solid=[((2.6, 16, 2.6), (0, 8, 0)), ((9, 4, 8), (.4, 18.8, 0)), ((5.4, 2.8, 5), (5.2, 14.6, -1.2)), ((5, 2.8, 5), (-5, 13.2, 1.2))])


def RuinTreeB():
    """Bent by a wind that stopped blowing centuries ago."""
    f = Forge("RuinTreeB", PALETTE, seed=5)
    f.limb("Body", (0, 0, 0))
    f.clay(f"P:{BARK}", [[(-2, .3, 0), (-2.6, 3.4, 0), 1.5, 1.05], [(-2.6, 3.4, 0), (-.6, 7.4, .2), 1.05, .9], [(-.6, 7.4, .2), (3.2, 9.4, 0), .9, .62], [(3.2, 9.4, 0), (5.6, 11.6, -.4), .62, .42], [(.4, 8, 0), (-.2, 11.6, .6), .56, .4],
                 [(-2, 1, 0), (.6, .1, -.9), .85, .36], [(-2, 1, 0), (-4.6, .1, -.8), .85, .36], [(-2, 1, 0), (-2.2, .1, 2.6), .85, .36]], tris=230, soft=3, rough=.14)
    _leaves(f, (8.6, 5.6, 7.8), (5.4, 12.6, -.4), 190, 4)
    _leaves(f, (6.8, 5.0, 6.4), (-.8, 13.2, .8), 140, 9)
    for x, y, z, l in ((7.2, 11.2, -1.8, 3.2), (4.2, 11.2, -2.2, 2.2), (6.2, 11, 1.8, 2.6)):
        drip(f, "P:86B870", x, y, z, l, .22, 4)
    f.limb("Seeds", (4, 10, 0), "bob,0,1,0,1.1,0.2")
    for x, y, z in ((7.2, 7.5, -1.8), (4.2, 8.5, -2.2), (6.2, 7.9, 1.8)):
        f.lathe("G", [(0, -.42), (.3, 0), (0, .5)], (x, y, z), sides=5)
    return f.finish(tris=800, solid=[((2.2, 5, 2.2), (-2.3, 2.5, 0)), ((5.6, 1.8, 1.9), (0, 7.2, 0), (0, 0, 42)), ((6, 3, 5.6), (5.4, 13, -.4)), ((4.8, 2.6, 4.6), (-.6, 13.6, .8))])


def RuinHead():
    """The one they carved all this for. It fell on its cheek, and one eye still opens at dusk."""
    f = Forge("RuinHead", PALETTE, seed=4)
    f.limb("Body", (0, 0, 0))
    with placed(f, (0, 6.7, 1.4), (9, 10, 14)):
        skin = f.clay("P", [((0, 4.2, 1.4), (6.8, 7.0, 6.4)), ((0, 0, -.6), (6.3, 7.4, 5.5)), ((0, -6, -.8), (4.7, 3.6, 4.7)), ((-4.0, -2.0, -3.2), (2.0, 1.9, 1.9)), ((4.0, -2.0, -3.2), (2.0, 1.9, 1.9))],
                      cut=[((-3.0, 1.2, -6.2), (2.3, 1.35, 2.0), (0, 0, 5)), ((3.0, 1.2, -6.2), (2.3, 1.35, 2.0), (0, 0, -5)), ((6.6, 9.4, -2.4), (3.0, 3.4, 3.6)), ((-5.6, -5.6, -3.6), (1.5, 1.2, 1.5))], tris=400, soft=3, voxel=.42, rough=.12)
        vein(f, "G", [skin], [(5.6, 6.6), (4.4, 5.8), (4.8, 4.9), (3.4, 4.2)], .5)
        vein(f, "G", [skin], [(-5.2, -1.0), (-4.2, -2.2), (-4.6, -3.2), (-3.4, -4.4), (-3.6, -5.6)], .42)
        vein(f, "G", [skin], [(2.6, 7.2), (1.4, 5.0), (2.4, 3.2), (.6, 1.0), (1.2, -1.4)], .5, back=True)
        top(f, skin, MOSS, .8, .3, .3)
        # chiselled features: nose, brows, lips
        hull(f, f"P:{PALE}", [(s * x, y, z) for s in (-1, 1) for x, y, z in ((.5, 4.0, -5.6), (.45, 3.4, -6.6), (.5, -.6, -8.5), (1.0, -1.7, -8.7), (1.75, -2.2, -7.2), (1.6, -2.6, -4.6), (.6, 3.4, -4.6))], bevel=.24)
        with f.pair():
            hull(f, f"P:{PALE}", [(x, y, z) for x, y0, y1, z0 in ((.55, 2.5, 3.9, -6.8), (3.3, 3.0, 4.5, -6.5), (6.0, 1.7, 2.9, -4.2)) for y in (y0, y1) for z in (z0, z0 + 2.2)], bevel=.24)
            hull(f, "P", [(x, y, z) for x, y0, y1, z0 in ((6.0, -3.2, 3.2, -2.2), (7.7, -3.6, 2.6, -1.6)) for y in (y0, y1) for z in (z0, z0 + 2.4)], bevel=0)
            f.cyl(f"P:{GOLD}", 1.15, .7, (7.4, -4.0, -.6), (0, 0, -90), sides=8, bevel=0)
        for y, w, h, z in ((-4.75, 2.7, .75, -6.0), (-6.0, 2.2, .85, -5.8)):
            hull(f, f"P:{PALE}", [(s * x, y + v, q) for s in (-1, 1) for x, v, q in ((w, 0, z + 1.2), (w * .45, h * .5, z - .5), (w * .45, -h * .5, z - .5), (w * .5, h * .6, z + 1.5), (w * .5, -h * .6, z + 1.5))], bevel=.16)
        # the eye that opens, and the one that does not
        f.ball("G", (3.3, 2.0, 1.4), (-3.0, 1.0, -4.7), (0, 12, 0), seg=8, rings=5)
        f.ball("E:14202A", (.62, 1.7, .6), (-3.0, 1.0, -5.3), (0, 12, 0), seg=6, rings=5, name="Pupil")
        hull(f, "P", [(x, y, z) for x, y0, y1, z0 in ((-4.9, 1.2, 2.4, -4.6), (-3.0, 1.55, 2.9, -5.9), (-1.2, 1.2, 2.4, -5.5)) for y in (y0, y1) for z in (z0, z0 + 1.6)], bevel=.14)
        f.ball("P", (3.8, 2.3, 1.7), (3.0, .95, -4.6), (0, -12, 0), seg=8, rings=5)
        f.tube(f"P:{DEEP}", [(1.4, .7, -5.2), (3.0, .1, -5.6), (4.6, .6, -4.9)], [.12, .2, .12], sides=4, smooth=1)
        # a crown of blocks, some of them lost
        for i, a in enumerate((-52, 0, 26, 52, 140, -160, -105)):
            with placed(f, (0, 7.4, 1.3), (0, -a, 0)):
                block(f, f"P:{PALE}" if i % 2 else "P", (2.9, (2.9, 4.0, 2.6, 2.2, 2.6, 3.0, 2.4)[i], 1.8), (0, 0, -6.0), chips=1 if i < 4 else 0, bite=.4, bevel=.2 if i < 4 else 0, taper=.9)
                if a == 0:
                    rune(f, "G", "eye", 1.0, (0, 2.0, -7.0), (4, 0, 0), width=.24, thick=.2)
    top(f, boulder(f, f"P:{DEEP}", (5.6, 3.4, 4.4), (-7.6, -.2, -4.8), seed=3, corners=11), MOSS, .6)
    boulder(f, f"P:{DEEP}", (3.6, 2.2, 3.2), (5.4, -.2, -7.6), seed=5, corners=9)
    _leaves(f, (6.4, 4.2, 6), (-4.6, 17.4, 4.0), 120, 8)
    drip(f, "P:86B870", -6.6, 16.6, 1.6, 5.4, .36, 4)
    drip(f, "P:86B870", -5.0, 17.0, .8, 3.4, .3, 4)
    return f.finish(tris=1980, solid=[((13, 9, 11), (0, 4.5, 1.6), (0, 12, 0)), ((12, 7, 10.5), (-1.6, 11.6, 2), (-8, 12, 17)), ((8, 3, 7), (-3.2, 16.4, 2.6), (-8, 12, 17)), ((3.4, 5, 3), (-.6, 6.4, -5.2), (-10, 12, 17)), ((4.6, 2.6, 3.8), (-7.4, 1.2, -4.6))])


def RuinArch():
    """It used to have a door. Now it only has a view."""
    f = Forge("RuinArch", PALETTE, seed=6)
    f.limb("Body", (0, 0, 0))
    for s in (-1, 1):
        block(f, f"P:{DEEP}", (3.6, 1.0, 3.6), (s * 5, 0, 0), chips=1, bevel=.16)
        for i, h in enumerate((2.5, 2.2, 2.0) if s < 0 else (2.3, 2.6, 1.8)):
            y = 1 + sum(((2.5, 2.2, 2.0) if s < 0 else (2.3, 2.6, 1.8))[:i])
            b = block(f, "P" if i % 2 else f"P:{PALE}", (2.6 + .12 * (i % 2), h, 2.6), (s * (5 + .08 * (i - 1)), y, 0), (0, (i - 1) * 3, 0), chips=1, bevel=.16)
    arch(f, "P", 3.7, 3.4, 2.1, 2.5, 7, (0, 7.7, 0), skip=(5,), bevel=.16, chips=0, key=1.2)
    for q in (0, 180):
        with placed(f, (0, 12.3, 0), (0, q, 0)):
            rune(f, "G", "eye", .72, (0, 0, -1.5), width=.24, thick=.2)
    _leaves(f, (3.6, 1.8, 3.2), (3.4, 12.3, 0), 80, 2)
    drip(f, "P:86B870", 3.8, 11.8, -1.35, 4.4, .3, 4)
    drip(f, "P:86B870", 2.6, 11.4, -1.35, 2.6, .24, 4)
    block(f, f"P:{PALE}", (2.0, 1.5, 2.2), (-3.4, 0, -3.0), (0, 32, 8), chips=1, bevel=.16)
    return f.finish(tris=1100, solid=[((3.2, 8, 3), (s * 5, 4, 0)) for s in (-1, 1)] + [((2.2, 4.4, 2.4), (4.2, 9.6, 0), (0, 0, 32)), ((2.2, 3, 2.4), (-4.8, 8.8, 0), (0, 0, -24)), ((5, 2.2, 2.4), (0, 12.2, 0)), ((2, 1.5, 2.2), (-3.4, .75, -3), (0, 32, 0))])


def _fluted(f, y, high, r, lean=0, chips=1):
    return block(f, "P", (r * 2, high, r * 2), (0, y, 0), (0, lean, 0), sides=8, chips=chips, bite=.16, bevel=.18, wobble=.012)


def RuinPillar():
    f = Forge("RuinPillar", PALETTE, seed=8)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DEEP}", (4, 1.1, 4), chips=2, bevel=.16)
    _fluted(f, 1.1, 3.4, 1.35)
    _fluted(f, 4.5, 2.6, 1.28, 9)
    f.lathe("G", [(1.2, 7.0), (1.2, 7.4)], sides=8)
    _fluted(f, 7.3, 2.7, 1.26, -6)
    block(f, f"P:{PALE}", (3.0, .7, 3.0), (0, 10, 0), taper=1.2, chips=0, bevel=.14)
    top(f, block(f, f"P:{PALE}", (4, 1.2, 4), (0, 10.7, 0), (0, 4, 0), chips=2, bite=.5, bevel=.16), MOSS, .8, .5)
    rune(f, "G", "tree", .8, (0, 2.8, -1.4), width=.22, thick=.14)
    drip(f, "P:86B870", 1.5, 11, -1.9, 3.6, .3, 4)
    _leaves(f, (2.8, 1.5, 2.4), (.9, 11.9, -.8), 70, 4)
    return f.finish(tris=700, solid=[((3.8, 1.1, 3.8), (0, .55, 0)), ((2.6, 9, 2.6), (0, 5.6, 0)), ((3.9, 1.9, 3.9), (0, 11, 0))])


def RuinPillarBroken():
    f = Forge("RuinPillarBroken", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DEEP}", (4, 1.1, 4), chips=2, bevel=.16)
    _fluted(f, 1.1, 2.7, 1.35)
    k = 1.28 / math.cos(math.pi / 8)
    ring = [(math.sin(math.tau * (i + .5) / 8) * k, -math.cos(math.tau * (i + .5) / 8) * k) for i in range(8)]
    top(f, hull(f, "P", [(x, 3.8, z) for x, z in ring] + [(x, 5.1 - x * .75 + z * .25, z) for x, z in ring], bevel=.16), MOSS, .6, .3)
    f.lathe("G", [(1.2, 3.65), (1.2, 3.95)], sides=8)
    with placed(f, (2.9, 1.1, -1.9), (0, 38, 90)):
        block(f, f"P:{PALE}", (2.3, 2.4, 2.3), (0, -1.2, 0), sides=8, chips=1, bevel=.15, wobble=.015)
    _leaves(f, (2.4, 1.3, 2), (-1.4, 1.3, -1.5), 60, 5)
    return f.finish(tris=520, solid=[((3.8, 1.1, 3.8), (0, .55, 0)), ((2.6, 3.8, 2.6), (0, 3, 0)), ((2.4, 2.1, 2.1), (2.9, 1.1, -1.9), (0, 38, 0))])


def RuinRock():
    """Boulder that keeps a piece of the wall it broke."""
    f = Forge("RuinRock", PALETTE, seed=3, wear=.1)
    f.limb("Body", (0, 0, 0))
    top(f, boulder(f, "P", (6, 4.9, 5), (.3, -.2, .3), seed=11, corners=13, bevel=.22, sharp=36, edge=1.1), MOSS, .5)
    with placed(f, (-2.1, -.5, -2.0), (14, 22, 8)):
        block(f, f"P:{PALE}", (2.5, 3.0, 1.2), chips=1, bite=.5, bevel=.16)
        rune(f, "G", "moon", .72, (0, 1.6, -.62), width=.24, thick=.1)
    boulder(f, f"P:{DEEP}", (2.2, 1.6, 2), (2.6, -.1, -1.9), seed=4, corners=9, bevel=.12)
    return f.finish(tris=420, solid=[((5, 4.6, 4.2), (0, 2.3, 0)), ((2.8, 2.2, 2.6), (-2.7, 1.1, -1.5))])


def RuinMushroom():
    """Glows from below, like somebody reading under a blanket."""
    f = Forge("RuinMushroom", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    def shroom(x, z, s, lean, cap, spots):
        with placed(f, (x, 0, z), (0, 0, lean), s):
            f.lathe("P:D8D2BE", [(.95, 0), (.6, .8), (.5, 2.4), (.62, 3.6)], sides=6, smooth=1)
            f.lathe("G", [(.5, 3.0), (1.7, 3.36), (2.5, 3.62)], sides=9)
            f.lathe(cap, [(2.6, 3.4), (2.74, 3.86), (2.1, 4.9), (1.1, 5.55), (0, 5.8)], sides=9)
            for a, y, r, d in ((20, 4.6, 2.15, .8), (150, 4.7, 2.05, .9), (265, 4.5, 2.25, .95), (320, 5.3, 1.3, .6))[:spots]:
                c, q = math.cos(math.radians(a)), math.sin(math.radians(a))
                f.ball("P:E9E2CC", (d, d * .5, d), (c * r, y, q * r), (-q * 48, 0, c * -48), seg=6, rings=3)
    shroom(.4, .3, 1.02, -4, "P:46A08C", 4)
    shroom(-2.0, -1.0, .52, 12, "P:5CB49A", 2)
    shroom(1.9, -1.7, .36, -14, "P:5CB49A", 0)
    return f.finish(tris=760, solid=[((1.3, 3.4, 1.3), (.4, 1.7, .3)), ((4.8, 1.8, 4.8), (.4, 4.7, .3))])


def RuinRoots():
    """The tree is long gone; its fingers still hold on. Low enough to jump on, high enough to crawl under."""
    f = Forge("RuinRoots", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    wood = f.clay(f"P:{BARK}", [[(-6.9, .1, .8), (-5.2, 2.6, .5), .5, .85], [(-5.2, 2.6, .5), (-2.2, 4.0, -.3), .85, 1.05], [(-2.2, 4.0, -.3), (1.2, 3.9, .3), 1.05, .95], [(1.2, 3.9, .3), (4.4, 2.9, -.3), .95, .8], [(4.4, 2.9, -.3), (6.8, .1, -.9), .8, .42],
                                [(-3.6, 3.3, 0), (-4.4, 1.4, -1.8), .6, .5], [(-4.4, 1.4, -1.8), (-5.8, .1, -2.4), .5, .3], [(.4, 3.9, 0), (2.0, 2.4, -1.7), .62, .5], [(2.0, 2.4, -1.7), (2.6, .1, -2.8), .5, .3],
                                [(2.4, 3.6, 0), (4.4, 1.8, 1.9), .62, .5], [(4.4, 1.8, 1.9), (5.4, .1, 2.6), .5, .3], [(-1.4, 4.2, 0), (-1.9, 5.1, .9), .5, .2]], tris=400, soft=2, voxel=.28, rough=.22)
    top(f, wood, MOSS, .62, .4)
    _leaves(f, (2.8, 1.5, 2.4), (.4, 4.8, .1), 70, 3)
    for x, y, z, l in ((-2.4, 3.2, -.5, 1.8), (.8, 3.4, -.7, 1.4)):
        drip(f, "P:86B870", x, y, z, l, .2, 4)
    for x, y, z in ((-2.4, 1.1, -.5), (.8, 1.7, -.7)):
        f.lathe("G", [(0, -.34), (.26, 0), (0, .4)], (x, y, z), sides=5)
    return f.finish(tris=600, solid=[((4.6, 1.8, 1.8), (-.4, 4.2, 0)), ((4.6, 1.6, 1.7), (-4.4, 2.6, .3), (0, 0, 48)), ((4.4, 1.6, 1.7), (4.6, 2.5, 0), (0, 0, -48))])


MODELS = {k.__name__: k for k in (RuinTreeA, RuinTreeB, RuinHead, RuinArch, RuinPillar, RuinPillarBroken, RuinRock, RuinMushroom, RuinRoots)}
