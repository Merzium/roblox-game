"""Entities of the Whispering Ruins: what the old temples left behind."""
import math, random
import bmesh
from forge import Forge, frame
from mathutils import Vector
from creatures.lobby import polar, rays


def stone(f, role, size, pos, rot=(0, 0, 0), taper=1, seed=0, bevel=.09, **o):
    """Roughly squared block: a box whose corners somebody chipped long ago."""
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = taper if v.co.y > 0 else 1
        v.co = Vector((v.co.x * k * rng.uniform(.84, 1.08), v.co.y * rng.uniform(.88, 1.06), v.co.z * k * rng.uniform(.86, 1.08)))
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bm = f._modify(bm, ("BEVEL", dict(width=bevel, segments=1, limit_method="NONE")))
    bm.transform(frame(pos, rot))
    return f._add(role, bm, angle=20, **o)


def Rootshade():
    """A root that learnt to stand. The hollow in its chest still glows with fungus."""
    f = Forge("Rootshade", {"P": "80566A", "S": "BC9480", "A": "3FCFA2", "G": "9CFFD6"}, ground=.86)
    f.limb("Body", (0, 1.2, 0))
    f.clay("P", [[(0, 1.55, 0), (0, 3.0, 0), .78, .8], [(.4, 1.4, -.1), (1.1, .32, -.4), .46, .3], [(-.4, 1.4, -.1), (-1.2, .35, -.2), .5, .34], [(0, 1.4, .3), (.15, .3, 1.0), .46, .3]],
           cut=[((0, 2.05, -.8), (.5, .62, .62))], tris=175, rough=.14, angle=45)
    for a, b, c in (((1.05, .3, -.35), (1.55, .3, -.75), (2.0, .04, -.7)), ((1.1, .3, -.4), (1.1, .25, -1.0), (1.4, .04, -1.45)), ((-1.15, .3, -.2), (-1.75, .3, -.3), (-2.15, .04, -.05)),
                    ((-1.15, .3, -.2), (-1.35, .25, -.85), (-1.15, .04, -1.35)), ((.1, .3, 1.0), (.7, .25, 1.4), (1.0, .04, 1.4)), ((.1, .3, 1.0), (-.4, .25, 1.4), (-.5, .04, 1.8))):
        f.tube("P", [a, b, c], [.27, .2, 0], sides=4, smooth=1, angle=70)
    f.limb("Core", (0, 1.9, -.4), "beat,0,0,0,1.8,0.08")
    f.dome("E:2E1A2A", (.46, .56), .03, (0, 2.05, -.5), seg=8)
    f.tube("S", [(-.08, 1.5, -.62), (-.08, 2.0, -.66)], [.13, .1], sides=5, smooth=1)
    f.lathe("G", [(.1, 1.98), (.34, 1.94), (.26, 2.2), (0, 2.38)], (-.08, 0, -.68), sides=7)
    f.lathe("G", [(.19, 1.66), (.16, 1.8), (0, 1.94)], (.26, 0, -.74), sides=6)
    f.limb("Head", (0, 3.1, 0))
    f.clay("P", [((0, 3.6, -.1), (1.14, .86, .98)), ((0, 4.08, -.62), (.95, .26, .42)), [(-.3, 4.0, .2), (-.2, 4.6, .3), .5, .2]], tris=130, rough=.1, angle=50)
    for s, r in ((1, .3), (-1, .36)):  # one eye opens wider than the other
        f.dome("E:2E1A2A", (r * 1.2, r * 1.25), .12, (s * .46, 3.62, -.98), (4, -s * 16, 0), seg=8)
        f.dome("G", (r * .8, r * .86), .12, (s * .46, 3.6, -1.06), (4, -s * 16, 0), seg=7)
        f.dome("E:2E1A2A", (r * .26, r * .42), .07, (s * .43, 3.6, -1.17), (4, -s * 10, 0), seg=5)
        f.tube("S", [(s * .06, 4.0 - s * .05, -1.06), (s * .5, 4.14 + s * .05, -1.0), (s * .98, 4.0, -.6)], [.12, .2, .1], sides=4, smooth=1)
    f.plate("G", [(-.36, .08), (-.12, -.03), (.12, -.02), (.42, .18), (.24, -.12), (0, -.17), (-.2, -.12)], .3, (.02, 3.2, -.98), (-14, 0, 0), bevel=0)
    f.tube("S", [(.55, 4.1, 0), (1.15, 4.9, .1), (.95, 5.7, .1), (1.4, 6.45, 0)], [.34, .27, .2, 0], sides=5, smooth=1)
    f.spike("S", (1.1, 4.9, .1), (1.95, 5.35, -.1), .2)
    f.spike("S", (1.0, 5.6, .1), (.45, 6.2, .1), .17)
    f.tube("S", [(-.6, 4.1, 0), (-1.2, 4.75, .1), (-1.25, 5.3, .1)], [.34, .28, .24], sides=5, smooth=1)  # this one snapped, and it is sprouting
    f.feather("A", (-1.22, 5.25, .1), (-1.75, 5.95, 0), .42, (-.1, .05, 0))
    f.feather("A", (-1.22, 5.25, .1), (-.85, 5.85, .1), .34, (.1, 0, 0))
    with f.stage(2):
        with f.pair("Arm", (.85, 2.8, 0)):
            f.tube("P", [(.6, 2.75, 0), (1.55, 2.6, -.15), (1.85, 1.75, -.7)], [.32, .3, .24], sides=5, smooth=1, angle=70)
            f.paw("S", .78, (1.85, 1.8, -.65), (-42, 0, 0), curl=.45, fingers=2, thumb=-1, sharp=0)
    with f.stage(3):
        f.limb("Extra", (0, 2.6, 0))
        for x, y, z, r, rot in ((.72, 1.5, .45, .5, (0, 0, -18)), (.78, 2.1, .3, .44, (0, 0, -14)), (.7, 2.65, .42, .36, (0, 0, -12))):
            f.lathe("A", [(r * .55, 0), (r, .1), (0, r * .55)], (x, y, z), rot, sides=7)
        f.lathe("G", [(.05, 4.5), (.08, 4.85), (.3, 4.8), (0, 5.1)], (-.2, 0, .3), sides=6)
    with f.stage(4):  # it carries a grove
        f.limb("Head", (0, 3.1, 0))
        for p, d in (((1.4, 6.3, 0), 1.0), ((1.95, 5.35, -.1), .85), ((.5, 6.15, .1), .8), ((-1.3, 5.45, .15), .75)):
            f.ball("A", (d * 1.25, d * .85, d * 1.1), p, (12, d * 90, 14), seg=6, rings=4, flat=True)
        for x, y, z in ((1.75, 5.0, -.2), (1.05, 5.95, -.35), (-1.55, 5.05, -.1)):
            f.spike("G", (x, y, z), (x, y - .5, z), .15, belly=.7)
    return f.finish(tris=1065)


def Menhir():
    """Four stones that remember being a person, moss beard included."""
    f = Forge("Menhir", {"P": "8C90AE", "S": "6B6F92", "A": "62A860", "G": "A6FFF0"}, ground=.88)
    f.limb("Base", (0, 0, 0))
    stone(f, "S", (2.5, .8, 2.1), (.1, .4, 0), (0, 12, 0), .85, seed=3)
    f.limb("Body", (0, 1.5, 0), "bob,0,1,0,1.2,0.05,0;sway,0,1,0,0.5,0.06")
    stone(f, "P", (1.75, 1.3, 1.4), (0, 1.55, 0), (0, -8, 3), 1.12, seed=5)
    f.limb("Chest", (0, 2.9, 0), "bob,0,1,0,1.2,0.06,1")
    stone(f, "P", (2.9, 1.35, 1.65), (0, 2.95, 0), (0, 4, -4), .82, seed=8)
    f.ring("G", .36, .1, (.05, 2.84, -.84), (0, 4, 0), seg=8, sides=3, start=-40, end=230)
    f.spike("G", (.05, 3.02, -.86), (.05, 2.3, -.8), .1, belly=.3)
    f.limb("Head", (0, 3.9, 0), "bob,0,1,0,1.2,0.08,2;gaze")
    stone(f, "P", (1.55, 2.25, 1.35), (0, 4.75, 0), (0, 0, 5), .72, seed=11)
    stone(f, "S", (1.6, .42, .6), (-.03, 5.05, -.55), (12, 0, 7), 1, seed=2, bevel=.06)  # one heavy brow
    f.box("P", (.36, .78, .42), (0, 4.6, -.66), (-14, 0, 3), bevel=0, taper=.6, shade=1.0)
    for s in (-1, 1):
        f.dome("E:22243C", (.27, .24), .05, (s * .37, 4.68 + s * .04, -.62), seg=7)
        f.dome("G", (.17, .17), .1, (s * .37, 4.68 + s * .04, -.66), seg=6)
    for x, y, r, l in ((-.52, 4.3, .24, .9), (-.27, 4.2, .28, 1.35), (.03, 4.2, .3, 1.35), (.33, 4.22, .27, 1.2), (.56, 4.32, .22, .8)):
        f.tube("A", [(x, y + .18, -.6), (x * .95, y - l * .4, -.86), (x * .6, y - l, -.82)], [r * .7, r, 0], sides=5, smooth=1, shade=1 - abs(x) * .25)
    with f.pair("Arm", (1.75, 3.2, 0), "sway,1,0,0,1.2,0.08"):
        stone(f, "S", (.8, 1.35, .9), (1.98, 2.55, -.05), (0, 0, 8), .9, seed=4)
        stone(f, "P", (1.05, .85, 1.15), (2.1, 1.4, -.25), (0, 10, 4), .9, seed=9)
    f.limb("Body", (0, 1.5, 0))
    with f.stage(2):  # moss
        f.limb("Extra", (0, 3.9, 0), "bob,0,1,0,1.2,0.06,1")
        f.lathe("A", [(.72, -.12), (.6, .14), (0, .3)], (-1.0, 3.5, .1), (0, 0, 6), sides=8, squash=1.1)
        f.tube("A", [(-1.2, 3.5, -.6), (-1.25, 3.2, -.92), (-1.2, 2.6, -.9)], [.2, .24, 0], sides=5, smooth=1)
        f.limb("Head", (0, 3.9, 0))
        f.lathe("A", [(.6, -.14), (.5, .12), (0, .32)], (-.1, 5.85, 0), (0, 0, 7), sides=8)
        for x, h in ((-.2, .5), (.12, .4)):
            f.feather("A", (x - .1, 6.0, 0), (x * 2.4 - .1, 6.0 + h, -.05), .26)
    with f.stage(3):
        f.limb("Runes", (0, 3.4, 0), "spin,0,1,0,0.6")
        for k in range(5):
            f.plate("G", [(-.2, -.3), (.02, -.12), (.2, -.3), (.1, .06), (.2, .36), (-.02, .16), (-.2, .36), (-.08, .04)], .14, polar(2.75, k * 72 + 18, 3.9), (0, -k * 72 - 108, 0), bevel=0)
    with f.stage(4):  # the circle it came from
        f.limb("Circle", (0, 2, 0), "spin,0,1,0,-0.25")
        for k in range(5):
            stone(f, "S", (.95, 1.25 + k % 2 * .55, .7), polar(3.0, k * 72 - 26, .8 + k % 2 * .25), (0, -k * 72 - 72, 6 - k * 3), .8, seed=20 + k, bevel=.07)
    return f.finish(tris=1100)


def LanternWidow():
    """She keeps her face in the lantern, so that nobody else can lose it."""
    f = Forge("LanternWidow", {"P": "4A5296", "S": "7682C4", "A": "D9A540", "G": "FFCF6B"}, float=.04, ground=.85)
    f.limb("Body", (0, 2.4, 0), "sway,0,0,1,0.9,0.03")
    f.lathe("P", [(1.75, .3), (1.05, 1.2), (.66, 2.4), (.62, 3.1), (.82, 3.7), (.4, 4.2)], sides=12, folds=3, fold=.13, torn=.28, squash=.88)
    f.cloak("S", [(1.12, 2.85), (.9, 3.65), (.45, 4.25)], open=(80, 40), cols=8, folds=5, fold=.08, torn=.3, squash=.9)
    f.limb("Head", (0, 4.2, 0))
    f.clay("S", [((0, 4.7, .05), (.76, .84, .76)), [(0, 5.15, .2), (.12, 5.95, .7), .5, .27], [(.12, 5.95, .7), (.45, 6.0, 1.3), .27, .1]], cut=[((0, 4.62, -.78), (.47, .64, .62))], tris=170, angle=60)
    f.dome("E:12102A", (.5, .66), .04, (0, 4.62, -.3), seg=8)  # nothing in the hood
    f.limb("Tail", (0, 5, .6), "sway,0,1,0,1.8,0.1;sway,1,0,0,1.3,0.08")
    f.tube("P", [(-.15, 5.2, .6), (-.35, 3.9, 1.0), (-.25, 2.5, 1.3), (-.6, 1.3, 1.9)], [.35, .55, .48, 0], sides=4, smooth=1, flat=.25, angle=70)
    f.tube("P", [(.25, 5.0, .6), (.45, 3.8, 1.1), (.4, 2.7, 1.2), (.75, 1.9, 1.7)], [.3, .42, .36, 0], sides=4, smooth=1, flat=.25, angle=70)
    f.limb("ArmL", (-.7, 3.8, 0))
    f.tube("S", [(-.55, 3.85, 0), (-1.25, 3.0, -.2), (-.75, 2.45, -.85)], [.26, .34, .44], sides=6, smooth=1)
    f.paw("P:D5CBE8", .62, (-.8, 2.5, -.75), (-10, -40, 0), curl=.4, thumb=0, sharp=0)
    f.limb("ArmR", (.7, 3.8, 0))
    f.tube("S", [(.55, 3.85, 0), (1.45, 3.85, -.4), (2.0, 4.8, -1.05)], [.26, .4, .38], sides=6, smooth=1)
    f.tube("S", [(1.35, 3.8, -.4), (1.75, 3.6, -.55), (1.55, 2.2, -.4)], [.3, .4, 0], sides=4, smooth=1, flat=.6)  # the long sleeve
    f.paw("P:D5CBE8", .66, (2.05, 4.85, -1.1), (40, 0, 0), curl=.8, thumb=0, sharp=0)
    f.limb("Lantern", (2.05, 5.25, -1.45), "sway,1,0,0.4,1.5,0.16")
    c = (2.05, 0, -1.5)
    f.ring("A", .24, .08, (2.05, 5.08, -1.5), seg=6, sides=3)
    f.lathe("A", [(1.0, 4.3), (.4, 4.68), (.12, 4.95)], c, sides=6, angle=20)
    f.lathe("A", [(.5, 2.68), (.86, 2.86), (.8, 3.05)], c, sides=6, angle=20)
    f.lathe("G", [(.6, 3.0), (.78, 3.6), (.68, 4.34)], c, sides=6, angle=20)
    for a in (0, 60, 120, 180):
        x, _, z = polar(.8, a)
        f.tube("A", [(c[0] + x, 2.95, c[2] + z), (c[0] + x * 1.06, 3.6, c[2] + z * 1.06), (c[0] + x * .95, 4.4, c[2] + z * .95)], .08, sides=3, smooth=1)
    for s in (-1, 1):
        f.plate("E:4A2410", [(s * x, y) for x, y in ((.1, .0), (.17, .16), (.33, .1), (.36, -.08), (.22, -.16))], .1, (2.05, 3.78, -2.2), bevel=0)
    f.plate("E:4A2410", [(-.2, .08), (0, 0), (.2, .08), (.1, -.1), (-.1, -.1)], .1, (2.05, 3.4, -2.18), bevel=0)
    with f.stage(2):
        f.limb("Body", (0, 2.4, 0))
        f.ring("A", .72, .12, (0, 2.75, 0), (90, 0, 0), seg=9, sides=3)
        f.tube("A", [(.1, 2.75, -.62), (.2, 2.1, -.78), (.1, 1.3, -1.0)], [.12, .16, .2], sides=4, smooth=1, flat=.4)
        f.dome("G", .2, .1, (0, 2.78, -.72), seg=6)
    with f.stage(3):  # moths of light
        f.limb("Extra", (2.05, 3.7, -1.5), "spin,0,1,0,0.7")
        for k in range(4):
            p = Vector(polar(1.35, k * 90 + 45, 3.1 + k * .5)) + Vector((2.05, 0, -1.5))
            for s in (-1, 1):
                f.spike("G", p, p + Vector((s * .34, .26, .05)), .13, belly=.65)
    with f.stage(4):
        f.limb("Halo", (0, 4.9, .7), "sway,0,0,1,1,0.12")
        f.ring("A", 1.4, .12, (0, 4.75, .75), seg=12, sides=3, start=-30, end=210)
        for s in (-1, 1):
            f.lathe("A", [(.36, 0), (.08, .28)], (s * 1.25, 3.95, .75), sides=5)
            f.spike("G", (s * 1.25, 3.98, .75), (s * 1.25, 3.35, .75), .24, sides=5, belly=.45)
        rays(f, "A", 5, 1.42, [.55, .8], .15, (0, 4.75, .75), 30, 30, belly=.2)
    return f.finish(tris=1035)


def Idol():
    """Four faces, four moods; it turns to the one you deserve."""
    f = Forge("Idol", {"P": "BC7850", "S": "E8B272", "A": "2FA58E", "G": "FFE36E"}, ground=.86)

    def face(k, y, w, h, mood, eyes):
        turn = k * 90
        m = frame((0, y, 0), (0, turn, 0))
        z = -w / 2
        put = lambda x, yy, zz: tuple(m @ Vector((x, yy, z + zz)))
        quad = lambda role, pts, zz, thick: f.plate(role, pts, thick, put(0, 0, zz), (0, turn, 0), bevel=0)
        a, b = w * .42, h * .42
        quad("S", [(-a, b * .5), (-a * .72, b), (a * .72, b), (a, b * .5), (a * .8, -b), (-a * .8, -b)], .02, .2)
        lift = {"laugh": (.12, .0), "rage": (-.14, .14), "sorrow": (.18, -.1), "sleep": (0, 0)}[mood]
        for s in (-1, 1):
            tall = .07 if mood == "sleep" else .2
            quad(eyes, [(s * w * .1, h * .12 + lift[0]), (s * w * .13, h * .12 + lift[0] + tall), (s * w * .33, h * .12 + lift[1] + tall), (s * w * .31, h * .12 + lift[1] - .04)], -.1, .1)
        f.spike("P", put(0, h * .26, -.02), put(0, -h * .1, -.4), .2)
        mouths = {"laugh": [(-.36, -.02), (-.2, -.13), (.2, -.13), (.36, -.02), (.24, -.36), (-.24, -.36)], "rage": [(-.26, -.3), (-.18, -.12), (.18, -.12), (.26, -.3), (.26, -.38), (-.26, -.38)],
                  "sorrow": [(-.22, -.36), (-.1, -.2), (.1, -.2), (.22, -.36), (0, -.28)], "sleep": [(-.08, -.18), (.08, -.18), (.08, -.32), (-.08, -.32)]}
        quad("E:3A1A1E", [(x * w, yy * h) for x, yy in mouths[mood]], -.1, .1)
        if mood in ("laugh", "rage"):
            for s in (-1, 1):
                f.spike("S", put(s * .15 * w, (-.1 if mood == "laugh" else -.38) * h, -.16), put(s * .15 * w, (-.27 if mood == "laugh" else -.16) * h, -.16), .13)
    f.limb("Base", (0, 0, 0))
    base = f.box("S", (2.95, .6, 2.95), (0, .3, 0), bevel=.14)
    f.carve(base, (1, 1, 1), (1.65, .75, -1.6), (0, 45, 0))  # the corner that broke
    f.limb("Low", (0, 1.4, 0), "tick,0,1,0,0.55,1.5708")
    f.box("P", (2.45, 1.85, 2.45), (0, 1.5, 0), bevel=.28, taper=.94)
    for k, mood in enumerate(("laugh", "sorrow", "sleep", "rage")):
        face(k, 1.5, 2.36, 1.85, mood, "E:3A1A1E")
    f.limb("Head", (0, 3.2, 0), "tick,0,1,0,-0.4,1.5708,2")
    f.box("A", (2.5, .3, 2.5), (0, 2.55, 0), (0, 0, 0), bevel=.1)
    f.box("P", (1.85, 1.75, 1.85), (0, 3.5, 0), bevel=.22, taper=1.12)
    for k, mood in enumerate(("rage", "sleep", "laugh", "sorrow")):
        face(k, 3.5, 1.95, 1.75, mood, "G")
    f.limb("Top", (0, 4.6, 0), "bob,0,1,0,1.4,0.1")
    f.box("S", (2.5, .35, 2.5), (0, 4.66, 0), bevel=.1, taper=.86)
    f.lathe("A", [(.95, 4.8), (.8, 5.1), (0, 5.7)], sides=4, angle=20)
    with f.stage(2):
        f.limb("Low", (0, 1.4, 0))
        with f.pair():
            f.tube("A", [(1.05, 1.8, 0), (1.7, 1.75, 0), (1.95, 1.0, 0), (1.5, .7, 0)], [.3, .36, .3, .2], sides=5, smooth=1)
    with f.stage(3):
        with f.pair("Wing", (1.1, 3.5, 0)):
            for role, y0, x, y, w in (("S", 3.95, 2.65, 5.0, .75), ("A", 3.55, 2.8, 4.1, .75), ("S", 3.15, 2.5, 3.1, .65)):
                f.feather(role, (.95, y0, .1), (x, y, .25), w, (0, .16, 0), .4, .8)
    with f.stage(4):
        f.limb("Halo", (0, 5.6, 0), "spin,0,1,0,0.7")
        for k in range(8):
            f.spike("G", polar(.62, k * 45, 5.35), polar(1.55 if k % 2 else 1.9, k * 45, 5.75), .2, belly=.35)
        f.spike("G", (0, 5.5, 0), (0, 6.75, 0), .34, belly=.35)
    return f.finish(tris=1100)


def Weeper():
    """A fountain that cannot stop crying; the tears fall upwards."""
    f = Forge("Weeper", {"P": "D2D6E8", "S": "9DA2CA", "A": "6070AC", "G": "7FD6FF"}, ground=.86)
    f.limb("Body", (0, 2, 0))
    f.lathe("A", [(1.15, 0), (.85, .35), (1.75, .62), (1.95, .95), (1.7, 1.0), (1.5, .75)], sides=10, angle=30)
    f.lathe("P", [(1.35, .7), (1.0, 1.5), (.75, 2.5), (.5, 3.2)], sides=12, folds=3, fold=.14)
    f.limb("Head", (0, 3.3, -.1), "gaze;sway,1,0,0,0.9,0.05")
    f.clay("P", [((0, 3.72, -.4), (.76, .8, .72)), ((0, 3.35, -.6), (.48, .4, .46))], tris=110, angle=80)
    f.clay("S", [((0, 4.05, -.05), (1.0, .82, .92)), [(-.75, 3.9, -.3), (-1.0, 2.3, -.45), .32, .2], [(.78, 3.9, -.3), (1.15, 1.45, -.55), .34, .2], [(0, 3.8, .5), (.1, 1.7, .85), .72, .4]],
           cut=[((0, 3.62, -1.05), (.62, .8, .6))], tris=150, angle=60)
    for s in (-1, 1):
        f.dome("E:39406B", (.2, .27), .09, (s * .3, 3.72, -1.0), (0, -s * 14, -s * 16), seg=7)
        f.dome("G", (.09, .12), .07, (s * .29, 3.66, -1.1), seg=5)
        f.tube("S", [(s * .12, 4.16, -1.08), (s * .55, 3.92, -.98)], [.1, .06], sides=4, smooth=1)  # brows of somebody who is sorry
    f.plate("E:39406B", [(-.14, -.05), (0, .05), (.14, -.05), (0, -.01)], .12, (0, 3.3, -1.02), bevel=0)
    with f.pair("Arm", (.7, 2.9, 0), "sway,1,0,0,1.1,0.05"):
        f.tube("P", [(.5, 2.95, 0), (1.15, 2.2, -.55), (.62, 2.1, -1.15)], [.3, .38, .34], sides=6, smooth=1, shade=.95)
        f.paw("P", .72, (.55, 2.15, -1.05), (12, 38, 168), curl=.45, thumb=0, sharp=0)
    f.limb("Tears", (0, 4, -1), "bob,0,1,0,1.1,0.25")
    f.ball("G", (.6, .26, .5), (0, 2.42, -1.42), seg=6, rings=3)
    for x, y, z, r in ((.36, 4.15, -1.12, .12), (-.36, 4.3, -1.12, .13), (.62, 4.75, -1.1, .15), (-.6, 5.0, -1.05, .17), (.85, 5.45, -.95, .19), (-.78, 5.85, -.9, .21)):
        f.spike("G", (x, y - r, z), (x, y + r * 2.6, z), r, sides=5, belly=.68)
    with f.stage(2):
        f.limb("Pool", (0, .9, 0), "beat,0,0,0,1.1,0.04")
        with f.look(alpha=.25):
            f.lathe("G", [(1.62, .86), (0, .96)], sides=10)
        for a in (30, 150, 265):
            x, y, z = polar(1.75, a, .9)
            f.spike("G", (x, y, z), (x * 1.12, .15, z * 1.12), .17, sides=5, belly=.7)
    with f.stage(3):  # its wings are only water
        with f.pair("Wing", (.7, 3, .6)):
            for pts, r in (([(.45, 2.9, .6), (1.15, 3.4, .9), (1.45, 4.4, .95), (1.2, 5.6, .8)], .42), ([(.45, 2.6, .6), (1.55, 2.8, .9), (2.15, 3.6, .9), (2.1, 4.7, .7)], .4), ([(.45, 2.3, .6), (1.6, 2.1, .85), (2.45, 2.6, .8), (2.7, 3.5, .6)], .34)):
                f.tube("S:B4E4F8", pts, [r * .5, r, r * .95, 0], sides=5, smooth=1, flat=.5, angle=70)
    with f.stage(4):
        f.limb("Halo", (0, 5.2, 0), "spin,0,1,0,0.4;bob,0,1,0,1.1,0.1")
        f.ring("G", 1.05, .1, (0, 5.35, -.1), (90, 0, 0), seg=10, sides=3)
        for k in range(5):
            x, y, z = polar(1.05, k * 72, 5.35)
            f.spike("P", (x, y - .1, z - .1), (x, y + .85, z - .1), .17, belly=.6)
    return f.finish(tris=1100)


def Thornmaw():
    """A flower that opens inwards, all the way down."""
    f = Forge("Thornmaw", {"P": "B22F70", "S": "F06A9E", "A": "44876E", "G": "FFD45E"}, ground=.86)
    f.limb("Body", (0, .4, 0))
    f.tube("A", [(-.05, .42, .5), (.55, 1.0, .8), (.3, 2.0, 1.0), (0, 2.9, .85), (0, 3.7, .4)], [.6, .46, .4, .42, .5], sides=7, smooth=2, angle=70)
    for a, l in ((-150, 2.3), (-35, 2.0), (25, 1.8), (100, 1.9), (170, 2.1)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        f.tube("A", [(0, .3, .5), (c * l * .5, .85, .5 + s * l * .5), (c * l, .12, .5 + s * l)], [.12, .2, 0], sides=5, smooth=1, flat=3, shade=.9)
    for a, b in (((.8, 1.0, .75), (1.45, 1.4, .6)), ((.1, 1.6, .9), (-.5, 1.9, .8)), ((.55, 2.1, .9), (1.1, 2.6, .8)), ((.3, 1.4, 1.25), (.4, 1.7, 1.9))):
        f.spike("S", a, b, .2)
    f.limb("Head", (0, 3.8, .3), "gaze;sway,0,0,1,0.9,0.08")
    c = (0, 3.95)

    def petals(role, n, first, r0, long, wide, z, curl, short=-1):
        for k in range(n):
            a = first + k * 360 / n
            at = lambda r, zz: (c[0] + math.cos(math.radians(a)) * r, c[1] + math.sin(math.radians(a)) * r, zz)
            if k == short:  # something bit this one
                f.tube(role, [at(r0, z), at(r0 + long * .4, z - curl * .1), at(r0 + long * .62, z - curl * .35)], [wide * .6, wide, wide * .8], sides=6, smooth=1, flat=.3, angle=50)
            else:
                f.tube(role, [at(r0, z), at(r0 + long * .42, z - curl * .05), at(r0 + long * .78, z - curl * .5), at(r0 + long, z - curl)], [wide * .6, wide, wide * .72, 0], sides=6, smooth=1, flat=.3, angle=50)
    petals("P", 5, 90, .65, 1.75, .72, .3, .7, short=3)
    petals("S", 5, 54, .65, 1.25, .6, .05, .75)
    f.ball("P", (2.3, 2.3, 1.4), (0, 3.95, .3), seg=10, rings=6)
    f.dome("E:2A0A1C", 1.0, .06, (0, 3.95, -.42), seg=12)
    f.ring("S", 1.0, .2, (0, 3.95, -.35), seg=12, sides=4)
    for s in (-1, 1):  # two eyes over the mouth
        f.dome("E:FFF6E4", .4, .3, (s * .58, 5.05, -.42), (10, -s * 8, 0), seg=8, name="Globe")
        f.dome("E:FFB020", .24, .1, (s * .54, 5.01, -.66), (6, 0, 0), seg=6, name="Iris")
        f.dome("E:0B0812", (.07, .17), .08, (s * .53, 5.0, -.73), (6, 0, 0), seg=5, name="Pupil")
        f.tube("P", [(s * .1, 5.02, -.72), (s * .6, 5.36, -.72), (s * 1.12, 5.62, -.35)], [.1, .24, 0], sides=5, smooth=1)
    f.limb("Teeth", (0, 3.95, 0), "gaze;spin,0,0,1,0.5")
    for k in range(9):
        a = k * 40 + 10
        o = Vector(polar(1, a, 0, 0))
        f.spike("E:FFF6E4", Vector((0, 3.95, -.45)) + o * 1.0, Vector((0, 3.95, -.72)) + o * (.42 if k % 2 else .58), .2)
    f.limb("Tongue", (0, 3.95, 0), "gaze;beat,0,0,0,2.6,0.12")
    f.dome("G", .42, .16, (0, 3.95, -.48), seg=9)
    with f.stage(2):
        with f.pair("Arm", (.4, 1.8, .8)):
            f.tube("A", [(.35, 1.8, .9), (1.35, 1.5, .5), (2.05, 2.1, .1), (2.1, 2.7, -.1)], [.22, .22, .2, .24], sides=5, smooth=1)
            for a, l in ((130, .75), (90, .95), (45, .8)):
                o = Vector(polar(1, a, 0, 0))
                f.spike("S", Vector((2.1, 2.7, -.1)) + o * .05, Vector((2.1, 2.75, -.25)) + o * l, .26, sides=5, belly=.45)
    with f.stage(3):
        f.limb("Head", (0, 3.8, .3))
        for k in range(5):
            o = Vector(polar(1, 90 + 36 + k * 72, 0, 0))
            f.feather("A", Vector((0, 3.95, .55)) + o * .6, Vector((0, 3.95, .35)) + o * 2.65, .75)
    with f.stage(4):
        f.limb("Pollen", (0, 3.8, 0), "spin,0.2,1,0,0.8")
        for k in range(6):
            x, y, z = polar(2.8, k * 60, 2.6 + (k % 3) * 1.0)
            f.spike("G", (x, y, z), (x, y + .5, z), .2, belly=.5)
        f.limb("Head", (0, 3.8, .3))
        petals("S", 5, 54, .9, 2.0, .5, .65, .1)
    return f.finish(tris=1400)


def VeilOracle():
    """Blindfolded, bodiless; the hands do the seeing."""
    f = Forge("VeilOracle", {"P": "F7E8D6", "S": "E9A9C4", "A": "E3B04B", "G": "C8A6FF"}, float=.08, ground=.88)
    f.limb("Head", (0, 3.4, 0), "gaze;sway,0,0,1,0.7,0.04")
    f.clay("P", [((0, 4.0, 0), (.88, 1.0, .88)), ((0, 3.35, -.24), (.68, .58, .64)), [(0, 3.0, .1), (0, 2.1, .15), .38, .46], [(0, 3.75, -.86), (0, 3.5, -.94), .1, .15]], tris=190, angle=80)
    f.plate("P:C25F78", [(-.2, .02), (-.06, .08), (.06, .08), (.2, .02), (.08, -.08), (-.08, -.08)], .1, (0, 3.17, -.83), (-12, 0, 0), bevel=0)
    f.ring("A", .86, .1, (0, 4.05, 0), (90, 0, 6), seg=12, sides=4, flat=3)
    f.mask("G", [(-.4, 0), (-.2, .17), (0, .22), (.2, .17), (.4, 0), (.2, -.17), (0, -.22), (-.2, -.17)], .1, .06, 1, (0, 4.05, -.98))  # somebody embroidered an eye on it
    f.dome("E:3C2566", (.1, .17), .05, (0, 4.05, -1.06), seg=6)
    f.limb("Tail", (0, 4.6, .5), "sway,0,1,0,1.4,0.05;sway,1,0,0,1.1,0.05")
    f.cloak("S", [(1.75, 1.2), (1.45, 2.4), (1.2, 3.8), (.95, 4.75), (.3, 5.25)], (0, 0, .1), open=(170, 95), cols=9, folds=5, fold=.1, torn=.6, squash=.95)
    f.tube("A", [(.3, 4.0, 1.25), (.75, 3.3, 1.6), (.55, 2.3, 1.7), (1.0, 1.5, 1.9)], [.15, .24, .2, 0], sides=4, smooth=1, flat=.4)
    f.tube("A", [(.2, 4.0, 1.25), (.1, 3.1, 1.65), (.3, 2.4, 1.7)], [.15, .22, .16], sides=4, smooth=1, flat=.4)
    f.limb("Body", (0, 1, 0))
    f.lathe("A", [(0, .55), (.45, 1.35), (1.0, 2.0), (.85, 2.2), (.5, 2.4)], sides=10, squash=.85, angle=25)
    for k in range(4):
        a = k * 90 + 50
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        yaw = math.degrees(math.atan2(-c, -s))
        y = 2.2 + (k % 2) * 1.2
        f.limb("Hand%d" % k, (0, 3.2, 0), "spin,0,1,0,0.45;bob,0,1,0,1.3,0.2,%d" % k)
        f.paw("P", 1.05, (c * 2.35, y, s * 2.35), (80, 0, -yaw), curl=.12, thumb=1 if k % 2 else 0, spread=1.15, sharp=.0, fingers=3)
        m = frame((c * 2.35, y, s * 2.35), (80, 0, -yaw))
        f.dome("G", (.17, .24), .1, tuple(m @ Vector((0, -.2, -.42))), (0, yaw, 0), seg=6)
    with f.stage(2):
        f.limb("Head", (0, 3.4, 0))
        with f.pair():
            f.spike("A", (.92, 3.85, -.1), (.95, 3.1, -.1), .14, belly=.8)
            f.spike("A", (.95, 3.15, -.1), (.95, 2.5, -.1), .22, sides=5, belly=.6)
    with f.stage(3):
        f.limb("Halo", (0, 4.1, 1.0), "spin,0,0,1,0.3")
        f.ring("A", 1.75, .12, (0, 4.1, 1.0), seg=14, sides=3)
        rays(f, "A", 10, 1.75, [.85, .5], .18, (0, 4.1, 1.0), 18, belly=.25)
    with f.stage(4):
        f.limb("Eyes", (0, 4.1, 1.0), "spin,0,0,1,-0.2")
        for k in range(3):
            x, y, z = polar(2.55, k * 120 + 90, 4.1, .9)
            f.dome("E:FFF9F0", .4, .28, (x, y, z), seg=8, name="Globe")
            f.dome("E:A67CF0", .23, .1, (x, y, z - .22), seg=6, name="Iris")
            f.dome("E:0B0812", (.07, .16), .07, (x, y, z - .29), seg=5, name="Pupil")
    return f.finish(tris=1400)


def AbyssWalker():
    """It crossed the abyss on foot. That is what the legs are for."""
    f = Forge("AbyssWalker", {"P": "453978", "S": "7462BE", "A": "8F74E4", "G": "6FF2FF"}, ground=.85)
    f.limb("Body", (0, 4.4, 0))
    f.clay("P", [[(0, 4.2, .45), (0, 5.15, -.05), .56, .82], ((0, 3.95, .45), (.66, .45, .52)), [(-.7, 5.3, .05), (.7, 5.3, .05), .5, .5]], tris=150, angle=70)
    for y, w in ((4.95, .5), (4.6, .4), (4.28, .28)):  # light between the ribs
        f.plate("G", [(-w, .14), (0, 0), (w, .14), (w * .8, 0), (0, -.13), (-w * .8, 0)], .2, (0, y, -.78 + (4.95 - y) * .75), (-24, 0, 0), bevel=0)
    with f.pair():
        f.tube("P", [(.35, 4.05, .4), (1.45, 3.45, .95), (1.1, 1.7, .45), (1.55, .45, .8), (1.65, .02, .65)], [.36, .36, .27, .2, .36], sides=6, smooth=1, angle=70)
        f.ball("G", .62, (1.52, 3.4, .72), seg=5, rings=3)
    with f.pair("Arm", (.8, 5.35, 0), "sway,1,0,0.4,1.1,0.06"):
        f.tube("P", [(.7, 5.35, 0), (1.85, 5.25, .1), (2.35, 3.2, -.45), (2.1, 1.6, -1.15)], [.46, .44, .36, .3], sides=6, smooth=1, angle=70)
        f.ball("G", .66, (2.38, 3.2, -.7), seg=5, rings=3)
        f.spike("S", (1.75, 5.2, .1), (2.75, 6.2, .5), .42, sides=5)
        f.spike("S", (2.3, 3.4, -.3), (2.9, 3.9, .75), .34, sides=5)
        f.ring("S", .4, .12, (2.26, 2.3, -.78), (112, 0, 0), seg=7, sides=3)
        f.paw("S", 1.3, (2.1, 1.64, -1.1), (-62, 0, 0), curl=.55, thumb=-1, sharp=0)
    f.limb("Head", (0, 5.6, -.4), "gaze;sway,0,0,1,0.6,0.12")
    f.clay("P", [((0, 5.95, -.6), (.8, .7, .8)), [(0, 5.9, -.8), (0, 5.25, -2.05), .58, .24], [(0, 6.3, -.5), (0, 5.85, -1.5), .28, .14]], tris=150, angle=60)
    for s in (-1, 1):
        for k in range(3):
            f.dome("G", (.25 - k * .04, .17 - k * .025), .11, (s * (.62 - k * .12), 6.0 - k * .2, -1.12 - k * .33), (22, -s * (52 - k * 4), s * 18), seg=6)
        horn = [(s * .4, 6.25, -.35), (s * .95, 6.55, .1), (s * 1.0, 6.65, .85), (s * .7, 6.4, 1.5)]
        f.tube("S", horn if s > 0 else horn[:3], [.28, .25, .18, 0] if s > 0 else [.28, .25, .22], sides=5, smooth=1)
    with f.stage(2):
        f.limb("Tail", (0, 4.1, .8))
        f.tube("P", [(0, 4.1, .8), (.1, 3.3, 1.6), (-.2, 3.0, 2.4), (.2, 3.7, 3.0)], [.34, .28, .22, .14], sides=5, smooth=1, angle=70)
        f.spike("G", (.15, 3.6, 2.95), (.45, 4.8, 3.2), .3, sides=5, belly=.35)
    with f.stage(3):
        f.limb("Extra", (0, 5.4, .5), "sway,0,0,1,1.0,0.06")
        for a, l in ((90, 1.35), (58, 1.4), (122, 1.4), (30, 1.2), (150, 1.2)):
            o = Vector(polar(1, a, 0, 0))
            f.feather("A", Vector((0, 5.2, .55)) + o * .3, Vector((0, 5.2, 1.0)) + o * (l + .3), .6)
    with f.stage(4):  # it brought a piece of the abyss along
        f.limb("Rift", (0, 4.7, 1.4), "beat,0,0,0,1.2,0.04;sway,0,0,1,0.5,0.06")
        f.plate("E:0C0720", [(math.cos(k * math.tau / 12) * 1.95, math.sin(k * math.tau / 12) * 1.95) for k in range(12)], .1, (0, 4.75, 1.5), bevel=0)
        f.ring("G", 2.0, .1, (0, 4.75, 1.5), seg=12, sides=3)
        rays(f, "G", 6, 2.05, [.65, .4], .18, (0, 4.75, 1.5), 20, belly=.2)
    return f.finish(tris=1400)


def HollowRegent():
    """Crown, mantle, sceptre. The king himself was never found."""
    f = Forge("HollowRegent", {"P": "1F8373", "S": "175A5A", "A": "E8BC5E", "G": "7CFFD4"}, float=.05, ground=.84)
    f.limb("Body", (0, 3, 0), "sway,0,0,1,0.8,0.02")
    robe, gap, fold = [(1.95, .4), (1.55, 1.6), (1.3, 2.9), (1.25, 3.8), (.7, 4.4)], (95, 50), .09
    f.cloak("P", robe, open=gap, cols=14, thick=.14, folds=7, fold=fold, torn=.45, squash=.9, angle=50)
    f.cloak("S", [(r - .18, y + .1) for r, y in robe], open=(100, 55), cols=8, thick=.05, squash=.9)
    for s in (-1, 1):  # gold edge of the opening
        edge = []
        for r, y in robe:
            up = (y - .4) / 4.0
            w = math.radians(-90 + s * (gap[0] + (gap[1] - gap[0]) * up) / 2)
            k = r * (1 + fold * (1 - up * .7) * math.cos(w * 7)) + .02
            edge.append((math.cos(w) * k, y, math.sin(w) * k * .9))
        f.tube("A", edge, [.17, .15, .14, .14, .12], sides=5, smooth=1)
    f.cloak("P", [(.75, 4.1), (1.0, 4.8), (1.5, 5.5)], (0, 0, .1), (-10, 0, 0), open=(150, 170), cols=8, thick=.14)  # high collar
    f.lathe("A", [(.95, 0), (.85, .38), (.45, .7), (0, .8)], (1.4, 3.95, 0), (0, 0, -24), sides=9, angle=30)
    f.ring("A", .9, .1, (1.4, 4.02, 0), (90, 24, 0), seg=9, sides=3, shade=.75)
    f.lathe("A", [(.68, 0), (.55, .3), (0, .5)], (-1.3, 4.0, 0), (0, 0, 24), sides=8, angle=30)
    for x, y, h in ((1.15, 4.75, .7), (1.75, 4.6, 1.0), (2.15, 4.2, .8)):
        f.spike("A", (x, y - .15, 0), (x + .28 * (x - .4), y + h, .05), .22)
    f.limb("Soul", (0, 2.7, 0), "beat,0,0,0,1.6,0.12;spin,0,1,0,1.2")
    f.tube("G", [(0, 1.0, 0), (.08, 2.0, 0), (0, 2.8, 0), (-.05, 3.4, 0), (.1, 4.1, 0)], [0, .3, .5, .3, 0], sides=6, smooth=1)
    f.limb("Head", (0, 5.1, 0), "bob,0,1,0,1.3,0.1;gaze")
    f.ball("E:0E1E2A", (1.2, 1.35, 1.15), (0, 4.85, 0), seg=9, rings=6)  # shadow where the king was
    f.ring("A", .72, .1, (0, 5.4, 0), (90, 0, 0), seg=12, sides=4, flat=2.6)
    for s in (-1, 1):
        f.plate("G", [(s * x, y) for x, y in ((.08, -.08), (.16, .06), (.46, .22), (.4, -.02), (.24, -.12))], .2, (0, 4.92, -.55), bevel=0)
        horn = [(s * .68, 5.5, 0), (s * 1.3, 5.95, .1), (s * 1.2, 6.6, .05), (s * 1.45, 7.05, 0)]
        f.tube("A", horn if s < 0 else horn[:3], [.2, .2, .16, 0] if s < 0 else [.2, .2, .17], sides=5, smooth=1)  # it dropped once
        f.spike("A", (s * 1.25, 6.0, .1), (s * 1.95, 6.35, .05), .15)
        f.spike("A", (s * .5, 5.5, -.55), (s * .56, 6.3, -.62), .17)
    f.dome("G", (.13, .19), .1, (0, 5.4, -.8), seg=6)
    f.limb("ArmR", (1.9, 3.6, 0), "bob,0,1,0,1.3,0.12,1")
    f.lathe("P", [(.55, 0), (.4, .5), (.28, .9)], (2.2, 2.35, -.55), (-58, 0, 0), sides=8, shade=1)
    f.paw("A", .95, (2.3, 2.95, -1.0), (0, 14, 90), curl=1, thumb=1, sharp=.6)
    f.limb("Sceptre", (2.45, 3, -1.5), "bob,0,1,0,1.3,0.12,1")
    f.tube("S:2F8C84", [(2.45, .45, -1.5), (2.45, 4.75, -1.5)], [.12, .15], sides=6, smooth=1)
    f.spike("A", (2.45, .8, -1.5), (2.45, .1, -1.5), .22, belly=.25)
    f.ring("A", .52, .13, (2.45, 5.35, -1.5), seg=11, sides=4, start=-60, end=240)
    f.spike("G", (2.45, 4.75, -1.5), (2.45, 5.95, -1.5), .3, sides=5, belly=.45)
    f.limb("ArmL", (-1.9, 3.6, 0), "bob,0,1,0,1.3,0.12")
    f.lathe("P", [(.55, 0), (.4, .5), (.28, .9)], (-2.15, 2.2, -.45), (-58, 0, 0), sides=8, shade=1)
    f.paw("A", .95, (-2.2, 2.75, -.95), (22, 10, 172), curl=.45, thumb=1, sharp=.4)
    with f.stage(2):
        f.limb("Head", (0, 5.1, 0))
        f.tube("A", [(0, 5.5, -.7), (0, 6.2, -.85), (0, 7.1, -.7)], [.24, .27, 0], sides=5, smooth=1)
        f.spike("A", (0, 5.5, .65), (0, 6.5, .75), .22)
    with f.stage(3):
        f.limb("Halo", (0, 4.4, 1.2), "sway,0,0,1,0.8,0.05")
        f.ring("A", 1.9, .12, (0, 4.3, 1.3), seg=12, sides=4, start=-15, end=195)
        rays(f, "A", 7, 1.9, [.5, .8], .24, (0, 4.3, 1.3), 0, 30, belly=.2)
    with f.stage(4):  # a court of wisps
        f.limb("Wisps", (0, 3, 0), "spin,0,1,0,-0.7")
        for k in range(4):
            x, y, z = polar(2.95, k * 90 + 15, 1.6 + (k % 2) * 1.7)
            f.tube("G", [(x, y - .3, z), (x, y, z), (x + .05, y + .35, z), (x - .05, y + .9, z)], [.12, .28, .24, 0], sides=6, smooth=1)
            d = Vector(polar(1, k * 90 + 15))
            for s in (-1, 1):
                q = Vector((x, y + .08, z)) + d * .25 + Vector((-d.z, 0, d.x)) * s * .11
                f.ball("E:0E3A3A", (.1, .17, .1), tuple(q), seg=4, rings=3)
    return f.finish(tris=1900)


MODELS = {m.__name__: m for m in (Rootshade, Menhir, LanternWidow, Idol, Weeper, Thornmaw, VeilOracle, AbyssWalker, HollowRegent)}
