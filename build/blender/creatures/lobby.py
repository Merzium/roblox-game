"""Entities of the Threshold."""
import math
from forge import Forge, aim


def Candlewight():
    """A candle that kept burning after its house was gone: hollow face, wax arms, a flame for a crown."""
    f = Forge("Candlewight", {"P": "EADFC8", "S": "C9B08C", "A": "7A4B8C", "G": "FFB545"}, float=.04)
    f.limb("Body", (0, 0, 0), "sway,0,0,1,1.1,0.05")
    f.lathe("S", [(1.25, 0), (1.4, .16), (1.2, .34), (.86, .42)], sides=14, folds=7, fold=.08)
    f.lathe("P", [(.92, .3), (.84, .9), (.78, 1.7), (.8, 2.4), (.74, 2.9), (.5, 3.12), (0, 3.02)], sides=14, folds=4, fold=.06)
    f.clay("P", [[(-.62, 2.9, -.3), (-.72, 1.7, -.34), .2, .13], [(.5, 2.9, -.5), (.56, 2.2, -.58), .17, .12], [(.2, 2.95, .6), (.25, 1.3, .66), .2, .14], [(-.3, 2.9, .55), (-.34, 2.1, .62), .16, .12]], tris=170, shade=1.05)
    f.limb("Face", (0, 2.1, -.7), "blink,0,0,0.12,0,0.1")
    for s in (-1, 1):
        f.ball("E:2A1720", (.34, .52, .2), (s * .3, 2.2, -.76), (0, -s * 18, s * 10), seg=8, rings=6)
        f.ball("G", (.13, .2, .12), (s * .29, 2.14, -.85), seg=6, rings=5)
    f.plate("E:2A1720", [(-.26, .06), (-.1, -.02), (.1, -.02), (.26, .06), (.12, -.2), (0, -.26), (-.12, -.2)], .16, (0, 1.72, -.8), bevel=0)
    with f.pair("Arm", (.72, 2.1, 0), "sway,1,0,0.7,1.5,0.12"):
        f.tube("P", [(.66, 2.1, 0), (1.2, 1.8, -.16), (1.36, 1.2, -.5)], [.2, .15, .1], sides=7)
        for k in (-1, 0, 1):
            f.tube("P", [(1.36, 1.22, -.5), (1.42 + k * .13, 1.0, -.72), (1.4 + k * .17, .78, -.84)], [.07, .055, 0], sides=5, smooth=2)
    f.limb("Head", (0, 3.05, 0), "sway,0,0,1,2.3,0.12;beat,0,1,0,3.1,0.05")
    f.tube("E:2A1720", [(0, 2.95, 0), (.04, 3.25, 0), (-.02, 3.5, 0)], [.07, .06, .04], sides=5, smooth=1)
    f.lathe("G", [(0, 3.28), (.3, 3.55), (.36, 3.85), (.2, 4.35), (.06, 4.75), (0, 5.05)], sides=8, smooth=2)
    f.lathe("G:FFF2B0", [(0, 3.36), (.4, 3.7), (.2, 4.1), (0, 4.45)], (0, 0, -.13), sides=6, smooth=1)
    with f.stage(2):
        f.limb("Crown", (0, 2.95, 0), "spin,0,1,0,0.4")
        f.ring("A", .98, .07, (0, 3, 0), (90, 0, 0), seg=16, sides=5)
        for k in range(5):
            a = k * math.tau / 5
            f.cyl("P", .11, .42, (math.cos(a) * .98, 3, math.sin(a) * .98), sides=6)
            f.lathe("G", [(0, 3.44), (.09, 3.55), (0, 3.82)], (math.cos(a) * .98, 0, math.sin(a) * .98), sides=5)
    with f.stage(3):
        f.limb("Cloak", (0, 2.6, .3), "sway,1,0,0,1.2,0.06")
        f.lathe("A", [(1.5, .5), (1.24, 1.4), (1.02, 2.3), (.86, 2.75)], (0, 0, .16), sides=16, folds=6, fold=.14, torn=.5)
    with f.stage(4):
        f.limb("Halo", (0, 4, .7), "spin,0,0,1,0.3")
        f.ring("G", 1.5, .06, (0, 4, .75), seg=24, sides=4, start=-60, end=240)
        for k in range(7):
            a = math.radians(-50 + k * 46.6)
            f.crystal("A", .11, .7, (math.cos(a) * 1.6, 4 + math.sin(a) * 1.6, .75), (0, 0, math.degrees(a) - 90), sides=4)
    return f.finish(tris=1100)


MODELS = {"Candlewight": Candlewight}
