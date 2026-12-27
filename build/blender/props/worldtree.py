"""The great tree of each player's sanctuary, from a sprout that has just opened its eyes to a wonder with its own halo.
It is the same creature all along: the same two eyes, the same bent back, more crown every time."""
import math, random
from mathutils import Vector
from forge import Forge

BARK, LEAVES, WARM, COLD = "7A5B80", ("CE425C", "EC6060", "FF9070"), "FFD27A", "8CF0E0"


def polar(r, deg):
    a = math.radians(deg)
    return math.cos(a) * r, math.sin(a) * r


def new(tier):
    return Forge(f"WorldTree{tier}", {"P": BARK, "S": LEAVES[1], "A": "FFC24B", "G": WARM}, seed=30 + tier, ground=.85)


def face(f, y, z, s):
    """Two hollow eyes with a light inside, kind and half asleep. z = how far forward the bark is there."""
    for k in (-1, 1):
        f.ball("E:22142E", (.95 * s, 1.15 * s, .5 * s), (k * .72 * s, y, z), (0, -k * 16, k * 10), seg=8, rings=5)
        f.ball("G", (.56 * s, .7 * s, .3 * s), (k * .69 * s, y - .06 * s, z - .2 * s), (0, -k * 16, 0), seg=7, rings=4)
        f.tube("P:9A78A0", [(k * .2 * s, y + .78 * s, z - .1 * s), (k * .72 * s, y + .74 * s, z - .3 * s), (k * 1.32 * s, y + .3 * s, z + .06 * s)], [.12 * s, .24 * s, .12 * s], sides=5, smooth=1)
    f.tube("E:22142E", [(-.42 * s, y - .86 * s, z - .04 * s), (0, y - 1.1 * s, z - .12 * s), (.42 * s, y - .86 * s, z - .04 * s)], [.06 * s, .16 * s, .06 * s], sides=5, smooth=1)


def WorldTree1():
    """A sprout that has just broken its seed and already looks at you."""
    f = new(1)
    f.limb("Body", (0, 0, 0))
    f.lathe("P", [(.9, 0), (1.55, .5), (1.6, 1.3), (1.15, 2.1), (.45, 2.6)], sides=10, smooth=1)
    for k in range(5):
        x, z = polar(1.2, k * 72 + 20)
        X, Z = polar(2.5, k * 72 + 32)
        f.tube("P", [(x, .75, z), ((x + X) / 2, .55, (z + Z) / 2), (X, .02, Z)], [.42, .32, .08], sides=5, smooth=1)
    face(f, 1.4, -1.38, .74)
    f.limb("Stem", (0, 2.4, 0), "sway,0,0,1,1.1,0.06;sway,1,0,0,0.8,0.04")
    f.tube("P:93A860", [(0, 2.3, 0), (.3, 3.3, .1), (-.1, 4.4, 0), (.2, 5.2, -.1)], [.36, .27, .24, .2], sides=6, smooth=2)
    for k, (yaw, y, long, tone) in enumerate(((-25, 4.0, 2.5, 0), (165, 3.6, 2.9, 1), (70, 4.7, 1.8, 2))):
        half = [(0, .12), (long * .35, .75), (long * .75, .62), (long, 0), (long * .75, -.62), (long * .35, -.75), (0, -.12)]
        leaf = f.plate("S:" + LEAVES[tone], half, .22, (.05, y, 0), (78, 0, 0), bevel=0, dome=.16)
        a = math.radians(yaw)
        for v in leaf["ob"].data.vertices:  # leaves rise, then bow under their own weight
            x, dy, z = v.co.x, v.co.y - y, v.co.z
            t = max(0, x) / long
            v.co = Vector((x * math.cos(a) - z * math.sin(a), y + dy + 1.5 * math.sin(t * 2.3) - .5 * t, x * math.sin(a) + z * math.cos(a)))
    f.limb("Bud", (.2, 5.2, -.1), "sway,0,0,1,1.1,0.1;beat,0,0,0,1.4,0.04")
    for k in range(5):
        x, z = polar(.34, k * 72)
        f.tube("S:" + LEAVES[2 - k % 2], [(.2 + x * .5, 5.1, -.1 + z * .5), (.2 + x * 1.9, 5.7, -.1 + z * 1.9), (.2 + x * 1.5, 6.55, -.1 + z * 1.5)], [.2, .34, 0], sides=4, smooth=2)
    f.lathe("G", [(0, 5.2), (.42, 5.7), (.36, 6.2), (0, 7.0)], (.2, 0, -.1), sides=8, smooth=2)
    return f.finish(tris=800, solid=[((3, 2.6, 3), (0, 1.3, 0))])


def tree(tier, h, w, tufts, roots, fruits, arms=None):
    """h = height of the trunk, w = its width. tufts = (angle, distance, height, size): the crown, a handful of clouds of leaves.
    arms = (reach, height): the trunk opens in two, like hands round something."""
    f = new(tier)
    rng = random.Random(tier)
    lean = lambda t: Vector((math.sin(t * 3.4) * w * .42, h * t, -math.sin(t * 2.6) * w * .16))  # its bent back
    f.limb("Body", (0, 0, 0))
    f.tube("P", [lean(0), lean(.1), lean(.28), lean(.5), lean(.75), lean(1)], [w * .95, w * .66, w * .54, w * .46, w * .42, w * .3], sides=8, smooth=1, angle=60)
    for k in range(roots):
        a = -90 + (k + .5) * 360 / roots
        x, z = polar(1, a)
        r = w * (1.75 + (k % 2) * .5)
        f.tube("P:6A4C70" if k % 2 else "P", [(x * w * .3, w * 1.2, z * w * .3), (x * w * .9, w * .42, z * w * .9), (x * r, -.02, z * r)], [w * .34, w * .3, w * .07], sides=5, smooth=1, angle=60)
    y = min(h * .3, w * 1.75)
    face(f, y, lean(y / h).z - w * .5, w * .52)
    f.limb("Crown", (0, h * .6, 0), "sway,0,0,1,0.5,0.012")
    if arms:
        out, up = arms
        for s in (-1, 1):
            b = lean(.9)
            f.tube("P", [b, (s * out * .55, h + (up - h) * .16, 0), (s * out, h + (up - h) * .5, 0), (s * out * .86, h + (up - h) * .82, 0), (s * out * .5, up, 0)], [w * .32, w * .3, w * .23, w * .15, 0], sides=6, smooth=2, angle=60)
    ends = []
    for i, (a, d, y, size) in enumerate(tufts):
        x, z = polar(d, a)
        p = Vector((x, y, z))
        start = lean(min(.9, .55 + i * .06))
        if y < h * 1.35:
            f.tube("P", [start, start.lerp(p, .55) - Vector((0, size * .1, 0)), p], [w * .22, w * .16, w * .1], sides=4, smooth=1, angle=60)
        blobs = [((0, size * .16, 0), (size * .5, size * .46, size * .5))]
        for q in range(4):  # one cloud: a heart and four lumps with a flat belly
            bx, bz = polar(size * .42, q * 90 + a + 45 + rng.uniform(-18, 18))
            blobs.append(((bx, rng.uniform(.0, .12) * size, bz), (size * .36, size * rng.uniform(.3, .4), size * .36)))
        cloud = f.clay("S:" + LEAVES[i % 3], blobs, tris=104 if tier < 4 else 84, pos=tuple(p), soft=2, angle=48)
        for v in cloud["ob"].data.vertices:
            v.co.y = max(v.co.y, p.y - size * .1)
        ends.append((p, size))
    f.limb("Fruit", (0, h, 0), "sway,0,0,1,0.8,0.014;bob,0,1,0,0.7,0.12")
    for k in range(fruits):
        p, size = ends[k % len(ends)]
        x, z = polar(size * .5, k * 137 - 60)
        c = p + Vector((x, 0, z))
        fat, drop = w * .16 + .35, size * (.4 + (k % 3) * .13)
        f.tube("P", [c, c - Vector((0, drop, 0))], [.1 + w * .012] * 2, sides=3)
        f.lathe("G" if k % 2 == 0 else "G:" + COLD, [(0, -fat * 1.7), (fat * .95, -fat * .7), (0, fat)], tuple(c - Vector((0, drop + fat * .6, 0))), sides=6)
    return f, lean


def finish(f, h, w, tris):
    return f.finish(tris=tris, solid=[((w * 1.35, h * .72, w * 1.35), (0, h * .36, 0))])


def crystals(f, n, w):
    f.limb("Body", (0, 0, 0))
    for k in range(n):
        x, z = polar(w * 1.55, k * 360 / n + 62)
        f.crystal("G:" + COLD if k % 2 else "G", w * .13, w * (.75 + (k % 2) * .35), (x, 0, z), (z / w * 9, 0, -x / w * 9), sides=5)


def WorldTree2():
    """Young and bent by the wind."""
    h, w = 13, 2.6
    f, _ = tree(2, h, w, ((-15, 4.4, 10.6, 5.0), (170, 4.8, 13.2, 5.6), (255, .8, 16.4, 7.4)), 5, 4)
    return finish(f, h, w, 850)


def WorldTree3():
    """Wide enough to sleep under."""
    h, w = 21, 4.2
    f, _ = tree(3, h, w, ((-10, 8.2, 16.6, 8.0), (75, 7.2, 20, 8.4), (175, 8.6, 20.4, 8.8), (285, 5.4, 23.2, 7.8), (60, .8, 27, 11)), 6, 5)
    crystals(f, 3, w)
    return finish(f, h, w, 1150)


def vein(f, lean, w, turns):
    """Light climbing the trunk."""
    pts, n = [], 6 * turns
    for i in range(n):
        t = .12 + .8 * i / (n - 1)
        x, z = polar((.66 - t * .3) * w, 270 + i * 360 * turns / (n - 1))
        pts.append(lean(t) + Vector((x, 0, z)))
    f.tube("G:" + COLD, pts, [.05] + [w * .06] * (n - 2) + [.05], sides=3, smooth=1)


def WorldTree4():
    """It opens its arms: a light has begun to grow between them."""
    h, w = 25, 6
    f, lean = tree(4, h, w, ((-18, 12.4, 21.5, 10.5), (62, 11, 26, 11), (128, 11.6, 23.5, 10.5), (198, 13, 25.4, 11), (0, 11.4, 36, 8.6), (180, 11.2, 38.4, 9.2)), 7, 6, arms=(10, 45))
    crystals(f, 3, w)
    vein(f, lean, w, 2)
    f.limb("Star", (0, 35.5, 0), "bob,0,1,0,0.8,0.4;spin,0,1,0,0.5")
    f.crystal("G", 1.7, 6.4, (0, 32.4, 0), sides=6, tip=.5)
    return finish(f, h, w, 1450)


def WorldTree5():
    """Two great arms round a small sun, and the halo the tree grew for it."""
    h, w = 31, 8.4
    f, lean = tree(5, h, w, ((-22, 17, 25.6, 13.5), (55, 14.5, 32, 14.5), (125, 15, 29, 14), (202, 17.6, 30, 14.5), (90, 7, 37.5, 13), (0, 15.6, 44.5, 11), (180, 15.6, 47.5, 12)), 7, 5, arms=(13.6, 60))
    crystals(f, 3, w)
    vein(f, lean, w, 2)
    f.limb("Halo", (0, 49, 0), "spin,0,0,1,0.2")
    f.ring("G", 8.8, .5, (0, 49, 1.2), seg=26, sides=4, start=100, end=440)
    for k in range(6):
        big = k % 2 == 0
        x, y = polar(9.4, k * 60 + 60)
        f.crystal("G", .85 if big else .55, 3.8 if big else 2.2, (x, 49 + y, 1.2), (0, 0, k * 60 - 30), sides=4)
    f.limb("Star", (0, 49, 0), "bob,0,1,0,0.8,0.5;spin,0,1,0,0.4")
    f.ball("G:FFF1C4", 6.4, (0, 49, 0), seg=8, rings=6)
    f.ring("G:FF9070", 4.6, .28, (0, 49, 0), (70, 0, 20), seg=16, sides=3)
    return finish(f, h, w, 1430)


MODELS = {m.__name__: m for m in (WorldTree1, WorldTree2, WorldTree3, WorldTree4, WorldTree5)}
