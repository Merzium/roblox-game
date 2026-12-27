"""Entities of the Celestial Spires: light, glass, clockwork and the things that hide in brightness."""
import math
from forge import Forge, frame
from layout import around, mix, shrink


def star(f, role, r, pos, rot=(0, 0, 0), h=.12, **o):
    """A four-pointed star that looks to the front."""
    f.plate(role, [(0, r), (.26 * r, .26 * r), (r, 0), (.26 * r, -.26 * r), (0, -r), (-.26 * r, -.26 * r), (-r, 0), (-.26 * r, .26 * r)], h, pos, rot, bevel=0, **o)


def HaloNovice():
    """A brand new angel, still egg-shaped, wearing a halo three sizes too big and wondering which way is up."""
    f = Forge("HaloNovice", {"P": "FFF4DC", "S": "BFD9FF", "A": "F2B84B", "G": "FFF0A6"}, float=.12)
    f.limb("Head", (0, 2.9, 0))
    f.lathe("P", [(0, 1.25), (.62, 1.5), (1.2, 2.2), (1.36, 2.95), (1.16, 3.7), (.62, 4.25), (0, 4.42)], sides=14)
    f.tube("A", [(0, 4.3, 0), (.1, 4.75, 0), (.45, 4.95, 0), (.62, 4.65, 0)], [.22, .17, .13, 0], sides=5, smooth=2)
    f.dome("E:2B3A6B", .86, .3, (0, 2.95, -1.12), (-2, 0, 0), seg=12)
    f.dome("G", .54, .14, (-.06, 2.92, -1.34), seg=10)
    f.dome("E:0B0812", (.24, .32), .08, (-.08, 2.92, -1.46), seg=8)
    f.dome("E:FFFFFF", .13, .05, (.1, 3.12, -1.5), seg=6)
    with f.pair():
        f.dome("A:FFA98C", (.22, .14), .06, (.84, 2.28, -.92), (12, -42, 0), seg=6)
    f.dome("E:2B3A6B", (.12, .16), .08, (0, 1.98, -.98), (20, 0, 0), seg=6)
    with f.pair("Wing", (1.1, 3.1, .3)):
        f.feather("P", (1.05, 3.05, .35), (2.6, 4.2, .75), .9, (-.1, .25, 0))
        f.feather("S", (1.05, 2.95, .4), (2.75, 3.3, .85), .85, (0, .22, 0))
    f.limb("WingR", (1.1, 3.1, .3))
    f.feather("P", (1.05, 2.8, .45), (2.35, 2.45, .85), .75, (0, .2, 0))
    f.limb("WingL", (-1.1, 3.1, .3))  # this one has not grown yet
    f.feather("P", (-1.05, 2.8, .45), (-1.7, 2.65, .7), .5, (0, .1, 0))
    f.limb("HaloA", (0, 2.5, 0), "spin,0.12,1,0,1.3")
    f.ring("A", 1.95, .2, (0, 2.1, 0), (76, 0, 9), seg=18, sides=5)
    f.limb("HaloB", (0, 2.9, 0), "spin,1,0.2,0.4,-1")
    f.ring("G", 2.5, .07, (0, 2.9, 0), (10, 40, 0), seg=20, sides=3)
    f.limb("Tail", (0, 1.4, 0), "sway,0,0,1,2.2,0.16")
    f.tube("S", [(0, 1.6, 0), (-.06, .95, .05), (.12, .4, .05), (.55, .16, 0), (.72, .5, 0)], [.6, .42, .28, .18, 0], sides=7, smooth=2)
    with f.stage(2):
        f.limb("Crown", (0, 5.3, 0), "bob,0,1,0,1.7,0.15")
        star(f, "G", .46, (0, 5.5, 0), h=.2)
    with f.stage(3):
        with f.pair("LowWing", (.9, 2.2, .4), "sway,0,0,1,2.4,0.16"):
            f.feather("S", (.95, 2.1, .5), (2.4, 1.4, .95), .75, (0, .2, 0))
            f.feather("P", (.8, 1.9, .5), (1.75, .7, .9), .65, (0, .15, 0))
    with f.stage(4):
        f.limb("Crown", (0, 5.3, 0))
        for k in range(5):
            a = math.radians(10 + k * 40)
            f.feather("A", (math.cos(a) * .62, 5.5 + math.sin(a) * .62, .05), (math.cos(a) * (1.5 + (k == 2) * .3), 5.5 + math.sin(a) * (1.5 + (k == 2) * .3), .05), .34)
        f.limb("Motes", (0, 2.8, 0), "spin,0,1,0.2,0.6")
        for a, x, z in around(4, 3.0, 30):
            f.crystal("G", .15, .5, (x, 2.5 + math.sin(a) * .5, z), sides=4)
    return f.finish(tris=1400)


def GlassChoir():
    """Five singers blown in glass on one step of cloud. The tall one carries the note; the small one is flat, and proud of it."""
    f = Forge("GlassChoir", {"P": "9FD4FF", "S": "D8C2FF", "A": "F2F7FF", "G": "FF9FE0"})
    f.limb("Base", (0, 0, 0), "")
    f.lathe("A", [(2.7, 0), (2.85, .2), (2.55, .45), (0, .5)], sides=14, squash=.62, folds=0)
    f.lathe("A", [(2.0, .4), (2.05, .6), (1.8, .78), (0, .8)], (0, 0, .3), sides=12, squash=.55)
    f.limb("Heart", (0, 2, 0), "beat,0,0,0,2,0.2")
    singers = ((0, .7, 4.3, .45, 0, 1), (1.15, .45, 3.2, -.15, -9, 2), (-1.15, .45, 3.5, -.15, 7, 3), (2.05, .4, 2.0, .1, -12, 4), (-2.05, .4, 2.35, .1, 16, 4))
    for x, y0, h, z, tilt, n in singers:
        turn = (0, 0, tilt * .5)
        up = lambda px, py, pz: tuple(frame((x, y0, z), turn) @ frame((px, py, pz)).translation)
        f.limb("Heart")
        f.lathe("G", [(0, .2), (.24, .5), (.13, h * .55), (0, h * .74)], (x, y0, z), turn, sides=5)
        f.limb(f"Voice{n}", (x if n < 4 else 0, .4, z), f"bob,0,1,0,2,0.14,{n * 1.2:g}")
        with f.look(alpha=.38, neon=False):
            f.lathe("P" if n % 2 else "S", [(.68, .02), (.74, .16), (.5, h * .4), (.3, h * .72), (.42, h * .84), (.24, h * .92)], (x, y0, z), turn, sides=9)
        f.lathe("A", [(.5, 0), (.56, .1), (.3, .3)], up(0, h * .84, 0), turn, sides=8)
        head = (0, 0, tilt)
        cy = h + .42
        f.ball("A", (.98, 1.12, .95), up(0, cy, 0), head, seg=9, rings=6)
        f.tube("A", [up(0, cy + .45, .05), up(.05, cy + .85, .1), up(.28 if n != 3 else -.28, cy + 1.05, .1)], [.3, .16, 0], sides=5, smooth=1)
        o = .2 if n == 1 else .15
        f.dome("E:8A2F7C", (o, o * (1.5 if x >= 0 else 1.25)), .06, up(0 if n < 4 else x * .03, cy - .22, -.4), (10, 0, tilt), seg=8)
        for s in (-1, 1):
            f.plate("E:4A2A66", [(-.13, .06), (0, -.07), (.13, .06), (.1, -.03), (0, -.15), (-.1, -.03)], .14, up(s * .21, cy + .12, -.42), (0, -s * 22, tilt), bevel=0)
    with f.stage(2):
        f.limb("Sound", (0, 3.4, .5), "beat,0,0,0,2,0.12")
        f.ring("G", 2.9, .08, (0, 3.4, .7), seg=12, sides=4, start=18, end=162)
        f.ring("G", 3.5, .07, (0, 3.4, .75), seg=10, sides=4, start=40, end=140)
    with f.stage(3):
        f.limb("Halo", (0, 6.5, .45), "spin,0,1,0,0.6")
        f.ring("A", .78, .1, (0, 6.75, .45), (90, 0, 0), seg=12, sides=4)
        for a, x, z in around(4, .78):
            f.crystal("A", .11, .5, (x, 6.75, .45 + z), sides=4)
    with f.stage(4):
        with f.pair("Wing", (1.6, 2.6, .8)), f.look(alpha=.25, neon=False):
            for tx, ty, w in ((3.0, 6.2, .95), (3.9, 5.2, .95), (4.1, 3.9, .9), (3.6, 2.8, .75)):
                f.feather("S", (1.4, 2.5, .85), (tx, ty, 1.6), w, (.1, .2, 0))
    return f.finish(tris=1450)


def Astrolabe():
    """A brass model of the heavens with one eye in the middle, a heavy lid, and opinions."""
    f = Forge("Astrolabe", {"P": "C08A3A", "S": "7A5530", "A": "3E5BA8", "G": "FFE27A"})
    f.limb("Base", (0, 0, 0), "")
    f.lathe("S", [(.55, .55), (.75, .75), (.34, 1.0), (.26, 1.3), (.5, 1.5), (.3, 1.7)], sides=9)
    for a, x, z in around(3, 1, -90):  # three lion paws
        f.tube("S", [(x * .3, .8, z * .3), (x * 1.0, .85, z * 1.0), (x * 1.3, .32, z * 1.3)], [.24, .24, .2], sides=6, smooth=2)
        f.ball("S", (.62, .42, .74), (x * 1.42, .2, z * 1.42), (0, 90 - a, 0), seg=7, rings=5)
    f.limb("RingA", (0, 3.9, 0), "tick,0,1,0,1.6,0.1309")
    f.ring("P", 2.35, .18, (0, 3.9, 0), (0, 0, 0), seg=20, sides=4, flat=1.7, start=-62, end=268)  # a stretch of sky is missing
    for k in (0, 2, 4, 6, 8, 9):
        a = math.radians(-45 + k * 30)
        f.crystal("P", .17, .5, (math.cos(a) * 2.45, 3.9 + math.sin(a) * 2.45, 0), (0, 0, math.degrees(a) - 90), sides=4)
    f.limb("RingB", (0, 3.9, 0), "spin,1,0.3,0,0.8")
    f.ring("A", 1.9, .15, (0, 3.9, 0), (68, 0, 0), seg=18, sides=4, flat=1.5)
    f.ball("G", .62, (1.9, 3.9, 0), seg=7, rings=5)
    f.limb("RingC", (0, 3.9, 0), "spin,0.2,0.1,1,-1.1")
    f.ring("P", 1.5, .11, (0, 3.9, 0), (20, 60, 0), seg=16, sides=4)
    f.limb("Head", (0, 3.9, 0), "gaze")
    f.ball("E:F6EFE2", 2.0, (0, 3.9, 0), seg=12, rings=8)
    f.dome("G", .62, .16, (0, 3.86, -.79), seg=10)
    f.plate("E:16204A", [(0, .4), (.12, .12), (.3, 0), (.12, -.12), (0, -.4), (-.12, -.12), (-.3, 0), (-.12, .12)], .16, (0, 3.86, -.95), bevel=0)
    f.lid("P", 2.06, (0, 3.92, .02), (4, 0, -10), sides=12)
    f.lid("P", 2.02, (0, 3.86, .02), (150, 0, 0), sides=10)
    f.tube("S", [(-1.0, 4.35, -.62), (0, 4.32, -1.12), (1.0, 4.0, -.6)], [.05, .13, .05], sides=5, smooth=2)
    with f.stage(2):
        f.limb("RingA", (0, 3.9, 0))
        f.feather("P", (0, 6.15, 0), (0, 7.45, 0), .6, stem=.9)
        star(f, "G", .4, (0, 6.5, -.2), h=.2)
    with f.stage(3):
        f.limb("Planets", (0, 3.9, 0), "spin,0.15,1,0,0.7")
        f.ball("A", .95, (3.2, 3.9, 0), seg=9, rings=6)
        f.ring("A:9FB4F0", .75, .07, (3.2, 3.9, 0), (70, 0, 20), seg=10, sides=3)
        f.ball("A:C2673A", .62, (-2.2, 4.7, 2.1), seg=7, rings=5)
        f.crystal("G", .2, .8, (-1.7, 2.8, -2.7), sides=5)
    with f.stage(4):
        f.limb("Hands", (0, 3.9, 0), "tick,0,0,1,1,0.5236")
        f.feather("S", (0, 4.2, .75), (0, 6.6, .55), .46, stem=.4)
        f.feather("S", (.3, 3.9, .75), (2.1, 3.9, .6), .5, stem=.4)
        f.limb("RingA", (0, 3.9, 0))
        for k in range(6):
            a = math.radians(-30 + k * 48)
            f.feather("G", (math.cos(a) * 2.6, 3.9 + math.sin(a) * 2.6, .1), (math.cos(a) * 3.4, 3.9 + math.sin(a) * 3.4, .1), .42, stem=.8)
    return f.finish(tris=1450)


def StarShepherd():
    """A cloak cut from the night, a hood that ends in a moon, and a small flock of stars with one always missing."""
    f = Forge("StarShepherd", {"P": "2C3C80", "S": "4A60B8", "A": "F6D27A", "G": "FFF6C9"}, float=.03)
    f.limb("Body", (0, 2.4, 0))
    f.lathe("P", [(1.85, .3), (1.6, 1.0), (1.25, 2.4), (1.0, 3.5), (.7, 4.2)], sides=20, folds=6, fold=.12, torn=.5, squash=.88)
    f.lathe("S", [(1.25, 3.0), (1.4, 3.3), (1.1, 3.85), (.6, 4.25)], sides=10, squash=.85)
    for x, y, z, d in ((.55, 2.5, -1.12, .2), (-.5, 2.1, -1.16, .15), (.1, 1.55, -1.3, .24), (-.75, 1.1, -1.3, .16), (.85, 1.2, -1.26, .13)):
        f.dome("G", d, .08, (x, y, z), (8, -x * 30, 0), seg=4)
    f.dome("A", .26, .14, (0, 3.45, -1.14), (12, 0, 0), seg=6)
    f.limb("Head", (0, 4.3, 0))
    f.clay("S", [((0, 4.95, .05), (1.05, 1.05, 1.0)), [(0, 5.55, .2), (.15, 6.35, .55), .75, .46], [(.15, 6.35, .55), (.7, 6.85, .75), .46, .28], [(.7, 6.85, .75), (1.3, 6.6, .75), .28, .17]], tris=240, cut=[((0, 4.85, -1.0), (.74, .76, .7))], soft=4)
    f.ball("E:0E1230", (1.5, 1.55, 1.0), (0, 4.85, -.25), seg=9, rings=6)
    for s in (-1, 1):
        star(f, "G", .3 if s > 0 else .24, (s * .3, 4.92, -.8), (4, -s * 12, 0), h=.1)
    f.crystal("A", .2, .62, (1.42, 6.12, .75), sides=5)  # the bell of the hood
    f.tube("A:EDE4D0", [(0, 4.42, -.72), (.08, 3.85, -1.16), (-.12, 3.3, -1.3)], [.36, .34, 0], sides=6, smooth=1, flat=.6)  # beard of mist
    with f.pair("Arm", (1.0, 3.8, 0)):
        f.tube("S", [(.95, 3.85, 0), (1.6, 3.25, -.35), (1.95, 2.95, -1.0)], [.4, .46, .6], sides=8, smooth=1)
    f.limb("ArmR", (1.0, 3.8, 0))
    f.ball("P", .55, (2.02, 3.0, -1.32), seg=7, rings=5)
    f.limb("ArmL", (-1.0, 3.8, 0))
    f.hand("P", (-2.02, 2.95, -1.25), (0, .15, -1), .75)
    f.limb("Staff", (2.0, 3, -1.4), "sway,0,0,1,1,0.05")
    f.tube("A", [(2.0, .1, -1.45), (2.05, 2.5, -1.45), (2.0, 5.0, -1.45), (1.75, 6.2, -1.45), (2.3, 7.0, -1.45), (3.1, 6.6, -1.45), (3.0, 5.85, -1.45), (2.5, 5.85, -1.45)], [.12, .13, .14, .17, .2, .2, .16, 0], sides=6, smooth=2)
    f.limb("Lead", (2.5, 6.35, -1.45), "beat,0,0,0,2,0.1;bob,0,1,0,2,0.1")
    star(f, "G", .4, (2.5, 6.38, -1.45), h=.24)
    with f.stage(2):
        f.limb("Flock", (0, 2, 0), "spin,0,1,0,0.6;bob,0,1,0,2,0.12")
        for i, (a, x, z) in enumerate(around(5, 3.1, 20)):
            if i == 3:
                continue  # the missing one
            y, q = 1.0 + (i % 2) * .8, math.radians(a)
            f.rock("G", (.8, .66, .95), (x, y, z), (0, -a, 0), chips=12, seed=i)
            f.ball("E:0E1230", (.36, .42, .46), (x + math.sin(q) * .5, y + .08, z - math.cos(q) * .5), (0, -a, 0), seg=6, rings=4)
    with f.stage(3):
        f.limb("Halo", (0, 5, 1), "sway,0,0,1,0.7,0.08")
        moon = [(math.cos(math.radians(a)) * 2.5, math.sin(math.radians(a)) * 2.5) for a in range(150, 391, 24)] + [(.55 + math.cos(math.radians(a)) * 2.05, .75 + math.sin(math.radians(a)) * 2.05) for a in range(370, 160, -30)]
        f.plate("A", moon, .24, (0, 5.0, 1.25), (0, 0, 20), bevel=.05)
    with f.stage(4):
        f.limb("Sky", (0, 5, 1.2), "spin,0,0,1,0.15")
        for i in range(7):
            a = math.radians(i * 51.4)
            star(f, "G", .42 if i % 2 else .28, (math.cos(a) * 3.0, 5 + math.sin(a) * 2.9, 1.5))
    shrink(f, .98)
    return f.finish(tris=1450)


def HollowMirror():
    """Somebody lives in this mirror and is already half way out, holding the frame, politely smiling."""
    f = Forge("HollowMirror", {"P": "BFC3E6", "S": "3A3E72", "A": "D9B36B", "G": "B7F0FF"}, float=.04)
    oval = lambda k, n=16, c=3.6: [(math.cos(i * math.tau / n + .2) * 1.75 * k, c + math.sin(i * math.tau / n + .2) * 2.55 * k) for i in range(n)]
    f.limb("Body", (0, 3, 0))
    ring = [(x, y, .1) for x, y in oval(1)]
    f.tube("A", ring + ring[:1], .27, sides=6, smooth=1)
    f.plate("S", oval(1.0, 12), .2, (0, 0, .3), bevel=0)
    with f.look(alpha=.15, neon=False):
        f.plate("P", oval(.94, 12), .1, (0, 0, .1), bevel=0)
    with f.pair():
        f.tube("A", [(.7, 1.3, .1), (1.2, .75, .05), (1.15, .3, -.3), (1.5, .14, -.7)], [.3, .28, .24, .1], sides=6, smooth=2)  # clawed feet
        f.tube("A", [(1.5, 4.95, .05), (2.15, 5.2, 0), (2.25, 5.8, 0), (1.8, 5.85, 0)], [.24, .24, .17, 0], sides=5, smooth=2)
        f.feather("A", (.3, 6.1, 0), (1.05, 7.0, 0), .5, (.1, -.12, 0), thick=.5)
        f.feather("A", (1.7, 2.6, 0), (2.3, 1.8, 0), .45, (.12, 0, 0), thick=.5)
    f.tube("A", [(0, 6.05, 0), (.05, 6.7, 0), (.3, 7.15, 0)], [.34, .24, .16], sides=6, smooth=1)  # the crest broke off
    f.dome("G", .3, .2, (0, 6.2, -.26), seg=6)
    f.limb("Self", (0, 2.6, 0), "bob,0,0,1,0.6,0.18")
    f.clay("S", [((0, 2.6, -.25), (.95, .8, .55)), ((0, 1.9, .1), (.8, .7, .3)), [(0, 3.0, -.4), (0, 3.7, -.75), .36, .3]], tris=130)
    f.limb("Head", (0, 3.6, -.6), "gaze;bob,0,0,1,0.6,0.25")
    f.clay("S", [((.05, 4.4, -.95), (.78, .92, .75)), ((.0, 3.95, -1.05), (.5, .4, .5)), [(-.15, 5.0, -.7), (-.55, 5.45, -.4), .35, .14]], tris=170, rot=(0, 0, 0))
    for s in (-1, 1):
        f.dome("G", (.2, .27), .1, (.05 + s * .32, 4.42, -1.62), (4, -s * 22, s * 6), seg=8)
    f.plate("G", [(-.4, .12), (-.2, -.02), (.2, -.02), (.4, .12), (.22, -.12), (0, -.16), (-.22, -.12)], .12, (.05, 3.98, -1.56), bevel=0)
    with f.pair("Arm", (.8, 3.0, -.3), "bob,0,0,1,0.6,0.3"):
        f.tube("S", [(.75, 2.9, -.3), (1.5, 2.6, -.95), (1.85, 3.3, -.6)], [.3, .24, .26], sides=7, smooth=2)
        for k in (-1, 0, 1):  # fingers round the frame
            f.tube("S", [(1.7, 3.4 + k * .24, -.45), (1.98, 3.46 + k * .28, -.3), (2.12, 3.46 + k * .28, .12)], [.15, .14, 0], sides=5, smooth=1)
    with f.stage(2):
        f.limb("Body", (0, 3, 0))
        f.tube("G", [(-1.35, 5.2, -.02), (-.75, 4.9, -.02), (-.95, 4.3, -.02), (-.5, 5.6, -.02)], [0, .08, .06, 0], sides=3, smooth=1)  # the crack
        f.tube("G", [(-.75, 4.9, -.02), (-.3, 5.15, -.02)], [.08, 0], sides=3, smooth=1)
        with f.pair():
            f.feather("A", (.9, 5.8, .05), (2.1, 6.9, .1), .55, (.1, -.15, 0), thick=.5)
    with f.stage(3):
        f.limb("Shards", (0, 3, 0), "spin,0,1,0,0.7")
        for i, (a, x, z) in enumerate(around(5, 2.9, 40)):
            f.plate("P", [(-.3, -.5), (.24, -.2), (.1, .6), (-.2, .35)], .12, (x, 1.6 + i * .8, z), (0, 90 - a, i * 25), bevel=0)
    with f.stage(4):
        with f.pair("Wing", (2.0, 3.6, .3), "sway,0,1,0,0.9,0.12"):
            q = (0, -26, 0)
            f.plate("A", [(-.75, -1.5), (-.85, 1.2), (-.4, 1.9), (.35, 2.3), (.8, 1.4), (.75, -1.1), (.2, -1.9)], .24, (3.05, 3.5, .75), q, bevel=.05)
            f.plate("P", [(-.52, -1.3), (-.6, 1.1), (-.3, 1.6), (.3, 1.9), (.56, 1.25), (.52, -.95), (.12, -1.5)], .3, (3.05, 3.5, .75), q, bevel=0)
            f.peep(1.0, (2.98, 3.75, .55), "G", "S", q, "E:12143A", sides=8)
    return f.finish(tris=1450)


def VoidAngel():
    """Where its face should be there is an eclipse. Everybody sees somebody else in it."""
    f = Forge("VoidAngel", {"P": "EDE8FA", "S": "2A2150", "A": "6D4BD8", "G": "B69BFF"}, float=.08)
    f.limb("Body", (0, 3, 0))
    f.cloak("P", [(1.35, .5), (1.0, 1.6), (.62, 2.9), (.66, 3.6), (.88, 4.2), (.5, 4.7)], (0, 0, .1), open=(95, 40), cols=12, thick=.14, folds=4, fold=.12, torn=.5, squash=.85)
    f.lathe("S", [(0, 0), (.5, .7), (.8, 1.5), (.52, 2.9), (.58, 3.7), (.7, 4.2), (.3, 4.75)], (0, 0, .12), sides=10, squash=.8)
    for x, y, z, d in ((.1, 1.5, -.55, .14), (-.18, 2.1, -.47, .1), (.16, 2.65, -.38, .12), (-.04, 3.3, -.4, .17)):
        f.dome("G", d, .07, (x, y, z), seg=4)
    for s in (-1, 1):  # collar like two petals, one longer
        f.feather("P", (s * .45, 4.1, -.1), (s * (1.5 if s > 0 else 1.25), 5.5 + (s > 0) * .5, .3), .85, (s * .22, -.1, 0), thick=.4)
    f.limb("Head", (0, 4.7, 0))
    f.ring("P", .82, .24, (0, 5.75, -.1), (6, 0, 0), seg=14, sides=6, flat=1.7)
    f.ball("P", (1.75, 1.85, 1.3), (0, 5.78, .22), seg=10, rings=6)
    f.tube("P", [(0, 6.5, .3), (.1, 7.1, .6), (-.15, 7.5, 1.05)], [.4, .24, 0], sides=6, smooth=2)
    f.dome("E:05030C", .7, -.08, (0, 5.75, -.52), (6, 0, 0), seg=12)
    f.ring("G", .6, .07, (0, 5.75, -.56), (6, 0, 0), seg=14, sides=3, start=-20, end=265)
    star(f, "G", .24, (.16, 5.86, -.58), h=.08)
    with f.pair("Arm", (.8, 4.3, 0)):
        f.tube("P", [(.75, 4.25, .05), (1.5, 3.85, 0), (2.05, 3.65, -.35)], [.3, .32, .46], sides=7, smooth=1)
        f.hand("P", (2.55, 3.95, -.7), (.35, .75, -.5), .62, curl=(0, -.05, -.1))  # the hands follow on their own
        f.ring("A", .34, .07, (2.32, 3.78, -.55), mix((0, 35, 0), (0, 0, 45), (0, 90, 0)), seg=8, sides=4)
    f.limb("HaloA", (0, 5.75, 0), "spin,0.4,1,0,1")
    f.ring("G", 1.5, .07, (0, 5.75, 0), (80, 0, 0), seg=18, sides=4)
    f.limb("HaloB", (0, 5.75, 0), "spin,1,0.2,0.5,-0.7")
    f.ring("A", 1.85, .12, (0, 5.75, 0), (15, 0, 0), seg=18, sides=4, start=30, end=330)
    with f.stage(2):
        f.limb("HaloC", (0, 2.4, 0), "spin,0.1,1,0.1,0.5")
        f.ring("G", 2.0, .08, (0, 2.1, 0), (90, 0, 0), seg=16, sides=4)
        for a, x, z in around(3, 2.0, 10):
            f.crystal("G", .16, .6, (x, 1.8, z), sides=4)
    with f.stage(3):
        with f.pair("Wing", (.6, 4.2, .5)):
            for role, tx, ty, w in (("P", 2.6, 7.4, .95), ("S", 3.5, 6.7, .95), ("P", 4.0, 5.5, 1.0), ("S", 3.8, 4.2, .9), ("P", 3.1, 3.0, .8)):
                f.feather(role, (.5, 4.0, .6), (tx, ty, 1.35), w, (.1, .35, 0))
    with f.stage(4):
        f.limb("Void", (0, 5.6, 1.5), "beat,0,0,0,1,0.06")
        f.dome("E:05030C", 1.75, .1, (0, 5.75, 1.55), seg=18)
        f.ring("G", 1.78, .08, (0, 5.75, 1.55), seg=18, sides=3)
        for k in range(8):
            a = math.radians(k * 45 + 22)
            n = 3.0 if k % 2 else 2.5
            f.feather("G", (math.cos(a) * 1.95, 5.75 + math.sin(a) * 1.95, 1.6), (math.cos(a) * n, 5.75 + math.sin(a) * n, 1.6), .36, stem=.8)
    shrink(f, .92)
    return f.finish(tris=1900)


def Seraph09():
    """The ninth attempt: white armour, a visor of ice light, six blades for wings and one antenna that never got fixed."""
    f = Forge("Seraph09", {"P": "E6EAF4", "S": "8F9BB8", "A": "39435F", "G": "49E3FF"}, float=.06)
    f.limb("Body", (0, 3, 0))
    f.lathe("A", [(0, .1), (.22, .7), (.42, 1.5), (.52, 2.2), (.4, 2.8), (.55, 3.4), (.7, 4.2), (.35, 4.75)], sides=8, squash=.85, angle=30)
    f.mask("P", [(-1.05, .75), (0, .95), (1.05, .75), (1.2, .2), (.7, -.55), (0, -.95), (-.7, -.55), (-1.2, .2)], .42, .55, 2, (0, 4.0, -.35), (-6, 0, 0), (0, .1), angle=25)
    f.dome("A", .38, .12, (0, 4.1, -.74), (-6, 0, 0), seg=6)
    f.dome("G", .28, .12, (0, 4.1, -.82), (-6, 0, 0), seg=6)
    for k, (w, y) in enumerate(((.62, 2.75), (.5, 2.3))):
        f.mask("P", [(-w, .16), (0, .26), (w, .16), (w * .8, -.18), (0, -.34), (-w * .8, -.18)], .26, .3, 1, (0, y, -.34 + k * .02), angle=25)
    with f.pair():
        f.plate("P", [(-.3, .5), (.3, .4), (.42, -.5), (.1, -1.3), (-.2, -.6)], .24, (.55, 1.9, -.05), (0, -50, 12), bevel=.05)
    f.plate("G", [(-.08, .5), (.08, .5), (.05, -.6), (0, -.8), (-.05, -.6)], .1, (0, 1.4, -.46), (-10, 0, 0), bevel=0)
    f.limb("Head", (0, 4.8, 0))
    f.lathe("P", [(.42, 0), (.62, .28), (.7, .75), (.55, 1.2), (.2, 1.45), (0, 1.48)], (0, 4.85, .1), (6, 0, 0), sides=10, squash=1.15)
    f.mask("A", [(-.6, .3), (0, .42), (.6, .3), (.5, -.2), (0, -.62), (-.5, -.2)], .32, .3, 1, (0, 5.5, -.5), angle=30)
    f.mask("G", [(-.52, .2), (0, .06), (.52, .2), (.42, -.02), (0, -.2), (-.42, -.02)], .3, .1, 1, (0, 5.58, -.66), angle=30)  # visor, a little cross
    f.mask("P", [(-.44, -.02), (0, .1), (.44, -.02), (.2, -.5), (0, -.62), (-.2, -.5)], .34, .2, 1, (0, 5.3, -.56), angle=30)
    f.feather("S", (0, 5.9, -.4), (0, 7.3, .7), .5, (0, .2, .1), thick=.5)
    f.tube("S", [(.62, 5.7, .1), (.85, 6.3, .2), (1.05, 7.0, .45)], [.14, .11, 0], sides=5, smooth=1)
    f.tube("S", [(-.62, 5.7, .1), (-.85, 6.1, .2), (-1.25, 6.05, .2)], [.14, .11, .08], sides=5, smooth=1)  # bent since the first flight
    with f.pair("Wing", (1.0, 4.4, .4)):
        f.lathe("P", [(.62, 0), (.66, .2), (.45, .55), (0, .7)], (1.12, 4.15, 0), (0, 0, -30), sides=8, angle=30)
        f.plate("P", [(0, .3), (.4, .55), (3.2, .75), (3.7, .45), (2.2, .1), (.3, -.25)], .16, (1.25, 4.45, .55), mix((0, -20, 0), (0, 0, 52)), bevel=.03)
        f.plate("P", [(0, .3), (.4, .5), (3.0, .65), (3.5, .35), (2.0, .05), (.3, -.25)], .16, (1.35, 4.35, .62), mix((0, -20, 0), (0, 0, 24)), bevel=.03)
        f.plate("G", [(.6, .12), (2.9, .3), (2.2, .1), (.6, -.05)], .2, (1.35, 4.35, .6), mix((0, -20, 0), (0, 0, 24)), bevel=0)
    with f.pair("MidWing", (.8, 3.6, .5), "sway,0,0,1,2,0.12,1.5"):
        f.plate("S", [(0, .25), (.4, .42), (2.6, .5), (3.0, .2), (1.8, 0), (.3, -.2)], .16, (.7, 3.55, .6), mix((0, -20, 0), (0, 0, -4)), bevel=.03)
    with f.pair("LowWing", (.6, 2.6, .4), "sway,0,0,1,2,0.12,3"):
        f.plate("P", [(0, .25), (.4, .4), (2.4, .4), (2.8, .1), (1.6, -.05), (.3, -.2)], .16, (.5, 2.9, .5), mix((0, -20, 0), (0, 0, -36)), bevel=.03)
    with f.stage(2):
        with f.pair("Arm", (1.1, 4.0, -.1)):
            f.tube("A", [(1.15, 4.0, -.1), (1.5, 3.2, -.35), (1.25, 2.6, -.95)], [.24, .22, .26], sides=6, smooth=1)
            f.feather("G", (1.24, 2.62, -.95), (1.05, 1.7, -2.6), .44, thick=.4)
    with f.stage(3):
        f.limb("Halo", (0, 5.7, .8), "tick,0,0,1,2.4,0.3927")
        f.ring("S", 1.5, .14, (0, 5.7, .9), seg=16, sides=4, flat=1.3)
        for k in range(4):
            a = math.radians(k * 90 + 45)
            f.feather("G", (math.cos(a) * 1.6, 5.7 + math.sin(a) * 1.6, .9), (math.cos(a) * 2.3, 5.7 + math.sin(a) * 2.3, .9), .4, stem=.9)
    with f.stage(4):  # the first eight answer; four of them are near
        f.limb("Drones", (0, 4, 0), "spin,0,1,0,0.9")
        for i, (a, x, z) in enumerate(around(4, 3.8, 45)):
            q = (0, 90 - a, 0)
            y = 2.2 + (i % 2) * 1.6
            f.mask("P", [(-.36, .3), (0, .42), (.36, .3), (.3, -.25), (0, -.5), (-.3, -.25)], .32, .3, 1, (x, y, z), q, angle=30)
            m = frame((x, y, z), q)
            f.plate("G", [(-.24, .06), (0, -.02), (.24, .06), (0, -.12)], .14, tuple((m @ frame((0, .08, -.26))).translation), q, bevel=0)
    return f.finish(tris=1900)


def FateLoom():
    """A weaver with a spool for a belly and needles for legs. The thread that crosses its mask is yours."""
    f = Forge("FateLoom", {"P": "4A3562", "S": "EADFEF", "A": "C9456B", "G": "FF8FB3"})
    f.limb("Body", (0, 3.4, 0), "bob,0,1,0,1.1,0.05")
    f.clay("P", [((0, 3.3, 0), (.95, .8, .95)), [(0, 3.6, -.2), (0, 4.3, -.55), .5, .36]], tris=150)
    spool = (-68, 0, 0)  # +Y of the spool points back and up
    q = frame((0, 3.6, .7), (68, 0, 0))
    lie = (68, 0, 0)
    f.lathe("S", [(.5, 0), (1.35, .05), (1.45, .2), (1.3, .36), (.6, .4)], tuple(q.translation), lie, sides=12, angle=30)
    f.lathe("A", [(.9, .3), (1.3, .6), (1.42, 1.0), (1.42, 1.4), (1.25, 1.8), (.9, 2.1)], tuple(q.translation), lie, sides=12)
    f.lathe("S", [(.6, 2.05), (1.2, 2.1), (1.3, 2.25), (1.1, 2.42), (.35, 2.5), (.2, 2.9), (0, 3.1)], tuple(q.translation), lie, sides=12, angle=30)
    for y, r in ((.75, 1.42), (1.62, 1.4)):
        f.ring("A:FF9DB8", r - .02, .09, tuple((q @ frame((0, y, 0))).translation), mix(lie, (90, 0, 0)), seg=12, sides=3)
    f.limb("Head", (0, 4.2, -.4))
    f.mask("S", [(-.3, 1.5), (0, 1.75), (.3, 1.5), (.78, .75), (.82, 0), (.5, -.75), (.18, -1.15), (-.18, -1.15), (-.5, -.75), (-.82, 0), (-.78, .75)], .42, .3, 3, (0, 4.95, -.75), (8, 0, 6), (0, .1))
    m = frame((0, 4.95, -.75), (8, 0, 6))
    at = lambda x, y, z: tuple((m @ frame((x, y, z))).translation)
    for s in (-1, 1):
        f.plate("E:2A1636", [(-.28, -.06), (0, -.16), (.26, .06), (.28, .2), (0, .14), (-.2, .08)] if s > 0 else [(.28, -.06), (0, -.16), (-.26, .06), (-.28, .2), (0, .14), (.2, .08)], .16, at(s * .37, .18, -.34), (8, -s * 24, 6), bevel=0)
        f.dome("G", (.11, .09), .06, at(s * .38, .2, -.42), (8, -s * 24, 6), seg=6)
        f.dome("G", (.09, .11), .05, at(s * .27, .62, -.34), (0, -s * 20, 6), seg=6)
        f.dome("G", .07, .05, at(s * .16, .95, -.26), (-10, -s * 12, 6), seg=6)
    f.plate("E:2A1636", [(-.2, .02), (0, -.04), (.2, .02), (0, -.12)], .12, at(0, -.55, -.28), (14, 0, 6), bevel=0)
    f.tube("A", [at(.42, 1.45, .0), at(.36, .5, -.42), at(.2, -.3, -.42), at(.3, -1.0, -.1)], [.06, .07, .07, .06], sides=4, smooth=1)
    for s in (-1, 1):
        for i in range(3):
            z = -.55 + i * .75
            f.limb(f"Leg{i}{'L' if s < 0 else 'R'}", (0, 0, 0), f"sway,0,0,1,1.3,0.03,{i * 1.4 + s:g}")
            x, k = 2.6 + (i == 1) * .5, (5.2, 5.7, 5.0)[i]
            f.tube("P", [(s * .7, 3.4, .1 + z * .3), (s * x * .66, k, z * 1.1), (s * x, 3.1, z * 1.7)], [.24, .24, .2], sides=6, smooth=2)
            f.tube("P:F2E6F6", [(s * (x - .03), 3.3, z * 1.68), (s * (x + .1), 2.9, z * 1.75), (s * (x + .2), 0, z * 2.0)], [.17, .22, 0], sides=5, smooth=1)
    with f.pair("Arm", (.7, 3.6, -.4)):
        f.tube("P", [(.65, 3.6, -.4), (1.35, 2.7, -.95), (.8, 2.3, -1.75)], [.24, .2, .2], sides=6, smooth=2)
        f.hand("P:F2E6F6", (.72, 2.3, -1.85), (-.15, .55, -.8), .6)
    f.limb("Thread", (0, 2.5, -2.1), "sway,0,1,0,2.2,0.12")
    f.tube("G", [(-.74, 2.75, -2.3), (0, 2.35, -2.45), (.74, 2.8, -2.3)], .065, sides=4, smooth=2)
    f.tube("G", [(-.62, 2.45, -2.2), (0, 2.95, -2.4), (.62, 2.45, -2.2)], .065, sides=4, smooth=1)
    f.tube("G", [(.68, 2.45, -2.2), (.9, 1.2, -2.0), (.2, .5, -1.6), (.5, .05, -1.2)], .065, sides=4, smooth=2)
    with f.stage(2):
        f.limb("Web", (0, 4, 1.4), "sway,0,0,1,0.8,0.02")
        for x, y in ((2.2, 5.3), (2.7, 5.7)):
            f.tube("G", [(-x, y, .3), (0, y + .55, .9), (x, y, .3)], .065, sides=3, smooth=3)
    with f.stage(3):
        f.limb("Crown", (0, 5.9, -.5), "sway,0,0,1,1.3,0.05")
        for k in range(5):  # a crown of pins
            a = math.radians(38 + k * 26)
            n = 2.3 + (k == 2) * .4
            c = (math.cos(a) * n - .1, 5.3 + math.sin(a) * n, -.35)
            f.tube("A", [(math.cos(a) * 1.0 - .1, 5.3 + math.sin(a) * 1.0, -.45), c], [.1, .07], sides=4, smooth=1)
            f.ball("A", .3, c, seg=6, rings=4)
    with f.stage(4):  # the wheel of everybody else
        f.limb("Halo", (0, 4.6, 2.6), "spin,0,0,1,0.5")
        f.ring("S", 2.7, .15, (0, 4.6, 3.0), seg=20, sides=4, flat=1.5)
        for k in range(4):
            f.box("S", (5.3, .16, .16), (0, 4.6, 3.0), (0, 0, k * 45), bevel=0)
    shrink(f, .97)
    return f.finish(tris=1900)


def DawnWheel():
    """Wheels within wheels, all awake; all but one eye, which is allowed to sleep in."""
    f = Forge("DawnWheel", {"P": "F3C75A", "S": "FFF1CC", "A": "FF7F50", "G": "FFF9DB"}, float=.05)
    c = 3.8
    f.limb("WheelA", (0, c, 0), "spin,0,0,1,0.6")
    f.ring("P", 2.7, .34, (0, c, 0), seg=24, sides=6, flat=1.15)
    for k in range(6):
        a = k * 60 + 15
        x, y = math.cos(math.radians(a)) * 2.7, math.sin(math.radians(a)) * 2.7
        f.ball("P", 1.02, (x, c + y, -.05), seg=8, rings=6)
        if k == 4:
            f.tube("E:7A3B2E", [(x - .34, c + y + .04, -.46), (x, c + y - .16, -.56), (x + .34, c + y + .04, -.46)], [.03, .07, .03], sides=4, smooth=2)
        else:
            f.peep(.84, (x, c + y, -.42), "E:3D7DFF", "E:FFFDF4", (0, 0, 0), "E:0B0812", sides=8)
        b = math.radians(a + 30)
        f.crystal("P", .26, .75, (math.cos(b) * 2.9, c + math.sin(b) * 2.9, 0), (0, 0, a + 30 - 90), sides=4)
    f.limb("WheelB", (0, c, 0), "spin,1,0,0,0.75")
    f.ring("S", 2.1, .2, (0, c, 0), (90, 0, 0), seg=20, sides=5, flat=1.4)
    f.limb("WheelC", (0, c, 0), "spin,0,1,0,-1")
    f.ring("A", 1.62, .13, (0, c, 0), (0, 90, 0), seg=18, sides=4, flat=1.4)
    f.limb("Head", (0, c, 0), "gaze")
    f.ball("E:FFFDF4", 2.2, (0, c, 0), seg=12, rings=8)
    f.dome("A", .74, .2, (0, c, -.83), seg=12)
    f.dome("G", .5, .1, (0, c, -1.0), seg=10)
    f.dome("E:3A1020", (.17, .36), .08, (0, c, -1.08), seg=8)
    f.lid("P", 2.3, (0, c + .06, 0), (30, 0, 0), sides=12)
    f.lid("P", 2.24, (0, c - .06, 0), (142, 0, 0), sides=12)
    for k in range(5):  # lashes of light
        a = math.radians(30 + k * 30)
        f.feather("G", (math.cos(a) * 1.0, c + .1 + math.sin(a) * 1.0, -.55), (math.cos(a) * 1.55, c + .1 + math.sin(a) * 1.6, -.95), .3, stem=1)
    with f.stage(2):
        f.limb("Rays", (0, c, .4), "spin,0,0,1,-0.25")
        for k in range(10):
            a = math.radians(k * 36)
            n = 4.1 if k % 2 else 3.7
            f.feather("G", (math.cos(a) * 2.9, c + math.sin(a) * 2.9, .4), (math.cos(a) * n, c + math.sin(a) * n, .4), .5, stem=1)
    with f.stage(3):
        with f.pair("Wing", (1.5, 4, .8)):
            for role, tx, ty, w in (("S", 3.7, 7.1, 1.0), ("P", 4.6, 6.3, 1.0), ("S", 5.0, 5.2, 1.05), ("P", 4.8, 4.0, .95), ("S", 4.1, 2.9, .85)):
                f.feather(role, (1.3, 3.7, .9), (tx, ty, 1.8), w, (.1, .4, 0))
    with f.stage(4):
        f.limb("Fires", (0, c, 0), "spin,0.3,1,0,0.7")
        for a, x, z in around(4, 3.7, 45):
            f.tube("A", [(x, 3.1, z), (x + .1, 3.7, z), (x - .12, 4.3, z), (x + .1, 5.0, z)], [.18, .4, .26, 0], sides=5, smooth=1)
    shrink(f, .98)
    return f.finish(tris=2400)


MODELS = {k.__name__: k for k in (HaloNovice, GlassChoir, Astrolabe, StarShepherd, HollowMirror, VoidAngel, Seraph09, FateLoom, DawnWheel)}
