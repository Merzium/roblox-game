"""What floats around the player as they level up: the pieces of a broken halo find each other, rank after rank.
Origin = middle of the back, y 0 = its centre, the player looks to -Z. Everything stays outside a radius of 2 studs behind the
player, so neither the face nor the way ahead is ever covered."""
import math
from forge import Forge

STONE, PALE, GOLD, LIGHT = "8A80BE", "B4ABE0", "FFCF6B", "9BE8FF"
CENTRE = (0, .55, 1.15)


def polar(r, deg):
    a = math.radians(deg)
    return CENTRE[0] + math.cos(a) * r, CENTRE[1] + math.sin(a) * r


def new(name, seed=1):
    return Forge(name, {"P": STONE, "S": PALE, "A": GOLD, "G": LIGHT}, seed=seed, ground=.92)


def arc(f, a, b, r=2.55, fat=.3, gold=True, light=True):
    """A piece of the halo between two angles: stone, a gold collar where it did not break, a vein of light inside."""
    n = max(2, round((b - a) / 14))
    f.ring("P", r, fat, CENTRE, seg=n, sides=4, start=a, end=b, flat=.75)
    tip = polar(r, b)
    f.crystal("P:" + PALE, fat * .8, .5, (*tip, CENTRE[2]), (0, 0, b), sides=4, tip=.8)  # the broken end
    if gold:
        f.ring("P:" + GOLD, r, fat * 1.22, CENTRE, seg=1, sides=4, start=a + 5, end=a + 11, flat=.8)
    if light:
        f.ring("G", r - fat * .72, .07, CENTRE, seg=n, sides=3, start=a + 3, end=b - 3)


def feather(f, side, root, angle, long, wide, tone="G"):
    """A blade of light, swept back."""
    a = math.radians(angle)
    out = [(.15, -.08), (long * .5, -wide * .5), (long * .85, -wide * .3), (long, wide * .3), (long * .6, wide * .38), (.15, .08)]
    pts = [(side * (x * math.cos(a) - y * math.sin(a)), x * math.sin(a) + y * math.cos(a)) for x, y in out]
    f.plate(tone, pts, .12, (side * root[0], root[1], root[2]), (0, -side * 20, 0), bevel=0)


def wings(f, blades):
    for side, name in ((1, "WingR"), (-1, "WingL")):
        f.limb(name, (side * .9, -.1, 1.2), f"sway,0,0,{side},1.7,0.1;sway,0,1,0,1.7,{-.12 * side:g},0.8")
        for i, (angle, long, wide) in enumerate(blades):
            feather(f, side, (.95, -.1 - i * .12, 1.2 + i * .09), angle, long, wide, "G" if i % 2 == 0 else "G:FFD98C")


def Rank2():
    """Two pieces of something round, drifting."""
    f = new("Rank2")
    f.limb("ShardR", (*polar(2.55, 20), CENTRE[2]), "bob,0,1,0,1.3,0.14;sway,0,0,1,0.9,0.16")
    arc(f, 2, 38)
    f.limb("ShardL", (*polar(2.55, 200), CENTRE[2]), "bob,0,1,0,1.1,0.16,2;sway,0,0,1,0.8,0.18,1")
    arc(f, 184, 214, gold=False)
    return f.finish(tris=300)


def Rank3():
    """Four pieces, and a spark that goes from one to the next."""
    f = new("Rank3")
    f.limb("ShardR", (*polar(2.55, 30), CENTRE[2]), "bob,0,1,0,1.3,0.12;sway,0,0,1,0.9,0.1")
    arc(f, -28, 8)
    arc(f, 28, 66, gold=False)
    f.limb("ShardL", (*polar(2.55, 160), CENTRE[2]), "bob,0,1,0,1.1,0.13,2;sway,0,0,1,0.8,0.1,1")
    arc(f, 118, 152)
    arc(f, 174, 212, gold=False)
    f.limb("Spark", CENTRE, "spin,0,0,1,1.4")
    f.crystal("G", .2, .6, (*polar(3.05, 90), CENTRE[2]), (0, 0, 180), sides=4)
    f.crystal("G", .13, .42, (*polar(3.0, 270), CENTRE[2]), sides=4)
    return f.finish(tris=450)


def Rank4():
    """The upper half holds together; the rest is still looking for its place."""
    f = new("Rank4")
    f.limb("Halo", CENTRE, "sway,0,0,1,0.6,0.12;bob,0,1,0,1.1,0.06")
    arc(f, 12, 86)
    arc(f, 98, 166, gold=True)
    f.limb("Low", CENTRE, "sway,0,0,1,0.6,-0.2;bob,0,1,0,0.9,0.12,2")
    arc(f, 188, 226, gold=False)
    arc(f, 310, 344, gold=False)
    f.limb("Spark", CENTRE, "spin,0,0,1,0.9")
    for k in range(4):
        f.crystal("G", .2 if k % 2 else .28, .6 if k % 2 else .85, (*polar(3.0, k * 90 + 45), CENTRE[2]), (0, 0, k * 90 - 45), sides=4)
    return f.finish(tris=600)


def Rank5():
    """A halo with a single gap, its points turning round it."""
    f = new("Rank5")
    f.limb("Halo", CENTRE, "sway,0,0,1,0.5,0.14;bob,0,1,0,1,0.06")
    arc(f, -52, 58, fat=.32)
    arc(f, 64, 150, fat=.32)
    arc(f, 156, 228, fat=.32)
    f.limb("Lost", (*polar(2.7, 270), CENTRE[2]), "bob,0,1,0,1.2,0.16;sway,0,0,1,0.7,0.2")  # the piece that does not fit yet
    arc(f, 256, 282, r=2.75, fat=.28, gold=False)
    f.limb("Points", CENTRE, "spin,0,0,1,-0.35")
    for k in range(8):
        big = k % 2 == 0
        f.crystal("G" if big else "G:FFE3A0", .24 if big else .15, .72 if big else .45, (*polar(2.8, k * 45), CENTRE[2] + .05), (0, 0, k * 45 - 90), sides=4)
    return f.finish(tris=700)


def Rank6():
    """The halo opens and the first wings of light come out of it."""
    f = new("Rank6")
    f.limb("Halo", CENTRE, "sway,0,0,1,0.5,0.1;bob,0,1,0,1,0.06")
    arc(f, 22, 86, fat=.32)
    arc(f, 94, 152, fat=.32)
    x, y = polar(2.95, 90)
    f.crystal("P:" + GOLD, .3, .75, (x, y - .2, CENTRE[2]), sides=4)
    for a in (60, 120):
        f.crystal("P:" + GOLD, .2, .5, (*polar(2.8, a), CENTRE[2]), (0, 0, a - 90), sides=4)
    f.limb("Low", CENTRE, "sway,0,0,1,0.5,-0.16;bob,0,1,0,0.9,0.1,2")
    arc(f, 206, 238, gold=False)
    arc(f, 300, 330, gold=False)
    wings(f, ((30, 2.3, .6), (4, 2.5, .62), (-22, 2.1, .54)))
    return f.finish(tris=700)


def Rank7():
    """Whole again, but for the crack that made it theirs: a double halo, a crown of points and full wings of light."""
    f = new("Rank7")
    f.limb("Halo", CENTRE, "sway,0,0,1,0.4,0.08;bob,0,1,0,1,0.06")
    arc(f, -24, 78, r=2.45, fat=.34)
    arc(f, 86, 204, r=2.45, fat=.34)
    for k, a in enumerate((30, 60, 90, 120, 150)):
        long = (.55, .8, 1.15, .8, .55)[k]
        f.crystal("P:" + GOLD, .2 + long * .1, long, (*polar(2.55, a), CENTRE[2]), (0, 0, a - 90), sides=4)
    f.limb("Orbit", CENTRE, "spin,0,0,1,0.5")
    f.ring("G:FFE9B0", 3.0, .07, (CENTRE[0], CENTRE[1], CENTRE[2] + .3), seg=24, sides=3, start=14, end=346)
    for a in (90, 210, 330):
        x, y = polar(3.0, a)
        f.crystal("G:FFE9B0", .2, .6, (x, y, CENTRE[2] + .3), (0, 0, a - 90), sides=4)
    wings(f, ((52, 2.4, .56), (27, 2.6, .64), (2, 2.6, .64), (-23, 2.3, .56), (-48, 1.8, .46)))
    return f.finish(tris=600)


MODELS = {m.__name__: m for m in (Rank2, Rank3, Rank4, Rank5, Rank6, Rank7)}
