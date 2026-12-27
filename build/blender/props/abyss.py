"""The Ashen Abyss: basalt, bone and what still burns between them."""
import math, random
from forge import Forge
from carving import block, boulder, hull, link, placed, top, vein

BASALT, DARK, ASH, EMBER, BONE, OLD, IRON = "5C4450", "44313C", "7E6470", "FF6A2B", "E6D3B3", "BFA282", "5C5464"
PALETTE = {"P": BASALT, "S": BONE, "A": ASH, "G": EMBER}


def AbyssSkull():
    """The beast that dug this place. Walk in through its mouth, out through the back of its head."""
    f = Forge("AbyssSkull", dict(PALETTE, P=BONE), seed=4)
    f.limb("Body", (0, 0, 0))
    bone = f.clay("P", [((0, 13.4, 4.5), (8.2, 6.6, 7.6)), ((0, 7.2, 5.5), (8.0, 7.6, 5.8)), [(0, 12.2, 0), (0, 9.8, -9.6), 5.4, 3.4], ((0, 9.0, -11.0), (4.0, 2.3, 2.4)),
                       [(-6.6, 15.6, -1.4), (-2.6, 14.2, -4.0), 1.5, 1.4], [(6.6, 15.6, -1.4), (2.6, 14.2, -4.0), 1.5, 1.4],
                       [(-7.0, 9.6, 2), (-4.6, 8.4, -5.0), 1.7, 1.2], [(7.0, 9.6, 2), (4.6, 8.4, -5.0), 1.7, 1.2]],
                  cut=[[(0, 1.6, -20), (0, 1.6, 20), 5.1, 5.1], ((0, 5, 5), (5.0, 5.2, 6)), ((-4.9, 12.2, -3.4), (2.0, 1.75, 2.9)), ((4.9, 12.2, -3.4), (2.0, 1.75, 2.9)), ((-1.3, 11.0, -12.4), (.75, 1.3, 1.8), (0, 0, -14)), ((1.3, 11.0, -12.4), (.75, 1.3, 1.8), (0, 0, 14)), ((6.4, 18.2, 6), (2.0, 1.6, 2.4))],
                  tris=720, soft=3, voxel=.5, rough=.16)
    vein(f, "G", [bone], [(-2.6, 18.6), (-1.4, 17.8), (-1.9, 16.8), (-.4, 15.8), (-.7, 14.8), (.2, 13.8)], .6, lift=.1)
    top(f, bone, "F4EAD2", .62)
    with f.pair():
        f.ball("G", (3.0, 2.1, 1.8), (4.3, 12.0, -3.9), (0, 40, 14), seg=8, rings=6)
    # horns: the left one was a trophy for somebody
    f.tube(f"P:{OLD}", [(6.0, 16.6, 3.6), (10.8, 19.4, 3.8), (13.8, 17.6, .4), (13.6, 13.8, -4.0), (11.4, 13.8, -8.4)], [2.5, 2.4, 1.9, 1.2, 0], sides=8, smooth=2, angle=30)
    f.tube(f"P:{OLD}", [(-6.0, 16.6, 3.6), (-10.6, 19.4, 3.9), (-12.8, 18.4, 1.8)], [2.5, 2.3, 1.95], sides=8, smooth=2, angle=30)
    f.tube(f"P:{OLD}", [(0, 18.8, 2.8), (0, 22.0, 3.8), (0, 24, 6)], [1.3, .9, 0], sides=6, smooth=2, angle=30)
    for y, z, l in ((17.6, 10.6, 2.6), (14.2, 12.0, 2.4), (10.8, 11.6, 2.0)):  # what is left of the neck
        f.tube(f"P:{OLD}", [(0, y, z - 1.4), (0, y + .6, z + l * .5), (0, y + .1, z + l)], [1.3, .85, 0], sides=5, smooth=1, angle=30)
    vein(f, "G", [bone], [(-4.6, 16.6), (-3.6, 15.0), (-4.2, 13.4), (-2.9, 11.8), (-3.3, 10.2)], .5, back=True, lift=.1)
    rng = random.Random(3)
    with f.pair():
        for i, (x, z, l) in enumerate(((3.7, -11.4, 4.6), (4.2, -8.6, 2.6), (4.6, -5.9, 2.9), (5.0, -3.2, 2.2))):
            f.tube(f"P:{BONE}", [(x, 9.0, z), (x + .15, 9.0 - l * .5, z - .2), (x - .1, 8.6 - l, z + .1)], [.95, .8, 0], sides=5, smooth=1, angle=30)
        # lower jaw, sunk in the ash: the path runs between its two halves
        f.tube(f"P:{OLD}", [(3.4, .1, -14.4), (5.6, .5, -10), (6.9, 1.2, -3), (7.2, 5.0, 2.4)], [1.0, 1.6, 1.7, 1.7], sides=6, smooth=2, angle=30)
        for x, z, l in ((4.6, -12.4, 3.0), (5.9, -9.2, 2.0), (6.5, -6.2, 2.2)):
            f.tube(f"P:{BONE}", [(x, 1.0, z), (x - .1, 1.4 + l, z + .1)], [.75, 0], sides=5, angle=30)
    side = [((3.0, 9, 11), (s * 7.0, 6, 5)) for s in (-1, 1)] + [((1.8, 2.0, 12), (s * 6.0, 1, -8.4), (0, -s * 14, 0)) for s in (-1, 1)]
    return f.finish(tris=1800, solid=side + [((12.5, 7.5, 12), (0, 14.4, 4.5)), ((8.4, 4, 11), (0, 11.8, -6.4), (-12, 0, 0)), ((5, 3, 3.4), (10.4, 18, 3)), ((5, 3, 3.4), (-10, 18, 3))])


def AbyssRib():
    """One rib. Plant them in pairs and you are walking inside of something."""
    f = Forge("AbyssRib", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    bone = f.tube(f"P:{BONE}", [(0, -.6, 0), (-1.7, 4, 0), (-1.5, 8.6, .1), (1.2, 13, .2), (5.8, 15.9, 0)], [1.35, 1.0, .95, .8, 0], sides=8, smooth=3, flat=.72, angle=30)
    vein(f, "G", [bone], [(-1.3, 5.4), (-1.9, 6.6), (-1.4, 7.6), (-1.8, 8.8), (-1.2, 9.8)], .34)
    top(f, bone, "F4EAD2", .45)
    boulder(f, "P", (4.6, 1.9, 4.2), (0, -.3, 0), seed=5, corners=11)
    boulder(f, f"P:{DARK}", (2.2, 1.3, 2), (1.9, -.2, -1.4), seed=2, corners=8, bevel=.1)
    return f.finish(tris=480, solid=[((3.8, 1.8, 3.4), (0, .9, 0)), ((2, 9, 1.6), (-1.4, 5, 0)), ((2, 6.5, 1.5), (.2, 11.6, 0), (0, 0, -36)), ((1.6, 4.4, 1.2), (3.8, 14.8, 0), (0, 0, -62))])


def AbyssSpire():
    """Basalt grown in columns, still hot inside."""
    f = Forge("AbyssSpire", PALETTE, seed=6)
    f.limb("Body", (0, 0, 0))
    f.lathe("G", [(3.0, 0), (2.6, 5), (1.7, 11), (1.0, 15)], sides=7)
    for x, z, r, h, l in ((0, .4, 1.9, 20, (.4, 0)), (-2.2, -.7, 1.7, 14.5, (.5, .1)), (1.9, -1.4, 1.6, 11.6, (-.2, .2)), (2.5, 1.3, 1.5, 15.6, (-.5, -.2)), (-1.6, 2.2, 1.6, 9.4, (.2, -.2)), (-3.5, 1.2, 1.3, 6, (.1, 0)), (.1, -2.9, 1.3, 5.6, (0, .1)), (3.7, -.4, 1.2, 4.4, (0, 0))):
        tone = "P" if h > 10 else (f"P:{ASH}" if h < 7 else f"P:{DARK}")
        k = r / math.cos(math.pi / 6)
        ring = [(math.sin(math.tau * (i + .5) / 6) * k, -math.cos(math.tau * (i + .5) / 6) * k) for i in range(6)]
        s = 1 if x <= 0 else -1
        hull(f, tone, [(x + a, 0, z + b) for a, b in ring] + [(x + a * .72 + l[0], h - .5 - a * s * .5 + b * .3, z + b * .72 + l[1]) for a, b in ring], bevel=.14, edge=1.3)
    return f.finish(tris=700, solid=[((4.4, 14, 4), (0, 7, 0)), ((2.6, 5, 2.6), (.4, 16, .4)), ((7, 5, 5), (0, 2.5, 0))])


def AbyssRock():
    f = Forge("AbyssRock", PALETTE, seed=3, wear=.1)
    f.limb("Body", (0, 0, 0))
    big = boulder(f, "P", (6.4, 5.8, 5.4), (-.2, -.2, 0), seed=12, corners=13, bevel=.2, sharp=36, edge=1.25)
    rock = list(f.shapes)
    vein(f, "G", rock, [(-1.4, 4.9), (-.5, 4.0), (-1.0, 3.0), (.3, 2.0), (-.1, .9), (.5, .1)], .4)
    vein(f, "G", rock, [(.9, 4.6), (.1, 3.5), (.6, 2.4), (-.6, 1.2)], .36, back=True)
    top(f, big, ASH, .55)
    top(f, boulder(f, f"P:{DARK}", (3.8, 3.2, 3.4), (2.9, -.2, -1.3), seed=8, corners=10), ASH, .55)
    f.rock(f"P:{ASH}", (2, 1.5, 1.8), (-2.7, .5, -1.9), seed=6, chips=9)
    return f.finish(tris=440, solid=[((5.2, 5.4, 4.4), (0, 2.7, 0)), ((3, 2.8, 2.8), (2.9, 1.3, -1.3))])


def AbyssBrazier():
    """Three claws, one bowl, a fire nobody lights."""
    f = Forge("AbyssBrazier", PALETTE, seed=2)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DARK}", (3.6, .6, 3.6), sides=6, chips=1, bevel=.13)
    for a in (0, 120, 240):
        with placed(f, rot=(0, a, 0)):
            f.tube(f"P:{BONE}", [(0, .3, -1.7), (0, 1.8, -1.1), (0, 3.2, -1.35), (0, 4.8, -2.0), (0, 5.7, -1.75)], [.4, .36, .42, .34, 0], sides=6, smooth=1, angle=30)
    f.lathe(f"P:{IRON}", [(.5, 1.6), (.62, 2.4), (1.5, 3.1), (1.95, 4.0), (1.7, 4.05), (1.4, 3.7)], sides=9, angle=25)
    f.lathe("G", [(1.62, 3.8), (.9, 4.15), (0, 4.3)], sides=8)
    f.limb("Flame", (0, 4, 0), "sway,0,0,1,2.3,0.08;beat,0,1,0,3.4,0.06")
    f.lathe("G", [(.3, 4.0), (1.05, 4.6), (.9, 5.2), (.42, 6.1), (0, 7)], sides=7, folds=3, fold=.18)
    f.lathe("G:FFD070", [(0, 4.3), (.62, 4.8), (.4, 5.4), (0, 6.1)], (0, 0, -.55), sides=6)
    return f.finish(tris=560, solid=[((3.2, .6, 3.2), (0, .3, 0)), ((3.2, 4, 3.2), (0, 2.6, 0))])


def AbyssTree():
    """It burned for a hundred years and got used to it."""
    f = Forge("AbyssTree", PALETTE, seed=7)
    f.limb("Body", (0, 0, 0))
    trunk = f.clay(f"P:{DARK}", [[(0, .3, 0), (.6, 3.6, 0), 1.3, .85], [(.6, 3.6, 0), (-.5, 7.2, .2), .8, .62], [(0, 1, 0), (2.2, .1, -.7), .7, .3], [(0, 1, 0), (-2.0, .1, -.9), .7, .3], [(0, 1, 0), (.1, .1, 2.2), .7, .3]], tris=150, soft=2, rough=.14)
    for pts, r in (([(-.5, 6.8, .2), (.4, 9.4, 0), (-.6, 11.6, .2), (.5, 14, 0)], [.66, .5, .34, 0]), ([(-.3, 6.4, .1), (-2.6, 8.2, -.4), (-3.2, 10.4, -.2), (-5.0, 11.8, .3)], [.52, .42, .3, 0]),
                   ([(.4, 4.8, 0), (2.8, 6.4, .5), (3.4, 8.8, .8), (5.2, 10.4, .3)], [.56, .42, .3, 0]), ([(3.3, 8.4, .7), (2.3, 9.8, 1.2), (2.7, 11.4, 1.0)], [.28, .22, 0]), ([(-3.0, 9.6, -.3), (-4.6, 9.4, -1.4)], [.28, 0]), ([(.2, 9, 0), (1.9, 10.8, -1.0)], [.32, 0])):
        f.tube(f"P:{DARK}", pts, r, sides=5, smooth=1, angle=25)
    vein(f, "G", [trunk], [(.5, .8), (0, 2.0), (.7, 3.0), (.1, 4.2), (.3, 5.4), (-.3, 6.4)], .44)
    vein(f, "G", [trunk], [(-.2, 1.0), (.5, 2.2), (.1, 3.3), (.5, 4.6)], .4, back=True)
    f.limb("Sparks", (0, 10, 0), "bob,0,1,0,1.3,0.3")
    for x, y, z, s in ((-4.4, 12.8, .2, .4), (4.8, 11.6, .2, .46), (1.2, 12.8, -.8, .3), (-1.8, 11, -.9, .3), (2.8, 12.4, .9, .28)):
        f.lathe("G", [(0, -s), (s * .7, 0), (0, s * 1.4)], (x, y, z), sides=4, angle=1)
    return f.finish(tris=520, solid=[((1.8, 7, 1.8), (.1, 3.5, 0))])


def AbyssChain():
    """Two links; the next pair hangs 6 studs lower."""
    f = Forge("AbyssChain", dict(PALETTE, P=IRON), seed=1, ground=1)
    f.limb("Body", (0, 0, 0))
    link(f, f"P:{IRON}", 4.3, 2.3, .34, (0, -1.5, 0))
    link(f, "P:5E5664", 4.3, 2.3, .34, (0, -4.5, 0), (0, 90, 0))
    return f.finish(tris=170)


MODELS = {k.__name__: k for k in (AbyssSkull, AbyssRib, AbyssSpire, AbyssRock, AbyssBrazier, AbyssTree, AbyssChain)}
