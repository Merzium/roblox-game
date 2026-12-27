"""Forge: the Blender side of every sculpted model of the game (real Blender through the `bpy` module, no window).

You model in ROBLOX space: +X = the model's right, +Y = up, -Z = front, y 0 = ground, 1 unit = 1 stud, degrees.
A model is made of pieces: everything with the same limb + role + stage + look ends up in one mesh. A piece keeps one
colour (the game retints it for golden, crystal...) and its vertices carry the shade: ambient occlusion, a soft gradient
from the ground up and any lighter or darker tone inside the piece.

    f = Forge("Rootshade", {"P": "6B4A3A", "S": "A07A52", "A": "4FE0B4", "G": "8CFFD8"})
    f.limb("Head", (0, 3, 0), "gaze;sway,0,0,1,0.9,0.1")
    f.clay("P", [((0, 3.4, 0), (1, .9, .9)), ((0, 3, -.5), .6)])
    with f.pair("Arm", (.9, 2.6, 0)):          # model the right side (+X); the left one is mirrored
        f.tube("P", [(.9, 2.6, 0), (1.5, 1.9, -.2), (1.4, 1, -.6)], [.3, .24, .16])
    with f.stage(3): ...                        # exists from the third look on
    f.finish(tris=900)                          # bake, export assets/meshes/<name>.json + assets/blender/<name>.glb
"""
import base64, contextlib, json, math, os, random, struct, sys
import bpy, bmesh
from mathutils import Euler, Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.environ.get("FORGE_OUT") or os.path.join(ROOT, "out", "blender")
ROLES = {"P": "Primary", "S": "Secondary", "A": "Accent", "G": "Glow", "E": "Eye"}
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # (x, y, z) -> (x, -z, y)


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def lin(c):
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c)


def frame(pos=(0, 0, 0), rot=(0, 0, 0)):
    """Same order as Kit:frame in Luau: CFrame.new(pos) * CFrame.Angles(x, y, z)."""
    m = Matrix.Translation(Vector(pos))
    for a, axis in zip(rot, "XYZ"):
        m = m @ Matrix.Rotation(math.radians(a), 4, axis)
    return m


def aim(a, b, roll=0):
    """Frame at `a` whose +Y points to `b`."""
    a, b = Vector(a), Vector(b)
    q = Vector((0, 1, 0)).rotation_difference((b - a).normalized())
    return Matrix.Translation(a) @ q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(roll), 4, "Y")


def spline(points, n):
    """Catmull-Rom through the points: n samples per span. Works for vectors and for plain numbers."""
    P = [Vector(p) if hasattr(p, "__len__") else p for p in points]
    if len(P) < 3 or n <= 1:
        return P
    out = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(n):
            t = k / n
            out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) * .5)
    return out + [P[-1]]


class Forge:
    def __init__(self, name, palette=None, float=None, seed=1, ground=0.78, wear=0.05):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name, self.palette, self.float = name, dict(palette or {}), float
        self.ground, self.wear = ground, wear  # shade at the feet; random variation between faces
        self.rng = random.Random(seed)
        self._limb, self._stage, self._mirror, self._alpha, self._neon = "Body", 1, False, 0, None
        self.pivots, self.moves, self.shapes = {}, {}, []
        self.stats = None

    # ------------------------------------------------------------ structure
    def limb(self, name, pivot=(0, 0, 0), move=None):
        self._limb = name
        self.pivots[name] = tuple(pivot)
        if move:
            self.moves[name] = move

    @contextlib.contextmanager
    def pair(self, limb=None, pivot=(0, 0, 0), move=None):
        """Mirrored geometry. With a limb name it becomes two limbs, <limb>L and <limb>R, each with its pivot and movement."""
        before = self._limb
        self._mirror = limb or True
        if limb:
            x, y, z = pivot
            self.pivots[limb + "R"], self.pivots[limb + "L"] = (x, y, z), (-x, y, z)
            if move:
                self.moves[limb + "R"], self.moves[limb + "L"] = move, self._flip(move)
        yield
        self._mirror, self._limb = False, before

    @staticmethod
    def _flip(move):
        out = []
        for one in move.split(";"):
            f = one.split(",")
            if len(f) > 1:
                for i in ([1] if f[0] in ("bob", "glitch", "blink") else [2, 3]):
                    f[i] = "%g" % -float(f[i])
            out.append(",".join(f))
        return ";".join(out)

    @contextlib.contextmanager
    def stage(self, n):
        before, self._stage = self._stage, n
        yield
        self._stage = before

    @contextlib.contextmanager
    def look(self, alpha=0, neon=None):
        """alpha = transparency of the pieces inside. neon forces or forbids the glowing material."""
        before = self._alpha, self._neon
        self._alpha, self._neon = alpha, neon
        yield
        self._alpha, self._neon = before

    # ------------------------------------------------------------ registering geometry
    def _add(self, role, bm, name=None, angle=38, shade=1.0, flat=False):
        """bm is already in Roblox space. role: "P" or "P:FFAA00" (own colour). shade: lighter or darker than its colour."""
        key, own = role[0], role[2:]
        bm.normal_update()  # rotating leaves stale normals, and recalc would trust them and turn the shape inside out
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        sides = [(False, self._limb)]
        if self._mirror:
            named = isinstance(self._mirror, str)
            sides = [(False, self._mirror + "R" if named else self._limb), (True, self._mirror + "L" if named else self._limb)]
        made = []
        for flip, limb in sides:
            c = bm.copy()
            if flip:
                bmesh.ops.scale(c, vec=(-1, 1, 1), verts=c.verts)
                bmesh.ops.reverse_faces(c, faces=c.faces)
            me = bpy.data.meshes.new(self.name)
            c.to_mesh(me)
            c.free()
            ob = bpy.data.objects.new(self.name, me)
            bpy.context.collection.objects.link(ob)
            shape = dict(ob=ob, limb=limb, role=key, color=own or self.palette.get(key, "2A2238"), stage=self._stage, alpha=self._alpha,
                         neon=(key == "G") if self._neon is None else self._neon, name=name, angle=angle, shade=shade, flat=flat)
            self.shapes.append(shape)
            made.append(shape)
        bm.free()
        return made[0] if len(made) == 1 else made

    def _modify(self, bm, *mods):
        """Runs real Blender modifiers over a bmesh: ("BEVEL", {"width": .1}), ("SUBSURF", {...}), ("REMESH", ...), ("BOOLEAN", ...)."""
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("tmp", me)
        bpy.context.collection.objects.link(ob)
        for kind, props in mods:
            m = ob.modifiers.new(kind, kind)
            for k, v in props.items():
                setattr(m, k, v)
        bpy.context.view_layer.update()
        done = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        out = bmesh.new()
        out.from_mesh(done)
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(done)
        return out

    # ------------------------------------------------------------ shapes
    def box(self, role, size, pos=(0, 0, 0), rot=(0, 0, 0), bevel=.08, seg=1, taper=1, **o):
        """taper: size of the top compared with the bottom, a number or (x, z)."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        tx, tz = taper if hasattr(taper, "__len__") else (taper, taper)
        for v in bm.verts:
            if v.co.y > 0:
                v.co.x *= tx
                v.co.z *= tz
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        if bevel:
            bm = self._modify(bm, ("BEVEL", dict(width=min(bevel, min(size) * .45), segments=seg, limit_method="NONE")))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def ball(self, role, size, pos=(0, 0, 0), rot=(0, 0, 0), seg=12, rings=8, **o):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=.5, matrix=Matrix.Rotation(math.pi / 2, 4, "X"))
        bmesh.ops.scale(bm, vec=size if hasattr(size, "__len__") else (size,) * 3, verts=bm.verts)
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def lathe(self, role, profile, pos=(0, 0, 0), rot=(0, 0, 0), sides=12, folds=0, fold=0, torn=0, squash=1, smooth=1, **o):
        """Turned round Y. profile = [(radius, y)...] from bottom to top. folds + fold: waves of cloth, strongest at the bottom.
        torn: how far (studs) the hem hangs unevenly. squash: depth compared with width. smooth: spline samples per span."""
        prof = [tuple(p) for p in (spline([Vector((r, y, 0)) for r, y in profile], smooth) if smooth > 1 else [Vector((r, y, 0)) for r, y in profile])]
        bm = bmesh.new()
        n = max(sides, folds * 4 if folds else 0)
        low, high = min(p[1] for p in prof), max(p[1] for p in prof)
        rows = []
        for r, y, _ in prof:
            down = 1 - (y - low) / max(high - low, 1e-6)
            if r < 1e-4:
                rows.append([bm.verts.new((0, y, 0))])
                continue
            row = []
            for i in range(n):
                a = 2 * math.pi * i / n
                k = r * (1 + (fold * down * math.cos(a * folds) if folds else 0))
                drop = torn * down ** 6 * (.5 + .5 * math.sin(a * 5 + 1.3) * math.cos(a * 3)) if torn else 0
                row.append(bm.verts.new((math.cos(a) * k, y - drop, math.sin(a) * k * squash)))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(n):
                j = (i + 1) % n
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    bm.faces.new((a[0], b[i], b[j]))
                elif len(b) == 1:
                    bm.faces.new((a[i], b[0], a[j]))
                else:
                    bm.faces.new((a[i], b[i], b[j], a[j]))
        for row in (rows[0], rows[-1]):
            if len(row) > 1:
                bm.faces.new(row)
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def cyl(self, role, r, h, pos=(0, 0, 0), rot=(0, 0, 0), sides=12, top=None, bevel=.05, **o):
        """Stands on `pos`. top = radius up there (0 = cone)."""
        t, b = r if top is None else top, min(bevel, h * .3, r * .5)
        prof = [(r - b, 0), (r, b)] if b else [(r, 0)]
        prof += [(0, h)] if t == 0 else ([(t, h - b), (max(t - b, .01), h)] if b else [(t, h)])
        return self.lathe(role, prof, pos, rot, sides, **o)

    def tube(self, role, points, radii, sides=8, smooth=3, flat=1, twist=0, **o):
        """Tapering limb along a curve: horns, roots, tails, arms, tentacles. radii: a number or one per point (0 = sharp end).
        flat: thickness compared with width."""
        radii = list(radii) if hasattr(radii, "__len__") else [radii] * len(points)
        P, R = spline(points, smooth), spline(radii, smooth) if len(points) > 2 else radii
        bm = bmesh.new()
        rows, up = [], None
        for i, p in enumerate(P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            side = (up.cross(t) if up else (Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))).cross(t)).normalized()
            up = t.cross(side).normalized()
            r = max(R[min(i, len(R) - 1)], 0)
            if r < .012 and i in (0, len(P) - 1):
                rows.append([bm.verts.new(p)])
                continue
            a0 = math.radians(twist) * i / max(len(P) - 1, 1)
            rows.append([bm.verts.new(p + (side * math.cos(a0 + 2 * math.pi * k / sides) + up * math.sin(a0 + 2 * math.pi * k / sides) * flat) * max(r, .012)) for k in range(sides)])
        for a, b in zip(rows, rows[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                if len(a) == 1 and len(b) > 1:
                    bm.faces.new((a[0], b[j], b[i]))
                elif len(b) == 1 and len(a) > 1:
                    bm.faces.new((a[i], a[j], b[0]))
                elif len(a) > 1:
                    bm.faces.new((a[i], a[j], b[j], b[i]))
        for row in (rows[0], rows[-1]):
            if len(row) > 1:
                bm.faces.new(row)
        return self._add(role, bm, **o)

    def plate(self, role, outline, thick=.15, pos=(0, 0, 0), rot=(0, 0, 0), bevel=.04, dome=0, **o):
        """A flat shape cut out of a sheet: outline [(x, y)...] seen from the front. Blades, feathers, wings, masks, runes, cloth.
        dome: how far the middle bulges to the front."""
        bm = bmesh.new()
        face = bm.faces.new([bm.verts.new((x, y, -thick / 2)) for x, y in outline])
        cx, cy = sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline)
        if dome:
            mid = bmesh.ops.poke(bm, faces=[face])["verts"][0]
            mid.co = Vector((cx, cy, -thick / 2 - dome))
        geom = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))["geom"]
        for v in geom:
            if isinstance(v, bmesh.types.BMVert):
                v.co.z = thick / 2
        if bevel:
            bm = self._modify(bm, ("BEVEL", dict(width=min(bevel, thick * .45), segments=1, limit_method="ANGLE", angle_limit=math.radians(50))))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def ring(self, role, R, r, pos=(0, 0, 0), rot=(0, 0, 0), seg=20, sides=6, start=0, end=360, flat=1, **o):
        """Torus facing the front (like a halo behind a head); turn it with rot. start/end leave it open."""
        full = end - start >= 359.9
        bm = bmesh.new()
        rows = []
        for i in range(seg if full else seg + 1):
            a = math.radians(start + (end - start) * i / seg)
            out = Vector((math.cos(a), math.sin(a), 0))
            rows.append([bm.verts.new(out * (R + math.cos(2 * math.pi * (k + .5) / sides) * r) + Vector((0, 0, math.sin(2 * math.pi * (k + .5) / sides) * r * flat))) for k in range(sides)])
        for i in range(len(rows) if full else len(rows) - 1):
            a, b = rows[i], rows[(i + 1) % len(rows)]
            for k in range(sides):
                bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        if not full:
            bm.faces.new(rows[0])
            bm.faces.new(rows[-1])
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def crystal(self, role, r, h, pos=(0, 0, 0), rot=(0, 0, 0), sides=6, tip=.35, waist=1.12, **o):
        """Grows from `pos` along +Y before rotating. Always faceted."""
        return self.lathe(role, [(r * .8, 0), (r * waist, h * (1 - tip) * .55), (r * .92, h * (1 - tip)), (0, h)], pos, rot, sides, angle=1, **o)

    def rock(self, role, size, pos=(0, 0, 0), rot=(0, 0, 0), seed=None, chips=16, **o):
        """Convex boulder with flat chipped faces; `chips` = how many corners."""
        rng = random.Random(self.rng.random() if seed is None else seed)
        bm = bmesh.new()
        for i in range(chips):  # points spread over a ball, pushed in and out
            y = 1 - 2 * (i + .5) / chips
            a, q = i * 2.39996 + rng.uniform(-.3, .3), math.sqrt(1 - y * y)
            k = rng.uniform(.8, 1.08) * .5
            bm.verts.new((math.cos(a) * q * k, max(y * k, -.42), math.sin(a) * q * k))
        hull = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=[g for g in hull["geom_interior"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
        bmesh.ops.scale(bm, vec=size if hasattr(size, "__len__") else (size,) * 3, verts=bm.verts)
        bm = self._modify(bm, ("BEVEL", dict(width=min(size if hasattr(size, "__len__") else [size]) * .03, segments=1, limit_method="ANGLE", angle_limit=math.radians(25))))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, angle=20, **o)

    def clay(self, role, blobs, tris=220, voxel=None, soft=6, cut=(), pos=(0, 0, 0), rot=(0, 0, 0), rough=0, **o):
        """Sculpted flesh: blobs melt into one skin (voxel remesh + smoothing + decimate).
        blobs: (position, radius) | (position, (rx, ry, rz)) | (position, (rx, ry, rz), rotation) | [p0, p1, r0, r1] (a thick stroke).
        cut: same list, carved out (eye sockets, mouths, hollows). rough: noise in studs (bark, stone)."""
        def solid(list_, grow=0):
            bm = bmesh.new()
            for b in list_:
                if isinstance(b, list):
                    p0, p1, r0, r1 = Vector(b[0]), Vector(b[1]), b[2], b[3]
                    n = max(2, int((p1 - p0).length / (min(r0, r1) * .5)) + 1)
                    for i in range(n + 1):
                        t = i / n
                        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r0 + (r1 - r0) * t + grow, matrix=Matrix.Translation(p0.lerp(p1, t)))
                else:
                    r = b[1] if hasattr(b[1], "__len__") else (b[1],) * 3
                    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1, matrix=frame(b[0], b[2] if len(b) > 2 else (0, 0, 0)) @ Matrix.Diagonal((r[0] + grow, r[1] + grow, r[2] + grow, 1)))
            return bm
        body = solid(blobs)
        size = [max(v.co[i] for v in body.verts) - min(v.co[i] for v in body.verts) for i in range(3)]
        vox = voxel or max(size) / 34
        bm = self._modify(body, ("REMESH", dict(mode="VOXEL", voxel_size=vox)), ("SMOOTH", dict(factor=.6, iterations=soft)))
        if cut:
            hole = self._modify(solid(cut), ("REMESH", dict(mode="VOXEL", voxel_size=vox)))
            me = bpy.data.meshes.new("cut")
            hole.to_mesh(me)
            hole.free()
            ob = bpy.data.objects.new("cut", me)
            bpy.context.collection.objects.link(ob)
            bm = self._modify(bm, ("BOOLEAN", dict(operation="DIFFERENCE", object=ob, solver="EXACT")), ("SMOOTH", dict(factor=.4, iterations=1)))
            bpy.data.objects.remove(ob)
        if rough:
            for v in bm.verts:
                v.co += v.normal * noise.noise(v.co * 1.7) * rough
        now = sum(len(f.verts) - 2 for f in bm.faces)
        bm = self._modify(bm, ("DECIMATE", dict(ratio=min(1, tris / max(now, 1)))))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, angle=o.pop("angle", 75), **o)

    def carve(self, target, size, pos, rot=(0, 0, 0), shape="box"):
        """Boolean cut in a shape returned by any of the functions above (not in mirrored ones)."""
        bm = bmesh.new()
        if shape == "box":
            bmesh.ops.create_cube(bm, size=1)
        else:
            bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.5)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        bm.transform(frame(pos, rot))
        me = bpy.data.meshes.new("cut")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("cut", me)
        bpy.context.collection.objects.link(ob)
        src = bmesh.new()
        src.from_mesh(target["ob"].data)
        out = self._modify(src, ("BOOLEAN", dict(operation="DIFFERENCE", object=ob, solver="EXACT")))
        out.to_mesh(target["ob"].data)
        out.free()
        bpy.data.objects.remove(ob)
        return target

    def mesh(self, role, verts, faces, **o):
        bm = bmesh.new()
        V = [bm.verts.new(v) for v in verts]
        for f in faces:
            bm.faces.new([V[i] for i in f])
        return self._add(role, bm, **o)

    def eye(self, d, pos, iris="FFB020", white="F6EFE2", rot=(0, 0, 0), pupil=.45, slit=True):
        """Globe, iris and pupil looking to the front."""
        m = frame(pos, rot)
        def at(z):
            return tuple(m @ Vector((0, 0, z)))
        self.ball("E:" + white, d, pos, rot, seg=10, rings=7, name="Globe")
        self.ball("E:" + iris, (d * .66, d * .66, d * .3), at(-d * .4), rot, seg=10, rings=5, name="Iris")
        self.ball("E:0B0812", (d * (.14 if slit else pupil * .7), d * pupil, d * .16), at(-d * .53), rot, seg=8, rings=5, name="Pupil")

    def eyeball(self, d, pos, iris="FFB020", white="F6EFE2", rot=(0, 0, 0), size=.62, slit=True, seg=9, rings=6):
        """Like `eye` for half the triangles: globe with a domed iris (`size` of the globe) and pupil on it."""
        m = frame(pos, rot)
        at = lambda z: tuple(m @ Vector((0, 0, -z * d)))
        low = .485 * math.sqrt(1 - size * size)
        self.ball("E:" + white, d, pos, rot, seg=seg, rings=rings, name="Globe")
        self.dome("E:" + iris, d * size * .5, d * (.54 - low), at(low), rot, seg=max(seg - 1, 6), name="Iris")
        self.dome("E:0B0812", (d * size * (.16 if slit else .3), d * size * (.38 if slit else .3)), d * .05, at(.51), rot, seg=6, name="Pupil")

    def spike(self, role, base, tip, r, sides=4, belly=0, **o):
        """The cheapest horn, ray, thorn or flame: a cone, or a long diamond when belly (0..1) says where it is widest."""
        a, b = Vector(base), Vector(tip)
        return self.tube(role, [a, a.lerp(b, belly), b] if belly else [a, b], [0, r, 0] if belly else [r, 0], sides=sides, smooth=1, angle=o.pop("angle", 20), **o)

    def dome(self, role, r, h, pos=(0, 0, 0), rot=(0, 0, 0), seg=8, **o):
        """A button that bulges to the front by h: irises, rivets, cheeks, spots. r: a number or (x, y)."""
        rx, ry = r if hasattr(r, "__len__") else (r, r)
        bm = bmesh.new()
        rows = [[bm.verts.new((math.cos(2 * math.pi * i / seg) * rx * k, math.sin(2 * math.pi * i / seg) * ry * k, z)) for i in range(seg)] for k, z in ((1, 0), (.66, -h * .75))]
        tip = bm.verts.new((0, 0, -h))
        bm.faces.new(rows[0])
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rows[0][i], rows[0][j], rows[1][j], rows[1][i]))
            bm.faces.new((rows[1][i], rows[1][j], tip))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **dict(dict(angle=80), **o))

    def mask(self, role, outline, depth=.4, back=.12, rings=3, pos=(0, 0, 0), rot=(0, 0, 0), centre=(0, 0), **o):
        """A curved shell seen from the front: outline [(x, y)...] at z 0, bulging to -Z by `depth` towards `centre`. Faces, shields, masks."""
        bm = bmesh.new()
        cx, cy = centre
        rows = [[bm.verts.new((x, y, back)) for x, y in outline]]
        for i in range(rings):
            k = math.cos(math.pi / 2 * i / rings)
            z = -depth * math.sin(math.pi / 2 * i / rings)
            rows.append([bm.verts.new((cx + (x - cx) * k, cy + (y - cy) * k, z)) for x, y in outline])
        tip = bm.verts.new((cx, cy, -depth))
        n = len(outline)
        bm.faces.new(rows[0])
        for a, b in zip(rows, rows[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        for i in range(n):
            bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], tip))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **dict(dict(angle=60), **o))

    def cloak(self, role, profile, pos=(0, 0, 0), rot=(0, 0, 0), open=70, cols=12, thick=.12, folds=0, fold=0, torn=0, squash=1, **o):
        """Like `lathe` but a sheet of cloth open at the front. profile = [(radius, y)...] from the hem up.
        open: degrees of the gap, a number or (at the hem, at the top)."""
        a, b = open if hasattr(open, "__len__") else (open, open)
        low, high = min(p[1] for p in profile), max(p[1] for p in profile)
        bm = bmesh.new()
        skins = []
        for inset in (0, thick):
            rows = []
            for r, y in profile:
                up = (y - low) / max(high - low, 1e-6)
                gap = a + (b - a) * up
                row = []
                for i in range(cols + 1):
                    w = math.radians(-90 + gap / 2 + (360 - gap) * i / cols)
                    k = r * (1 + fold * (1 - up * .7) * math.cos(w * folds)) - inset
                    drop = torn * (1 - up) ** 6 * (i % 2) * (.6 + .4 * math.sin(i * 2.1))
                    row.append(bm.verts.new((math.cos(w) * k, y - drop, math.sin(w) * k * squash)))
                rows.append(row)
            skins.append(rows)
        out, inn = skins
        n = len(profile)
        for i in range(n - 1):
            for j in range(cols):
                bm.faces.new((out[i][j], out[i + 1][j], out[i + 1][j + 1], out[i][j + 1]))
                bm.faces.new((inn[i][j], inn[i][j + 1], inn[i + 1][j + 1], inn[i + 1][j]))
            for j in (0, cols):
                bm.faces.new((out[i][j], out[i + 1][j], inn[i + 1][j], inn[i][j]))
        for j in range(cols):
            for i in (0, n - 1):
                bm.faces.new((out[i][j], out[i][j + 1], inn[i][j + 1], inn[i][j]))
        bm.transform(frame(pos, rot))
        return self._add(role, bm, **o)

    def paw(self, role, s, pos, rot=(0, 0, 0), curl=.5, fingers=3, thumb=1, spread=1, sharp=.35, **o):
        """Chunky hand: the wrist is at pos, fingers point to -Z before rotating, the palm looks down (-Y).
        curl: 0 open .. 1 fist. thumb: side it is on (1 = +X, -1, 0 = none). sharp: width of the fingertips."""
        m = frame(pos, rot)
        at = lambda x, y, z: tuple(m @ Vector((x * s, y * s, z * s)))
        self.tube(role, [at(0, 0, .04), at(0, 0, -.68)], [.3 * s, .46 * s], sides=6, smooth=1, flat=.55, **o)
        for i in range(fingers):
            x = (i - (fingers - 1) / 2) * .8 / fingers
            long = 1 - abs(x) * .5
            self.tube(role, [at(x, 0, -.6), at(x * 1.35 * spread, -.12 * curl, -.6 - .42 * long), at(x * 1.6 * spread, -.1 - .62 * curl, -.6 - (.85 - .5 * curl) * long)], [.15 * s, .15 * s, .15 * s * sharp], sides=4, smooth=1, **o)
        if thumb:
            self.tube(role, [at(.3 * thumb, 0, -.25), at(.62 * thumb, -.12, -.5), at(.62 * thumb, -.3 * curl - .12, -.85)], [.15 * s, .14 * s, .15 * s * sharp], sides=4, smooth=1, **o)

    # ------------------------------------------------------------ cheap parts of creatures (few triangles, made to be repeated)
    def feather(self, role, base, tip, width, bend=(0, 0, 0), thick=.28, stem=.5, **o):
        """Ridged blade from base to tip that shows its face to the front: feathers, flames, rays, petals. About 22 triangles.
        bend: how far the middle leaves the straight line. stem: width at the base compared with the widest place."""
        a, b, c = Vector(base), Vector(tip), Vector(bend)
        return self.tube(role, [a, a.lerp(b, .35) + c * .8, a.lerp(b, .75) + c * .7, b], [width * .5 * stem, width * .5, width * .4, 0],
                         sides=4, smooth=1, flat=thick, angle=o.pop("angle", 18), **o)

    def hand(self, role, pos, to, size=1, spread=.5, curl=(0, -.35, 0), claw=None, **o):
        """Fat palm at pos and three thick fingers towards the direction `to`. claw: another role for the finger tips."""
        p, d = Vector(pos), Vector(to).normalized()
        side = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((0, 0, 1))).normalized()
        self.ball(role, size * .78, pos, seg=7, rings=5, **o)
        for k in (-1, 0, 1):
            a = p + side * (k * .26 * size)
            b = a + d * (.55 * size) + side * (k * spread * .3 * size)
            c = b + d * (.42 * size) + Vector(curl) * size
            self.tube(role, [a, b, c], [.19 * size, .19 * size, .12 * size if claw else 0], sides=5, smooth=1, **o)
            if claw:
                self.tube(claw, [b.lerp(c, .8), c + (c - b) * .5], [.16 * size, 0], sides=4, smooth=1)

    def peep(self, d, pos, iris="G", white="E:F6EFE2", rot=(0, 0, 0), pupil="E:0B0812", slit=.5, sides=10):
        """Eye for tight budgets: a shallow dome, iris and pupil looking to the front (about 90 triangles)."""
        m = frame(pos, rot)
        up = .2 if white else 0
        if white:
            self.dome(white, d * .5, d * .3, pos, rot, seg=sides)
        self.dome(iris, d * .34, d * .12, tuple(m @ Vector((0, 0, -d * up))), rot, seg=sides)
        if pupil:
            self.dome(pupil, (d * .22 * slit, d * .22), d * .09, tuple(m @ Vector((0, 0, -d * (up + .08)))), rot, seg=6)

    def lid(self, role, d, pos, rot=(0, 0, 0), sides=10, **o):
        """Half shell over an eyeball of diameter d. rot x < 0 closes it over the front, z gives it a mood."""
        r = d * .54
        return self.lathe(role, [(r, 0), (r * .86, r * .5), (r * .5, r * .86), (0, r)], pos, rot, sides, **o)

    # ------------------------------------------------------------ bake + export
    def _pieces(self):
        groups = {}
        for s in self.shapes:
            key = (s["stage"], s["limb"], s["role"], s["neon"], s["alpha"], s["name"] or "", s["color"] if s["role"] == "E" else "")
            groups.setdefault(key, []).append(s)
        return groups

    def finish(self, tris=900, solid=None, extra=None):
        """Bakes and exports. tris = ceiling for the whole model with every stage on; more is decimated away.
        solid: colliders for a map prop, [(size, position, rotation?)...]. extra: anything else the game should read."""
        assert self.shapes, "nothing modelled"
        def count(me):
            return sum(p.loop_total - 2 for p in me.polygons)
        total = sum(count(s["ob"].data) for s in self.shapes)
        raw = total
        if total > tris:
            for s in self.shapes:
                n = count(s["ob"].data)
                if n > 24:
                    bm = bmesh.new()
                    bm.from_mesh(s["ob"].data)
                    bm = self._modify(bm, ("DECIMATE", dict(ratio=max(.12, (tris / total) * .97))))
                    bm.to_mesh(s["ob"].data)
                    bm.free()
        # occlusion: everything of the first looks darkens everything
        verts, faces = [], []
        for s in self.shapes:
            if s["alpha"] < .3 and not s["neon"]:
                k = len(verts)
                verts += [v.co.copy() for v in s["ob"].data.vertices]
                faces += [tuple(k + i for i in p.vertices) for p in s["ob"].data.polygons]
        tree = BVHTree.FromPolygons(verts, faces) if faces else None
        allv = [v.co for s in self.shapes for v in s["ob"].data.vertices]
        lo, hi = Vector([min(v[i] for v in allv) for i in range(3)]), Vector([max(v[i] for v in allv) for i in range(3)])
        reach = max(hi - lo) * .22
        rays = []
        for i in range(20):
            z = (i + .5) / 20
            a = i * 2.39996
            rays.append(Vector((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z)))

        def occlusion(p, n):
            if not tree:
                return 1
            q = Vector((0, 0, 1)).rotation_difference(n)
            hit = 0
            for r in rays:
                d = tree.ray_cast(p + n * .02 * max(1, reach), q @ r, reach)[3]
                if d is not None:
                    hit += 1 - d / reach
            return 1 - hit / len(rays) * .85

        pieces, done = [], 0
        for key, shapes in sorted(self._pieces().items(), key=lambda kv: (kv[0][0], kv[0][1], kv[0][2], str(kv[0]))):
            stage, limb, role, neon, alpha, name, _ = key
            tones = [tuple(v * s["shade"] for v in hexrgb(s["color"])) for s in shapes]
            base = tuple(min(1, max(t[i] for t in tones)) for i in range(3))
            V, C, T, seen = [], [], [], {}
            for s, tone in zip(shapes, tones):
                me = s["ob"].data
                me.set_sharp_from_angle(angle=math.radians(s["angle"])) if not s["flat"] else me.shade_flat()
                me.calc_loop_triangles()
                normals = me.corner_normals
                ao = {}
                for t in me.loop_triangles:
                    if t.area < 1e-7:
                        continue
                    tri = []
                    for li in t.loops:
                        vi = me.loops[li].vertex_index
                        n = normals[li].vector
                        k = (id(s), vi, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                        if k not in seen:
                            co = me.vertices[vi].co
                            shade = 1
                            if not neon:
                                ak = k[1:]
                                if ak not in ao:
                                    ao[ak] = occlusion(co, n)
                                h = (co.y - lo.y) / max(hi.y - lo.y, 1e-6)
                                shade = ao[ak] * (self.ground + (1 - self.ground) * min(1, h * 1.6)) * (1 + self.wear * noise.noise(co * 2.3)) * (1.0 if n.y > -.3 else .9)
                            seen[k] = len(V)
                            V.append(tuple(co))
                            C.append(tuple(min(255, max(0, round(255 * min(1, (tone[i] / base[i] if base[i] > .004 else 1)) * shade))) for i in range(3)))
                        tri.append(seen[k])
                    if len(set(tri)) == 3:
                        T.append(tuple(tri))
            if not T:
                continue
            assert len(V) < 60000 and len(T) < 20000, f"{self.name} {limb}: too many triangles for one mesh"
            a = [min(v[i] for v in V) for i in range(3)]
            b = [max(v[i] for v in V) for i in range(3)]
            size = [max(b[i] - a[i], .01) for i in range(3)]
            data = struct.pack("<HH", len(V), len(T))
            data += b"".join(struct.pack("<HHH", *(round((v[i] - a[i]) / size[i] * 65535) for i in range(3))) for v in V)
            data += b"".join(bytes(c) for c in C)
            data += b"".join(struct.pack("<HHH", *t) for t in T)
            pieces.append(dict(limb=limb, role=ROLES[role], stage=stage, color="%02X%02X%02X" % tuple(round(v * 255) for v in base), neon=neon, alpha=alpha,
                               name=name or limb, pos=[round((a[i] + b[i]) / 2, 4) for i in range(3)], size=[round(v, 4) for v in size],
                               data=base64.b64encode(data).decode(), _v=V, _c=C, _t=T))
            done += len(T)
        doc = dict(name=self.name, float=self.float, pivots={k: list(v) for k, v in self.pivots.items()}, moves=self.moves,
                   base={ROLES[k]: v for k, v in self.palette.items() if k in "PSAG"}, solid=[dict(size=list(s[0]), pos=list(s[1]), rot=list(s[2]) if len(s) > 2 else [0, 0, 0]) for s in solid or []],
                   box=[[round(v, 3) for v in lo], [round(v, 3) for v in hi]], tris=done, extra=extra)
        self._scene(pieces)
        os.makedirs(os.path.join(ROOT, "assets", "meshes"), exist_ok=True)
        with open(os.path.join(ROOT, "assets", "meshes", self.name + ".json"), "w") as fh:
            json.dump(dict(doc, pieces=[{k: v for k, v in p.items() if k[0] != "_"} for p in pieces]), fh, separators=(",", ":"))
        self._glb()
        self.stats = dict(name=self.name, tris=done, modelled=raw, pieces=len(pieces), height=round(hi.y - lo.y, 2), width=round(hi.x - lo.x, 2))
        print("forged", json.dumps(self.stats))
        return self

    def _scene(self, pieces):
        """Final geometry as clean Blender objects with a vertex colour layer: what the .glb and the renders show."""
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob)
        self.final = []
        for i, p in enumerate(pieces):
            me = bpy.data.meshes.new(f"{self.name}__{i + 1}")
            me.from_pydata([tuple(TO_BLENDER @ Vector(v)) for v in p["_v"]], [], p["_t"])
            col = me.color_attributes.new("Color", "BYTE_COLOR", "POINT")
            base = hexrgb(p["color"])
            for j, c in enumerate(p["_c"]):
                col.data[j].color_srgb = tuple(base[k] * c[k] / 255 for k in range(3)) + (1,)
            me.shade_smooth()
            mat = bpy.data.materials.new(f"{p['role']}{i}")
            mat.use_nodes = True
            nt = mat.node_tree
            bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            at = nt.nodes.new("ShaderNodeVertexColor")
            at.layer_name = "Color"
            nt.links.new(at.outputs["Color"], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = .55
            bsdf.inputs["Alpha"].default_value = 1 - p["alpha"]
            if p["neon"]:
                nt.links.new(at.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = 2.2
            me.materials.append(mat)
            ob = bpy.data.objects.new(me.name, me)
            ob["stage"] = p["stage"]
            bpy.context.collection.objects.link(ob)
            self.final.append(ob)

    def _glb(self):
        path = os.path.join(ROOT, "assets", "blender")
        os.makedirs(path, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(path, self.name + ".glb"), export_format="GLB", export_apply=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False)

    # ------------------------------------------------------------ pictures
    def render(self, views=("hero", "back"), stage=4, size=420, samples=20, tag="", sky="3A3352"):
        """Draws the finished model; call it after finish(). views: hero, front, side, back, top or (yaw, pitch)."""
        sc = bpy.context.scene
        sc.render.engine = "CYCLES"
        sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.device = samples, True, "CPU"
        sc.cycles.max_bounces = 3
        sc.render.threads_mode, sc.render.threads = "FIXED", 2
        sc.render.resolution_x = sc.render.resolution_y = size
        sc.view_settings.view_transform = "Standard"
        for ob in self.final:
            ob.hide_render = ob["stage"] > stage
        world = bpy.data.worlds.new("w")
        sc.world = world
        world.use_nodes = True
        bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
        bg.inputs[0].default_value, bg.inputs[1].default_value = lin(hexrgb(sky)) + (1,), 1.5
        for e, rot in ((4.2, (50, 0, 150)), (1.6, (60, 0, -70))):
            l = bpy.data.lights.new("sun", "SUN")
            l.energy, l.angle = e, .1
            lo = bpy.data.objects.new("sun", l)
            lo.rotation_euler = [math.radians(v) for v in rot]
            bpy.context.collection.objects.link(lo)
        pts = [v.co for ob in self.final if not ob.hide_render for v in ob.data.vertices]
        a, b = Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])
        mid, rad = (a + b) / 2, (b - a).length / 2
        cam = bpy.data.cameras.new("c")
        cam.angle = math.radians(32)
        cam.clip_end = 5000
        co = bpy.data.objects.new("c", cam)
        bpy.context.collection.objects.link(co)
        sc.camera = co
        named = dict(hero=(28, 12), front=(0, 4), side=(90, 6), back=(205, 14), top=(20, 60))
        os.makedirs(OUT, exist_ok=True)
        out = []
        for v in views:
            yaw, pitch = named[v] if isinstance(v, str) else v
            y, q = math.radians(yaw), math.radians(pitch)
            d = Vector((math.sin(y) * math.cos(q), math.cos(y) * math.cos(q), math.sin(q)))  # the front looks to +Y in Blender
            co.location = mid + d * rad / math.sin(cam.angle / 2) * .94
            co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
            path = os.path.join(OUT, f"{self.name}{tag}_{v if isinstance(v, str) else f'{yaw}_{pitch}'}.png")
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
            out.append(path)
        return out


def sheet(paths, out, columns=6, cell=300):
    """Contact sheet of pictures, with their names."""
    from PIL import Image, ImageDraw
    rows = math.ceil(len(paths) / columns)
    im = Image.new("RGB", (columns * cell, rows * (cell + 18)), "#1a1626")
    d = ImageDraw.Draw(im)
    for i, p in enumerate(paths):
        x, y = i % columns * cell, i // columns * (cell + 18)
        im.paste(Image.open(p).convert("RGB").resize((cell, cell)), (x, y))
        d.text((x + 6, y + cell + 3), os.path.basename(p)[:-4], fill="white")
    im.save(out)
    print(out)
