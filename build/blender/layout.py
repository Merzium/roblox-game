"""Small geometry for placing the pieces of a creature, shared by the creature scripts."""
import math
from forge import Matrix, frame


def mix(*rots):
    """Several rotations in a row as one (x, y, z)."""
    m = frame()
    for r in rots:
        m = m @ frame((0, 0, 0), r)
    return tuple(math.degrees(v) for v in m.to_euler("ZYX"))


def shrink(f, k):
    """Everything modelled so far, k times as big (standing on the same ground)."""
    for s in f.shapes:
        s["ob"].data.transform(Matrix.Scale(k, 4))
    f.pivots = {name: tuple(v * k for v in p) for name, p in f.pivots.items()}


def around(n, r, first=0, arc=360):
    """(angle in degrees, x, z) of n places on a circle seen from above."""
    for k in range(n):
        a = math.radians(first + arc * k / n)
        yield math.degrees(a), math.cos(a) * r, math.sin(a) * r
