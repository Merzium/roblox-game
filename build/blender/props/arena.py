"""The arena: where the eclipse sits down."""
import math
from forge import Forge
from carving import block, hull, placed, rune

INK, VIOLET, PLUM, GOLD, MAGENTA = "3C3064", "5A4892", "7C66B8", "FFD978", "FF5C92"


def EclipseThrone():
    f = Forge("EclipseThrone", {"P": INK, "S": VIOLET, "A": GOLD, "G": MAGENTA}, seed=5)
    gold = f"P:{GOLD}"
    f.limb("Body", (0, 0, 0))
    block(f, "P", (13, 1, 11), chips=2, bevel=.2, level=True, wobble=.01)
    block(f, f"P:{VIOLET}", (10, 1, 8.6), (0, 1, .8), chips=1, bevel=.2, level=True, wobble=.01)
    block(f, "P", (6, 2.4, 4.4), (0, 2, 1.2), chips=0, bevel=.2, taper=.96, level=True)
    block(f, "P:8C2F66", (4.6, .5, 3.8), (0, 4.4, .9), chips=0, bevel=.2, level=True)
    hull(f, f"P:{VIOLET}", [(x * w, y, z + (y - 4) * .1) for y, w in ((2, 3.2), (9, 3.0), (12, 1.7), (13.4, .5)) for x in (-1, 1) for z in (2.6, 4.0)], bevel=.2)
    with f.pair():
        block(f, f"P:{PLUM}", (1.5, 4, 4.2), (3.6, 2, .8), chips=1, bevel=.18)
        hull(f, gold, [(3.6 + x, 6 + y, z) for x in (-.95, .95) for z, y in ((-1.8, 0), (-1.5, .9), (2.8, 0), (2.8, .9))], bevel=.14)
        f.tube(f"P:{PLUM}", [(3.0, 8.4, 3.4), (5.4, 10.2, 3.4), (6.6, 13.2, 3.0), (5.6, 16.6, 2.4)], [1.0, .9, .62, 0], sides=6, smooth=2, angle=30)
        rune(f, "G", "flame", .8, (3.6, 4.1, -1.36), width=.24, thick=.2)
    rune(f, "G", "eye", 1.5, (0, 8.6, 2.98), (6, 0, 0), width=.2, thick=.2)
    f.limb("Corona", (0, 13.2, 4.6), "spin,0,0,1,0.18")
    f.ring("G", 4.1, .24, (0, 13.2, 4.6), seg=24, sides=4)
    f.limb("Rays", (0, 13.2, 4.6), "spin,0,0,1,0.18")
    f.cyl("P:1E1638", 3.9, .8, (0, 13.2, 5.0), (-90, 0, 0), sides=20, bevel=0)
    for turn in (0, 180):  # craters of the dark moon
        for x, y, r in ((-1.6, 1.5, .8), (1.5, 1.9, .5), (2.0, -.6, .7), (-2.2, -1.2, .6), (.2, -2.4, .5)):
            with placed(f, (0, 13.2, 4.6), (0, turn, 0)):
                f.plate("P:3A2C66", [(x + math.cos(i * math.tau / 7) * r, y + math.sin(i * math.tau / 7) * r) for i in range(7)], .06, (0, 0, -.42), bevel=0)
    for i in range(10):
        with placed(f, (0, 13.2, 4.6), (0, 0, i * 36)):
            l = 1.0 if i == 3 else (2.0 if i % 2 else 1.3)
            f.plate(gold, [(-.6, 4.3), (.6, 4.3), (.1, 4.3 + l), (-.1, 4.3 + l)], .5, bevel=0)
    return f.finish(tris=1700, solid=[((12.4, 1, 10.4), (0, .5, 0)), ((9.6, 1, 8.2), (0, 1.5, .8)), ((6, 2.9, 4.2), (0, 3.4, 1.2)), ((1.8, 5, 4.4), (3.6, 4.4, .8)), ((1.8, 5, 4.4), (-3.6, 4.4, .8)), ((6, 11, 1.6), (0, 7.5, 3.6))])


MODELS = {"EclipseThrone": EclipseThrone}
