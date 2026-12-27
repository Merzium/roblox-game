"""Stonemason's tools on top of forge.py, shared by the map props: worn blocks, arches, cracks, runes, moss, tree crowns.
Everything here ends in Forge._add, so occlusion, budgets and export work as always."""
import contextlib, math, random
import bmesh, bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from forge import frame


def _split(f, shape, test, **changes):
    """The faces that pass `test` become a second shape of the same model (another tone, no extra triangles)."""
    main, part = bmesh.new(), bmesh.new()
    main.from_mesh(shape["ob"].data)
    part.from_mesh(shape["ob"].data)
    for bm, keep in ((main, False), (part, True)):
        bm.normal_update()
        bmesh.ops.delete(bm, geom=[p for p in bm.faces if bool(test(p)) != keep], context="FACES")
    if part.faces and main.faces:
        me = bpy.data.meshes.new(f.name)
        part.to_mesh(me)
        ob = bpy.data.objects.new(f.name, me)
        bpy.context.collection.objects.link(ob)
        f.shapes.append(dict(shape, ob=ob, **changes))
        main.to_mesh(shape["ob"].data)
    main.free()
    part.free()


def _each(shape):
    return shape if isinstance(shape, list) else [shape]


def top(f, shape, color, up=.5, rough=.15, scale=.5, shade=1.0):
    """Repaints what looks up: moss, dust, snow, light on leaves."""
    for s in _each(shape):
        _split(f, s, lambda p: p.normal.y + noise.noise(p.calc_center_median() * scale) * rough > up, color=color, shade=shade)
    return shape


@contextlib.contextmanager
def placed(f, pos=(0, 0, 0), rot=(0, 0, 0), scale=1):
    """What is modelled inside is moved together afterwards."""
    first = len(f.shapes)
    yield
    m = frame(pos, rot)
    for s in f.shapes[first:]:
        for v in s["ob"].data.vertices:
            v.co = m @ (v.co * scale)


def hull(f, role, points, chips=0, bite=.25, bevel=.1, edge=1.18, cuts=(), m=None, seed=None, low=False, sharp=24, inset=0, **o):
    """Convex stone through `points`: `chips` corners knocked off (upper ones unless low), worn edges in a lighter tone;
    edges flatter than `sharp` degrees and those of the foot stay as they are.
    inset: corners added this far inside the two biggest upright faces, for panels whose own corners hide behind posts (light is
    baked per corner).
    cuts = [(size, pos, rot?, "ball"?)...] carved out before the edges wear."""
    rng = random.Random(f.rng.random() if seed is None else seed)
    P = [Vector(p) for p in points]
    size = [max(p[i] for p in P) - min(p[i] for p in P) for i in range(3)]
    mid = Vector([(max(p[i] for p in P) + min(p[i] for p in P)) / 2 for i in range(3)])
    small = min(size)

    def wrap(points_):
        bm = bmesh.new()
        for p in points_:
            bm.verts.new(p)
        got = bmesh.ops.convex_hull(bm, input=bm.verts)
        extra = {g for g in got["geom_interior"] + got["geom_unused"] if isinstance(g, bmesh.types.BMVert)}
        bmesh.ops.delete(bm, geom=list(extra), context="VERTS")
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(4), verts=bm.verts, edges=bm.edges)
        return bm
    bm = wrap(P)
    corners = [p for p in P if low or p.y > mid.y] or P
    for c in rng.sample(corners, min(chips, len(corners))):
        n = Vector([(c[i] - mid[i]) / max(size[i], .01) * rng.uniform(.5, 1.5) for i in range(3)]).normalized()
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=c - n * small * bite * rng.uniform(.6, 1.3), plane_no=n, clear_outer=True)
        left = [v.co.copy() for v in bm.verts]
        bm.free()
        bm = wrap(left)
    for cut in cuts:
        hole = bmesh.new()
        if "ball" in cut:
            bmesh.ops.create_icosphere(hole, subdivisions=2, radius=.5)
        else:
            bmesh.ops.create_cube(hole, size=1)
        bmesh.ops.scale(hole, vec=cut[0], verts=hole.verts)
        hole.transform(frame(cut[1], cut[2] if len(cut) > 2 and cut[2] != "ball" else (0, 0, 0)))
        me = bpy.data.meshes.new("cut")
        hole.to_mesh(me)
        hole.free()
        ob = bpy.data.objects.new("cut", me)
        bpy.context.collection.objects.link(ob)
        bm = f._modify(bm, ("BOOLEAN", dict(operation="DIFFERENCE", object=ob, solver="EXACT")))
        bpy.data.objects.remove(ob)
    for p in bm.faces:
        p.material_index = 0
    if bevel:
        bm.normal_update()
        foot = min(v.co.y for v in bm.verts) + .01
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(sharp) and (not cuts or e.is_convex) and max(v.co.y for v in e.verts) > foot]
        bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, small * .24), offset_type="OFFSET", segments=1, profile=.5, affect="EDGES", clamp_overlap=True, material=1)
    if inset:
        bm.normal_update()
        big = sorted((p for p in bm.faces if abs(p.normal.y) < .5), key=lambda p: -p.calc_area())[:2]
        bmesh.ops.inset_individual(bm, faces=big, thickness=inset)
    if m is not None:
        bm.transform(m)
    made = f._add(role, bm, **o)
    if bevel and edge != 1:
        for s in list(_each(made)):
            _split(f, s, lambda p: p.material_index == 1, shade=s["shade"] * edge)
    return made


def block(f, role, size, pos=(0, 0, 0), rot=(0, 0, 0), sides=4, taper=1, wobble=.03, chips=1, level=False, seed=None, lean=(0, 0), **o):
    """A crooked, worn block standing on `pos`; `size` = (wide, high, deep). sides > 4: a drum with flat sides, one to the front.
    level: the top stays flat (players stand on it). lean: how far the top slides, (x, z)."""
    rng = random.Random(f.rng.random() if seed is None else seed)
    w, h, d = size
    tx, tz = taper if hasattr(taper, "__len__") else (taper, taper)
    if sides == 4:
        ring = [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)]
    else:
        k = .5 / math.cos(math.pi / sides)
        ring = [(math.sin(math.tau * (i + .5) / sides) * k, -math.cos(math.tau * (i + .5) / sides) * k) for i in range(sides)]
    j = wobble * min(w, d)
    pts = []
    for up in (0, 1):
        for x, z in ring:
            pts.append((x * w * (tx if up else 1) + rng.uniform(-j, j) + lean[0] * up,
                        h * up + (rng.uniform(-j, j) if up and not level else 0),
                        z * d * (tz if up else 1) + rng.uniform(-j, j) + lean[1] * up))
    o.setdefault("sharp", 24 if sides == 4 else 62)
    return hull(f, role, pts, chips=chips, seed=rng.random(), m=frame(pos, rot), **o)


def boulder(f, role, size, pos=(0, 0, 0), rot=(0, 0, 0), corners=13, seed=0, bevel=.16, **o):
    """Chipped rock with worn edges standing on `pos`."""
    rng = random.Random(seed)
    pts = []
    for i in range(corners):
        y = 1 - 2 * (i + .5) / corners
        a, q, k = i * 2.39996 + rng.uniform(-.35, .35), math.sqrt(1 - y * y), rng.uniform(.82, 1.08) * .5
        pts.append((math.cos(a) * q * k * size[0], (max(y * k, -.2) + .2) / .7 * size[1], math.sin(a) * q * k * size[2]))
    return hull(f, role, pts, bevel=bevel, m=frame(pos, rot), **o)


def arch(f, role, rx, ry, thick, deep, n, pos=(0, 0, 0), rot=(0, 0, 0), start=0, end=180, skip=(), key=1.25, slip=.12, chips=1, **o):
    """Voussoirs on an ellipse (rx, ry = inner opening), springing from height pos.y; `skip` = the fallen ones, counted from the right."""
    m = frame(pos, rot)
    rng = random.Random(f.rng.random())
    for i in range(n):
        if i in skip:
            continue
        a, b = (math.radians(start + (end - start) * (i + k) / n) for k in (.02, .98))
        t = thick * (key if i == n // 2 else rng.uniform(.94, 1.06))
        z = deep * (1.12 if i == n // 2 else rng.uniform(.94, 1.04)) / 2
        s = rng.uniform(-slip, slip)
        pts = [(math.cos(q) * (rx + k * t), math.sin(q) * (ry + k * t), v + s) for q in (a, b) for k in (0, 1) for v in (-z, z)]
        hull(f, role, pts, chips=chips, m=m, low=True, **o)


def ribbon(points, width):
    """Outline for Forge.plate: a stroke through the points; width = number or one per point (0 = sharp end)."""
    P = [Vector((p[0], p[1])) for p in points]
    W = list(width) if hasattr(width, "__len__") else [width] * len(P)
    left, right = [], []
    for i, p in enumerate(P):
        t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
        n = Vector((-t.y, t.x)).normalized() * W[i] / 2
        left.append(tuple(p + n))
        if W[i] > 0:
            right.append(tuple(p - n))
    return left + right[::-1]


def crack(f, role, points, width=.2, pos=(0, 0, 0), rot=(0, 0, 0), thick=.12, **o):
    """A jagged vein of light lying on a face that looks to the front (turn it with rot)."""
    W = [width * (0 if i in (0, len(points) - 1) else (1 if i % 2 else .65)) for i in range(len(points))]
    return f.plate(role, ribbon(points, W), thick, pos, rot, bevel=0, **o)


def _arc(x, y, r, a, b, n):
    return [(x + math.cos(math.radians(a + (b - a) * i / n)) * r, y + math.sin(math.radians(a + (b - a) * i / n)) * r) for i in range(n + 1)]


# The alphabet of the forgotten ones: strokes inside -1..1
RUNES = {
    "eye": [[(-1, 0), (-.5, .42), (0, .55), (.5, .42), (1, 0)], [(-1, 0), (-.5, -.42), (0, -.55), (.5, -.42), (1, 0)], [(0, .28), (0, -.28)]],
    "sleep": [[(-1, .15), (-.5, -.25), (0, -.38), (.5, -.25), (1, .15)], [(-.62, -.3), (-.8, -.62)], [(0, -.42), (0, -.8)], [(.62, -.3), (.8, -.62)]],
    "moon": [_arc(0, 0, .9, 50, 310, 7), [(.1, .35), (.1, -.35)]],
    "tree": [[(0, -1), (0, 1)], [(-.7, .7), (0, 0), (.7, .7)], [(-.5, -.5), (0, -.1)]],
    "flame": [[(-.5, -.9), (-.65, -.2), (0, 1), (.65, -.2), (.5, -.9)], [(0, -.8), (0, 0)]],
    "star": [[(0, 1), (0, -1)], [(-.9, .25), (.9, -.25)], [(-.6, -.7), (.6, .7)]],
    "gate": [[(-.7, -.9), (-.7, .2), (0, .9), (.7, .2), (.7, -.9)], [(0, .3), (0, -.9)]],
}


def _sheet(f, role, bm, towards, **o):
    """Open skins have no inside: turns them to look `towards`."""
    made = f._add(role, bm, angle=60, **o)
    for i, s in enumerate(_each(made)):
        me = s["ob"].data
        want = Vector(towards) if i == 0 else Vector((-towards[0], towards[1], towards[2]))
        if sum((p.normal * p.area for p in me.polygons), Vector()).dot(want) < 0:
            me.flip_normals()
    return made


def rune(f, role, name, s, pos=(0, 0, 0), rot=(0, 0, 0), width=.2, thick=.1, **o):
    """Sign painted `thick` / 2 over a face that looks to the front, `s` = half its height."""
    bm, m = bmesh.new(), frame(pos, rot)
    for line in RUNES[name]:
        P = [Vector((x * s, y * s, -thick / 2)) for x, y in line]
        rows = []
        for i, p in enumerate(P):
            t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
            n = Vector((-t.y, t.x, 0)).normalized() * width * s / 2
            rows.append((bm.verts.new(m @ (p + n)), bm.verts.new(m @ (p - n))))
        for a, b in zip(rows, rows[1:]):
            bm.faces.new((a[0], a[1], b[1], b[0]))
    return _sheet(f, role, bm, m.to_3x3() @ Vector((0, 0, -1)), **o)


def vein(f, role, shapes, points, width, back=False, lift=.06, fine=3, **o):
    """A crack that follows the skin of `shapes`: points (x, y) as seen from the front (or from behind), thrown on the surface."""
    V, F = [], []
    for s in shapes:
        k = len(V)
        V += [v.co.copy() for v in s["ob"].data.vertices]
        F += [tuple(k + i for i in p.vertices) for p in s["ob"].data.polygons]
    tree, side = BVHTree.FromPolygons(V, F), 1 if back else -1
    P = []
    for i, (a, b) in enumerate(zip(points, points[1:])):
        wa, wb = (0 if j in (0, len(points) - 1) else width * (1 if j % 2 else .6) for j in (i, i + 1))
        P += [(Vector(a).lerp(Vector(b), k / fine), wa + (wb - wa) * k / fine) for k in range(fine)]
    P.append((Vector(points[-1]), 0))
    bm, rows = bmesh.new(), []
    for i, (p, w) in enumerate(P):
        t = P[min(i + 1, len(P) - 1)][0] - P[max(i - 1, 0)][0]
        n = Vector((-t.y, t.x)).normalized() * max(w, width * .08) / 2
        hits = [tree.ray_cast(Vector((q.x, q.y, side * 500)), Vector((0, 0, -side)))[0] for q in (p + n, p - n)]
        rows.append([bm.verts.new(h + Vector((0, 0, side * lift))) for h in hits] if all(hits) else None)
    for a, b in zip(rows, rows[1:]):
        if a and b:
            bm.faces.new((a[0], a[1], b[1], b[0]))
    return _sheet(f, role, bm, (0, 0, side), **o)


def clump(f, role, size, pos=(0, 0, 0), rot=(0, 0, 0), lobes=7, tris=140, seed=None, soft=1, **o):
    """A crown of leaves or a cushion of moss: fat lobes melted together round a middle, flat below. size = (wide, high, deep)."""
    rng = random.Random(f.rng.random() if seed is None else seed)
    w, h, d = (v / 2 for v in size)
    blobs = [((0, h * .1, 0), (w * .6, h * .85, d * .6))]
    for i in range(lobes - 1):
        a, r = math.tau * (i + rng.uniform(-.2, .2)) / (lobes - 1), rng.uniform(.38, .5)
        blobs.append(((math.cos(a) * w * (1 - r), h * rng.uniform(-.35, .1), math.sin(a) * d * (1 - r)), (w * r, h * rng.uniform(.55, .7), d * r)))
    return f.clay(role, blobs, tris=tris, soft=soft, pos=pos, rot=rot, **o)


def drip(f, role, x, y, z, long, r=.2, seg=5):
    """A tongue of moss, wax or vine hanging down."""
    return f.tube(role, [(x, y, z), (x + .04 * long, y - long * .55, z), (x, y - long, z)], [r, r * .8, 0], sides=seg, smooth=2, flat=.6)


def link(f, role, long, wide, r, pos=(0, 0, 0), rot=(0, 0, 0), sides=5, bend=3):
    """One chain link, `pos` = its middle, standing up and facing the front. long and wide are measured outside."""
    k, s = wide / 2 - r, long / 2 - wide / 2
    path = []
    for first, y in ((0, s), (180, -s)):
        for i in range(bend + 1):
            a = math.radians(first + 180 * i / bend)
            path.append((math.cos(a) * k, y + math.sin(a) * k))
    n = len(path)
    V, F = [], []
    for i, (x, y) in enumerate(path):
        t = Vector((path[(i + 1) % n][0] - path[i - 1][0], path[(i + 1) % n][1] - path[i - 1][1], 0)).normalized()
        out = Vector((t.y, -t.x, 0))
        for j in range(sides):
            a = math.tau * j / sides
            V.append(Vector((x, y, 0)) + out * math.cos(a) * r + Vector((0, 0, math.sin(a) * r)))
    for i in range(n):
        for j in range(sides):
            q, w = (i + 1) % n, (j + 1) % sides
            F.append((i * sides + j, i * sides + w, q * sides + w, q * sides + j))
    m = frame(pos, rot)
    return f.mesh(role, [tuple(m @ v) for v in V], F)
