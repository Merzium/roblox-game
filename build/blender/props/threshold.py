"""The Threshold: slate violet stone, warm lamps, keepers who fell asleep standing."""
import math
from forge import Forge
from carving import arch, block, clump, crack, hull, link, placed, ribbon, rune, top

SLATE, PALE, DARK, LAMP, GOLD, WOOD, MOSS = "4A4468", "6E669A", "332E4E", "FFC46B", "FFD978", "7A5648", "6C7A5E"
PALETTE = {"P": SLATE, "S": PALE, "A": GOLD, "G": LAMP}


def _lamp(f, x, y, z, s=1):
    """Hanging lantern: a roof, a cage and a warm heart; (x, y, z) = its hook."""
    f.lathe(f"P:{DARK}", [(.98 * s, 0), (.7 * s, .34 * s), (.16 * s, .86 * s), (.1 * s, 1.15 * s), (0, 1.2 * s)], (x, y - 1.2 * s, z), sides=6, angle=20)
    f.lathe("G", [(.44 * s, 0), (.66 * s, .5 * s), (.6 * s, 1.3 * s)], (x, y - 2.5 * s, z), sides=6, angle=20)
    f.lathe(f"P:{DARK}", [(0, -.35 * s), (.5 * s, 0), (.7 * s, .12 * s), (.5 * s, .3 * s)], (x, y - 2.72 * s, z), sides=6, angle=20)
    for a in (30, 150, 270):
        c, q = math.cos(math.radians(a)), math.sin(math.radians(a))
        f.tube(f"P:{DARK}", [(x + c * .56 * s, y - 2.6 * s, z + q * .56 * s), (x + c * .74 * s, y - 1.15 * s, z + q * .74 * s)], .09 * s, sides=4)


def UmbralGate():
    """Two horned towers hold up a sleeping eclipse. Everybody who comes to the lobby walks under it."""
    f = Forge("UmbralGate", PALETTE, seed=7)
    f.limb("Body", (0, 0, 0))
    for s in (-1, 1):
        block(f, f"P:{DARK}", (6, 2.4, 6), (s * 8, 0, 0), chips=2, bevel=.25, taper=.92)
        block(f, "P", (4.4, 6, 4.4), (s * 8, 2.4, 0), taper=.93, chips=1, bevel=.24)
        block(f, f"P:{PALE}", (4.9, 1, 4.9), (s * 7.95, 8.4, 0), chips=1, bevel=.2)
        block(f, "P", (3.9, 5, 3.9), (s * 7.9, 9.4, 0), taper=.95, chips=1, bevel=.22)
        block(f, f"P:{PALE}", (5.2, 1.3, 4.8), (s * 7.7, 14.4, 0), taper=1.08, chips=1, bevel=.22)
        for q in (0, 180):
            with placed(f, (s * 8, 5.5, 0), (0, q, 0)):
                rune(f, "G", "gate" if s < 0 else "moon", 1.3, (0, 0, -2.16), (-2, 0, 0), width=.2, thick=.2)
    arch(f, "P", 5.7, 3.6, 1.7, 3.6, 7, (0, 13.4, 0), bevel=.2, chips=0, key=1)
    # horns: one of them lost its tip in a war nobody remembers
    f.tube(f"P:{PALE}", [(7.8, 15.4, 0), (10.0, 18.0, 0), (10.4, 21.6, 0), (8.2, 25.2, 0)], [1.5, 1.3, .9, 0], sides=7, smooth=2, angle=30)
    f.tube(f"P:{PALE}", [(-7.8, 15.4, 0), (-10.0, 18.0, 0), (-10.5, 20.6, 0)], [1.5, 1.3, 1.02], sides=7, smooth=2, angle=30)
    for x, y, r in ((9.3, 17, -36), (-9.3, 17, 36)):
        f.lathe(f"P:{GOLD}", [(1.5, 0), (1.62, .3), (1.42, .75)], (x, y - .3, 0), (0, 0, r), sides=8)
    # the eclipse
    f.limb("Eclipse", (0, 21.2, 0), "bob,0,1,0,0.7,0.25")
    f.ring("G", 3.75, .3, (0, 21.2, 0), seg=26, sides=4)
    f.limb("Moon", (0, 21.2, 0), "bob,0,1,0,0.7,0.25")
    f.cyl(f"P:{DARK}", 3.5, 1, (0, 21.2, .5), (-90, 0, 0), sides=20, bevel=.25)
    for q in (0, 180):
        with placed(f, (0, 21.2, 0), (0, q, 0)):
            rune(f, f"P:{GOLD}", "sleep", 2.1, (0, .35, -.56), width=.2, thick=.3)
    for i in range(9):
        a = 90 + (i - 4) * 27
        with placed(f, (0, 21.2, 0), (0, 0, a - 90)):
            l = (1.7 if i % 2 == 0 else 1.05) if i != 6 else .5
            f.plate(f"P:{GOLD}", [(-.55, 4.05), (.55, 4.05), (.16, 4.05 + l), (-.1, 4.05 + l)], .5, bevel=0)
    for s in (-1, 1):
        f.limb("LampR" if s > 0 else "LampL", (s * 4.4, 14.9, -2.2), "sway,0,0,1,1.1,0.07" if s > 0 else "sway,0,0,1,1.3,0.07")
        _lamp(f, s * 4.4, 14.3, -2.3, 1.1)
    tower = [((5.4, 2.4, 5.4), (s * 8, 1.2, 0)) for s in (-1, 1)] + [((4.2, 14, 4.2), (s * 8, 9, 0)) for s in (-1, 1)]
    return f.finish(tris=1600, solid=tower + [((11.6, 2.2, 3.4), (0, 17.4, 0))])


def UmbralLantern():
    """A shepherd's crook that keeps one lamp from drowning in the dusk."""
    f = Forge("UmbralLantern", PALETTE, seed=3)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DARK}", (2.4, .7, 2.4), sides=6, chips=1, bevel=.12, taper=.84)
    f.tube("P", [(0, .5, .5), (.1, 3, .55), (-.1, 5.8, .6), (0, 8, .45), (0, 8.75, -.6), (0, 8.2, -1.6), (0, 7.5, -1.45)], [.44, .32, .3, .32, .3, .24, .1], sides=6, smooth=2, angle=30)
    for y, r in ((1.6, .56), (6.4, .48)):
        f.lathe(f"P:{GOLD}", [(r, 0), (r * 1.12, .2), (r, .44)], (0, y, .57), sides=7)
    f.limb("Lamp", (0, 8, -1.55), "sway,0,0,1,1.2,0.1;sway,1,0,0,0.8,0.06")
    _lamp(f, 0, 7.95, -1.55, 1.15)
    return f.finish(tris=420, solid=[((1.9, .7, 1.9), (0, .35, 0)), ((.9, 8.4, .9), (0, 4.4, .55))])


def UmbralStatue():
    """A keeper who stayed at the door so long that the hood grew around them."""
    f = Forge("UmbralStatue", PALETTE, seed=5)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DARK}", (6.6, .9, 6.6), sides=8, chips=1, bevel=.16)
    block(f, "P", (5.2, 1.4, 5.2), (0, .9, 0), sides=8, chips=1, bevel=.16, taper=.92)
    rune(f, "G", "sleep", .55, (0, 1.65, -2.56), (4, 0, 0), width=.22, thick=.2)
    f.lathe("P", [(2.2, 2.2), (1.85, 4.2), (1.5, 7), (1.65, 9), (1.1, 10.2)], sides=16, folds=7, fold=.1, squash=.85)
    f.clay(f"P:{PALE}", [((0, 11.3, .1), (1.45, 1.7, 1.45)), ((0, 12.7, .5), (.8, 1.0, .9)), ((0, 13.5, .95), (.3, .5, .4)), ((0, 9.7, .1), (1.95, .85, 1.35)), ((1.6, 9.2, 0), (.75, .9, .85)), ((-1.6, 9.2, 0), (.75, .9, .85))],
           cut=[((0, 11.1, -1.35), (.92, 1.25, 1.0))], tris=300, soft=3)
    f.ball("E:120E20", (1.7, 2.3, .5), (0, 11.1, -.55), seg=8, rings=5)
    for s in (-1, 1):
        f.ball("G", (.42, .26, .3), (s * .4, 11.2, -.92), (0, 0, s * 14), seg=6, rings=4)
    with f.pair():  # sleeves meet round the lamp
        f.tube(f"P:{PALE}", [(1.9, 9.3, -.1), (2.35, 7.7, -.9), (1.0, 6.7, -2.0)], [.72, .82, 1.0], sides=7, smooth=2)
        f.ball("P:8A82B4", (.8, .6, .9), (.62, 6.5, -2.45), seg=7, rings=5)
    f.lathe(f"P:{GOLD}", [(0, 0), (.8, .3), (1.15, .95), (.95, .95)], (0, 6.3, -2.7), sides=8)
    f.limb("Flame", (0, 7.3, -2.7), "sway,0,0,1,2.1,0.1;beat,0,1,0,2.7,0.05")
    f.lathe("G", [(0, 7.0), (.52, 7.5), (.36, 8.1), (0, 8.9)], (0, 0, -2.7), sides=6)
    return f.finish(tris=900, solid=[((5.8, 2.3, 5.8), (0, 1.15, 0)), ((3.8, 11, 3.4), (0, 7.8, -.2))])


def UmbralTree():
    """Its leaves are dusk that forgot to leave. Little lamps grow where fruit should."""
    f = Forge("UmbralTree", {"P": "5A4458", "S": "6B5AA0", "A": "8E7AC8", "G": LAMP}, seed=8)
    f.limb("Body", (0, 0, 0))
    f.clay("P", [[(0, .3, 0), (.7, 4.2, .2), 1.35, .95], [(.7, 4.2, .2), (-.4, 8, -.2), .95, .85], [(-.4, 8, -.2), (.6, 12.4, .2), .85, .5], [(-.2, 7.4, 0), (-3.6, 10.6, -.8), .6, .36], [(.4, 9, 0), (3.6, 11, 1.2), .52, .34],
                 [(.2, 1, 0), (2.3, .1, -.8), .8, .36], [(-.2, 1, 0), (-2.1, .1, -1.0), .8, .36], [(0, 1, .2), (.4, .1, 2.4), .8, .36]], tris=230, soft=3, rough=.12)
    clump_ = lambda *a, **k: top(f, clump(f, "P:6B5AA0", *a, **k), "9482CC", .35, .5, .25)
    clump_((8.4, 5.4, 7.6), (.8, 14.9, .2), tris=170, seed=3)
    clump_((5.6, 3.8, 5.2), (-4.0, 11.9, -1.0), tris=110, seed=5)
    clump_((5.2, 3.6, 5.0), (4.0, 12.0, 1.6), tris=110, seed=7)
    f.limb("Lamps", (0, 12, 0), "sway,0,0,1,0.8,0.05")
    for x, y, z in ((-4.4, 9.2, -1.6), (3.6, 9.2, .6), (1.6, 11.2, -2.7)):
        f.tube("P", [(x, y, z), (x, y + 1.6, z)], .07, sides=3)
        f.lathe("G", [(0, -.9), (.5, -.35), (.3, .15), (0, .2)], (x, y, z), sides=6)
    return f.finish(tris=800, solid=[((2.2, 12, 2.2), (.2, 6, 0)), ((7, 3.4, 6.4), (.8, 14.9, .2)), ((4.4, 2.4, 4), (-4, 12, -1)), ((4, 2.2, 4), (4, 12, 1.6))])


def MarketStall():
    """Whoever sold here left the lights on."""
    f = Forge("MarketStall", {"P": WOOD, "S": "6B4FA0", "A": GOLD, "G": LAMP}, seed=6)
    f.limb("Body", (0, 0, 0))
    block(f, "P:5C4038", (9.6, 2.6, 2.4), (0, 0, -2.2), chips=0, bevel=.14, taper=1.02, cuts=[((3.6, 1.5, .4), (-2.3, 1.3, -1.2)), ((3.6, 1.5, .4), (2.3, 1.3, -1.2))])
    block(f, "P:A8775A", (10.6, .5, 3.1), (0, 2.6, -2.2), chips=1, bevel=.12, level=True)
    for x, z, h, l in ((-4.7, -3.2, 7.2, 0), (4.7, -3.2, 7.2, .3), (-4.7, 2.8, 8.6, 0), (4.7, 2.8, 8.6, 0)):
        block(f, "P", (.6, h, .6), (x, 0, z), chips=0, bevel=.1, taper=.85, lean=(l, 0))
    # awning: strips with a round end, one of them torn
    n = 7
    for i in range(n):
        x0, x1 = -6 + 12 * i / n, -6 + 12 * (i + 1) / n
        c = "P:7355B0" if i % 2 == 0 else "P:E8DCC4"
        end = (5.6, 5.2) if i != 5 else (6.6, 6.2)
        prof = [(3.6, 9.2), (0, 8.7), (-3.0, 7.5), (-4.6, 6.6), (-4.75, end[0])]
        V = [(x, y + d, z) for z, y in prof for x in (x0, x1) for d in (0, -.24)] + [((x0 + x1) / 2, end[1], -4.78), ((x0 + x1) / 2, end[1], -4.6)]
        F = []
        for k in range(len(prof) - 1):
            a, b = k * 4, k * 4 + 4
            F += [(a, a + 2, b + 2, b), (a + 1, b + 1, b + 3, a + 3), (a, b, b + 1, a + 1), (a + 2, a + 3, b + 3, b + 2)]
        e = (len(prof) - 1) * 4
        F += [(0, 1, 3, 2), (e, e + 2, len(V) - 2), (e + 1, len(V) - 1, e + 3), (e, len(V) - 2, len(V) - 1, e + 1), (e + 2, e + 3, len(V) - 1, len(V) - 2)]
        f.mesh(c, V, F)
    block(f, "P:5C4038", (3.4, 2.0, .4), (0, 8.4, -3.6), chips=1, bevel=.12)
    rune(f, "G", "eye", 1.0, (0, 9.4, -3.84), width=.2, thick=.12)
    # goods
    block(f, "P:8A6250", (2, 1.8, 2), (3.2, 0, 1), (0, 14, 0), chips=0, bevel=.12)
    block(f, "P:6E4C40", (1.5, 1.3, 1.5), (3.1, 1.8, 1.1), (0, -12, 0), chips=0, bevel=.1)
    f.lathe("P:7F9CB8", [(.4, 0), (.7, .5), (.55, 1.0), (.28, 1.25), (.4, 1.5)], (-3.4, 3.1, -2.2), sides=8)
    f.lathe("P:C86A6A", [(.3, 0), (.5, .35), (.2, .85), (.3, 1.0)], (-2.2, 3.1, -1.8), sides=7)
    f.crystal("G:9BE8FF", .3, 1.1, (2.6, 3.1, -2.4), (0, 0, -14), sides=5)
    f.crystal("G:9BE8FF", .22, .8, (3.1, 3.1, -2.1), (0, 0, 16), sides=5)
    f.limb("Lamp", (-4.4, 7, -4.2), "sway,0,0,1,1.2,0.09")
    _lamp(f, -3.6, 6.9, -3.9, .8)
    return f.finish(tris=1000, solid=[((10.4, 3.1, 3), (0, 1.55, -2.2)), ((12, .5, 5), (0, 8.9, 1.2), (-8, 0, 0)), ((12, .5, 4), (0, 7.6, -2.8), (-32, 0, 0))] + [((.6, 8, .6), (x, 4, z)) for x in (-4.7, 4.7) for z in (-3.2, 2.8)] + [((2, 3, 2), (3.2, 1.5, 1))])


MODELS = {k.__name__: k for k in (UmbralGate, UmbralLantern, UmbralStatue, UmbralTree, MarketStall)}
