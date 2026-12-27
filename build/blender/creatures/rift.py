"""Entities that belong to no island: event guests, forgotten gods and the last things there are."""
import math, random
import bmesh
from mathutils import Matrix, Vector
from forge import Forge, aim, frame

TAU = math.tau


def polar(r, deg, at=(0, 0)):
    a = math.radians(deg)
    return at[0] + math.cos(a) * r, at[1] + math.sin(a) * r


def bend(shapes, fn):
    """Moves every vertex of finished shapes: fn(Vector) -> (x, y, z)."""
    for s in shapes if isinstance(shapes, list) else [shapes]:
        for v in s["ob"].data.vertices:
            v.co = fn(v.co.copy())
    return shapes


def hand(f, role, pos, rot=(0, 0, 0), s=1, curl=.2, tris=130, spread=1, side=1, **o):
    """Chunky right hand, three fingers and a thumb: fingers to -Z, palm down, thumb towards the body (-X).
    side=-1 makes a left one without `pair`."""
    blobs = [((0, 0, 0), (.42 * s, .22 * s, .42 * s))]
    for i in (-1, 0, 1):
        a, b = (i * .27 * s, 0, -.3 * s), (i * .36 * spread * s, .06 * s, -.72 * s)
        blobs += [[a, b, .17 * s, .155 * s], [b, (i * .4 * spread * s, (-.02 - curl) * s, (-1.12 + curl * .5) * s), .15 * s, .1 * s]]
    blobs.append([(-.3 * s * side, 0, .02 * s), (-.66 * s * side, -.06 * s, -.36 * s), .16 * s, .12 * s])
    return f.clay(role, blobs, tris=tris, soft=3, pos=pos, rot=rot, **o)


def chunk(f, role, size, pos=(0, 0, 0), rot=(0, 0, 0), seed=0, n=9, **o):
    """A chipped stone with no bevel: a third of the triangles of f.rock."""
    rng, bm = random.Random(seed), bmesh.new()
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a, q, k = i * 2.39996 + rng.uniform(-.35, .35), math.sqrt(1 - y * y), rng.uniform(.88, 1.1) * .56
        bm.verts.new((math.cos(a) * q * k, y * k, math.sin(a) * q * k))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.scale(bm, vec=size if hasattr(size, "__len__") else (size,) * 3, verts=bm.verts)
    bm.transform(frame(pos, rot))
    return f._add(role, bm, angle=20, **o)


def eye(f, d, pos, iris, white="F6EFE2", slit=.2, tall=.5, seg=9):
    """Like f.eye with half of its triangles: looks to the front."""
    x, y, z = pos
    f.ball("E:" + white, d, pos, seg=seg, rings=6, name="Globe")
    f.ball("E:" + iris, (d * .68, d * .68, d * .3), (x, y, z - d * .4), seg=seg, rings=4, name="Iris")
    f.ball("E:0B0812", (d * slit, d * tall, d * .16), (x, y, z - d * .53), seg=6, rings=4, name="Pupil")


def feather(f, role, root, angle, long, wide, s=1, sweep=18, thick=.16, tip=.35, **o):
    """One big feather from a shoulder: `angle` over the horizon, swept back in degrees. s = side."""
    a = math.radians(angle)
    pts = [(s * (x * math.cos(a) - y * math.sin(a)), x * math.sin(a) + y * math.cos(a)) for x, y in leaf(long, wide, tip)]
    return f.plate(role, pts, thick, (s * root[0], root[1], root[2]), (0, -s * sweep, 0), bevel=0, dome=thick * .7, **o)


def flame(f, role, base, tip, r, sway=.3, sides=6, smooth=3, **o):
    """A lick of fire from base to tip, fat near the root."""
    a, b = Vector(base), Vector(tip)
    side = (b - a).cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > .01 else Vector((1, 0, 0))
    w = side * sway * (b - a).length
    return f.tube(role, [a, a.lerp(b, .3) - w * .5, a.lerp(b, .68) + w * .5, b], [r * .45, r, r * .55, 0], sides=sides, smooth=smooth, **o)


def leaf(long, wide, tip=.0, belly=.55):
    """Outline of a feather that grows from (0, 0) along +X, rounded end leaning to `tip` (share of its width)."""
    w = wide / 2
    return [(0, -w * .45), (long * .3, -w * .85), (long * belly, -w), (long * .86, -w * .7 + w * tip), (long, w * tip), (long * .9, w * .62 + w * tip * .5), (long * .55, w), (0, w * .5)]


def inside(blobs, p):
    for b in blobs:
        if isinstance(b, list):
            a, c = Vector(b[0]), Vector(b[1])
            t = max(0, min(1, (p - a).dot(c - a) / max((c - a).length_squared, 1e-6)))
            if (a.lerp(c, t) - p).length < b[2] + (b[3] - b[2]) * t:
                return True
        else:
            r = b[1] if hasattr(b[1], "__len__") else (b[1],) * 3
            if sum(((p[i] - b[0][i]) / r[i]) ** 2 for i in range(3)) < 1:
                return True
    return False


def Unmade():
    """Something is erasing it, cube by cube, from its left hand inwards, and it has not noticed yet."""
    f = Forge("Unmade", {"P": "6152B8", "S": "9788EA", "A": "FF6FB5", "G": "7CF5FF"}, float=.05, seed=4)
    torso = [((0, 2.55, .05), (1.12, 1.15, .92)), ((0, 1.75, .05), (.9, .75, .8))]
    head = [((0, 4.55, 0), (1.42, 1.2, 1.15)), ((0, 4.2, -.2), (1.3, .85, 1.05))]
    def ear(s):
        return [[(s * .75, 5.3, .1), (s * 1.15, 6.5, .2), .42, .5], [(s * 1.15, 6.5, .2), (s * 1.95, 7.05, .15), .48, .22]]
    def arm(s):
        return [[(s * .95, 3.0, 0), (s * 1.85, 2.3, -.25), .38, .36], [(s * 1.85, 2.3, -.25), (s * 2.0, 1.15, -.55), .36, .44]]
    edge = lambda y: .4 if y < 2.2 else .75 if y < 3.35 else 1.1 if y < 4.15 else .8 if y < 4.95 else .25  # where the erasing got to
    cuts = [((2, 2.2, 4), (1.4, 1.1, 0)), ((2, 1.15, 4), (1.75, 2.775, 0)), ((2, .8, 4), (2.1, 3.75, 0)), ((2, .8, 4), (1.8, 4.55, 0)), ((3, 3, 4), (1.75, 6.45, 0))]
    f.limb("Body", (0, 2.6, 0))
    body = f.clay("P", torso, tris=130)
    f.limb("Head", (0, 3.6, 0), "gaze;sway,0,0,1,0.9,0.1")
    skull = f.clay("P", head + ear(-1), tris=260)
    for size, at in cuts:
        for shape in (body, skull):
            f.carve(shape, size, at)
    # light where it has just been cut
    f.box("G", (.12, .56, .9), (.78, 4.55, .05), bevel=0)
    f.box("G", (.5, .12, 1.0), (.5, 4.93, .15), bevel=0)
    f.clay("S", [[(-.86, 5.62, -.24), (-1.13, 6.3, -.18), .16, .22], [(-1.13, 6.3, -.18), (-1.6, 6.72, -.1), .22, .1]], tris=40)
    f.ball("E:130B2A", (.8, .98, .4), (-.6, 4.42, -.96), (0, 18, 0), seg=9, rings=5)
    f.ball("G", (.44, .6, .2), (-.58, 4.42, -1.15), (0, 18, 0), seg=7, rings=4)
    f.box("E:130B2A", (.78, .78, .2), (.36, 4.42, -1.08), bevel=0)  # the other eye is already squares
    for x, y, s in ((.2, 4.56, .28), (.48, 4.54, .2), (.22, 4.24, .2), (.5, 4.26, .26)):
        f.box("G", (s, s, .12), (x, y, -1.2), bevel=0)
    f.ball("E:130B2A", (.3, .24, .2), (-.12, 3.78, -1.14), seg=6, rings=4)
    f.limb("Body", (0, 2.6, 0))
    f.box("G", (.12, .7, .8), (.77, 2.78, .05), bevel=0)
    f.box("G", (.12, .5, .6), (.42, 1.85, .05), bevel=0)
    f.limb("ArmL", (-.95, 3.1, 0), "sway,1,0,-0.7,1.5,0.09")
    f.clay("P", arm(-1) + [[(-2.0 + i * .28, .95, -.6), (-2.0 + i * .4, .42, -.82), .19, .15] for i in (-1, 0, 1)], tris=140, soft=3)
    # what the other half was, in cubes; the further out, the further gone
    rng, g = random.Random(11), .44
    whole = torso + head + ear(1) + arm(1)
    for i in range(0, 7):
        for j in range(0, 17):
            for k in range(-2, 2):
                p = Vector((.5 + i * g, .6 + j * g, (k + .5) * g))
                gone = max(0, (p.x - .9) / 1.6)
                if p.x < edge(p.y) + .16 or not inside(whole, p) or rng.random() < .2 + gone * .12:
                    continue
                near = 3.6 < p.y < 5.8 and gone < .35
                f.limb(*(("Head", (0, 3.6, 0)) if near else ("Dust", (.6, 3, 0), "bob,0.6,0.5,0,0.9,0.16;glitch,0,1,0,1.1,0.2")))
                s = g * (.95 - gone * .3)
                at = p + Vector((.08 + gone * (.25 + rng.random() * .3), gone * rng.uniform(-.1, .35), gone * rng.uniform(-.2, .2)))
                role = "S" if near else rng.choice("SSSP" if gone < .5 else "SSAG")
                turn = gone * 28
                f.box(role, (s, s, s), at, [rng.uniform(-turn, turn) for _ in range(3)], bevel=0, shade=rng.uniform(.8, 1.05))
    f.limb("Tail", (0, 1.4, 0), "bob,0,1,0,1.3,0.14")
    for x, y, z, s, r in ((-.45, .92, 0, .46, 8), (.05, .7, .15, .42, 25), (-.2, .3, -.1, .3, 50), (.2, .12, .1, .2, 20)):
        f.box("S", (s, s, s), (x, y, z), (0, r, r * .4), bevel=0)
    with f.stage(2):
        f.limb("Halo", (0, 6, 0), "spin,0,1,0,0.8")
        for k in range(5):
            x, z = polar(2.05, k * 72)
            s = .42 if k % 2 else .26
            f.box("A", (s, s, s), (x, 5.75, z), (20 * k, 30 * k, 0), bevel=0)
    with f.stage(3), f.look(alpha=.5, neon=True):  # the lines that are reading it to know what to erase next
        f.limb("Copy", (0, 3.6, 0), "glitch,1,0,0,1.7,0.5;bob,0,1,0,0.8,0.3")
        for role, y, w in (("G", 5.35, 3.6), ("A", 3.3, 3.2), ("G", 1.5, 3.6)):
            f.ring(role, w * .68, .13, (0, y, 0), (90, 0, 45), seg=4, sides=4, flat=.6)
    with f.stage(4):
        f.limb("Frame", (0, 3.9, 0), "tick,0,0,1,0.7,1.5708")
        for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1)):  # the cursor that selected it
            x, y = sx * 3.2, 3.9 + sy * 3.2
            f.plate("G", [(0, 0), (-1.2 * sx, 0), (-1.2 * sx, -.26 * sy), (-.26 * sx, -.26 * sy), (-.26 * sx, -1.2 * sy), (0, -1.2 * sy)], .26, (x, y, .1), bevel=0)
    return f.finish(tris=1270)


def CometHeart():
    """It crossed nine skies to arrive here and still beats: a warm heart in a shell of burnt sky-stone."""
    f = Forge("CometHeart", {"P": "6472B8", "S": "95A4EA", "A": "FF8A4C", "G": "7DE3FF"}, float=.12, seed=3)
    f.limb("Core", (0, 2.9, -.4), "beat,0,0,0,3,0.14")
    f.clay("A", [((.62, 3.4, -.45), (.92, .88, .72)), ((-.62, 3.4, -.45), (.92, .88, .72)), [(0, 3.0, -.45), (0, 1.75, -.4), 1.0, .28]], tris=240, shade=1.05)
    f.limb("Head", (0, 2.9, -.6), "gaze")
    for s in (-1, 1):
        f.ball("E:2A1024", (.68, .92, .34), (s * .54, 3.12, -1.12), (0, -s * 14, s * 8), seg=10, rings=6)
        f.ball("G:E8FBFF", (.28, .38, .16), (s * .5, 3.2, -1.29), (0, 0, s * 8), seg=7, rings=4)
    f.tube("E:2A1024", [(-.2, 2.52, -1.32), (0, 2.42, -1.36), (.2, 2.52, -1.32)], [.05, .08, .05], sides=5, smooth=2)
    f.limb("Shell", (0, 2.9, 0), "sway,0,0,1,0.8,0.08")
    outline = [(.98, 4.65, 1.6), (1.95, 3.75, 1.75), (1.6, 2.35, 1.6), (.45, 1.2, 1.5), (-.9, 1.55, 1.35), (-1.8, 2.7, 1.6), (-1.95, 3.95, 1.5), (-1.0, 4.7, 1.45)]
    for i, (x, y, s) in enumerate(outline):
        chunk(f, "P" if i % 3 else "S", (s, s * .95, s * 1.5), (x, y, .2 + (i % 2) * .15), (i * 40, 15, i * 36), seed=i, n=12)
    f.ball("G", (3.7, 3.5, .8), (0, 3.15, .25), seg=9, rings=5)  # its light leaks between the stones
    chunk(f, "P", (3.0, 3.0, 1.5), (0, 3.1, .95), (0, 0, 20), seed=77, n=16)
    f.limb("Tail", (0, 3.4, 1), "sway,0,1,0,2.6,0.1;beat,0,0,0,5,0.05")
    for (bx, by), tip, r, tone in (((0, 4.0), (1.7, 7.7, 3.4), .95, "G"), ((.8, 3.6), (3.3, 6.0, 3.3), .6, "G:52B4FF"), ((-.7, 4.0), (-.1, 6.7, 3.1), .55, "G:52B4FF"), ((.9, 2.6), (3.0, 4.0, 3.2), .45, "G"), ((-.9, 3.2), (-1.3, 5.6, 2.7), .42, "G")):
        flame(f, tone, (bx, by, 1.1), tip, r, sway=.14, sides=5)
    with f.stage(2):
        with f.pair("Arm", (1.9, 2.6, 0), "sway,1,0,0.7,1.5,0.12"):
            hand(f, "S", (2.75, 1.75, -.9), (-25, 12, 0), 1.05, tris=120)
            chunk(f, "P", (.85, .8, .85), (2.75, 2.2, -.35), seed=5, n=10)
    with f.stage(3):
        f.limb("Orbit", (0, 2.9, 0), "spin,0.3,1,0,1.1")
        f.ring("G", 3.05, .07, (0, 2.9, 0), (74, 0, 0), seg=22, sides=4, start=20, end=330)
        chunk(f, "S", .8, (3.05, 2.95, .1), seed=9, n=12)
    with f.stage(4):
        f.limb("Crown", (0, 4.6, 0), "bob,0,1,0,3,0.1")
        for k, h in enumerate((1.0, 1.35, 1.8, 1.35, 1.0)):
            a = 130 - k * 20
            x, y = polar(2.0, a, (0, 3.1))
            tx, ty = polar(2.0 + h, a + (k - 2) * -3, (0, 3.1))
            flame(f, "G:FFD27A", (x, y, -.1), (tx, ty, -.15), .27, sway=.1, sides=4, smooth=2)
    return f.finish(tris=1900)


def TitanHand():
    """The hand is still looking for its Titan. Do not point at it."""
    f = Forge("TitanHand", {"P": "8D97B0", "S": "626D94", "A": "D98C3A", "G": "FF5B4C"}, seed=6)
    f.limb("Body", (0, 1, 0))
    f.lathe("S", [(1.05, 0), (.95, .9)], sides=10)
    f.lathe("A", [(1.35, .75), (1.5, .9), (1.4, 1.5), (1.1, 1.65)], sides=12, squash=.85)
    f.clay("P", [((0, 2.95, .12), (1.62, 1.35, .72)), ((-.35, 2.3, .05), (1.25, .8, .72)), ((.85, 2.35, .0), (.85, .85, .8)), *[((-1.2 + i * .78, 3.95 - abs(i - 1.4) * .12, .1), (.5, .45, .55)) for i in range(4)]],
           cut=[((0, 2.85, -1.05), (1.0, .92, .75))], tris=290)
    for k in range(7):  # stones it lifted on its way out of the ground
        x, z = polar(1.75 + (k % 3) * .22, k * 51 + 10)
        chunk(f, "S", (1.05, .7 + (k % 2) * .5, .8), (x, .22, z), (0, k * 50, (k % 3 - 1) * 14), seed=k, n=9, shade=.9)
    f.limb("Head", (0, 2.85, -.3), "gaze")
    eye(f, 1.55, (0, 2.85, -.5), "FF5B4C", "F4E9D2")
    f.limb("Body", (0, 1, 0))
    f.ring("A", .98, .17, (0, 2.85, -.66), seg=16, sides=4)
    f.limb("Lid", (0, 2.85, -.4), "blink,0,-0.55,0")
    f.lathe("P", [(.86, 0), (.8, .3), (.5, .6), (0, .72)], (0, 3.02, -.48), (14, 0, 0), sides=12, shade=.85)
    long = (1.0, 1.25, .95, .95)
    for i in range(4):  # four fingers, one lost its end
        x = -1.2 + i * .78
        f.limb(f"Finger{i}", (x, 4.05, .1), f"sway,1,0,0,1.4,0.14,{i * .7:g}")
        lean, at = (i - 1.5) * -7, Vector((x, 4.05 - abs(i - 1.4) * .1, .1))
        for j, (curl, h) in enumerate(((-8, 1.15), (-26, .95), (-58, .85))):
            h *= long[i]
            m = frame(at, (curl, 0, lean))
            r = (.4, .36, .31)[j]
            if i == 3 and j == 1:
                f.crystal("G", .2, .42, at, (curl, 0, lean), sides=5)
                break
            f.lathe("P:3D4460", [(r * .75, 0), (r * .8, .3)], at, (curl, 0, lean), sides=5)
            shape = [(r * .85, .14), (r * 1.1, .28), (r * 1.02, h * .84), (r * .75, h)] if j < 2 else [(r * .9, .12), (r * 1.1, .28), (r * .8, h * .65), (0, h * 1.08)]
            f.lathe("P:D98C3A" if j == 2 else "P", shape, at, (curl, 0, lean), sides=6)
            at = m @ Vector((0, h - .04, 0))
    f.limb("Thumb", (1.35, 2.3, 0), "sway,0,0,1,1.4,0.12,2")
    at = Vector((1.35, 2.2, -.05))
    for j, (turn, h) in enumerate((((-12, 0, -58), 1.2), ((-28, 0, -22), 1.0), ((-50, 0, 6), .85))):
        r = (.5, .43, .36)[j]
        f.lathe("P:3D4460", [(r * .75, 0), (r * .8, .3)], at, turn, sides=6)
        f.lathe("P:D98C3A" if j == 2 else "P", [(r * .85, .14), (r * 1.1, .28), (r, h * .84), (r * .7, h)] if j < 2 else [(r * .9, .12), (r * 1.1, .28), (r * .8, h * .65), (0, h * 1.08)], at, turn, sides=6)
        at = frame(at, turn) @ Vector((0, h - .04, 0))
    with f.stage(2):
        f.limb("Body", (0, 1, 0))
        f.ring("A", 1.62, .2, (0, 1.15, 0), (90, 0, 0), seg=14, sides=4)
        for k, p in enumerate(((1.75, .95, -.55), (2.1, .6, -.85), (2.3, .24, -1.3))):  # the chain that did not hold it
            f.ring("A", .3, .11, p, (20 + k * 25, 50 + k * 75, 0), seg=7, sides=4)
        for pts in ([(-1.35, 3.3, -.42), (-1.2, 2.7, -.62), (-1.35, 2.2, -.55), (-1.05, 1.7, -.72)], [(1.45, 3.4, -.42), (1.22, 3.0, -.62), (1.38, 2.6, -.72)]):
            f.tube("G", pts, [.02, .09, .08, 0] if len(pts) == 4 else [.02, .09, 0], sides=5, smooth=1)
    with f.stage(3):
        f.limb("Halo", (0, 1.4, 0), "tick,0,1,0,1.5,0.5236")
        f.ring("S", 2.75, .2, (0, .85, 0), (90, 0, 0), seg=20, sides=4, flat=1.1)
        for k in range(12):
            x, z = polar(3.02, k * 30)
            if k % 3:
                f.box("S", (.5, .42, .42), (x, .85, z), (0, -k * 30, 0), bevel=0)
            else:
                f.crystal("G", .2, .75, (x, .85, z), (0, -k * 30, -90), sides=4)
    with f.stage(4):  # five rings for five kingdoms
        f.limb("Crown", (0, 7.4, 0), "bob,0,1,0,1.2,0.14")
        for k in range(5):
            a = 150 - k * 30
            x, y = polar(2.9, a, (0, 4.55))
            f.ring("A", .42, .13, (x, y, -.3), (0, 0, a), seg=9, sides=3)
            tx, ty = polar(3.4, a, (0, 4.55))
            f.crystal("G", .2, .52, (tx, ty, -.3), (0, 0, a - 90), sides=4)
    return f.finish(tris=1720)


def ForgottenGod():
    """Nobody prays to it any more. It is not angry; it is patient. Its light holds the broken pieces together."""
    f = Forge("ForgottenGod", {"P": "949DB8", "S": "5C6286", "A": "3BBE9A", "G": "9FFFD9"}, seed=8)
    skull = [((0, 4.75, .25), (1.65, 1.7, 1.5)), ((0, 3.55, .0), (1.2, 1.0, 1.15)), ((0, 2.95, -.45), (.6, .42, .55)),
             [(-1.25, 5.12, -.75), (-.2, 5.22, -1.32), .26, .24], [(1.25, 5.12, -.75), (.2, 5.22, -1.32), .26, .24],
             [(0, 5.15, -1.25), (0, 4.2, -1.62), .2, .34], [(-.42, 3.52, -1.12), (.42, 3.52, -1.12), .17, .17], [(-.3, 3.28, -1.1), (.3, 3.28, -1.1), .16, .16],
             ((.85, 4.1, -.75), (.5, .42, .45)), ((-.85, 4.1, -.75), (.5, .42, .45)),
             [(1.55, 5.0, .2), (1.7, 4.2, .1), .36, .34], [(-1.55, 5.0, .2), (-1.7, 4.2, .1), .36, .34]]
    eyes = [((s * .72, 4.68, -1.3), (.5, .3, .42), (0, 0, s * 8)) for s in (-1, 1)]
    def slab(low, high, lift, turn, chop=()):
        s = f.clay("P", skull, cut=eyes, tris=560, soft=4, voxel=.1)
        f.carve(s, (8, 6, 8), (0, low - 3, 0), (4, 0, 3))
        f.carve(s, (8, 6, 8), (0, high + 3, 0), (-5, 0, -4))
        for size, at, rot in chop:
            f.carve(s, size, at, rot)
        m = frame((0, lift, 0), turn)
        return bend(s, lambda v: m @ v)
    f.limb("Body", (0, 1, 0))
    f.box("S", (4.6, .7, 3.2), (0, .35, .2), bevel=.14, taper=.94)
    f.box("P", (3.7, .7, 2.6), (0, 1.0, .2), (0, 4, 0), bevel=.14, taper=.9)
    f.lathe("P", [(1.0, 1.3), (.82, 1.6), (.9, 2.05), (0, 2.1)], (0, 0, .15), sides=10, shade=.9)
    f.clay("A", [((-1.6, 1.32, -.5), (.75, .16, .6)), ((-1.75, .85, -1.0), (.3, .5, .2)), ((1.4, .74, 1.0), (.8, .14, .6)), ((1.9, .68, -1.0), (.45, .13, .4))], tris=130)
    f.limb("Jaw", (0, 3, 0), "bob,0,1,0,0.6,0.06")
    slab(0, 3.86, -.22, (0, 3, 0))
    f.limb("Head", (0, 4.4, 0), "sway,0,1,0,0.35,0.1;bob,0,1,0,0.6,0.09,0.8")
    slab(3.86, 5.42, 0, (0, 0, 0), [((1.2, 1.6, 4), (2.05, 5.55, 0), (0, 0, 28))])
    f.ball("G", (2.3, 2.7, 2.1), (0, 4.45, .25), seg=8, rings=6)
    for s, w in ((-1, 1), (1, .8)):
        f.ball("G", (.72 * w, .36 * w, .34), (s * .72, 4.66, -1.06), (0, 0, s * 8), seg=7, rings=4)
    f.ball("G", (.5, .62, .3), (0, 5.62, -1.3), seg=7, rings=4)
    f.limb("Brow", (0, 5.6, 0), "bob,0,1,0,0.6,0.13,1.6")
    slab(5.42, 9, .3, (0, -7, 3), [((1.2, 1.6, 4), (2.05, 5.85, 0), (0, 0, 28))])
    f.clay("A", [((-.55, 6.72, .3), (.95, .2, .85)), ((-1.25, 6.35, -.1), (.4, .42, .4))], tris=70)
    f.limb("Chunk", (1.9, 5.8, 0), "bob,1,1,0,0.7,0.12,1;sway,0,0,1,0.5,0.12")
    chunk(f, "P", (.85, 1.15, 1.4), (2.15, 5.75, -.1), (10, 0, -18), seed=2, n=12)
    chunk(f, "P", (.45, .5, .5), (2.6, 4.95, -.4), (10, 0, 30), seed=4, n=8)
    f.limb("Brow", (0, 5.6, 0), "bob,0,1,0,0.6,0.13,1.6")
    f.ring("P:5C6286", 1.28, .3, (0, 6.42, .25), (90, 0, 0), seg=12, sides=4, flat=.8)
    for i in range(5):  # a crown of pillars, one broken
        a = 180 - i * 45 if i < 3 else -(i - 2) * 50
        x, z = polar(1.32, -a, (0, .25))
        h = (1.2, 1.6, .75, 1.9, 1.5)[i]
        f.limb(f"Pillar{i}", (0, 6.6, 0), f"bob,0,1,0,0.7,0.09,{i * 1.2:g}")
        f.lathe("S:9FA8C2", [(.42, 0), (.3, .24), (.27, h - .3), (.46, h - .16), (.46, h)] if i != 2 else [(.42, 0), (.3, .24), (.28, h * .7), (.08, h)], (x, 6.62, z), sides=7)
    with f.stage(2):
        with f.pair("Arm", (2.6, 2.6, 0), "sway,1,0,0.4,0.8,0.08"):
            hand(f, "P", (2.75, 3.0, -1.1), (78, 0, -10), 1.35, curl=.0, tris=130)  # palms up, in blessing
            f.lathe("P:5C6286", [(.4, 0), (.55, .12), (.45, .8), (.2, .9)], (2.65, 1.75, -.95), (0, 0, -8), sides=7)
            f.ball("G", (.5, .5, .24), (2.75, 3.02, -1.4), seg=7, rings=4)
    with f.stage(3):
        f.limb("Glyphs", (0, 5, 1.5), "spin,0,0,1,0.18")
        f.ring("G", 2.95, .09, (0, 5, 1.6), seg=24, sides=3)
    with f.stage(4):  # its name, in a script no one reads
        f.limb("Glyphs", (0, 5, 1.5), "spin,0,0,1,0.18")
        for i in range(6):
            a = i * 60 + 30
            x, y = polar(3.45, a, (0, 5))
            m = (0, 0, a - 90)
            f.box("G", (.62, .15, .14), (x, y, 1.6), m, bevel=0)
            for px, py in (((-.2, .28), (.2, -.2)) if i % 2 else ((.0, .3), (-.24, -.22))):
                q = frame((x, y, 1.6), m) @ Vector((px, py, 0))
                f.box("G", (.15, .36, .14), q, m, bevel=0)
    return f.finish(tris=1850)


def Paradox():
    """Follow one edge with your finger. You will arrive before you leave."""
    f = Forge("Paradox", {"P": "F0ECFF", "S": "8C7BE0", "A": "3A2F78", "G": "FFD56B"}, float=.08, ground=.88)
    cy, r, h = 3.55, .98, .66
    def at(i, di, j, dj):
        """The point at distances di and dj from the centre towards sides i and j of the triangle."""
        ni, nj = (Vector((math.cos(math.radians(120 * q - 90)), math.sin(math.radians(120 * q - 90)))) for q in (i, j))
        det = ni.x * nj.y - ni.y * nj.x
        return (di * nj.y - dj * ni.y) / det, (ni.x * dj - nj.x * di) / det
    f.limb("Shape", (0, cy, 0), "sway,0,1,0,0.7,0.35")
    for k, role in enumerate("PSA"):  # three hooks, each over the next one: the drawing that cannot be built
        n, l = (k + 1) % 3, (k + 2) % 3
        far = -(2 * r + 3 * h)
        hook = [at(k, r + 2 * h, n, far), at(k, r + 2 * h, n, r + h), at(n, r + h, l, r), at(n, r, l, r), at(k, r + h, n, r), at(k, r + h, n, far)]
        f.plate(role, hook, 1.15, (0, cy, 0), bevel=.1)
        w = .07  # the edge to follow, let into both sides
        line = [at(k, r + 1.5 * h + w, n, far + .3), at(k, r + 1.5 * h + w, n, r + h / 2 + w), at(n, r + h / 2 + w, l, r - .1), at(n, r + h / 2 - w, l, r - .1), at(k, r + 1.5 * h - w, n, r + h / 2 - w), at(k, r + 1.5 * h - w, n, far + .3)]
        f.plate("G", line, 1.21, (0, cy, 0), bevel=0)
    f.limb("Head", (0, cy, 0), "gaze;tick,0,0,1,0.5,2.0944")
    eye(f, 1.75, (0, cy, -.15), "FFC23D", "FFFDF4", slit=.22, tall=.56, seg=12)
    with f.pair("Arm", (2.7, 1.9, 0), "sway,1,0,0.7,1.5,0.1"):
        hand(f, "P", (3.15, 1.55, -.55), (-12, 62, 0), .95, curl=.3, tris=130)
        f.lathe("A", [(.26, 0), (.44, .1), (.4, .34), (.2, .4)], (3.42, 1.52, -.4), (0, 0, -90), sides=8)
        f.ring("G", .36, .07, (3.8, 1.52, -.4), (0, 90, 0), seg=8, sides=3)
    with f.stage(2):
        f.limb("Inner", (0, cy, 0), "spin,0,0,1,-0.6")
        f.ring("G", 1.24, .1, (0, cy, -.62), seg=3, sides=4)
    with f.stage(3):
        f.limb("Stairs", (0, cy, 0), "spin,0,1,0,0.6")
        for i in range(12):  # stairs that only go up
            x, z = polar(3.0, i * 30)
            f.box("S" if i % 2 else "P", (1.05, .34, 1.2), (x, .2 + i * .15, z), (0, -i * 30, 0), bevel=0)
    with f.stage(4):
        with f.look(alpha=.5, neon=True):
            f.limb("Echo", (0, cy, .9), "sway,0,1,0,0.7,-0.35;beat,0,0,0,0.9,0.06")
            f.ring("S", 4.35, .16, (0, cy + .1, 1.1), (0, 0, 90), seg=3, sides=4)
        f.limb("Tips", (0, cy, 0), "sway,0,1,0,0.7,0.35")
        for a in (90, 210, 330):
            x, y = polar(4.05, a, (0, cy))
            f.crystal("G", .3, .9, (x, y, 0), (0, 0, a - 90), sides=4)
    return f.finish(tris=1900)


def Eclipse():
    """Half of it is always leaving. Which half is a matter of the hour."""
    f = Forge("Eclipse", {"P": "FFF0C9", "S": "2B2250", "A": "FF9A3D", "G": "FFE58A"}, float=.08, ground=.85)
    robe = [(.04, .1), (.5, .6), (1.3, 1.1), (1.12, 1.9), (.68, 3.1), (.7, 3.9), (.95, 4.35), (.6, 4.7), (0, 4.8)]
    def halves(make):
        for s, role in ((1, "P"), (-1, "S")):
            f.carve(make(role), (8, 20, 8), (-4 * s, 4, 0))
    f.limb("Body", (0, 3, 0), "sway,0,0,1,0.8,0.05")
    halves(lambda role: f.lathe(role, robe, sides=14, folds=5, fold=.22, squash=.8))
    for s, role in ((1, "A"), (-1, "S:6A55C8")):
        f.lathe(role, [(1.15, 0), (1.3, .2), (.75, .55), (.5, .5)], (0, 4.25, 0), sides=14, squash=.8)
        f.carve(f.shapes[-1], (8, 20, 8), (-4 * s, 4, 0))
    f.crystal("A:FFE58A", .24, .8, (0, 3.75, -.95), sides=4)
    f.limb("Head", (0, 4.8, 0), "gaze")
    halves(lambda role: f.clay(role, [((0, 5.65, 0), (.72, .9, .68)), ((0, 5.2, -.12), (.46, .5, .5))], tris=150))
    f.ball("E:3A1C22", (.42, .2, .16), (.33, 5.6, -.62), (0, -20, -10), seg=8, rings=4)
    f.ball("G", (.46, .42, .18), (-.33, 5.62, -.62), (0, 20, -8), seg=8, rings=5)
    f.ball("E:3A1C22", (.13, .36, .12), (-.33, 5.62, -.73), seg=5, rings=4)
    for k, (a, h) in enumerate(((20, 1.0), (48, 1.45), (75, 1.9))):  # half a crown of rays, half a crown of night
        x, y = polar(.72, a, (0, 5.75))
        tx, ty = polar(.72 + h, a, (0, 5.75))
        f.tube("A", [(x, y, .05), (tx, ty, .05)], [.2, 0], sides=4, flat=.6)
        f.tube("S:6A55C8", [(-x, y, .05), (-(x + tx) / 2 - .16, (y + ty) / 2, .05), (-tx + .1, ty, .05)], [.2, .16, 0], sides=4, smooth=2, flat=.6)
    for s in (1, -1):
        role, trim, side = ("P", "A", "R") if s > 0 else ("S", "S:6A55C8", "L")
        f.limb("Arm" + side, (s * .95, 4.3, 0), "sway,1,0,%g,1.5,0.1" % (.7 * s))
        f.tube(role, [(s * .8, 4.3, 0), (s * 1.55, 3.7, -.15), (s * 1.75, 3.95, -.95)], [.3, .36, .5], sides=7, smooth=2)
        hand(f, role, (s * 1.78, 4.15, -1.25), (62, 0, 0), .85, curl=.1, tris=110, side=s)
        f.limb("Wing" + side, (s * .6, 4.2, .5), "sway,0,0,%d,2.2,0.12" % s)
        for i, (a, long, wide) in enumerate(((66, 3.5, 1.0), (42, 4.0, 1.1), (18, 3.7, 1.05), (-8, 2.9, .95))):
            feather(f, role if i % 2 == 0 else trim, (.45, 4.1, .55 + i * .12), a, long, wide, s, sweep=16, tip=.5 if s > 0 else -.9)
    f.limb("Disc", (0, 5.5, 1.3), "spin,0,0,1,0.4")
    f.cyl("S", 1.75, .3, (0, 5.5, 1.5), (-90, 0, 0), sides=20, bevel=0)  # the moon in front of the sun
    f.ring("G", 1.78, .13, (0, 5.5, 1.35), seg=24, sides=4)
    for k in range(12):
        a, long = k * 30, (1.25, .6)[k % 2]
        pts = [polar(1.8, a - 11, (0, 5.5)), polar(1.8 + long, a + 6, (0, 5.5)), polar(1.8, a + 11, (0, 5.5))]
        f.plate("G", pts, .16, (0, 0, 1.4), bevel=0)
    with f.stage(2):
        f.limb("Orbs", (0, 3, 0), "spin,0,1,0,0.9")
        for s in (1, -1):
            f.ball("G" if s > 0 else "S", 1.0, (s * 2.6, 2.2, 0), seg=10, rings=7)
            f.ring("G:FF9A3D" if s > 0 else "S:6A55C8", .78, .07, (s * 2.6, 2.2, 0), (75, 0, 20 * s), seg=14, sides=3)
    with f.stage(3):
        f.limb("Ring", (0, 5.5, 1.5), "spin,0,0,1,-0.25")
        f.ring("A", 3.05, .14, (0, 5.5, 1.6), seg=24, sides=4, start=15, end=345)
        for a in (90, 180, 270):
            x, y = polar(3.05, a, (0, 5.5))
            f.crystal("A", .3, .9, (x, y - .45, 1.6), sides=4)
    with f.stage(4):  # night on one side, day on the other, going round it
        f.limb("Shadow", (0, 1, 0), "spin,0,1,0,-0.5")
        for k in range(8):
            x, z = polar(2.5, k * 45)
            f.crystal("G" if k % 2 == 0 else "S", .24, 1.5 if k % 2 == 0 else 1.1, (x, .1, z), (0, -k * 45, -14), sides=4)
    return f.finish(tris=2400)


def gear(f, role, r, teeth, wide, pos, rot, **o):
    """A chunky cog that faces the front before rotating."""
    pts, w = [], 360 / teeth
    for k in range(teeth):
        a = k * w
        pts += [polar(r * .8, a - w * .28), polar(r, a - w * .17), polar(r, a + w * .17), polar(r * .8, a + w * .28)]
    f.plate(role, pts, wide, pos, rot, bevel=0, **o)


def CrownEngine():
    """The machine that decides who may be king. It has never said yes: a crown that grew a face, a moustache of pipes and an opinion."""
    f = Forge("CrownEngine", {"P": "F0C050", "S": "A86A34", "A": "E9EEFF", "G": "57E6FF"}, float=.05, ground=.85)
    f.limb("Head", (0, 3.6, 0), "gaze")
    f.clay("A", [((0, 3.75, 0), (1.4, 1.25, 1.15)), ((0, 3.0, -.1), (1.12, .8, 1.0)), [(0, 3.95, -1.0), (0, 3.35, -1.32), .17, .3], ((.72, 3.3, -.65), (.42, .38, .42)), ((-.72, 3.3, -.65), (.42, .38, .42))],
           cut=[((s * .58, 3.85, -1.2), (.42, .3, .36), (0, 0, -s * 8)) for s in (-1, 1)], tris=300)
    for s in (-1, 1):
        f.ball("E:14243A", (.8, .56, .3), (s * .57, 3.84, -.92), (0, -s * 22, s * 8), seg=8, rings=5)
        f.ball("G", (.4, .36, .2), (s * .53, 3.8, -1.06), seg=8, rings=5)
        f.plate("S", [(s * .1, -.16), (s * .98, .22), (s * 1.08, .5), (s * .95, .52), (s * .1, .2)], .3, (0, 4.12, -1.12), (0, -s * 14, 0), bevel=0)  # it frowns at everybody
        f.tube("P", [(s * .08, 3.12, -1.42), (s * .62, 2.92, -1.42), (s * 1.18, 3.05, -1.1), (s * 1.42, 3.5, -.95)], [.2, .27, .2, .12], sides=6, smooth=2)
        f.ball("P", .36, (s * 1.42, 3.56, -.95), seg=6, rings=4)
    f.limb("Beard", (0, 2.6, -.3), "sway,1,0,0,1.2,0.04")  # organ pipes
    for x, low, r in ((0, .1, .34), (.6, .62, .3), (-.6, .62, .3)):
        f.lathe("P", [(r * .7, low), (r * 1.25, low), (r * 1.25, low + .24), (r * .9, low + .3), (r, 2.75)], (x, 0, -.72 + abs(x) * .25), sides=8)
        f.cyl("P:2A1810", r * .72, .1, (x, low - .03, -.72 + abs(x) * .25), sides=8, bevel=0)
    with f.pair("Piston", (1.15, 2.6, 0), "bob,0,1,0,2.4,0.16"):
        f.lathe("P", [(.18, 1.25), (.33, 1.25), (.33, 1.5), (.24, 1.55), (.26, 2.8)], (1.12, 0, -.3), sides=8)
    f.limb("Low", (0, 2.5, .2), "tick,0,1,0,1,0.5236")
    gear(f, "S", 1.95, 12, .42, (0, 2.45, .2), (90, 0, 0))
    with f.pair("Ear", (1.45, 3.9, .1), "tick,1,0,0,1,0.7854"):
        gear(f, "S", .85, 8, .34, (1.5, 3.9, .15), (0, 90, 0))
        f.cyl("S:F0C050", .34, .3, (1.6, 3.9, .15), (0, 0, -90), sides=8, bevel=0)
    f.limb("Crown", (0, 4.7, 0), "tick,0,1,0,-1,0.3927")
    f.lathe("P", [(1.42, 4.55), (1.62, 4.6), (1.62, 4.85), (1.5, 4.92), (1.62, 5.45), (1.78, 5.5), (1.78, 5.7), (1.4, 5.7), (1.25, 4.9)], sides=16)
    for k in range(8):
        a = k * 45 + 90
        x, z = polar(1.56, a)
        big = k % 2 == 0
        pts = [(x * 1.02, 5.5, z * 1.02), (x * 1.22, 6.1, z * 1.22), (x * 1.3, 6.95 if big else 6.4, z * 1.3)]
        f.tube("P", pts, [.46, .34, .16] if big else [.32, .22, .12], sides=5, smooth=1)
        f.ball("A" if big else "P", .5 if big else .34, (x * 1.31, pts[2][1] + .12, z * 1.31), seg=7, rings=5)
        if big:
            f.crystal("G", .2, .46, (x * 1.06, 4.98, z * 1.06), sides=4)
    f.limb("Core", (0, 6.0, 0), "beat,0,0,0,2.4,0.08;spin,0,1,0,0.8")
    f.crystal("G", .62, 1.7, (0, 5.3, 0), sides=6, tip=.45)
    with f.stage(2):
        f.limb("ArmR", (2.4, 2.6, -.4), "sway,1,0,0,1,0.16")  # the seal that stamps NO
        hand(f, "P", (2.75, 2.2, -.9), (0, 20, -20), .95, curl=.45, tris=110)
        f.lathe("P:A86A34", [(.13, 1.3), (.13, 3.0)], (2.72, 0, -1.5), sides=6)
        f.lathe("P:A86A34", [(.62, .75), (.7, .85), (.6, 1.3), (.2, 1.4)], (2.72, 0, -1.5), sides=8)
        f.limb("ArmL", (-2.4, 2.6, -.4), "sway,0,0,1,1.3,0.1")  # and the hand that says it first
        hand(f, "P", (-2.75, 2.3, -.8), (80, 0, 10), .95, curl=0, tris=110, side=-1)
        f.lathe("P:A86A34", [(.36, 0), (.46, .1), (.36, .5)], (-2.68, 1.3, -.75), sides=8)
    with f.stage(3):
        f.limb("Crown2", (0, 7.6, 0), "spin,0,1,0,0.7;bob,0,1,0,1.2,0.12")
        f.ring("A", .72, .15, (0, 7.5, 0), (90, 0, 0), seg=12, sides=4)
        for k in range(6):
            x, z = polar(.74, k * 60)
            f.tube("A", [(x, 7.5, z), (x * 1.2, 8.15 if k % 2 else 7.95, z * 1.2)], [.2, .05], sides=4)
    with f.stage(4):
        f.limb("Halo", (0, 4.7, 1.2), "tick,0,0,1,1,0.5236")
        f.ring("G", 2.95, .1, (0, 4.7, 1.4), seg=24, sides=3)
        for k in range(12):
            a = k * 30
            x, y = polar(3.05 if k % 3 else 2.95, a, (0, 4.7))
            f.plate("G", [(-.1, 0), (.1, 0), (.07, .5), (-.07, .5)] if k % 3 else [(-.24, 0), (.24, 0), (0, .95)], .16, (x, y, 1.4), (0, 0, a - 90), bevel=0)
    return f.finish(tris=2400)


def Nameless():
    """[ this line was removed ]"""
    f = Forge("Nameless", {"P": "EDE3D6", "S": "3A2C4C", "A": "9A1C3C", "G": "FF2E4F"}, seed=5, ground=.85)
    f.limb("Body", (0, 3, .4))
    f.lathe("S", [(2.1, 0), (1.75, .7), (1.35, 2.2), (1.2, 4.0), (1.35, 5.4), (1.0, 6.3), (.5, 6.6)], (0, 0, .35), sides=18, folds=6, fold=.12, squash=.8)
    f.plate("A", [(-.95, .02), (.95, .02), (.72, 2.2), (.7, 5.6), (-.7, 5.6), (-.72, 2.2)], .3, (0, 0, -.78), (-3, 0, 0), bevel=0)  # its lining, where the faces hang
    f.clay("S", [[(-1.0, 5.7, .3), (1.0, 5.7, .3), .72, .72], *[[(s * 1.35, 5.5, .2), (s * 1.85, 3.4, -.1), .55, .5] for s in (-1, 1)], *[[(s * 1.85, 3.4, -.1), (s * 1.75, 1.5, -.4), .5, .72] for s in (-1, 1)]], tris=330, shade=1.1)
    f.limb("Head", (0, 6.2, .2), "gaze;sway,0,0,1,0.6,0.06")
    f.clay("S", [((0, 7.05, .05), (.98, 1.05, .95)), [(0, 7.6, .3), (.25, 8.35, .85), .7, .32], [(.25, 8.35, .85), (.55, 8.1, 1.45), .32, .12]], cut=[((0, 6.95, -.95), (.68, .78, .8))], tris=250, shade=1.1)
    f.ball("E:120A18", (1.45, 1.6, .9), (0, 6.95, -.3), seg=10, rings=6)
    f.limb("Bar", (0, 7, -.5), "glitch,1,0,0,2.1,0.35")
    f.box("G", (1.3, .3, .2), (0, 7.05, -.84), bevel=0)  # its eyes, redacted
    f.box("G", (.5, .12, .16), (.28, 6.72, -.8), bevel=0)
    egg = [(-.36, -.72), (0, -.82), (.36, -.72), (.62, -.2), (.64, .3), (.44, .68), (0, .8), (-.44, .68), (-.64, .3), (-.62, -.2)]
    mouths = ([(-.3, .04), (0, -.1), (.3, .04), (.16, -.2), (0, -.26), (-.16, -.2)], [(-.3, -.22), (0, -.02), (.3, -.22), (.14, .1), (0, .14), (-.14, .1)], [(-.14, -.14), (.14, -.14), (.19, .06), (0, .18), (-.19, .06)])
    for i, (x, y, r, k) in enumerate(((.12, 5.15, -7, 1.06), (-.16, 3.55, 8, 1.0), (.1, 2.05, -5, .94))):  # borrowed faces
        f.limb(f"Face{i}", (x, y + .8, -.9), f"sway,0,0,1,0.7,0.16,{i * 1.7:g};gaze")
        z = -1.12 - i * .1
        f.plate("P", [(px * k, py * k) for px, py in egg], .16, (x, y, z), (0, 0, r), bevel=0, dome=.26)
        f.tube("P", [(x - .02, y + .2, z - .24), (x, y - .14, z - .42)], [.07, .13], sides=4)
        f.plate("E:0D0712", mouths[i], .1, (x, y - .42 * k, z - .27), (14, 0, r), bevel=0)
        f.box("E:0D0712", (1.72 * k, .24, .3), (x + (.14, -.16, .1)[i], y + .19, z - .26), bevel=0)
    with f.stage(2):
        with f.pair("Arm", (1.2, 4.6, .3), "sway,1,0,0.7,1.1,0.1"):  # the hands that try them on
            f.tube("S", [(1.2, 4.7, .5), (2.7, 4.4, .3), (2.75, 5.7, -.5)], [.3, .24, .18], sides=6, smooth=3)
            hand(f, "S", (2.75, 5.95, -.62), (70, 0, 0), .8, curl=.15, tris=100)
            f.plate("P", [(px * .8, py * .8) for px, py in egg], .12, (2.75, 6.55, -1.12), (0, 0, -10), bevel=0, dome=.2)
            f.box("P:0D0712", (1.35, .2, .2), (2.8, 6.7, -1.3), bevel=0)
    with f.stage(3):
        f.limb("Wound", (0, 4, -.8), "beat,0,0,0,1.6,0.1")
        for s in (-1, 1):
            f.tube("G", [(s * 1.12, .25, -1.25), (s * .92, 2.2, -.92), (s * .85, 4.2, -.88), (s * .8, 5.6, -.8)], [.05, .11, .11, .04], sides=4, smooth=2)
    with f.stage(4):  # a sun of lines nobody may read
        f.limb("Halo", (0, 7, 1.2), "glitch,0,1,0,1.3,0.3")
        for i in range(8):
            y = -1.85 + i * .53
            w = math.sqrt(max(0, 2.25 ** 2 - y * y))
            cut = (i * 37 % 10) / 10 * .9 - .45
            for a, b in ((-w, w * cut - .16), (w * cut + .16, w)):
                f.box("G" if i % 3 else "A", (b - a, .3, .16), ((a + b) / 2, 7.1 + y, 1.55), bevel=0)
    return f.finish(tris=2400)


def LastDoor():
    """It opens inwards, wherever you stand. Somebody tall is waiting in the light."""
    f = Forge("LastDoor", {"P": "4A3B7C", "S": "7460B8", "A": "D8B25A", "G": "FFF1C4"}, seed=2, ground=.8)
    f.limb("Body", (0, .4, 0))
    f.box("S", (4.6, .5, 2.9), (0, .4, .1), bevel=.12, taper=.94)
    f.box("P", (3.7, .4, 2.2), (0, .8, .2), bevel=.1, taper=.94)
    for sx in (-1, 1):  # it walked here
        for z in (-1.0, 1.15):
            f.clay("S", [((sx * 2.05, .34, z), (.5, .36, .52)), *[((sx * 2.05 + k * .28, .18, z - .45), (.17, .19, .24)) for k in (-1, 0, 1)]], tris=70, shade=.9)
    ogive = [(-1.62, .9), (1.62, .9), (1.72, 3.6), (1.45, 5.0), (.85, 6.2), (0, 7.0), (-.85, 6.2), (-1.45, 5.0), (-1.72, 3.6)]
    f.plate("P", [(x * 1.08, y if y < 1 else y + .1) for x, y in ogive], .35, (0, 0, .85), bevel=0, shade=.9)
    for s in (-1, 1):  # two horns grown together; one lost its tip
        horn = [(s * 1.95, .8, .3), (s * 2.15, 2.8, .3), (s * 1.85, 4.7, .3), (s * .95, 6.35, .25), (-s * .25, 7.45, .1)]
        horn += [(-s * 1.0, 8.5, -.1)] if s < 0 else []
        f.tube("P", horn, [.62, .55, .5, .42, .3, 0] if s < 0 else [.62, .55, .5, .42, .2], sides=7, smooth=3, shade=1.1)
        for (x, y, r, tilt) in ((2.02, 1.5, .66, 6), (2.12, 3.3, .6, -4), (1.6, 5.25, .53, -34)):
            f.lathe("A", [(r * .9, -.16), (r * 1.08, -.08), (r * 1.08, .1), (r * .9, .18)], (s * x, y, .3), (0, 0, s * tilt), sides=8)
    f.limb("Light", (0, 3.4, .4), "beat,0,0,0,1.1,0.03")
    f.plate("G", [(x * .94, y) for x, y in ogive], .1, (0, 0, .6), bevel=0)
    f.limb("Head", (0, 3.5, .3), "bob,0,0,1,0.5,0.12")
    f.lathe("E:0E0916", [(.72, .95), (.5, 2.2), (.42, 3.4), (.7, 3.95), (.62, 4.3), (.2, 4.45), (.24, 4.6)], (0, 0, .32), sides=8, squash=.35)
    f.ball("E:0E0916", (.95, 1.15, .4), (0, 5.05, .3), seg=9, rings=6)
    f.limb("Eyes", (0, 5, .1), "gaze;blink,0,0,0.4,0,0.4")
    for s in (-1, 1):
        f.ball("G", (.24, .32, .14), (s * .21, 5.1, .08), seg=7, rings=4)
    panel = [(0, 0), (1.45, 0), (1.45, 5.75), (1.0, 5.2), (.45, 4.2), (0, 3.1)]
    for s, side in ((1, "R"), (-1, "L")):
        f.limb("Leaf" + side, (s * 1.5, 3.4, -.05), "sway,0,1,0,0.5,%g" % (-.2 * s))
        rot, hinge = (0, -s * 128, 0), (s * 1.5, 1.05, -.05)
        at = lambda pts: [(-s * x, y) for x, y in pts]
        f.plate("S", at(panel), .26, hinge, rot, bevel=0)
        f.plate("A", at([(.22, .3), (1.22, .3), (1.22, 1.9), (.22, 1.9)]), .34, hinge, rot, bevel=.08)
        f.plate("A", at([(.22, 2.2), (1.22, 2.2), (1.22, 4.95), (.6, 4.0), (.22, 3.1)]), .34, hinge, rot, bevel=.08)
        f.plate("S:4A3B7C", at([(.4, .48), (1.04, .48), (1.04, 1.72), (.4, 1.72)]), .4, hinge, rot, bevel=0)
        f.plate("S:4A3B7C", at([(.4, 2.38), (1.04, 2.38), (1.04, 4.3), (.7, 3.75), (.4, 3.05)]), .4, hinge, rot, bevel=0)
    with f.stage(2):
        f.limb("Eye", (0, 6.9, -.2), "gaze;bob,0,1,0,1,0.06")
        eye(f, 1.05, (0, 6.75, -.35), "D8B25A")
        f.limb("Body", (0, .4, 0))
        f.ring("A", .66, .14, (0, 6.75, -.2), seg=12, sides=4)
    with f.stage(3):
        f.limb("Hands", (0, 3, -.4), "bob,0,0,1,0.5,0.25")
        for s in (-1, 1):  # long fingers round the frame
            y = 3.6 + s * .7
            f.clay("E:0E0916", [((s * 1.35, y, .1), (.3, .42, .35)), *[[(s * 1.4, y + k * .3, .0), (s * 1.85, y + k * .42, -.42), .14, .13] for k in (-1, 0, 1)], *[[(s * 1.85, y + k * .42, -.42), (s * 2.35, y + k * .46, -.3), .13, .09] for k in (-1, 0, 1)]], tris=130, soft=3)
    with f.stage(4):
        f.limb("Steps", (0, 1, 0), "spin,0,1,0,0.4")
        for i in range(8):
            x, z = polar(3.35, i * 45)
            f.box("A" if i % 2 else "S", (1.0, .34, 1.25), (x, .3 + i * .2, z), (0, -i * 45, 0), bevel=0)
    return f.finish(tris=2400)


def Zero():
    """Before one, there was this: a hole in the shape of nothing, and light that cannot leave."""
    f = Forge("Zero", {"P": "1A1236", "S": "5A48A8", "A": "FF9A3A", "G": "FFF3D0"}, float=.1, ground=.9)
    y0, axis = 4.0, Vector((.16, 1, -.3))
    tilt = Matrix.Translation((0, y0, 0)) @ Vector((0, 1, 0)).rotation_difference(axis.normalized()).to_matrix().to_4x4()
    turn = "spin,%g,%g,%g," % tuple(axis)
    lay = lambda shape: bend(shape, lambda v: tilt @ v)
    f.limb("Core", (0, y0, 0), "beat,0,0,0,0.8,0.05")
    f.ball("P", (2.75, 3.5, 2.75), (0, y0, 0), seg=16, rings=11, shade=.7)
    f.limb("Lens", (0, y0, 0))
    f.ring("G", 1.0, .1, (0, 0, 0), seg=28, sides=4)
    bend(f.shapes[-1], lambda v: (v.x * 1.53, y0 + v.y * 1.95, v.z - .1))
    f.limb("Head", (0, y0, -.6), "gaze;blink,0,0,1,0,0.5")
    for s in (-1, 1):
        almond = [(s * x, y) for x, y in ((-.36, -.1), (-.05, -.26), (.32, -.05), (.42, .24), (.05, .2), (-.25, .1))]
        f.plate("G", almond, .16, (s * .46, y0 + .55, -1.26), (12, -s * 20, 0), bevel=0, dome=.08)
        f.plate("E:0B0616", [(-.07, -.2), (.07, -.2), (.09, 0), (.07, .2), (-.07, .2), (-.09, 0)], .2, (s * .48, y0 + .54, -1.34), (12, -s * 20, 0), bevel=0, dome=.04)
    f.limb("DiscA", (0, y0, 0), turn + "1.6")
    for k in range(5):
        lay(f.plate("G", [(x, z) for x, z in [polar(1.75, k * 72), polar(2.0, k * 72 + 20), polar(2.35, k * 72 + 62), polar(2.05, k * 72 + 70), polar(1.72, k * 72 + 66), polar(1.7, k * 72 + 32)]], .2, (0, 0, 0), (90, 0, 0), bevel=0))
    f.limb("DiscB", (0, y0, 0), turn + "1")
    with f.look(neon=True):
        for k in range(8):
            a = k * 45
            blade = [polar(1.95, a), polar(2.35, a + 8), polar(2.85, a + 22), polar(3.5, a + 48), polar(2.75, a + 44), polar(2.25, a + 40), polar(1.95, a + 36)]
            lay(f.plate("A" if k % 2 else "A:FF6A3A", blade, .16, (0, 0, 0), (90, 0, 0), bevel=0))
    with f.stage(2):
        with f.pair("Arm", (1.2, 2.4, 0), "sway,1,0,0.7,1.2,0.12"):  # it learnt hands from whoever fell in
            f.tube("S", [(.75, 2.75, .1), (1.7, 1.75, .1), (2.35, 1.5, -.7)], [.16, .3, .22], sides=7)
            hand(f, "S", (2.45, 1.5, -1.05), (30, -10, 0), .95, curl=.05, tris=130)
    with f.stage(3):
        f.limb("Debris", (0, y0, 0), turn + "0.6")
        for k, (r, a, size) in enumerate(((3.95, 0, .8), (3.8, 70, .42), (4.0, 130, .62), (3.85, 215, .5), (3.95, 285, .72))):
            x, z = polar(r, a)
            lay(chunk(f, "S", size, (x, 0, z), (0, k * 50, 20), seed=k, n=11))
        x, z = polar(3.95, 285)
        lay(f.ring("S:C9B8FF", .62, .07, (x, 0, z), (70, 0, 15), seg=12, sides=3))
    with f.stage(4):
        f.limb("Jet", (0, y0, 0), "beat,0,0,0,6,0.04")
        for s in (1, -1):
            f.lathe("G", [(0, 1.7), (.34, 2.0), (.2, 2.9), (0, 4.6 if s > 0 else 3.9)], (0, y0, 0), (0, 0, 0 if s > 0 else 180), sides=6)
            f.ring("G", .7, .07, (0, y0 + s * 2.45, 0), (90, 0, 0), seg=12, sides=3)
    return f.finish(tris=2400)


def FirstDream():
    """The first thing that was ever imagined. It sleeps, and it is still imagining you."""
    f = Forge("FirstDream", {"P": "FFD9EC", "S": "8FD8FF", "A": "FFD062", "G": "FFFDF2"}, float=.08, ground=.92)
    f.limb("Head", (0, 3.4, 0), "sway,0,0,1,0.6,0.06")
    f.clay("P", [((0, 4.3, -.1), (1.12, 1.2, .98)), ((0, 3.75, -.2), (.95, .75, .85)), [(0, 4.05, -1.0), (0, 3.9, -1.12), .1, .14]], tris=240)
    for s in (-1, 1):  # asleep
        f.tube("E:4B3A78", [(s * .24, 4.08, -1.1), (s * .5, 3.94, -1.06), (s * .78, 4.1, -.9)], [.06, .09, .06], sides=5, smooth=2)
        for x, y, z, tx in ((.42, 3.95, -1.08, .4), (.62, 3.97, -1.0, .7)):
            f.tube("E:4B3A78", [(s * x, y, z), (s * tx, y - .2, z - .06)], [.05, .03], sides=4)
        f.ball("P:FF9CC4", (.4, .24, .12), (s * .68, 3.66, -.92), (0, -s * 28, 0), seg=7, rings=4)
    f.tube("E:4B3A78", [(-.12, 3.5, -1.03), (0, 3.44, -1.05), (.12, 3.5, -1.03)], [.04, .06, .04], sides=4, smooth=1)
    f.clay("S", [((0, 5.05, .25), (1.25, .75, 1.0)), ((.95, 4.75, .15), (.62, .62, .75)), ((-.95, 4.75, .15), (.62, .62, .75)), ((1.2, 3.95, .3), (.5, .6, .62)), ((-1.2, 3.95, .3), (.5, .6, .62)), ((.55, 5.55, .1), .62), ((-.35, 5.7, .15), .7), ((0, 4.3, .75), (1.2, 1.2, .7))],
           cut=[((0, 4.75, -1.0), (.62, .66, .7))], tris=330)  # hair made of the first cloud
    f.limb("Eye", (0, 4.85, -.7), "gaze;blink,0,0,1,0,1.2")
    eye(f, 1.0, (0, 4.95, -.72), "FFB52E", "FFFFFF", slit=.24, tall=.42, seg=10)
    f.limb("Tail", (0, 3.0, 0), "sway,0,0,1,0.8,0.1")
    f.lathe("P", [(.62, 0), (1.15, -.1), (1.0, .5), (.66, 1.2), (.4, 1.7)], (0, 1.75, .05), sides=12, folds=6, fold=.16, squash=.85)
    f.tube("P:8FD8FF", [(0, 2.4, .0), (.3, 1.4, .1), (-.35, .75, .0), (.35, .3, -.2), (1.45, .55, -.5)], [.7, .68, .5, .34, 0], sides=8, smooth=3)
    for i in range(6):  # three pairs of wings
        s, tier = (1, -1)[i % 2], i // 2
        root, z = (.75, (4.1, 3.5, 3.0)[tier]), .55 + (1 - tier) * .22
        f.limb(f"Petal{i}", (s * root[0], root[1], z), f"sway,0,0,1,0.9,{.1 * s:g},{tier}")
        for j, (a, long, wide) in enumerate((((82, 3.9, 1.1), (64, 4.2, 1.2), (46, 3.7, 1.05)), ((30, 3.7, 1.1), (13, 3.8, 1.15), (-4, 3.1, 1.0)), ((-30, 2.9, .95), (-48, 2.9, .95), (-66, 2.3, .8)))[tier]):
            feather(f, (("P:FFFFFF", "P", "P:FFB8DC"), ("P:C8EEFF", "P:8FD8FF", "P:9DB4FF"), ("P:E6D2FF", "P:C4B0FF", "P:9DB4FF"))[tier][j], (root[0] - .2, root[1], z + j * .1), a, long, wide, s, sweep=(14, 8, -14)[tier], tip=.55 if tier < 2 else -.55)
    f.limb("Halo", (0, 4.6, 1.2), "spin,0,0,1,0.25")
    f.ring("A", 2.05, .13, (0, 4.6, 1.25), seg=26, sides=4)
    for k in range(8):
        x, y = polar(2.05, k * 45, (0, 4.6))
        f.crystal("A", .17 if k % 2 else .26, .5 if k % 2 else .9, (x, y, 1.25), (0, 0, k * 45 - 90), sides=4)
    with f.stage(2):
        f.limb("Worlds", (0, 3.4, 0), "spin,0.15,1,0,0.6")
        f.ball("A:8FD8FF", 1.0, (3.4, 2.9, 0), seg=10, rings=7)
        f.ring("A:FFFDF2", .82, .08, (3.4, 2.9, 0), (75, 0, 20), seg=14, sides=3)
        f.ball("A", .72, (-1.8, 3.4, 2.8), seg=9, rings=6)
        f.ball("A:FF9CC4", .58, (-1.8, 2.4, -2.8), seg=8, rings=6)
    with f.stage(3):
        f.limb("Crown", (0, 6.0, 0), "bob,0,1,0,1.1,0.12")
        for k in range(5):
            a = 150 - k * 30
            x, y = polar(1.5, a, (0, 4.9))
            star = [polar((.42 if k == 2 else .3) * (1 if q % 2 == 0 else .42), 90 + q * 45) for q in range(8)]
            f.plate("G", star, .16, (x * 1.15, y + .35, -.1), (0, 0, a - 90), bevel=0, dome=.08)
    with f.stage(4):
        f.limb("Rays", (0, 4.6, 1.6), "spin,0,0,1,-0.15")
        for k in range(10):
            a, r = k * 36, 2.55
            long = 1.9 if k % 2 == 0 else 1.0
            f.plate("G", [polar(r, a - 5, (0, 4.6)), polar(r + long, a, (0, 4.6)), polar(r, a + 5, (0, 4.6)), polar(r - .25, a, (0, 4.6))], .12, (0, 0, 1.6), bevel=0)
    return f.finish(tris=2400)


MODELS = {m.__name__: m for m in (Unmade, CometHeart, TitanHand, ForgottenGod, Paradox, Eclipse, CrownEngine, Nameless, LastDoor, Zero, FirstDream)}
