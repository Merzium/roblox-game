"""What the game is played with: chests, the memory shard, the seal stone, trials, the watching eye, pedestals."""
import math
from forge import Forge
from carving import _each, block, boulder, hull, placed, rune, top, vein

SLATE, PALE, DARK, LAMP, GOLD = "5A527E", "7A70A8", "443D64", "FFC46B", "FFD978"
IRON, MOSS, STONE = "56516E", "5E8C5A", "8A92A4"


def _barrel(wide, deep, high, low=.36, z=0):
    """Corners of a chest lid seen from the side, standing on y 0."""
    side = [(0, 0), (0, high * low), (deep * .24, high * .9), (deep * .5, high), (deep * .76, high * .9), (deep, high * low), (deep, 0)]
    return [(x, y, q - deep / 2 + z) for x in (-wide / 2, wide / 2) for q, y in side]


def _slab(wide, a, b, thick):
    """A long plank between two points (z, y) of a curve, thick towards the inside."""
    (z0, y0), (z1, y1) = a, b
    l = math.hypot(z1 - z0, y1 - y0)
    nz, ny = (y1 - y0) / l * thick, -(z1 - z0) / l * thick
    return [(x, y, z) for x in (-wide / 2, wide / 2) for z, y in ((z0, y0), (z1, y1), (z0 + nz, y0 + ny), (z1 + nz, y1 + ny))]


def _loot(f, coins, y, wide, deep, heap="D99A3C", tone=GOLD):
    f.lathe(f"P:{heap}", [(wide * .46, y - .35), (wide * .36, y), (wide * .17, y + .26), (0, y + .32)], sides=9, squash=deep / wide, angle=25)
    for x, z, a, b in coins:
        f.cyl(f"P:{tone}", .38, .13, (x, y + .3 - abs(x) * .2, z), (a, 0, b), sides=6, bevel=0)


def ChestOld():
    """Somebody's lunch box from a thousand years ago: crooked planks that leak light, tired iron, a sleepy eye for a lock."""
    f = Forge("ChestOld", {"P": "A56E48", "S": IRON, "A": MOSS, "G": LAMP}, seed=4, wear=.1)
    f.limb("Body", (0, 0, 0))
    iron = f"P:{IRON}"
    for s, flip in ((-1, 0), (1, 180)):
        block(f, "P", (3.7, .78, .34), (0, .2, s * 1.12), (0, flip, -.6 * s), chips=0, bevel=.09 if s < 0 else 0, wobble=.12, shade=1.3, inset=.36)
        block(f, "P:8F5C3C", (3.7, .8, .34), (0, 1.08, s * 1.12), (0, flip, 1.2 * s), chips=0, bevel=.09 if s < 0 else 0, wobble=.12, shade=1.3, inset=.36)
        block(f, "P", (2.1, 1.66, .34), (s * 1.78, .2, 0), (0, -s * 90, 0), chips=0, bevel=0, wobble=.06)
        for z in (-1, 1):
            f.box(iron, (.56, 2.0, .52), (s * 1.8, 1.0, z * 1.1), taper=.92, bevel=0)
    f.box("G", (3.4, 1.4, 2.0), (0, 1.12, 0), bevel=0)
    _loot(f, ((-.9, -.2, 18, 12), (.1, .35, -14, 20), (.8, -.3, 24, -16)), 1.72, 3.4, 2.0)
    f.crystal("P:7FE0B4", .24, .8, (.95, 1.7, .4), (0, 0, -24), sides=5)
    f.limb("Lid", (0, 1.95, 1.35))
    with placed(f, (0, 1.95, 0)):
        curve = [(-1.32, .02), (-1.2, .52), (-.52, .98), (.5, 1.0), (1.22, .54), (1.32, .02)]
        hull(f, "P:6E4530", _barrel(3.86, 2.4, .9), bevel=0)
        for i, (a, b, w) in enumerate(((0, 1, 4.0), (1, 2, 3.9), (2, 3, 4.1), (3, 4, 3.94), (4, 5, 4.0))):
            hull(f, "P" if i % 2 else "P:8F5C3C", _slab(w, curve[a], curve[b], .2), chips=1 if i == 1 else 0, bite=1.5, bevel=.07 if 0 < i < 4 else 0, seed=i)
        for x in (-1.2, 1.2):
            hull(f, iron, [(x + px * .11, y - .02, z) for px, y, z in _barrel(4.2, 2.86, 1.12, .42)], bevel=0)
        f.box("P:4A3026", (3.6, .1, 2.2), (0, -.03, 0), bevel=0)
        rune(f, "G", "eye", .8, (0, -.08, 0), (-90, 0, 0), width=.2, thick=.04)
        f.plate(iron, [(-.66, .1), (-.32, .5), (.32, .5), (.66, .1), (.36, -.38), (0, -.6), (-.36, -.38)], .26, (0, .06, -1.46), bevel=.08, shade=1.2)
        rune(f, "G", "sleep", .38, (0, .12, -1.61), width=.26, thick=.06)
        for x, l in ((-1.62, .62), (-1.42, .4)):
            f.tube("P:86B870", [(x, .98, .5), (x, 1.02, -.5), (x, .6, -1.28), (x, .6 - l, -1.44)], [.16, .24, .2, 0], sides=5, smooth=1, flat=.4)
    return f.finish(tris=1000, solid=[((4.1, 2.8, 2.8), (0, 1.4, 0))])


def ChestGilded():
    """The one that belonged to a temple: violet lacquer, golden ribs, a crescent on its brow and an eye that is wide awake."""
    f = Forge("ChestGilded", {"P": "6A52AC", "S": GOLD, "A": "57D6FF", "G": LAMP}, seed=2, wear=.08)
    gold = f"P:{GOLD}"
    f.limb("Body", (0, 0, 0))
    for s in (-1, 1):  # flared walls round the light
        hull(f, "P", [(x * w, y, s * z) for y, w, z in ((.4, 1.7, 1.12), (2.0, 1.92, 1.3)) for x in (-1, 1)] + [(x * w, y, s * (z - .3)) for y, w, z in ((.4, 1.7, 1.12), (2.0, 1.92, 1.3)) for x in (-1, 1)], bevel=0, shade=1.35, inset=.62)
        hull(f, "P", [(s * w, y, z * d) for y, w, d in ((.4, 1.7, 1.1), (2.0, 1.92, 1.28)) for z in (-1, 1)] + [(s * (w - .3), y, z * d) for y, w, d in ((.4, 1.7, 1.1), (2.0, 1.92, 1.28)) for z in (-1, 1)], bevel=0, shade=1.35, inset=.55)
    block(f, gold, (3.9, .4, 2.7), (0, .2, 0), taper=.93, chips=0, bevel=.1, wobble=.01)
    with f.pair():
        for z in (-1, 1):
            f.tube(gold, [(1.86, 2.08, z * 1.22), (1.76, 1.2, z * 1.14), (1.88, .5, z * 1.24), (2.2, .1, z * 1.5)], [.2, .22, .32, .24], sides=5, smooth=1, angle=30)
        f.ring(gold, .34, .09, (2.02, 1.2, 0), (0, 90, 0), seg=6, sides=3)
        rune(f, "G", "star", .36, (1.12, 1.2, -1.25), (-6, 0, 0), width=.26, thick=.1)
    f.box("G", (3.4, 1.0, 2.2), (0, 1.42, 0), bevel=0)
    _loot(f, ((-1.1, -.35, 18, 12), (-.3, .3, -14, 20), (.5, -.45, 24, -16), (1.1, .2, 20, 24)), 1.86, 3.4, 2.1, tone="FFE7A0")
    f.crystal("P:57D6FF", .26, .9, (.7, 1.75, .4), (0, 0, -20), sides=5)
    f.crystal("P:FF7FB0", .2, .7, (-.5, 1.75, -.1), (10, 0, 24), sides=4)
    f.limb("Lid", (0, 2.12, 1.4))
    with placed(f, (0, 2.12, 0)):
        hull(f, "P", _barrel(3.9, 2.66, 1.0, .4), bevel=.08, sharp=62)
        for x in (-1.74, -.62, .62, 1.74):
            hull(f, gold, [(x + px * (.12 if abs(x) > 1 else .06), y, z) for px, y, z in _barrel(4, 2.98, 1.15, .4)], bevel=0)
        f.box("P:3C2C74", (3.6, .1, 2.4), (0, -.04, 0), bevel=0)
        rune(f, "G", "star", .85, (0, -.09, 0), (-90, 0, 0), width=.2, thick=.04)
        f.plate(gold, [(-.86, .04), (-.46, .5), (0, .64), (.46, .5), (.86, .04), (.46, -.42), (0, -.66), (-.46, -.42)], .34, (0, .1, -1.5), bevel=.1)
        f.ball("P:241C44", (1.02, .66, .2), (0, .1, -1.67), seg=8, rings=3)
        f.ball("G:57D6FF", (.42, .56, .22), (0, .1, -1.72), seg=7, rings=3)
        f.plate(gold, [(-1.05, .66), (-.92, .02), (-.44, -.36), (.44, -.36), (.92, .02), (.98, .34), (.66, .34), (.5, .1), (0, -.06), (-.5, .1)], .34, (0, 1.02, -.66), (-16, 0, 0), bevel=0)
        f.crystal("G", .18, .56, (0, .98, -.66), (-16, 0, 0), sides=5)
    return f.finish(tris=1050, solid=[((4.2, 3.1, 2.9), (0, 1.55, 0))])


def ChestAncient():
    """Not a box: a reliquary. The mask in front never quite sleeps."""
    f = Forge("ChestAncient", {"P": "50467C", "S": "E6D3B3", "A": GOLD, "G": "FF5C92"}, seed=6, wear=.08)
    gold, dark = f"P:{GOLD}", "P:3A325E"
    f.limb("Body", (0, 0, 0))
    block(f, dark, (5.0, .5, 3.6), chips=2, bevel=.13, taper=.93)
    for s, flip in ((-1, 0), (1, 180)):
        block(f, "P", (3.8, 2.0, .4), (0, .5, s * 1.2), (0, flip, 0), taper=(1.06, 1), chips=0, bevel=0, shade=1.35, inset=.62)
        block(f, "P", (2.2, 2.0, .4), (s * 1.8, .5, 0), (0, -s * 90, 0), chips=0, bevel=0, shade=1.35, inset=.55)
        rune(f, "G", "eye", .62, (s * 2.02, 1.5, 0), (0, -s * 90, 0), width=.24, thick=.12)
        for z in (-1.3, 1.3):
            block(f, dark, (.74, 2.16, .7), (s * 2.0, .42, z), taper=1.12, chips=0, bevel=0)
    with f.pair():
        rune(f, "G", "flame", .5, (1.3, 1.5, -1.42), width=.26, thick=.12)
    f.box("G", (3.5, 1.2, 2.1), (0, 1.86, 0), bevel=0)
    _loot(f, ((-.5, -.6, 26, 8), (.4, .5, -20, 14), (.35, -.65, 22, -14)), 2.3, 3.5, 2.2, "7A4FA8")
    f.crystal("P:FFB3CC", .34, 1.0, (.9, 2.2, .3), (0, 0, -18), sides=5)
    f.crystal("P:57D6FF", .3, .9, (-.9, 2.2, -.1), (8, 0, 20), sides=5)
    f.crystal(gold, .28, .7, (0, 2.2, -.4), (-10, 20, 0), sides=5)
    # the mask
    f.clay("P:E6D3B3", [((0, .1, 0), (.8, 1.02, .55)), ((0, -.66, -.08), (.46, .4, .42)), [(-.56, .4, -.36), (.56, .4, -.36), .17, .17], [(0, .3, -.48), (0, -.22, -.62), .11, .17]],
           cut=[((-.34, .08, -.6), (.25, .17, .24)), ((.34, .08, -.6), (.25, .17, .24)), ((0, -.62, -.58), (.28, .07, .2)), ((.95, 1.0, -.1), (.42, .4, .7))], tris=210, soft=2, voxel=.055, pos=(0, 1.55, -1.42), rot=(4, 0, 0))
    for s in (-1, 1):
        f.ball("G", (.36, .22, .16), (s * .34, 1.64, -1.88), (0, 0, s * 12), seg=6, rings=3)
    f.limb("Lid", (0, 2.6, 1.65))
    with placed(f, (0, 2.6, 0)):
        hull(f, "P", [(x * w, y, z * d) for y, w, d in ((0, 2.45, 1.66), (.4, 2.45, 1.66), (1.0, 1.5, .7)) for x in (-1, 1) for z in (-1, 1)], chips=2, bite=.5, bevel=.12, seed=12)
        f.box("P:2E2650", (4.0, .1, 2.6), (0, -.04, 0), bevel=0)
        rune(f, "G", "flame", 1.0, (0, -.09, 0), (-90, 0, 0), width=.2, thick=.04)
        with f.pair():
            f.tube("P:E6D3B3", [(1.9, .5, -.2), (2.8, .7, -.35), (3.1, 1.35, -.7), (2.6, 1.85, -1.1)], [.42, .4, .28, 0], sides=5, smooth=2, angle=30)
        f.crystal(gold, .34, .8, (0, .85, 0), sides=5)
    # the broken halo belongs to the lid: it goes back with it
    f.ring("G", .98, .1, (0, 4.0, 0), (80, 0, 0), seg=11, sides=4, start=20, end=310)
    return f.finish(tris=1300, solid=[((4.6, 2.6, 3.2), (0, 1.3, 0)), ((4.4, 1, 3), (0, 3.1, 0))])


def Memory():
    """Half a face that remembers somebody. Gold holds the cracks together."""
    f = Forge("Memory", {"P": "F0E4D0", "S": GOLD, "A": "B98BFF", "G": "FFE2A0"}, float=.08, seed=3, ground=.9)
    f.limb("Body", (0, 1.2, 0), "bob,0,1,0,1.4,0.14;sway,0,1,0,0.7,0.35")
    face = f.clay("P", [((0, 0, 0), (.82, 1.02, .5)), ((.05, -.72, -.06), (.42, .36, .36)), [(-.1, .32, -.42), (.62, .36, -.3), .1, .12], [(0, .3, -.42), (0, -.16, -.58), .09, .15], ((.5, -.2, -.28), (.26, .22, .2))],
           cut=[((0, 0, .5), (.95, 1.3, .72)), ((.36, .12, -.5), (.27, .17, .3)), ((-.36, .1, -.5), (.24, .05, .3)), ((.08, -.6, -.5), (.3, .055, .3)), ((-.86, .72, -.2), (.5, .62, .6)), ((-.9, -.3, -.2), (.34, .3, .6)), ((-.7, -1.0, -.2), (.4, .4, .5))],
           tris=330, soft=3, voxel=.05, pos=(0, 1.2, 0))
    f.ball("G", (.4, .3, .12), (.35, 1.31, -.3), seg=8, rings=5)
    for line in ([(-.36, 2.0), (-.12, 1.78), (-.2, 1.6), (.04, 1.46), (0, 1.3)], [(-.52, 1.12), (-.36, .98), (-.42, .82), (-.2, .66)], [(.62, 1.84), (.44, 1.72), (.46, 1.56)]):
        vein(f, "P:" + GOLD, [face], line, .11, lift=.03)
    f.lathe("G:FFC46B", [(0, -.4), (.3, -.05), (.22, .25), (0, .55)], (0, 1.2, .12), sides=6, smooth=1)
    f.limb("Shards", (0, 1.2, 0), "bob,0,1,0,1.9,0.2;sway,0,0,1,0.9,0.12")
    for x, y, z, s, r in ((-.95, 1.95, -.1, .34, 20), (-1.12, 1.35, -.2, .24, -30), (-.92, .62, -.12, .3, 55), (-.62, 2.2, 0, .18, 10)):
        block(f, "P", (s, s * 1.3, .16), (x, y - s * .6, z), (0, 0, r), taper=.55, chips=1, bevel=.03, wobble=.1)
    return f.finish(tris=720)


def SealStone():
    """A sleeping lock without a door. Its ring lights up when somebody touches it in time."""
    f = Forge("SealStone", {"P": STONE, "S": SLATE, "A": MOSS, "G": "4FE0B4"}, seed=9, wear=.08)
    f.limb("Body", (0, 0, 0))
    block(f, "P:5C6478", (3.0, .6, 2.4), chips=1, bevel=.13, taper=.88, sides=6)
    body = [(x * w + y * .06, y, z * d) for y, w, d in ((.4, 1.12, .8), (2.9, 1.08, .74), (3.75, .62, .6)) for x in (-1, 1) for z in (-1, 1)]
    stone = hull(f, "P", body, chips=2, bite=.3, bevel=.15, seed=5)
    for s in _each(stone):
        top(f, s, "86B870", .5)
    boulder(f, "P:5C6478", (1.2, .9, 1.0), (-1.45, 0, -.7), corners=9, seed=3, bevel=.08)
    f.rock("P:6E7688", (.7, .6, .8), (1.35, .6, .5), chips=8)
    f.limb("Seal", (.14, 2.05, 0))
    for turn in (0, 180):
        with placed(f, (.14, 2.05, 0), (0, turn, 0)):
            f.ring("P:5C6478", .86, .15, (0, 0, -.8), seg=12, sides=4)
            f.ring("G", .64, .07, (0, 0, -.84), seg=12, sides=3)
            rune(f, "G", "eye", .44, (0, 0, -.84), width=.28, thick=.14)
    return f.finish(tris=700, solid=[((2.6, .6, 2.2), (0, .3, 0)), ((2.1, 3.4, 1.4), (.1, 2.2, 0))])


def TrialAltar():
    """Three stone claws keep a small storm of light from escaping: touch it and the rings call you."""
    f = Forge("TrialAltar", {"P": SLATE, "S": GOLD, "A": "57D6FF", "G": LAMP}, seed=5)
    f.limb("Body", (0, 0, 0))
    block(f, f"P:{DARK}", (7, .6, 7), sides=8, chips=0, bevel=.14, level=True)
    block(f, "P", (5.2, .6, 5.2), (0, .6, 0), sides=8, chips=0, bevel=.14, level=True)
    block(f, f"P:{PALE}", (2.3, 1.2, 2.3), (0, 1.2, 0), sides=6, taper=.72, chips=1, bevel=.1)
    block(f, f"P:{GOLD}", (2.0, .3, 2.0), (0, 2.3, 0), sides=6, taper=1.15, chips=0, bevel=.07, level=True)
    for a, tall in ((90, 1), (210, 1), (330, .8)):
        with placed(f, (0, 0, 0), (0, a, 0)):
            f.tube(f"P:{PALE}", [(0, .7, 2.45), (0, 2.0, 2.95), (0, 3.7 * tall + .1, 2.75), (0, 5.2 * tall, 1.75)], [.7, .62, .46, 0 if tall == 1 else .3], sides=6, smooth=2, angle=30)
            block(f, f"P:{GOLD}", (1.2, .36, 1.1), (0, 2.0, 2.93), (14, 0, 0), chips=0, bevel=0)
            rune(f, "G", ("moon", "eye", "star")[a // 120], .42, (0, 1.35, 3.34), (14, 180, 0), width=.26, thick=.2)
    f.limb("Core", (0, 4.3, 0), "spin,0,1,0,1.2;bob,0,1,0,1.6,0.18")
    f.lathe("G:9BE8FF", [(0, 3.3), (.62, 4.2), (.5, 4.6), (0, 5.4)], sides=6, angle=1)
    f.limb("RingA", (0, 4.3, 0), "spin,1,0,0,0.9")
    f.ring(f"P:{GOLD}", 1.25, .11, (0, 4.3, 0), seg=12, sides=4)
    f.limb("RingB", (0, 4.3, 0), "spin,0,0.7,0.7,-0.7")
    f.ring(f"P:{GOLD}", .95, .08, (0, 4.3, 0), (90, 0, 0), seg=10, sides=4)
    return f.finish(tris=1000, solid=[((6.4, .6, 6.4), (0, .3, 0)), ((4.8, .6, 4.8), (0, .9, 0)), ((1.8, 1.4, 1.8), (0, 1.9, 0))] + [((1.1, 4.4, 1.1), (math.sin(math.radians(a)) * 2.75, 2.8, math.cos(math.radians(a)) * 2.75), (0, a, 0)) for a in (90, 210, 330)])


def TrialRing():
    """A gate of light wearing the pieces of an old stone halo."""
    f = Forge("TrialRing", {"P": PALE, "S": GOLD, "A": "57D6FF", "G": "57D6FF"}, seed=3, ground=1)
    f.limb("Light", (0, 0, 0))
    f.ring("G", 5.95, .2, seg=36, sides=3)
    f.limb("Stone", (0, 0, 0), "spin,0,0,1,0.25")
    for i in range(6):
        with placed(f, rot=(0, 0, i * 60)):
            cut = 22 if i != 2 else 12
            f.ring("P", 6.45, .46, seg=4, sides=4, start=90 - cut, end=90 + cut, angle=25, shade=1 if i % 2 else .86)
            if i != 2:
                f.plate(f"P:{GOLD}", [(-.8, 6.2), (0, 5.7), (.8, 6.2), (.42, 6.75), (0, 7), (-.42, 6.75)], 1.1, bevel=0)
    f.limb("Sparks", (0, 0, 0), "spin,0,0,1,-0.5")
    for i in range(3):
        with placed(f, rot=(0, 0, i * 120 + 20)):
            f.lathe("G:FFE2A0", [(0, -.6), (.32, 0), (0, .6)], (6.2, 0, 0), sides=4, angle=1)
    return f.finish(tris=800)


def WatchEye():
    """It is not angry. It just sees everything that moves."""
    f = Forge("WatchEye", {"P": "5A4690", "S": GOLD, "A": "FF5C92", "G": "FFB020"}, seed=2, ground=.9)
    f.limb("Ball", (0, 0, 0))
    f.ball("E:F6EFE2", 2.2, rot=(90, 0, 0), seg=12, rings=7, name="Globe")
    f.ball("E:FFB020", (1.36, 1.36, .6), (0, 0, -.86), seg=12, rings=5, name="Iris")
    f.ball("E:120C22", (.36, 1.04, .34), (0, 0, -1.04), seg=8, rings=5, name="Pupil")
    # each lid is half a shell cut at the equator; at rest it is turned back so that the eye is open
    for name, s, open_ in (("LidUp", 1, 32), ("LidLow", -1, -26)):
        f.limb(name, (0, 0, 0))
        with placed(f, rot=(open_, 0, 0)):
            f.lathe("P", [(1.12, 0), (1.3, .02 * s), (1.22, .46 * s), (.96, .87 * s), (.5, 1.16 * s), (0, 1.26 * s)], sides=12)
            f.ring(f"P:{GOLD}", 1.25, .1, (0, .02 * s, 0), (90, 0, 0), seg=10, sides=3, start=-188, end=8)
            if s == 1:
                for a, l in ((-56, .5), (-28, .75), (0, .9), (28, .75), (56, .34)):
                    b = math.radians(a)
                    f.tube(f"P:{GOLD}", [(math.sin(b) * 1.2, .1, -math.cos(b) * 1.2), (math.sin(b) * (1.3 + l * .5), .2 + l * .32, -math.cos(b) * (1.3 + l * .35)), (math.sin(b) * (1.3 + l * .7), .3 + l * .85, -math.cos(b) * (1.3 + l * .4))], [.17, .13, 0], sides=5, smooth=1, angle=30)
    return f.finish(tris=900)


def _drum(f, foot, waist, plate, high, deep):
    block(f, f"P:{DARK}", (foot, .55, foot), sides=8, taper=.94, chips=2, bevel=.12, wobble=.012)
    block(f, "P", (waist, high - .5 - deep, waist), (0, .5, 0), sides=8, taper=.96, chips=0, bevel=0, wobble=.01, shade=1.7)
    return block(f, f"P:{PALE}", (plate, deep, plate), (0, high - deep, 0), sides=8, chips=1, bite=.5, bevel=.12, wobble=.012, level=True)


PEDESTAL = {"P": SLATE, "S": GOLD, "A": "57D6FF", "G": LAMP}


def Pedestal1():
    f = Forge("Pedestal1", PEDESTAL, seed=2)
    f.limb("Body", (0, 0, 0))
    _drum(f, 5.7, 4.7, 5.8, 2, .6)
    return f.finish(tris=300, solid=[((5.6, 2, 5.6), (0, 1, 0))])


def Pedestal2():
    f = Forge("Pedestal2", PEDESTAL, seed=3)
    f.limb("Body", (0, 0, 0))
    _drum(f, 5.7, 4.5, 5.8, 2, .5)
    for i in range(4):
        with placed(f, rot=(0, i * 90, 0)):
            rune(f, "G", ("eye", "moon", "tree", "star")[i], .42, (0, 1.02, -2.26), width=.26, thick=.12)
        with placed(f, rot=(0, i * 90 + 45, 0)):
            block(f, f"P:{GOLD}", (.9, 1.2, .6), (0, .45, -2.36), taper=.75, chips=0, bevel=.08)
    return f.finish(tris=560, solid=[((5.6, 2, 5.6), (0, 1, 0))])


def Pedestal3():
    f = Forge("Pedestal3", PEDESTAL, seed=4)
    f.limb("Body", (0, 0, 0))
    _drum(f, 5.7, 4.3, 5.5, 2.4, .5)
    for i in range(8):
        with placed(f, rot=(0, i * 45, 0)):
            if i % 2 == 0:  # points of a crown, their tips just under the top
                f.tube(f"P:{GOLD}", [(0, .5, -2.3), (0, 1.3, -2.75), (0, 2.35, -2.95)], [.42, .4, 0], sides=5, smooth=1, flat=.6)
                f.crystal("G", .2, .56, (0, 1.05, -3.0), (-12, 0, 0), sides=4)
            else:
                f.tube(f"P:{GOLD}", [(0, .5, -2.2), (0, 1.2, -2.5), (0, 1.8, -2.66)], [.34, .3, 0], sides=4, smooth=1, flat=.6)
    f.ring("G", 2.32, .08, (0, .75, 0), (90, 0, 0), seg=16, sides=4)
    return f.finish(tris=640, solid=[((5.6, 2.4, 5.6), (0, 1.2, 0))])


MODELS = {k.__name__: k for k in (ChestOld, ChestGilded, ChestAncient, Memory, SealStone, TrialAltar, TrialRing, WatchEye, Pedestal1, Pedestal2, Pedestal3)}
