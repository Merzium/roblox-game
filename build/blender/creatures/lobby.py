"""Entities of the Threshold: small household horrors and the first great ones."""
import math
from forge import Forge, frame
from mathutils import Vector


def polar(r, deg, y=0, z=None):
    """Point on a circle round the entity; with z given, on a circle that faces the front."""
    a = math.radians(deg)
    return (math.cos(a) * r, y, math.sin(a) * r) if z is None else (math.cos(a) * r, y + math.sin(a) * r, z)


def egg(rx, top, low, n=14, x=0, y=0, chin=1):
    """Outline of a face: wide above, narrow below (chin < 1 pinches it)."""
    out = []
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n
        s, c = math.sin(a), math.cos(a)
        out.append((x + c * rx * (1 if s > 0 else 1 - (1 - chin) * -s), y + s * (top if s > 0 else low)))
    return out


def keyhole(r, wide, long, n=9):
    pts = [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for a in [-60 + 300 * i / n for i in range(n + 1)]]
    return pts + [(-wide, -long), (wide, -long)]


def rays(f, role, n, r, long, w, mid, first=0, step=None, belly=.3):
    """Spikes round a circle that faces the front. long: a number or a list that repeats."""
    long = long if hasattr(long, "__len__") else [long]
    for k in range(n):
        a = first + k * (step or 360 / n)
        out, h = Vector(polar(1, a, 0, 0)), long[k % len(long)]
        f.spike(role, Vector(mid) + out * r, Vector(mid) + out * (r + h), w, belly=belly)


def Cinderhusk():
    """A burnt shell with the fire still inside; where the head was, the flame looks back."""
    f = Forge("Cinderhusk", {"P": "5E4756", "S": "94726E", "A": "FF6A2B", "G": "FFD06A"}, float=.05, ground=.85)
    f.limb("Core", (0, 2.1, 0), "beat,0,0,0,3,0.05,0")
    f.ball("G", (1.9, 2.5, 1.6), (0, 2.2, 0), seg=7, rings=4)
    f.limb("Body", (0, 2, 0))
    f.clay("P", [((0, 2.25, 0), (1.4, 1.35, 1.2)), [(0, 1.5, 0), (.12, .4, .1), .9, .22]],
           cut=[((0, 2.6, 0), (1.12, 1.35, .95)), [(.05, 3.5, -1.2), (.15, 1.2, -1.2), .85, .16]], tris=230, rough=.12, angle=30)
    for base, tip, r in (((-1.05, 2.8, .1), (-1.5, 4.5, .15), .46), ((.95, 2.8, .2), (1.25, 3.6, .2), .4), ((.1, 2.8, .85), (.2, 4.0, 1.2), .5)):  # what is left of the rim
        f.spike("P", base, tip, r, sides=5)
    for pts in ([(.62, 1.9, -1.06), (.95, 1.75, -.92), (1.12, 1.4, -.64)], [(-.5, 1.7, -1.07), (-.82, 1.45, -.9), (-.78, 1.0, -.7)],
                [(.2, 1.4, -1.02), (.32, 1.1, -.86), (.12, .72, -.58)], [(-.3, 2.6, 1.18), (.1, 2.2, 1.2), (-.1, 1.5, 1.08)]):
        f.tube("G", pts, [.14, .11, 0], sides=4, smooth=1)
    f.limb("Head", (0, 3.4, 0), "sway,0,0,1,3.4,0.12,0;gaze")
    f.tube("A", [(0, 2.9, 0), (0, 3.65, -.05), (.08, 4.35, 0), (-.08, 5.0, .08), (-.02, 5.5, .1), (.32, 6, .05)], [.7, 1, .84, .46, .26, 0], sides=8, smooth=1, angle=70)
    f.tube("A", [(.45, 3.6, .1), (1.02, 4.25, .1), (.9, 5.0, .1)], [.42, .32, 0], sides=5, smooth=1)
    f.tube("A", [(-.5, 3.5, .1), (-1.02, 4.0, .1), (-1.05, 4.55, .1)], [.4, .26, 0], sides=5, smooth=1)
    f.mask("G", [(-.8, 3.85), (-.55, 3.3), (0, 3.08), (.55, 3.3), (.8, 3.85), (.62, 4.45), (.24, 4.85), (.02, 4.5), (-.28, 4.7), (-.62, 4.35)], .42, 0, 2, (0, 0, -.64), centre=(0, 3.85))
    for s in (-1, 1):
        f.plate("E:2B1018", [(s * x, y) for x, y in ((.17, -.1), (.2, .06), (.52, .3), (.5, .02), (.34, -.16))], .24, (0, 3.92, -.92), bevel=0)
    f.plate("E:2B1018", [(-.26, .04), (0, -.04), (.3, .1), (.2, -.13), (0, -.2), (-.16, -.12)], .24, (0, 3.5, -.94), bevel=0)
    with f.pair("Arm", (1.25, 2.7, 0)):
        f.tube("S", [(1.1, 2.8, 0), (1.65, 2.65, 0), (1.9, 2.15, -.05)], [.36, .4, .26], sides=5, smooth=1)
        f.ball("G", .5, (1.95, 1.98, -.08), seg=5, rings=3)
        f.tube("P", [(1.95, 1.95, -.1), (2.05, 1.45, -.25), (1.95, 1.0, -.45)], [.26, .46, .32], sides=5, smooth=1)
        f.paw("S", .72, (1.95, 1.05, -.45), (-38, 0, 0), curl=.5, thumb=-1, sharp=0)
    with f.stage(2):
        with f.pair():
            f.tube("S", [(1.0, 2.9, .35), (1.7, 3.6, .5), (1.65, 4.8, .45)], [.4, .32, 0], sides=5, smooth=1)
    with f.stage(3):
        f.limb("Extra", (0, 3, 0), "spin,0,1,0,0.5")
        for k in range(3):
            f.ball("A", (.75, .55, .6), polar(2.35, k * 120 + 20, 3.1 + k * .5), (20 * k, 50 * k, 30), seg=5, rings=3, flat=True)
    with f.stage(4):  # a crown of its own ash
        f.limb("Halo", (0, 5, 0), "spin,0,1,0,0.9")
        f.ring("P", 1.5, .2, (0, 5, 0), (90, 0, 0), seg=10, sides=4)
        for k in range(5):
            f.spike("G", polar(1.5, k * 72, 5.05), polar(1.55, k * 72, 5.95), .2, sides=5)
    return f.finish(tris=1100)


def Candlewight():
    """A candle that kept burning after its house was gone: hollow face, wax arms, a flame for a crown."""
    f = Forge("Candlewight", {"P": "FFF0D2", "S": "D6B88C", "A": "7A4B8C", "G": "FFB545"}, float=.04, ground=.95)
    f.limb("Body", (0, 0, 0), "sway,0,0,1,1.1,0.05")
    f.lathe("S", [(1.4, 0), (1.5, .16), (1.1, .4)], sides=12, folds=3, fold=.1)
    f.lathe("P", [(1.02, .3), (.92, 1.1), (.98, 2.75)], sides=9, angle=60)
    drips = [(20, 1.9, .2), (70, 1.2, .24), (120, 2.0, .2), (180, 1.6, .22), (226, 1.35, .2), (262, 2.58, .2), (322, 1.45, .24)]
    f.clay("P", [((0, 2.85, 0), (1.12, .28, 1.12))] + [[polar(.9, a, 2.8), polar(.95, a, y), r, r * .85] for a, y, r in drips],
           cut=[((0, 3.3, 0), (.72, .4, .72))], tris=172, soft=3)  # melted wax hangs like hair
    f.limb("Face", (0, 2.1, -.7), "blink,0,0,0.12,0,0.1")
    for s in (-1, 1):
        f.dome("E:2A1720", (.28, .38 if s < 0 else .31), .1, (s * .37, 2.08, -.83), (0, -s * 14, s * 12), seg=8)
        f.dome("G", (.12, .17), .08, (s * .35, 2.04, -.92), (0, -s * 14, 0), seg=5)
    f.plate("E:2A1720", [(-.27, .08), (-.1, -.02), (.1, -.02), (.27, .08), (.14, -.2), (0, -.28), (-.14, -.2)], .24, (0, 1.58, -.84), bevel=0)
    with f.pair("Arm", (.8, 2, 0), "sway,1,0,0.7,1.5,0.12"):
        f.tube("P", [(.7, 2.0, 0), (1.35, 1.75, -.16), (1.5, 1.15, -.5)], [.28, .24, .18], sides=6, smooth=1)
        f.paw("P", .56, (1.5, 1.2, -.45), (-45, 0, 0), curl=.4, thumb=-1, sharp=0)
    f.limb("Head", (0, 3.05, 0), "sway,0,0,1,2.3,0.12;beat,0,1,0,3.1,0.05")
    f.tube("E:2A1720", [(0, 2.8, 0), (.02, 3.5, 0)], [.1, .07], sides=4, smooth=1)
    f.tube("G", [(0, 3.2, 0), (.02, 3.6, 0), (0, 4.0, 0), (-.06, 4.45, 0), (.12, 5.15, 0)], [.1, .42, .42, .22, 0], sides=7, smooth=1)
    with f.stage(2):
        f.limb("Crown", (0, 2.95, 0), "spin,0,1,0,0.4")
        f.ring("A", 1.16, .12, (0, 3.02, 0), (90, 0, 0), seg=10, sides=3)
        for k in range(5):
            x, y, z = polar(1.16, k * 72, 3.05)
            top = y + .45 + k % 2 * .25
            f.cyl("P", .16, top - y, (x, y, z), sides=4, bevel=0)
            f.spike("G", (x, top, z), (x, top + .45, z), .11, belly=.3)
    with f.stage(3):
        f.limb("Cloak", (0, 2.6, .3), "sway,1,0,0,1.2,0.06")
        f.cloak("A", [(1.8, .35), (1.36, 1.5), (1.1, 2.75)], (0, 0, .1), open=(150, 95), cols=8, folds=6, fold=.08, torn=.35)
        f.dome("G", .2, .12, (.86, 2.5, -.74), (0, 45, 0), seg=5)
    with f.stage(4):
        f.limb("Halo", (0, 4, .7), "spin,0,0,1,0.3")
        f.ring("G", 1.5, .08, (0, 4, .75), seg=12, sides=3, start=-60, end=240)
        rays(f, "A", 7, 1.55, [.95, .7], .17, (0, 4, .75), -50, 46.6)
    return f.finish(tris=1100)


def Murmur():
    """Three masks that share one breath and never agree."""
    f = Forge("Murmur", {"P": "F3EDE4", "S": "D3BFE6", "A": "7A4BD0", "G": "D7B4FF"}, float=.1)
    f.limb("Body", (0, 2, 0), "sway,0,1,0,0.9,0.08")  # the breath that ties them
    f.tube("A", [(.9, .15, .6), (-.2, .25, .3), (.35, 1.2, .3), (-.1, 2.2, .5), (0, 3, .6)], [0, .34, .5, .66, .5], sides=6, smooth=2)
    f.tube("A", [(0, 2.0, .4), (.05, 2.1, 0), (0, 2, -.5)], [.5, .42, .3], sides=6, smooth=1)
    f.tube("A", [(0, 2.5, .5), (.8, 3.0, .6), (1.3, 3.7, .35)], [.5, .36, .26], sides=6, smooth=2)
    f.tube("A", [(0, 2.6, .5), (-.75, 3.3, .75), (-1.2, 4.1, .55)], [.5, .36, .26], sides=6, smooth=2)

    def face(limb, at, turn, mood, role, outline, depth):
        f.limb(limb, at, "bob,0,1,0,1.6,0.1,%d;gaze;sway,0,0,1,1.1,0.1,%d" % (mood * 2, mood))
        m = frame(at, (0, 0, turn))
        f.mask(role, outline, depth, .16, 3, at, (0, 0, turn))
        return lambda x, y, z: tuple(m @ Vector((x, y, z))), (0, 0, turn)

    # the one that laughs
    put, r = face("MaskA", (0, 2.0, -.75), -4, 0, "P", egg(1.02, .98, 1.02, 16, chin=.82), .5)
    for s in (-1, 1):
        f.plate("E:231433", [(s * x, y) for x, y in ((.14, .1), (.3, .38), (.56, .4), (.72, .12), (.5, .22), (.32, .2))], .3, put(0, .12, -.36), r, bevel=0)
    f.plate("E:231433", [(-.62, .1), (-.3, -.1), (0, -.15), (.3, -.1), (.62, .1), (.5, -.3), (.2, -.52), (-.2, -.52), (-.5, -.3)], .3, put(0, -.28, -.36), r, bevel=0)
    f.spike("P", put(0, .4, -.44), put(0, -.28, -.56), .15, belly=.8, shade=.9)
    # the one that weeps
    put, r = face("MaskB", (1.4, 3.75, 0), -12, 1, "S", egg(.76, .8, 1.15, 14, chin=.6), .42)
    for s in (-1, 1):
        f.plate("E:231433", [(s * x, y) for x, y in ((.12, .2), (.34, .16), (.58, -.1), (.42, -.2), (.2, -.08))], .3, put(0, .18, -.3), r, bevel=0)
        f.spike("A", put(s * .4, .0, -.34), put(s * .4, -.85, -.14), .13, belly=.7)
    f.dome("E:231433", (.17, .24), .06, put(0, -.55, -.38), r, seg=7)
    # the one that is furious
    put, r = face("MaskC", (-1.35, 4.2, .2), 12, 2, "P:5A4684", [(-.85, .75), (-.45, .55), (0, .42), (.45, .55), (.85, .75), (.88, .2), (.7, -.4), (.35, -.85), (0, -1.0), (-.35, -.85), (-.7, -.4), (-.88, .2)], .45)
    for s in (-1, 1):
        f.plate("G", [(s * x, y) for x, y in ((.1, -.12), (.3, -.18), (.66, .14), (.6, .26))], .3, put(0, .1, -.32), r, bevel=0)
    f.plate("G", [(-.42, -.1), (-.28, .06), (-.14, -.06), (0, .06), (.14, -.06), (.28, .06), (.42, -.1), (.2, -.2), (-.2, -.2)], .3, put(0, -.42, -.32), r, bevel=0)
    with f.stage(2):
        f.limb("Extra", (0, 2.4, 0), "sway,1,0,0,1.7,0.12")
        for s in (-1, 1):  # ribbons of the laughing mask
            f.tube("S", [(s * .95, 2.2, -.5), (s * 1.45, 1.7, -.3), (s * 1.2, 1.0, -.5), (s * 1.6, .4 + s * .15, -.2)], [.12, .2, .2, 0], sides=4, smooth=2, flat=.35)
    with f.stage(3):
        f.limb("Horns", (1.4, 3.75, 0), "bob,0,1,0,1.6,0.1,2;sway,0,0,1,1.1,0.1,1")
        f.tube("A", [(1.85, 4.3, .05), (2.4, 4.75, .1), (2.3, 5.5, .05)], [.26, .22, 0], sides=5, smooth=1)
        f.tube("A", [(1.15, 4.45, .05), (.95, 4.9, .1), (1.25, 5.45, .05)], [.24, .19, 0], sides=5, smooth=1)
    with f.stage(4):  # the fourth is made of gold and says nothing
        f.limb("Halo", (0, 5.4, .5), "bob,0,1,0,1.2,0.12,1")
        f.mask("A:FFC95C", egg(.72, .72, .9, 12, chin=.65), .36, .14, 2, (.1, 5.5, .3))
        for s in (-1, 1):
            f.dome("E:5A3410", (.2, .05), .08, (.1 + s * .28, 5.52, 0), seg=6)
        rays(f, "G", 5, .72, .68, .16, (.1, 5.55, .35), 20, 35, belly=0)
    return f.finish(tris=1100)


def Keywarden():
    """A door with a keyhole. Something on the other side is holding it shut."""
    f = Forge("Keywarden", {"P": "46527F", "S": "6573AB", "A": "D3A548", "G": "8FF0FF"}, float=.05)
    f.limb("Body", (0, 2.4, 0), "sway,0,0,1,0.8,0.03")
    arch = [(-1.2, .5), (-.5, .22), (.3, .5), (1.2, .3)] + [(math.cos(math.radians(a)) * 1.2, 3.1 + math.sin(math.radians(a)) * 1.35) for a in range(0, 181, 30)]
    door = f.plate("P", arch, .62, bevel=0)
    f.carve(door, (1.2, 1.2, 2), (0, 2.75, 0), shape="ball")
    f.carve(door, (.5, 1.2, 2), (0, 2.0, 0))
    jamb = [(1.32, .55, 0), (1.34, 2, 0), (1.32, 3.1, 0)] + [(math.cos(math.radians(a)) * 1.32, 3.1 + math.sin(math.radians(a)) * 1.48, 0) for a in (36, 72, 108, 144, 180)] + [(-1.32, 1.0, 0)]
    f.tube("S", jamb, .3, sides=5, smooth=1, flat=1.7)
    f.box("S", (1.0, .55, 1.0), (1.36, .5, 0), (0, 0, 4), bevel=0)
    f.box("S", (.95, .5, .95), (-1.36, .95, 0), (0, 0, -9), bevel=0)
    f.box("S", (.7, .6, .95), (0, 4.62, 0), bevel=0, taper=1.25)
    f.plate("A", keyhole(.86, .52, 1.6, 8), .22, (0, 2.75, -.36), bevel=.05)
    f.carve(f.carve(f.shapes[-1], (1.24, 1.24, 2), (0, 2.75, 0), shape="ball"), (.5, 1.2, 2), (0, 2.0, 0))
    for y, w in ((3.72, .8), (1.1, 1.1)):  # hinges, all on one side
        f.plate("A", [(0, .17), (w * .7, .12), (w, 0), (w * .7, -.12), (0, -.17)], .16, (-1.1, y, -.34), bevel=0)
    f.limb("Hole", (0, 2.4, 0), "beat,0,0,0,2,0.03")
    f.plate("G", keyhole(.6, .3, 1.42, 7), .1, (0, 2.75, .05), bevel=0)
    f.limb("Pupil", (0, 2.75, 0), "gaze")
    f.eyeball(1.2, (0, 2.75, -.2), "FFB83D", "E9F4FF", size=.66, slit=False, rings=5)
    f.limb("Lid", (0, 2.75, 0), "blink,0,-0.4,0,0,0.3")
    f.lid("P:7D64AE", 1.26, (0, 2.8, -.2), (24, 0, 11), sides=9)
    for limb, s, y in (("ArmR", 1, 3.3), ("ArmL", -1, 1.75)):  # fingers from behind, one hand high and one low
        f.limb(limb, (s * 1.4, y, .3), "sway,0,1,0,1.3,0.05")
        f.ball("P:7D64AE", (.7, 1.1, .7), (s * 1.6, y, .42), seg=6, rings=4)
        for k in range(3):
            yy = y + .4 - k * .4
            f.tube("P:7D64AE", [(s * 1.6, yy, .4), (s * 1.84, yy + .02, -.15), (s * 1.5, yy - .04, -.66), (s * .95, yy - .12, -.48)], [.21, .21, .2, 0], sides=5, smooth=1)
    with f.stage(2):  # the shackle: a door and a padlock are the same thing
        f.limb("Extra", (0, 4.7, 0))
        f.tube("A", [(.62, 4.4, 0), (.66, 5.1, 0), (.36, 5.65, 0), (-.36, 5.65, 0), (-.66, 5.2, 0), (-.72, 4.95, 0)], .18, sides=5, smooth=1)
    with f.stage(3):  # keys in orbit
        f.limb("Keys", (0, 2.6, 0), "spin,0,1,0,0.8")
        for k in range(3):
            x, y, z = polar(2.35, k * 120 + 30, 2 + k * .55)
            f.ring("A", .32, .13, (x, y + .95, z), (0, 60 - k * 120, 0), seg=5, sides=3)
            f.box("A", (.2, 1.1, .2), (x, y + .15, z), (0, 60 - k * 120, 0), bevel=0)
            f.box("A", (.5, .4, .18), polar(2.35, k * 120 + 24, y - .2), (0, 60 - k * 120, 0), bevel=0)
    with f.stage(4):  # the door opens a hand's width
        f.limb("Gap", (0, 2.6, .3), "bob,0,0,1,1,0.08")
        f.plate("G", [(x * 1.42, y * 1.1) for x, y in arch], .16, (0, 0, .5), bevel=0)
        f.plate("P", [(x * 1.34, .03 + y * 1.08) for x, y in arch], .3, (0, 0, .7), bevel=0)
        for turn in (28, -28):  # barred from behind
            f.box("S", (2.9, .34, .24), (0, 2.6, .9), (0, 0, turn), bevel=0)
        rays(f, "A", 7, 1.72, [1.3, .95], .24, (0, 3.1, .72), 6, 28, belly=.2)
    return f.finish(tris=1100)


def Tether():
    """A knot of night, chained down so that it does not fall upwards."""
    f = Forge("Tether", {"P": "5A41A0", "S": "8F72E6", "A": "A7B0C4", "G": "B48CFF"}, ground=.88)
    f.limb("Base", (0, 0, 0))
    f.lathe("A", [(1.05, 0), (1.22, .5), (.95, .72), (.45, .82)], sides=8, shade=.85, angle=25)
    f.ring("A", .3, .13, (0, .95, 0), seg=6, sides=3)
    f.limb("Chain", (0, .8, 0), "sway,0,0,1,1.7,0.1")
    for k, y in enumerate((1.38, 1.82)):
        f.ring("A", .32, .13, (0, y, 0), (0, 90 - 90 * k, 0), seg=6, sides=3)
    f.limb("Knot", (0, 3.6, 0), "sway,1,0,1,1.1,0.12;bob,0,1,0,1.7,0.12")
    n, c = 22, .5
    knot = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        knot.append(((math.sin(t) + 2 * math.sin(2 * t)) * c, 3.55 + (math.cos(t) - 2 * math.cos(2 * t)) * c, .15 - math.sin(3 * t) * c * .9))
    f.tube("P", knot, .44, sides=6, smooth=1, angle=80)
    for x, y, r, lean, tip in ((-.75, 4.7, .36, -.5, 6.4), (.3, 4.7, .32, .1, 5.9), (.95, 4.4, .3, .5, 5.4)):  # it pulls towards the sky
        f.tube("P", [(x * .8, y - .6, .1), (x + lean * .3, y + .3, .1), (x + lean, (y + tip) / 2 + .2, .15), (x + lean * .4, tip, .1)], [r, r, r * .7, 0], sides=5, smooth=1)
    f.limb("Head", (0, 3.55, 0), "gaze;bob,0,1,0,1.7,0.12")
    f.eyeball(1.75, (0, 3.55, -.1), "A66BFF", "F1EAFF", size=.66)
    f.limb("Lid", (0, 3.55, 0), "gaze;bob,0,1,0,1.7,0.12;blink,0,-0.55,-0.1,0,0.5")
    f.lid("S", 1.84, (0, 3.6, -.1), (28, 0, -13), sides=10)
    with f.stage(2):
        f.limb("Extra", (0, 3.6, 0), "sway,0,0,1,1.2,0.08")
        with f.pair():
            f.ring("A", .38, .14, (1.75, 2.95, .1), (0, 40, -25), seg=6, sides=3)
            f.lathe("A", [(.5, 1.45), (.56, 1.95), (.2, 2.5)], (1.98, .1, .1), sides=6, shade=.85, angle=25)
    with f.stage(3):
        f.limb("Spines", (0, 3.6, 0), "spin,0.3,1,0,1.1;bob,0,1,0,1.7,0.12")
        for k in range(6):
            f.spike("G", polar(2.05, k * 60, 3.6 + math.sin(k * 2) * .3), polar(3.0, k * 60, 3.6 + math.sin(k * 2) * .5), .19, belly=.3)
    with f.stage(4):  # the great shackle has already snapped
        f.limb("Halo", (0, 3.6, 0), "spin,1,0.4,0,-0.7;bob,0,1,0,1.7,0.12")
        f.ring("A", 2.5, .22, (0, 3.6, 0), seg=12, sides=4, start=20, end=310)
        f.limb("Head", (0, 3.55, 0))
        f.eyeball(.72, (1.02, 4.35, -.55), "FF5C8A", "F1EAFF", (0, -12, 0), size=.7, seg=6, rings=4)
    return f.finish(tris=1100)


def BellPenitent():
    """It rang for something it regrets. The clapper is an eye."""
    f = Forge("BellPenitent", {"P": "654F8E", "S": "48396E", "A": "D49A3E", "G": "FFE08A"}, float=.03, ground=.86)
    f.limb("Body", (0, 1.8, 0))
    f.lathe("P", [(1.75, .3), (1.4, 1.0), (1.05, 2.1), (.7, 3.1)], sides=16, folds=4, fold=.12, torn=.4, squash=.92)
    f.clay("S", [[(-1.0, 2.75, .1), (1.0, 2.75, .1), .5, .5], ((0, 2.9, .35), (.95, .6, .7)), [(-.7, 2.6, -.45), (0, 2.2, -.8), .34, .24], [(.7, 2.6, -.45), (0, 2.2, -.8), .34, .24]], tris=100)
    f.tube("A", [(.02, 2.1, -.95), (.3, 1.5, -1.1), (.5, .5, -1.42)], [.12, .22, .3], sides=4, smooth=1, flat=.35)
    f.tube("A", [(-.02, 2.1, -.95), (-.3, 1.4, -1.1), (-.42, .85, -1.28)], [.12, .22, .28], sides=4, smooth=1, flat=.35)
    f.limb("Head", (0, 5.6, 0), "sway,0,0,1,1.8,0.12")
    bell = f.lathe("A", [(1.3, 3.1), (1.62, 3.0), (1.58, 3.24), (1.24, 3.65), (1.12, 4.4), (.96, 4.98), (.6, 5.3), (0, 5.4)], sides=13, angle=32)
    f.carve(bell, (1.5, 1.7, 1.6), (0, 3.75, -1.2), shape="ball")
    f.carve(bell, (1.24, .9, 1.6), (0, 3.1, -1.2))
    f.carve(bell, (.16, .75, 1.5), (.62, 4.55, -1.3), (0, 0, -35))  # the crack that silenced it
    f.carve(bell, (.14, .5, 1.5), (.72, 5.0, -1.2), (0, 0, 25))
    f.ring("A", 1.16, .11, (0, 4.42, 0), (90, 0, 0), seg=10, sides=3, shade=.74, start=-55, end=235)
    f.ring("A", .4, .17, (0, 5.7, 0), seg=7, sides=4, shade=.8)
    f.plate("E:1B1230", [(x * .74, y) for x, y in ((-1, 3), (1, 3), (1, 3.9), (.6, 4.45), (0, 4.6), (-.6, 4.45), (-1, 3.9))], .1, (0, 0, -.42), bevel=0)
    f.limb("Clapper", (0, 5, 0), "sway,0,0,1,1.8,-0.18")
    f.eyeball(1.22, (0, 3.68, -.62), "F0603A", "FFF3DC", size=.64)
    f.lid("S:6F58A6", 1.28, (0, 3.74, -.62), (20, 0, 8), sides=9)
    with f.pair("Arm", (1.05, 2.7, 0), "sway,1,0,0,1.8,0.05"):
        f.tube("P", [(1.0, 2.85, 0), (1.5, 2.1, -.45), (.85, 1.75, -1.2), (.4, 1.95, -1.42)], [.42, .5, .46, .4], sides=6, smooth=1)
        f.tube("P:E4D2F0", [(.42, 1.85, -1.38), (.17, 2.15, -1.58), (.12, 2.55, -1.6)], [.24, .27, .22], sides=5, smooth=1)
        for z in (-1.74, -1.5):
            f.tube("P:E4D2F0", [(.13, 2.4, z), (.13, 2.95, z + .02)], [.14, .05], sides=4, smooth=1)
    with f.stage(2):
        f.limb("Extra", (0, 2.6, 0), "sway,0,0,1,1.8,0.1")
        with f.pair():
            f.tube("S", [(1.35, 2.7, .3), (1.72, 2.0, .3)], .08, sides=4, smooth=1)
            f.lathe("A", [(.46, 1.1), (.26, 1.5), (0, 2.1)], (1.75, 0, .3), sides=7)
            f.ball("G", .28, (1.75, 1.08, .3), seg=5, rings=3)
    with f.stage(3):
        f.limb("Halo", (0, 4.2, 1.1), "spin,0,0,1,0.35")
        f.ring("A", 2.0, .15, (0, 4.05, 1.1), seg=12, sides=3, shade=.85)
        rays(f, "A", 8, 1.95, [.6, .85], .2, (0, 4.05, 1.1), belly=.2)
    with f.stage(4):  # it is the tower too
        with f.pair("Wing", (1.3, 2.6, .7)):
            f.box("S", (.8, 3.9, .8), (2.35, 2.4, .7), (0, 0, -4), bevel=.08, taper=.85)
            f.lathe("S:654F8E", [(.72, 0), (.58, .3), (0, 1.55)], (2.48, 4.3, .7), (0, 45, -4), sides=4, angle=20)
            f.plate("G", [(-.17, -.4), (.17, -.4), (.17, .2), (0, .5), (-.17, .2)], .1, (2.42, 3.5, .3), (0, 0, -4), bevel=0)
            f.box("S:D49A3E", (.95, .2, .95), (2.3, 2.5, .7), (0, 0, -4), bevel=0)
    return f.finish(tris=1400)


def BloodMoon():
    """Red, weightless, curled over a small moon as if it were an egg that must not hatch."""
    f = Forge("BloodMoon", {"P": "CC2A42", "S": "8A2440", "A": "FFB3A0", "G": "FF7A4A"}, float=.05, ground=.88)
    f.limb("Moon", (0, 2.2, 0), "spin,0.2,1,0,0.5")
    f.clay("S:8C7488", [((0, 2.2, 0), 1.12)], cut=[((.5, 2.75, -.95), .36), ((-.6, 2.05, -1.0), .3), ((.35, 1.6, -1.05), .22), ((.9, 2.2, .7), .4), ((-.7, 2.9, .6), .34)], tris=160, voxel=.06, soft=3)
    for p, d in (((.42, 2.62, -.78), .44), ((-.5, 2.07, -.82), .38), ((.75, 2.2, .58), .52), ((-.55, 2.7, .5), .42)):
        f.ball("G", d, p, seg=5, rings=3)
    f.limb("Body", (0, 2.2, 0), "sway,0,0,1,0.9,0.04")

    def ring(a, r=1.72, z=.35):
        return polar(r, a, 2.2, z)
    f.clay("P", [[ring(-60), ring(-25), .5, .62], [ring(-25), ring(10), .62, .72], [ring(10), ring(45, 1.8), .72, .78], [ring(45, 1.8), ring(75, 1.95, .25), .78, .6], [ring(75, 1.95, .25), (.1, 4.35, -.05), .6, .42]], tris=270)
    f.limb("Tail", ring(-60), "sway,0,0,1,1.1,0.08")
    f.tube("P", [ring(-50), ring(-75), ring(-100), ring(-125, 1.75, .25), ring(-150, 1.8, .1), ring(-175, 1.92, -.1), ring(-196, 2.5, -.3)], [.48, .44, .39, .33, .27, .2, 0], sides=6, smooth=1, angle=70)
    f.limb("Body", (0, 2.2, 0))
    for a, h in ((62, .75), (40, 1.05), (16, 1.1), (-9, .95), (-34, .7)):  # flames along the spine
        f.tube("S", [polar(2.2, a, 2.2, .4), polar(2.5 + h * .45, a - 3, 2.2, .42), polar(2.5 + h, a - 14, 2.2, .45)], [.36, .26, 0], sides=5, smooth=1)
    f.limb("Head", (0, 4.4, 0), "gaze;sway,0,0,1,0.7,0.06")
    f.clay("P", [((-.25, 4.55, -.2), (.76, .68, .7)), ((-.27, 4.26, -.78), (.44, .34, .42)), ((-.25, 4.92, -.4), (.66, .26, .5))], tris=180)
    for s in (-1, 1):
        f.plate("G:FFE58A", [(s * x, y) for x, y in ((.1, -.12), (.2, .08), (.6, .3), (.58, -.02), (.32, -.17))], .3, (-.26, 4.58, -.86), bevel=0)
        horn = [(-.25 + s * .4, 4.95, -.1), (-.25 + s * 1.0, 5.4, .05), (-.25 + s * 1.05, 6.05, -.05), (-.25 + s * .7, 6.7, -.15)]
        f.tube("S", horn if s > 0 else horn[:3], [.3, .28, .2, 0] if s > 0 else [.3, .28, .22], sides=6, smooth=1)  # one horn is broken
        f.spike("A", (-.27 + s * .22, 4.2, -1.0), (-.27 + s * .26, 3.8, -1.1), .12)
    f.limb("ArmR", (1.35, 3.3, 0), "sway,0,0,1,0.9,0.05")
    f.tube("P", [(1.35, 3.35, .1), (1.95, 2.7, -.75), (1.25, 2.0, -1.25)], [.38, .34, .26], sides=6, smooth=1, angle=70)
    f.paw("S", .9, (1.4, 2.12, -1.2), (0, 72, 12), curl=.35, thumb=0, sharp=0)
    f.limb("ArmL", (-.6, 4.0, 0), "sway,0,0,1,0.9,-0.05")
    f.tube("P", [(-.35, 4.15, .1), (-1.4, 4.0, -.3), (-1.5, 3.1, -.9)], [.36, .32, .24], sides=6, smooth=1, angle=70)
    f.paw("S", .9, (-1.5, 3.2, -.85), (-62, -40, 0), curl=.35, thumb=0, sharp=0)
    with f.stage(2):
        f.limb("Extra", (0, 1, 0), "bob,0,1,0,1.4,0.1")
        for k in range(5):
            x, y, z = polar(.95, k * 72 + 20, .85 - k % 2 * .3)
            f.spike("G", (x, y, z), (x, y - .7, z), .18, belly=.7)
    with f.stage(3):
        f.limb("Halo", (0, 4.4, .9), "sway,0,0,1,0.8,0.12")
        f.tube("G", [polar(1.8, a, 4.2, .9) for a in range(200, -21, -22)], [0, .1, .17, .23, .27, .28, .27, .23, .17, .1, 0], sides=5, smooth=1)
    with f.stage(4):
        f.limb("Shards", (0, 2.2, 0), "spin,0.35,1,0,0.9")
        for k in range(5):
            f.ball("S:8C7488", (.8, .55, .6), polar(3.0, k * 72 - 26, 2.2 + (k % 3 - 1) * .4), (k * 40, k * 70, 0), seg=5, rings=3, flat=True)
    return f.finish(tris=1400)


def Watcher():
    """Nobody has ever caught it blinking with all of them at once."""
    f = Forge("Watcher", {"P": "46338A", "S": "7D5CDC", "A": "FFB83D", "G": "5CE8E0"}, float=.1, ground=.88)
    mid = (0, 3.6, 0)
    f.limb("Head", mid, "gaze")
    f.clay("P", [((0, 3.6, .35), (1.5, 1.45, 1.35))], cut=[((0, 3.6, -1.0), (1.24, 1.16, 1.0))], tris=135)
    f.ball("E:F6F0FF", 2.5, (0, 3.6, -.1), seg=13, rings=7, name="Globe")
    f.dome("E:B86A12", .86, .32, (0, 3.6, -1.03), seg=13, name="Rim")
    f.dome("E:FFC44D", .7, .2, (0, 3.6, -1.21), seg=12, name="Iris")
    f.dome("E:0B0812", (.2, .52), .1, (0, 3.6, -1.37), seg=8, name="Pupil")
    f.limb("LidUp", mid, "gaze;bob,0,1,0,0.9,0.07;blink,0,-0.7,0,0,0.6")
    lid = f.ball("S", (2.95, 2.9, 2.95), (0, 3.62, -.1), seg=13, rings=7, angle=70)
    f.carve(lid, (4, 3, 4), (0, 2.66, -.6), (10, 0, 0))
    f.carve(lid, (4, 3, 4), (.7, 2.62, -.6), (0, 0, 14))
    for a, h in ((22, .9), (48, 1.15), (74, 1.35), (104, 1.35), (134, 1.15), (160, .6)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        f.tube("S", [(c * 1.25, 3.6 + s * 1.25, -.2), (c * (1.5 + h * .4), 3.6 + s * (1.5 + h * .4), -.35), (c * (1.4 + h) + .12, 3.65 + s * (1.4 + h), -.1)], [.3, .22, 0], sides=5, smooth=1)
    f.limb("LidDown", mid, "gaze;bob,0,1,0,0.9,-0.07")
    low = f.ball("S", (2.9, 2.84, 2.9), (0, 3.58, -.08), seg=13, rings=7, angle=70)
    f.carve(low, (4, 3, 4), (0, 4.35, -.6), (-10, 0, 0))
    f.limb("Tail", (0, 2.3, .3), "sway,0,1,0,1.3,0.1;sway,0,0,1,1.1,0.06")
    f.tube("P", [(0, 2.6, .5), (.3, 1.6, .7), (.1, 1.1, .5), (-.3, .8, .4), (.35, .1, .1)], [.44, .38, .3, .2, 0], sides=6, smooth=1, angle=60)
    f.tube("P", [(.7, 2.6, .5), (1.25, 1.8, .6), (1.0, 1.1, .3), (1.5, .6, .1)], [.34, .28, .19, 0], sides=6, smooth=1, angle=60)
    f.tube("P", [(-.7, 2.6, .5), (-1.1, 1.7, .7), (-1.6, 1.4, .3), (-1.35, .7, .1)], [.34, .28, .19, 0], sides=6, smooth=1, angle=60)
    for ring in (1, 2):
        f.limb("Orbit%d" % ring, mid, "spin,0.25,1,0.1,0.7" if ring == 1 else "spin,-0.5,1,0.3,-0.9")
        for k in range(2):
            a = k * 180 + (10 if ring == 1 else 60)
            x, y, z = polar(1.95 + ring * .4, a, 3.6 + (k * 2 - 1) * (1.0 if ring == 1 else .6))
            d = .95 if k else .75
            f.eyeball(d, (x, y, z), "5CE8E0" if ring == 1 else "FF5C8A", "F6F0FF", (0, -a - 90, 0), size=.7, seg=7, rings=4)
            p, out = Vector((x, y, z)), Vector(polar(1, a))
            f.tube("P", [p - out * d * .05, p - out * d * .5, p - out * d * .95 + Vector((0, -.3, 0))], [d * .55, d * .42, 0], sides=7, smooth=1)
    with f.stage(2):
        f.limb("Halo", mid, "spin,0,0,1,0.5")
        f.ring("G", 2.15, .1, (0, 3.6, .75), seg=16, sides=3)
        rays(f, "G", 4, 2.1, .7, .19, (0, 3.6, .75), belly=.3)
    with f.stage(3):
        with f.pair("Wing", (1.2, 3.9, .7)):
            for role, a, l, w in (("S", 52, 2.3, .85), ("S:5A41B0", 28, 2.7, .9), ("S", 4, 2.4, .85), ("S:5A41B0", -20, 1.8, .75)):
                c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
                f.feather(role, (1.0, 3.75, .75), (1.1 + c * l, 3.7 + s * l, 1.15), w, (0, .3, 0))
            f.dome("S:FFB83D", (.24, .32), .12, (2.35, 4.75, .72), (0, 0, -40), seg=6)
    with f.stage(4):  # the crown sees too
        f.limb("Crown", (0, 5.4, 0), "bob,0,1,0,1.4,0.12")
        f.ring("A", .82, .16, (0, 5.7, .1), (90, 0, 0), seg=10, sides=4)
        for k in range(5):
            x, y, z = polar(.82, k * 72 - 90, 5.65)
            f.spike("A", (x, y, z + .1), (x * 1.15, y + (1.3 if k == 0 else .9), z * 1.15 + .1), .24, belly=.25)
    return f.finish(tris=1900)


MODELS = {m.__name__: m for m in (Cinderhusk, Candlewight, Murmur, Keywarden, Tether, BellPenitent, BloodMoon, Watcher)}
