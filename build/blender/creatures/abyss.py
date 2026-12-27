"""Entities of the Ashen Abyss: fire, iron, judgement and one that fell."""
import math
from forge import Forge, frame
from layout import around, mix, shrink

BONE = "E6D3B3"


def Emberscribe():
    """A grimoire that burns every night: it stares and grins across its two open pages, hair of fire, a fuse for a bookmark."""
    f = Forge("Emberscribe", {"P": "6E2233", "S": "F2DDB4", "A": "D9A441", "G": "FF7A2E"}, float=.1)
    f.limb("Body", (0, 2.6, .4))
    f.lathe("P", [(.3, 1.15), (.42, 1.3), (.36, 1.9), (.42, 2.9), (.36, 3.9), (.42, 4.45), (.3, 4.6)], (0, 0, .5), sides=8)
    with f.pair("Wing", (0, 2.8, .4), "sway,0,1,0,1.7,0.1"):
        lean = mix((0, 0, -5), (90, 0, 0))
        f.plate("P", [(.05, .74), (.4, .72), (2.62, .1), (2.6, -.12), (.4, .46), (.05, .46)], 3.7, (0, 2.95, 0), lean, bevel=.07)
        f.plate("S", [(.02, .5), (.02, .3), (.2, -.12), (.55, -.36), (1.1, -.42), (1.8, -.36), (2.4, -.3), (2.42, -.08)], 3.25, (0, 2.95, 0), lean, bevel=0)
        for y, turn in ((4.62, 0), (1.12, 90)):
            f.plate("A", [(.12, .1), (-.75, .1), (-.42, -.2), (-.3, -.42), (.12, -.85)], .5, (2.5 + (.16 if y > 3 else -.14), y, -.06), mix((0, 14, -5), (0, 0, -turn)), bevel=.08)
        f.plate("E:3A1420", [(-.62, .02), (-.3, -.3), (.2, -.32), (.58, .05), (.64, .42), (.2, .26), (-.3, .2)], .16, (1.12, 3.45, -.42), (0, 0, 0), bevel=0)
        f.plate("G", [(-.42, .0), (-.18, -.2), (.16, -.2), (.42, .06), (.44, .26), (.1, .16), (-.2, .1)], .16, (1.12, 3.44, -.5), bevel=0)
        f.plate("E:3A1420", [(0, .2), (.09, 0), (0, -.24), (-.09, 0)], .14, (1.06, 3.44, -.56), bevel=0)
        f.tube("E:3A1420", [(.1, 2.42, -.06), (.55, 2.12, -.4), (1.15, 2.2, -.47), (1.62, 2.72, -.42)], [.1, .17, .13, 0], sides=4, smooth=2, flat=.7)
        for k, x in enumerate((.55, .95)):
            f.plate("S", [(-.12, .1), (.12, .1), (.02, -.16)], .1, (x, 2.24 - k * .02, -.52), bevel=0)
    f.limb("WingR", (0, 2.8, .4))  # the corner that did not grow back this morning
    f.plate("G", [(-.72, -.6), (-.5, -.28), (-.2, -.2), (-.06, .12), (.24, .2), (.34, .56), (.46, .5), (.4, -.62)], .3, (1.96, 1.92, -.34), (0, 8, -5), bevel=0)
    f.plate("E:3A1420", [(-.6, -.66), (-.4, -.38), (-.1, -.32), (.04, .0), (.3, .06), (.44, .46), (.56, .4), (.5, -.72)], .4, (1.96, 1.92, -.36), (0, 8, -5), bevel=0)
    f.limb("Flame", (0, 4.4, .4), "sway,0,0,1,4,0.1;beat,0,0,0,7,0.08")
    f.tube("G", [(0, 4.3, .45), (-.12, 5.0, .45), (.22, 5.7, .4), (-.05, 6.7, .5)], [.3, .5, .34, 0], sides=6, smooth=2)
    f.tube("G", [(.4, 4.4, .45), (.86, 4.9, .4), (.8, 5.6, .45)], [.2, .28, 0], sides=5, smooth=2)
    f.tube("G", [(-.4, 4.4, .45), (-.9, 4.95, .4), (-1.1, 5.9, .5)], [.2, .3, 0], sides=5, smooth=2)
    f.tube("G:FFE08A", [(0, 4.4, .1), (-.06, 5.0, .02), (.12, 5.7, .2)], [.16, .28, 0], sides=5, smooth=1)
    f.limb("Tail", (0, 1.3, .3), "sway,0,0,1,1.8,0.16")
    f.tube("A", [(0, 1.4, .3), (.18, 1.0, .1), (-.12, .6, .2), (.1, .25, .1)], [.2, .22, .2, .22], sides=4, smooth=2, flat=.35)
    f.feather("G", (.08, .36, .1), (.18, 0, .1), .4)
    with f.stage(2), f.pair("Horn", (1.6, 4.7, .2), "sway,0,0,1,1.3,0.04"):
        f.tube("P", [(1.75, 4.6, .15), (2.35, 5.1, .2), (2.6, 5.8, .0), (2.2, 6.3, -.2)], [.36, .3, .2, 0], sides=6, smooth=2)
    with f.stage(3):
        f.limb("Pages", (0, 3, 0), "spin,0.15,1,0,0.7")
        for i, (a, x, z) in enumerate(around(4, 3.3, 45)):
            f.plate("S", [(-.45, .1), (-.1, -.06), (.45, -.2), (.45, -.06), (-.1, .08), (-.45, .24)], 1, (x, (.9, 4.6, 5.6, 1.6)[i], z), mix((0, 90 - a, 14), (90, 0, 0)), bevel=0, angle=20)
    with f.stage(4):
        f.limb("Quill", (-2.4, 1.2, -1.2), "bob,1,0,0,3,0.3;bob,0,1,0,7,0.08")
        f.tube("A", [(-1.5, .7, -1.0), (-1.8, 1.05, -1.1), (-2.6, 2.4, -1.3)], [0, .12, .08], sides=5, smooth=1)
        f.feather("P", (-1.9, 1.2, -1.12), (-3.5, 3.3, -1.5), 1.0, (-.2, -.1, 0))
        f.feather("G", (-2.05, 1.35, -1.32), (-3.2, 2.85, -1.6), .3, (-.18, -.08, 0))
    return f.finish(tris=1100)


def Shackle():
    """The cage that learned: one keyhole eye behind bent bars, a rusty brow and cuffs that would like to hold your hand."""
    f = Forge("Shackle", {"P": "565270", "S": "8A87A6", "A": "B0482E", "G": "FF5A36"}, float=.05)
    f.limb("Body", (0, 2.6, 0))
    f.lathe("P", [(0, 0), (.3, .42), (.14, .62), (.7, .86), (1.62, 1.0), (1.72, 1.24), (1.4, 1.42), (0, 1.42)], sides=10, angle=30)
    for a, x, z in around(8, 1, 22.5):
        if 230 < a < 310:  # the two in front were pushed aside
            s = 1 if x > 0 else -1
            f.tube("S", [(s * .5, 1.3, -1.3), (s * 1.12, 2.1, -1.45), (s * 1.16, 3.0, -1.4), (s * .5, 4.2, -1.2)], .14, sides=5, smooth=1)
        elif 10 < a < 40:  # and this one gave up
            f.tube("S", [(x * 1.4, 1.3, z * 1.4), (x * 1.8, 1.9, z * 1.8), (x * 2.5, 2.3, z * 2.2)], [.14, .15, .1], sides=5, smooth=1)
            f.tube("S", [(x * 1.35, 4.2, z * 1.35), (x * 1.75, 3.6, z * 1.75), (x * 1.8, 3.2, z * 1.8)], [.14, .15, .1], sides=5, smooth=1)
        else:
            f.tube("S", [(x * 1.4, 1.3, z * 1.4), (x * 1.85, 2.2, z * 1.85), (x * 1.75, 3.2, z * 1.75), (x * 1.3, 4.2, z * 1.3)], .14, sides=5, smooth=1)
    f.limb("Heart", (0, 2.65, -.2), "gaze;beat,0,0,0,4.4,0.1")
    f.ball("G", 2.0, (0, 2.7, -.35), seg=10, rings=7)
    f.peep(2.3, (0, 2.62, -1.14), "G:FFD08A", white=None, pupil=None)
    f.plate("E:1A0B12", [(-.2, -.46), (.2, -.46), (.1, -.02), (.2, .16), (.12, .36), (-.12, .36), (-.2, .16), (-.1, -.02)], .2, (0, 2.6, -1.42), bevel=0)
    f.lid("P", 2.14, (0, 2.72, -.33), (24, 0, -13))
    f.limb("Head", (0, 4.2, 0), "sway,0,0,1,0.9,0.05")
    f.lathe("P", [(1.5, 3.95), (1.74, 4.1), (1.6, 4.34), (1.2, 4.62), (.8, 5.1), (.32, 5.4), (.36, 5.6), (0, 5.72)], sides=10, angle=30)
    f.ring("S", .42, .13, (.05, 6.0, 0), (0, 25, 8), seg=9, sides=5)
    f.plate("A", [(-1.0, .32), (-.62, -.1), (0, -.34), (.62, -.02), (1.0, .4), (.5, .5), (-.5, .46)], .3, (0, 4.18, -1.55), (12, 0, 0), bevel=.06, dome=.12)
    with f.pair("Arm", (1.6, 4.1, 0)):
        f.ball("A", .7, (1.72, 4.1, 0), seg=7, rings=5)
        for k, (x, y, z, r) in enumerate(((2.02, 3.72, -.05, 28), (2.3, 3.2, -.2, 22), (2.44, 2.66, -.45, 8))):
            f.ring("S", .27, .1, (x, y, z), mix((0, 0, r), (0, 90 * (k % 2) + 20, 0)), seg=7, sides=4)
        f.ring("A", .52, .2, (2.5, 1.95, -.75), (0, -20, 0), seg=9, sides=5, start=-50, end=230, flat=1.4)
        f.box("P", (.3, .3, .34), (2.5, 2.45, -.72), (0, -20, 0), bevel=.05)
    with f.stage(2):
        f.limb("Body", (0, 2.6, 0))
        for a, x, z in around(6, 1, 30):
            f.tube("A", [(x * 1.55, 1.14, z * 1.55), (x * 2.1, 1.1, z * 2.1), (x * 2.45, 1.55, z * 2.45)], [.24, .17, 0], sides=5, smooth=1)
    with f.stage(3):
        f.limb("Hands", (0, 2.6, 0), "sway,0,1,0,1.2,0.06")
        for s in (-1, 1):  # whoever is still inside holds the bars
            y = 1.95 - s * .25
            f.tube("P:2A2238", [(s * .5, y - .3, -.2), (s * .95, y - .1, -.9), (s * 1.1, y, -1.3)], [.2, .17, .2], sides=5, smooth=1)
            for k in (-1, 0, 1):
                f.tube("P:2A2238", [(s * .92, y + k * .2, -1.3), (s * 1.1, y + k * .22, -1.68), (s * 1.38, y + k * .2, -1.42)], [.09, .11, 0], sides=4, smooth=1)
    with f.stage(4):
        f.limb("Halo", (0, 5.1, 0), "spin,0.1,1,0.05,-0.8")
        f.ring("G", 2.5, .12, (0, 5.1, 0), (84, 0, 0), seg=14, sides=4, start=0, end=250)
    return f.finish(tris=1100)


def FurnaceSaint():
    """A chapel that got up and walks: rose window for an eye, the furnace door for a mouth, organ pipes for a back."""
    f = Forge("FurnaceSaint", {"P": "8C6250", "S": "4A4052", "A": "D8903A", "G": "FFB03B"})
    f.limb("Legs", (0, 1.2, 0), "sway,0,0,1,1.1,0.03")
    with f.pair():
        f.cyl("S", .46, 1.1, (.85, .3, .1), sides=8, top=.55)
        f.box("A", (1.05, .5, 1.5), (.9, .25, -.12), (0, -10, 0), bevel=.16, taper=(.8, .7))
    f.limb("Body", (0, 1.4, 0))
    f.lathe("P", [(1.2, .95), (1.72, 1.35), (1.85, 2.4), (1.6, 3.5), (.9, 4.0)], rot=(0, 22.5, 0), sides=8, angle=25, squash=.92)
    f.lathe("S", [(1.72, 1.2), (1.92, 1.26), (1.95, 1.56), (1.8, 1.62)], rot=(0, 22.5, 0), sides=8, angle=25, squash=.92)
    arch = [(-.8, 0), (-.8, .85), (-.55, 1.4), (0, 1.95), (.55, 1.4), (.8, .85), (.8, 0)]
    f.plate("A", arch, .5, (0, 1.62, -1.62), (4, 0, 0), bevel=.1)
    f.plate("E:2A0E10", [(x * .74, y * .8 + .1) for x, y in arch], .5, (0, 1.64, -1.7), (4, 0, 0), bevel=0)
    f.limb("Fire", (0, 1.8, -1.9), "beat,0,0,0,6,0.08")
    f.plate("G", [(-.52, 0), (-.5, .55), (-.3, .3), (-.16, .95), (.04, .5), (.24, 1.15), (.34, .4), (.52, .7), (.52, 0)], .16, (0, 1.78, -1.94), (4, 0, 0), bevel=0)
    f.limb("Body")
    for x in (-.36, 0, .36):
        f.tube("S", [(x, 1.7, -2.02), (x, 3.0 - abs(x) * .9, -1.94)], .09, sides=4, smooth=1)
    f.limb("Head", (0, 4.0, 0))
    f.plate("P", [(-.95, 0), (-1.0, .9), (0, 2.1), (1.0, .9), (.95, 0), (0, -.3)], 1.5, (0, 4.0, -.15), bevel=.08)
    for s in (-1, 1):  # the roof is its cowl
        f.plate("S", [(0, 2.62), (0, 2.12), (s * 1.12, .78), (s * 1.38, .42), (s * 1.55, .62)], 2.0, (0, 4.0, -.18), bevel=.07)
    f.tube("A", [(0, 6.5, -.9), (0, 6.95, -1.0), (0, 7.4, -.8)], [.2, .14, 0], sides=5, smooth=1)
    f.ring("A", .56, .13, (0, 4.72, -.95), seg=10, sides=4)
    f.ball("G", (1.05, 1.05, .3), (0, 4.72, -.92), seg=10, rings=4)
    for k in range(4):
        f.box("S", (.09, .62, .1), (0, 4.72, -1.08), (0, 0, k * 45 + 22), bevel=0)
    f.ball("E:2A0E10", (.34, .34, .2), (0, 4.72, -1.1), seg=8, rings=4)
    f.limb("Extra", (0, 3.6, 1.2), "sway,0,0,1,1.4,0.03")
    for x, h in ((-1.3, 1.6), (-.72, 2.5), (-.1, 3.0), (.56, 2.3)):
        f.lathe("A", [(.25, 0), (.25, h), (.36, h + .1), (.33, h + .32), (.2, h + .3)], (x, 3.1, 1.35), (6, 0, x * -6), sides=7)
    f.tube("A", [(1.2, 3.1, 1.3), (1.3, 4.3, 1.4), (1.7, 4.8, 1.4), (2.3, 4.7, 1.3)], [.25, .25, .27, .36], sides=7, smooth=1)  # the one that sings out of tune
    with f.pair("Arm", (1.75, 3.4, 0)):
        f.lathe("S", [(.72, 0), (.74, .2), (.5, .55), (0, .7)], (1.8, 3.25, 0), (0, 0, -28), sides=8, angle=30)
        f.tube("S", [(1.85, 3.3, 0), (2.4, 2.5, -.2), (2.25, 1.75, -.85)], [.38, .36, .42], sides=7, smooth=2)
        f.lathe("A", [(.46, 0), (.56, .1), (.5, .34)], (2.3, 1.95, -.62), (120, 0, 0), sides=7)
        f.hand("A", (2.2, 1.55, -1.05), (-.25, -.5, -1), 1.15, spread=.2)
    with f.stage(2):
        f.limb("Body", (0, 1.4, 0))
        with f.pair():
            f.plate("G", [(-.24, 0), (-.24, .7), (0, 1.1), (.24, .7), (.24, 0)], .14, (1.36, 1.95, -1.18), (6, -45, 0), bevel=0)
    with f.stage(3):
        f.limb("Smoke", (0, 6.4, 1.3), "bob,0,1,0,1.5,0.25;spin,0,1,0,0.4")
        for x, y, z, d in ((-.2, 6.8, 1.6, .7), (.3, 7.3, 1.4, .5), (-.3, 7.75, 1.7, .36)):
            f.rock("S", d, (x, y, z), chips=9)
    with f.stage(4):
        f.limb("Halo", (0, 5.2, .7), "tick,0,0,1,1.4,0.2618")
        f.ring("A", 2.1, .17, (0, 5.2, .75), seg=16, sides=4, flat=1.2)
        for k in range(8):
            f.box("A", (.42, .5, .3), (math.cos(k * math.pi / 4) * 2.36, 5.2 + math.sin(k * math.pi / 4) * 2.36, .75), (0, 0, k * 45 + 90), bevel=0, taper=.7)
    return f.finish(tris=1500)


def ObsidianTwins():
    """One idol of black glass, split down the middle. The halves still burn where they touched and hold on by threads."""
    f = Forge("ObsidianTwins", {"P": "4C3F66", "S": "7A66A0", "A": "FF5436", "G": "FFA63E"})

    def half(limb, s, dy, lean, wide):
        f.limb(limb, (s * .5, 2, 0), f"bob,{s},0,0,1,0.16;bob,0,1,0,1.4,0.1,{s}")
        at = dict(pos=(s * .72, dy, 0), rot=(0, 0, s * lean))
        cut = lambda shape, x0, w: f.carve(shape, (w, 12, 6), tuple(frame(at["pos"], at["rot"]) @ frame((x0, 3, 0)).translation), at["rot"])
        def blobs(k=0):
            return [((0, 5.0, -.1), (.95 + k, 1.0 + k, .85 + k)), ((0, 4.4, -.35), (.6 + k, .5 + k, .7 + k)), ((0, 3.3, 0), (1.35 + k, .95 + k, .85 + k)), ((0, 2.3, 0), (.95 + k, .8 + k, .7 + k)),
                    [(.5, 1.9, 0), (.62, .6, 0), .46 + k, .42 + k], [(-.5, 1.9, 0), (-.62, .6, 0), .46 + k, .42 + k], ((.68, .3, -.2), (.52 + k, .3 + k, .72 + k)), ((-.68, .3, -.2), (.52 + k, .3 + k, .72 + k))]
        body = f.clay("P", blobs(), tris=330, soft=3, angle=1, **at)
        cut(body, -s * 2.93, 6)
        with f.look(neon=True):
            core = f.clay("A", blobs(-.13), tris=200, soft=3, **at)
        cut(core, -s * 3, 6)
        cut(core, s * 3.12, 6)
        def p(x, y, z):
            return tuple(frame(at["pos"], at["rot"]) @ frame((s * x, y, z)).translation)
        # face: half a scowl, half a plea
        slant = s * (-16 if s > 0 else 18) + at["rot"][2]
        f.plate("G", [(s * x, y) for x, y in ((-.42, -.1), (0, -.24), (.4, -.04), (.42, .14), (.06, .24), (-.3, .14))], .3, p(.5, 5.12, -.88), (0, -s * 20, -slant), bevel=0)
        f.plate("E:1C0C1E", [(0, .22), (.1, 0), (0, -.22), (-.1, 0)], .2, p(.5, 5.12, -1.02), (0, -s * 20, 0), bevel=0)
        f.plate("G", [(s * x, y) for x, y in ((-.44, .02), (-.3, .14), (-.18, 0), (-.04, .14), (.1, .02), (.2, .16), (.34, .1), (.24, -.12), (-.44, -.14))], .3, p(.42, 4.4, -1.02), (0, -s * 14, 0), bevel=0)
        f.tube("S", [p(1.0, 3.75, 0), p(1.75, 2.9, 0), p(1.7, 1.9, -.6)], [.5, .38, .42], sides=6, smooth=1, angle=1)
        f.rock("S", (1.2, .9, 1.3), p(1.2, 3.85, 0), (0, 0, -s * 20), chips=12, seed=4)
        f.hand("S", p(1.7, 1.7, -.72), (-s * .15, -.8, -.7), .95, claw="G")
        if wide:
            f.tube("S", [p(.55, 5.6, 0), p(1.25, 6.0, .1), p(1.65, 6.7, .1), p(1.35, 7.5, -.2)], [.42, .36, .24, 0], sides=6, smooth=1, angle=1)
        else:
            f.tube("S", [p(.55, 5.6, 0), p(1.2, 5.95, .1), p(1.45, 6.35, .1)], [.42, .36, .3], sides=6, smooth=1, angle=1)
            f.rock("G", (.42, .3, .42), p(1.47, 6.36, .1), chips=8)
    half("HalfA", 1, 0, 4, True)
    half("HalfB", -1, .35, 6, False)
    f.limb("Body", (0, 3, 0), "sway,0,1,0,1.4,0.05")
    f.tube("G", [(-.5, 2.8, -.2), (0, 2.45, -.3), (.5, 2.7, -.2)], [.2, .08, .2], sides=5, smooth=2)
    f.tube("A", [(-.5, 3.9, -.1), (0, 3.5, -.2), (.5, 3.6, -.1)], [.24, .09, .24], sides=5, smooth=2)
    with f.stage(2):
        f.limb("Extra", (0, 4.6, 0), "sway,0,1,0,1.7,0.05")
        f.tube("A", [(-.5, 5.1, 0), (0, 4.8, 0), (.5, 4.9, 0)], [.22, .08, .22], sides=5, smooth=2)
    with f.stage(3):
        f.limb("Shards", (0, 3, 0), "spin,0,1,0,-0.8")
        for i, (a, x, z) in enumerate(around(6, 3.0, 10)):
            f.crystal("S", .26, 1.1, (x, 1.8 + (i * 2 % 5) * .7, z), (20, i * 50, 24), sides=5)
    with f.stage(4):
        f.limb("Halo", (0, 5.0, 1), "spin,0,0,1,0.4")
        for s, role in ((0, "A"), (180, "S")):
            f.ring(role, 2.2, .16, (0, 5, 1.1), seg=8, sides=4, start=s + 18, end=s + 162, angle=1)
            f.feather(role, (math.cos(math.radians(s + 90)) * 2.2, 5 + math.sin(math.radians(s + 90)) * 2.2, 1.1), (math.cos(math.radians(s + 90)) * 3.0, 5 + math.sin(math.radians(s + 90)) * 3.0, 1.1), .5)
    return f.finish(tris=1500)



def GlitchDemon():
    """A horned demon whose picture tore: its slices do not line up, one side has gone to pixels, the grin still works."""
    f = Forge("GlitchDemon", {"P": "45447A", "S": "6C6BAA", "A": "FF2E7E", "G": "2EF2E4"})
    blobs = [((0, 4.75, -.3), (1.25, 1.05, 1.0)), ((0, 4.2, -.7), (.95, .5, .75)), ((0, 3.2, .1), (1.55, .95, .95)), ((0, 2.2, .1), (1.15, .9, .85)),
             [(.6, 1.7, .1), (.78, .5, 0), .55, .5], [(-.6, 1.7, .1), (-.78, .5, 0), .55, .5], ((.85, .3, -.25), (.62, .32, .85)), ((-.85, .3, -.25), (.62, .32, .85))]

    def slab(role, low, high, dx, tris, **o):
        piece = f.clay(role, blobs, tris=tris, soft=4, pos=(dx, 0, 0), angle=50, **o)
        f.carve(piece, (9, 20, 9), (0, low - 10, 0))
        return f.carve(piece, (9, 20, 9), (0, high + 10, 0))
    f.limb("Body", (0, 1.8, 0))
    slab("P", -1, 1.95, 0, 420)
    f.limb("SliceA", (0, 2.4, 0), "glitch,1,0,0,3.1,0.6")
    slab("S", 2.02, 2.72, .42, 420)
    slab("A", 2.0, 2.12, .75, 420, shade=1)
    f.limb("SliceB", (0, 3.2, 0), "glitch,1,0,0,2.3,-0.5,2")
    slab("P", 2.8, 3.8, -.34, 420)
    slab("G", 2.76, 2.88, -.7, 420)
    for x, y, w in ((-.55, 3.55, 1.0), (-.2, 3.3, .7), (-.75, 3.05, .5)):
        f.box("G", (w, .14, .3), (x, y, -.88), bevel=0)
    f.limb("Head", (0, 3.9, 0), "gaze;glitch,1,0.4,0,1.7,0.35,4")
    slab("P", 3.86, 4.72, .22, 420)
    slab("S", 4.8, 7, -.12, 420)
    f.plate("G", [(-.42, -.2), (.42, -.2), (.42, .16), (.1, .16), (.1, .34), (-.42, .34)], .2, (-.68, 5.0, -1.16), (0, 14, 0), bevel=0)  # screen eyes
    f.plate("A", [(-.42, -.2), (.42, -.2), (.42, .34), (0, .34), (0, .14), (-.42, .14)], .2, (.62, 4.5, -1.28), (0, -8, 0), bevel=0)
    f.plate("E:12102A", [(-.95, .1), (-.5, .24), (.5, .24), (.98, .1), (.6, -.3), (-.6, -.3)], .2, (.22, 4.08, -1.4), bevel=0)
    for k in range(5):
        f.box("E:F4F4FF", (.22, .26, .16), (-.28 + k * .25, 4.1 + (k % 2) * .1 - .05, -1.5), bevel=0)
        f.tube("A", [(-.75, 5.3, -.1), (-1.5, 5.6, 0), (-1.95, 6.3, 0), (-1.6, 7.1, -.3)], [.42, .38, .26, 0], sides=6, smooth=2)
    for x, y, d, role in ((.95, 5.55, .6, "A"), (1.42, 5.85, .52, "A"), (1.7, 6.4, .44, "A"), (1.62, 7.0, .32, "A")):  # the other horn loaded badly
        f.box(role, (d, d, d), (x, y, -.05), bevel=0)
    f.limb("ArmL", (-1.6, 3.4, 0))
    f.tube("P", [(-1.6, 3.5, .1), (-2.5, 2.9, 0), (-2.45, 1.7, -.6)], [.5, .44, .56], sides=7, smooth=2)
    f.hand("P", (-2.42, 1.45, -.75), (.1, -.7, -1), 1.15, claw="G")
    f.limb("ArmR", (1.3, 3.4, 0))
    f.tube("P", [(1.1, 3.5, .1), (1.8, 3.3, 0), (2.1, 2.9, -.1)], [.5, .46, .44], sides=7, smooth=1)
    for x, y, z, d, role in ((2.3, 2.4, -.2, .74, "P"), (2.12, 1.75, -.45, .8, "P"), (2.75, 2.05, -.3, .34, "A"), (2.35, 1.1, -.9, .42, "P"), (1.85, 1.15, -1.0, .36, "A")):
        f.box(role, (d, d, d), (x, y, z), bevel=0)
    with f.stage(2), f.look(alpha=.5):
        f.limb("Ghost", (0, 3, 0), "glitch,1,0.2,0.3,1.3,1.1,1")
        head = [(-1.0, 0), (1.0, 0), (1.15, .9), (1.6, 1.3), (1.6, 2.4), (.6, 1.6), (-.6, 1.6), (-1.6, 2.4), (-1.6, 1.3), (-1.15, .9)]
        f.plate("G", head, .12, (-1.0, 4.2, .7), bevel=0)
        f.plate("A", head, .12, (1.0, 4.0, .85), bevel=0)
    with f.stage(3):
        f.limb("Bits", (0, 3, 0), "glitch,0,1,0,2.7,0.8;tick,0,1,0,2,0.7854")
        for i, (a, x, z) in enumerate(around(7, 2.9, 20)):
            d = (.5, .3, .4)[i % 3]
            f.box("GA"[i % 2], (d, d, d), (x, .7 + i * .8, z), bevel=0)
    with f.stage(4):  # the error message is wearing it
        f.limb("Halo", (0, 4.8, 1.3), "glitch,1,1,0,1.9,0.4")
        f.box("G", (4.9, .5, .2), (0, 7.3, 1.4), bevel=0)
        f.box("G", (.22, 3.6, .2), (-2.34, 5.1, 1.4), bevel=0)
        f.box("A", (.22, 2.2, .2), (2.34, 5.8, 1.4), bevel=0)
        f.box("A", (2.6, .22, .2), (-1.15, 3.2, 1.4), bevel=0)
    return f.finish(tris=1450)


def PyreJudge():
    """Its own horns are the scales: a flame in one plate, a locked box in the other, and a verdict that never ends."""
    f = Forge("PyreJudge", {"P": "8A2036", "S": "3E2740", "A": "E0A93F", "G": "FF8A2B"}, float=.03)
    f.limb("Body", (0, 2.4, 0))
    f.lathe("P", [(1.75, .25), (1.45, 1.0), (1.05, 2.3), (1.0, 3.3), (.8, 4.1)], sides=20, folds=6, fold=.13, torn=.45, squash=.85, smooth=1)
    f.lathe("G", [(1.38, .02), (1.2, .7)], sides=12, squash=.85)
    f.lathe("S", [(1.35, 2.75), (1.62, 3.15), (1.3, 3.8), (.6, 4.35)], sides=12, folds=3, fold=.1, squash=.8, torn=.35)
    f.plate("A", [(-.3, .3), (.3, .3), (.36, 0), (0, -.42), (-.36, 0)], .24, (0, 3.6, -1.06), (14, 0, 0), bevel=.05, dome=.1)
    f.plate("S:F2DDB4", [(-.52, .1), (.52, .1), (.5, -1.5), (.3, -1.36), (.05, -1.62), (-.2, -1.4), (-.5, -1.55)], .14, (0, 2.45, -1.62), (-8, 0, 0), bevel=0)
    for k in range(3):
        f.box("G", (.66 - k % 2 * .2, .13, .1), (-k % 2 * .08, 2.2 - k * .36, -1.68 + k * .05), bevel=0)
    with f.pair():
        f.tube("P", [(1.0, 3.7, 0), (1.55, 2.95, -.4), (.95, 2.5, -1.25)], [.45, .46, .56], sides=8, smooth=1)
        f.hand("S", (.72, 2.5, -1.55), (-1, .1, -.25), .72, spread=.3)
    f.limb("Head", (0, 4.4, 0), "sway,0,0,1,0.8,0.12")
    f.clay("A:EBD0A2", [((0, 5.35, -.1), (.92, .85, .85)), ((0, 4.75, -.62), (.5, .55, .5)), ((0, 4.35, -.85), (.4, .36, .34)), ((.5, 5.5, -.5), (.36, .22, .3)), ((-.5, 5.5, -.5), (.36, .22, .3))], tris=260,
           cut=[((.42, 5.16, -.95), (.3, .26, .4)), ((-.42, 5.16, -.95), (.3, .26, .4)), ((.13, 4.5, -1.25), (.07, .14, .2)), ((-.13, 4.5, -1.25), (.07, .14, .2))], soft=4)
    f.ball("S", (1.75, 1.8, 1.4), (0, 5.25, .28), seg=9, rings=6)
    with f.pair():
        f.ball("G", (.32, .28, .2), (.42, 5.14, -.82), (0, 0, 20), seg=6, rings=4)
    with f.pair():
        f.tube("A:EBD0A2", [(.1, 5.18, -1.02), (.5, 5.42, -.98), (.85, 5.62, -.6)], [.1, .17, .06], sides=5, smooth=1)
    f.feather("S", (0, 4.2, -.7), (0, 3.2, -1.15), .7, (0, 0, -.05), thick=.6)  # beard
    with f.pair():
        f.tube("S", [(.55, 5.75, .1), (1.3, 6.2, .15), (2.2, 6.15, .1), (2.95, 6.35, 0), (3.1, 7.1, -.1)], [.42, .4, .32, .24, 0], sides=7, smooth=2, twist=60)
        f.ring("A", .4, .1, (1.62, 6.24, .13), (0, 90, 0), seg=8, sides=4)
        f.ring("A", .2, .08, (2.75, 5.98, 0), seg=6, sides=4)
    with f.pair("Arm", (2.75, 5.9, 0)):  # the plates
        for a in (90, 210, 330):
            x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
            f.tube("A", [(2.75, 5.85, 0), (2.75 + x * .82, 3.55, z * .82)], .06, sides=3, smooth=1)
        f.lathe("A", [(.2, 3.1), (.75, 3.25), (1.0, 3.55), (.84, 3.55), (.6, 3.4), (0, 3.36)], (2.75, 0, 0), sides=10)
    f.limb("ArmR", (2.75, 5.9, 0), "bob,0,1,0,0.8,0.31")
    f.tube("G", [(2.75, 3.38, 0), (2.6, 3.9, 0), (2.95, 4.4, 0), (2.75, 5.2, .1)], [.4, .52, .3, 0], sides=6, smooth=1)
    f.limb("ArmL", (-2.75, 5.9, 0), "bob,0,1,0,0.8,-0.31")
    f.box("S", (.95, .62, .75), (-2.75, 3.72, 0), (0, 20, 0), bevel=.06)
    f.cyl("S", .37, .95, (-3.2, 4.02, -.16), (0, 20, -90), sides=8, bevel=0)
    f.ball("G", (.24, .3, .16), (-2.62, 3.86, -.42), (0, 20, 0), seg=6, rings=4)
    with f.stage(2):
        f.limb("Body", (0, 2.4, 0))
        with f.pair():
            f.lathe("A", [(.75, 0), (.68, .26), (.3, .5), (0, .54)], (1.15, 3.7, .05), (0, 0, -26), sides=8, angle=30)
            f.feather("A", (1.35, 4.0, .05), (2.0, 4.85, .1), .4, thick=.7)
    with f.stage(3):
        f.limb("Halo", (0, 5.3, .8), "sway,0,0,1,0.6,0.2")
        for k in range(7):
            a = math.radians(24 + k * 22)
            n = 3.1 if k % 2 else 2.5
            f.feather("G", (math.cos(a) * 1.4, 5.3 + math.sin(a) * 1.4, .95), (math.cos(a) * n, 5.3 + math.sin(a) * n, 1.0), .5)
    with f.stage(4):
        f.limb("Verdict", (0, 3, 0), "spin,0,1,0,0.5")
        for a, x, z in around(4, 3.9, 45):  # four swords wait for the sentence
            f.plate("A", [(-.22, 1.2), (.22, 1.2), (.26, -.7), (0, -1.3), (-.26, -.7)], .16, (x, 1.7, z), (0, 90 - a, 0), bevel=0)
            f.box("S", (.95, .2, .24), (x, 2.95, z), (0, 90 - a, 0), bevel=0)
            f.box("S", (.2, .6, .2), (x, 3.3, z), (0, 90 - a, 0), bevel=0)
    shrink(f, .93)
    return f.finish(tris=1950)


def FallenSeraph():
    """One wing remembers the sky, the other the landing. It leans on the sword it fell with and cries embers."""
    f = Forge("FallenSeraph", {"P": "E9E2F2", "S": "9C8DBA", "A": "4A2C48", "G": "FF4B3E"}, float=.04)
    f.limb("Body", (0, 3, 0))
    f.lathe("P", [(1.5, .45), (1.2, 1.3), (.78, 2.6), (.7, 3.2), (.95, 3.9), (.7, 4.5), (.3, 4.8)], (0, 0, .15), sides=16, folds=5, fold=.16, torn=.55, squash=.8)
    f.tube("G", [(.1, 4.3, -.55), (.36, 3.7, -.66), (.05, 3.3, -.5), (.3, 2.6, -.56)], [0, .11, .1, 0], sides=4, smooth=1)  # where it cracked
    f.lathe("S", [(.98, 3.9), (1.16, 4.2), (.86, 4.62), (.4, 4.95)], (0, 0, .1), (8, 0, 0), sides=10, squash=.85)
    f.limb("Head", (0, 4.8, 0))
    f.clay("S", [((0, 5.55, .1), (.88, .95, .9)), ((0, 6.0, .55), (.5, .5, .6)), ((0, 5.0, .15), (.7, .4, .6))], tris=150, cut=[((0, 5.4, -.95), (.62, .78, .8))], soft=5)
    f.plate("P", [(-.5, .38), (-.26, .62), (.26, .62), (.5, .38), (.46, -.12), (.16, -.62), (-.16, -.62), (-.46, -.12)], .3, (0, 5.4, -.52), (10, 0, 0), bevel=.05, dome=.16)
    with f.pair():
        f.plate("G", [(-.22, .06), (0, -.07), (.24, -.02), (.2, .06), (0, .03), (-.18, .13)], .14, (.25, 5.38, -.82), (10, -14, 0), bevel=0)
    f.tube("G", [(.3, 5.3, -.8), (.32, 5.05, -.78), (.3, 4.72, -.7)], [.04, .08, 0], sides=4, smooth=1)
    f.limb("WingL", (-.6, 4.3, .6))
    f.tube("P", [(-.5, 4.1, .6), (-1.3, 5.0, .85), (-2.0, 6.0, .95), (-2.5, 6.2, .95)], [.3, .34, .3, .12], sides=6, smooth=1)
    for k, (x, y, tx, ty, w) in enumerate(((-2.2, 6.0, -3.3, 7.3, .7), (-2.1, 5.9, -4.1, 6.3, .8), (-1.9, 5.7, -4.3, 5.1, .85), (-1.6, 5.3, -4.0, 3.9, .85), (-1.2, 4.9, -3.2, 2.9, .8), (-.8, 4.4, -2.2, 2.3, .7))):
        f.feather("P" if k % 2 else "S", (x, y, .95 + k * .04), (tx, ty, 1.35 + k * .05), w, (0, .16, 0))
    for x, y, tx, ty in ((-1.9, 5.95, -2.9, 5.3), (-1.5, 5.4, -2.5, 4.4), (-1.1, 4.8, -1.9, 3.7)):
        f.feather("P", (x, y, .72), (tx, ty, .9), .7, (0, .1, 0))
    f.limb("WingR", (.6, 4.3, .6))
    f.tube("A", [(.5, 4.1, .6), (1.4, 5.3, .8), (2.4, 5.8, .9), (3.3, 5.3, 1.0)], [.26, .24, .2, 0], sides=5, smooth=2)
    for x, y, tx, ty, w in ((1.3, 5.2, 1.6, 3.8, .3), (1.95, 5.65, 2.4, 3.9, .34), (2.6, 5.7, 3.1, 4.3, .28)):
        f.feather("A", (x, y, .85), (tx, ty, 1.0), w, (.06, 0, 0), thick=.5)
    f.feather("S", (2.2, 5.7, .9), (2.75, 6.8, .95), .4, (-.1, 0, 0))  # the last feather
    with f.pair("Arm", (.9, 4.2, 0)):
        f.tube("P", [(.9, 4.25, .05), (1.25, 3.4, -.35), (.4, 2.95, -1.15)], [.34, .32, .4], sides=7, smooth=1)
        f.ball("P", (.44, .4, .44), (.2, 2.98, -1.25), seg=6, rings=4)
    f.limb("Sword", (0, 3.0, -1.25), "sway,0,0,1,1,0.02")
    f.ball("A", .42, (0, 3.5, -1.25), seg=6, rings=4)
    f.plate("A", [(-.95, .2), (-.8, -.1), (-.2, -.2), (.2, -.2), (.8, -.1), (.95, .2), (.2, .1), (-.2, .1)], .32, (0, 2.6, -1.25), bevel=.05)
    f.plate("G", [(-.3, 0), (.3, 0), (.3, -1.1), (.16, -1.24), (.28, -1.4), (.22, -2.0), (0, -2.5), (-.24, -2.0), (-.3, -.9)], .2, (0, 2.5, -1.25), bevel=.06)
    with f.stage(2):
        f.limb("Halo", (0, 6.7, .2), "sway,0,0,1,0.9,0.1")
        f.ring("G", 1.05, .12, (.15, 6.85, .15), (66, 0, 16), seg=11, sides=5, start=20, end=290)
    with f.stage(3):
        f.limb("Feathers", (0, 3, 0), "spin,0,1,0,-0.4;bob,0,1,0,0.8,0.3")
        for i, (a, x, z) in enumerate(around(5, 2.9, 24)):
            f.feather("P", (x, 1.4 + i * .5, z), (x + .7, .8 + i * .5, z), .44, (0, -.12, 0))
    with f.stage(4):
        with f.pair("LowWing", (.5, 3, .6), "sway,0,0,1,1.3,0.1"):
            for role, tx, ty, w in (("S", 3.2, 2.1, .8), ("S", 2.7, 1.2, .8), ("G", 1.8, .6, .4)):
                f.feather(role, (.5, 3.0, .75), (tx, ty, 1.4), w, (0, .2, 0))
    return f.finish(tris=1900)


def CinderThrone():
    """The king is the chair: two paws for rests, a seat full of teeth, a back that watches, and a crown nobody has kept."""
    f = Forge("CinderThrone", {"P": "4A3040", "S": "7A3440", "A": "F0B347", "G": "FF6A1F"})
    f.limb("Base", (0, 0, 0), "")
    f.box("P", (4.6, .7, 3.6), (0, .35, .2), bevel=.16, taper=.9)
    f.box("P", (3.3, 1.3, 2.6), (0, 1.3, .3), bevel=.18, taper=.92)
    f.box("P", (3.7, .4, 2.9), (0, 2.05, .1), bevel=.12)
    f.plate("G", [(-1.1, 0), (-.8, .5), (-.4, .22), (0, .62), (.4, .22), (.8, .5), (1.1, 0)], .16, (0, .85, -1.08), bevel=0)
    f.box("G", (2.5, .12, 2.0), (0, 2.28, .1), bevel=0)
    for k in range(5):  # lower teeth
        f.feather("A:E6D3B3", ((k - 2) * .62, 2.1, -1.22), ((k - 2) * .66, 2.85 - (k % 2) * .22, -1.36), .5, thick=.7)
    f.limb("Body", (0, 2.2, 1.2), "sway,1,0,0,0.9,0.02")
    back = [(-1.45, 0), (-1.75, 1.6), (-1.7, 3.0), (-2.3, 4.3), (-1.25, 3.9), (-1.05, 5.4), (-.45, 4.5), (0, 6.0), (.45, 4.5), (1.05, 5.4), (1.25, 3.9), (1.7, 4.2), (1.6, 3.7), (1.7, 3.0), (1.75, 1.6), (1.45, 0)]
    f.plate("P", back, .95, (0, 2.1, 1.35), (6, 0, 0), bevel=.14)
    f.plate("S", [(-1.05, .3), (-1.2, 1.7), (-1.1, 2.9), (0, 3.9), (1.1, 2.9), (1.2, 1.7), (1.05, .3)], .5, (0, 2.1, .92), (6, 0, 0), bevel=.08, dome=.14)
    f.plate("E:240C14", [(-.98, .85), (-.5, 1.15), (.5, 1.15), (.98, .85), (.9, .1), (-.9, .1)], .3, (0, 2.1, .68), (6, 0, 0), bevel=0)
    for k in range(4):  # upper teeth
        f.feather("A:E6D3B3", ((k - 1.5) * .48, 3.2, .52), ((k - 1.5) * .46, 2.55 + (k in (1, 2)) * .14, .4), .4, thick=.7)
    f.limb("Face", (0, 4.3, .5), "blink,0,0,0.2,0,0.1")
    with f.pair():
        f.plate("G", [(-.42, -.14), (-.05, -.24), (.4, .06), (.46, .34), (0, .14)], .3, (.58, 4.2, .42), (6, -6, 0), bevel=0)
        f.plate("E:240C14", [(0, .17), (.09, 0), (0, -.17), (-.09, 0)], .2, (.55, 4.18, .32), (6, 0, 0), bevel=0)
    f.limb("Body")
    with f.pair():
        f.tube("P", [(.06, 4.3, .36), (.6, 4.55, .24), (1.3, 5.0, .5)], [.18, .25, .12], sides=5, smooth=1)
    f.plate("A", [(0, .45), (.3, 0), (0, -.55), (-.3, 0)], .3, (0, 5.15, .82), bevel=.06, dome=.1)
    with f.pair():
        f.tube("A", [(1.62, 2.4, .85), (1.86, 3.8, 1.0), (1.8, 5.1, 1.15)], [.16, .18, .12], sides=5, smooth=1)
    with f.pair("Arm", (1.9, 2.9, .6)):
        f.tube("P", [(1.85, 3.0, 1.2), (2.05, 3.35, .2), (2.05, 3.1, -1.0)], [.46, .5, .58], sides=8, smooth=2)
        f.lathe("A", [(.6, 0), (.68, .14), (.6, .3)], (2.06, 3.25, -.45), (-98, 0, 0), sides=8)
        f.hand("P", (2.05, 2.85, -1.35), (0, -.75, -1), 1.35, spread=.5, claw="A")
        f.tube("P", [(2.0, .3, -.9), (2.12, 1.4, -.95), (2.0, 2.6, -.8)], [.6, .38, .44], sides=7, smooth=1)
    f.limb("Head", (0, 8.1, .4), "bob,0,1,0,1.1,0.16;gaze")
    f.lathe("A", [(.8, 0), (.95, .1), (.9, .5), (.72, .5), (.66, .1)], (.1, 7.6, .2), (0, 0, -9), sides=12, angle=30)
    for a, x, z in around(6, .84, 30):
        q = frame((.1, 7.6, .2), (0, 0, -9))
        f.tube("A", [tuple(q @ frame((x, .4, z)).translation), tuple(q @ frame((x * 1.3, 1.35, z * 1.3)).translation)], [.32, 0], sides=5, smooth=1, angle=20)
    f.limb("Flame", (0, 5.6, 1.4), "beat,0,0,0,5,0.1")
    with f.pair():
        f.tube("G", [(1.05, 7.2, 1.35), (.95, 7.55, 1.35), (1.2, 8.2, 1.4)], [.14, .26, 0], sides=5, smooth=1)
    with f.stage(2):
        f.limb("Body", (0, 2.2, 1.2))
        with f.pair():
            f.tube("A", [(1.6, 4.6, 1.4), (2.7, 4.9, 1.4), (3.2, 5.9, 1.2)], [.34, .28, 0], sides=6, smooth=2)
            f.tube("A", [(1.6, 3.4, 1.4), (2.7, 3.5, 1.5), (3.3, 4.2, 1.3)], [.3, .24, 0], sides=6, smooth=1)
    with f.stage(3):
        f.limb("Halo", (0, 5.4, 2), "spin,0,0,1,0.3")
        for k in range(10):
            a = math.radians(k * 36 + 18)
            n = 3.9 if k % 2 else 3.3
            f.feather("G", (math.cos(a) * 1.7, 5.2 + math.sin(a) * 1.7, 2.1), (math.cos(a) * n, 5.2 + math.sin(a) * n, 2.1), .7, stem=.9)
    with f.stage(4):
        f.limb("Kings", (0, 3, 0), "spin,0,1,0,0.45")  # everybody who sat here before
        for a, x, z in around(3, 4.2, 30):
            turn = (0, 90 - a, 0)
            q = frame((x, 3.2, z), turn)
            at = lambda *p: tuple(q @ frame(p).translation)
            f.plate("S", [(-.5, .4), (0, .56), (.5, .4), (.44, -.2), (0, -.7), (-.44, -.2)], .34, (x, 3.2, z), turn, bevel=.06, dome=.16)
            f.plate("A", [(-.52, 0), (-.62, .62), (-.24, .3), (0, .74), (.24, .3), (.62, .62), (.52, 0)], .44, at(0, .42, .02), turn, bevel=0)
            for s in (-1, 1):
                f.plate("G", [(-.13, .05), (0, -.09), (.13, .05)], .12, at(s * .21, .06, -.34), turn, bevel=0)
    shrink(f, .89)
    return f.finish(tris=2400)


MODELS = {k.__name__: k for k in (Emberscribe, Shackle, FurnaceSaint, ObsidianTwins, GlitchDemon, PyreJudge, FallenSeraph, CinderThrone)}
