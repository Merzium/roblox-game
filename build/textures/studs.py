"""Tileable stud textures for a Plastic MaterialVariant (docs/LAUNCH.md). Run: python3 build/textures/studs.py"""
import numpy as np
from PIL import Image

N, CELLS = 1024, 4  # 4x4 studs per tile, so StudsPerTile = 4
R, BEVEL, HEIGHT = 0.31, 0.05, 5.0
axis = (np.arange(N) * CELLS / N) % 1 - 0.5
x, y = np.meshgrid(axis, axis)
d = np.maximum(abs(x), abs(y)) * 0.55 + np.hypot(x, y) * 0.45  # rounded square
h = np.clip((R - d) / BEVEL, 0, 1)
h = h * h * (3 - 2 * h)
dx, dy = [(np.roll(h, -1, a) - np.roll(h, 1, a)) * HEIGHT for a in (1, 0)]
n = np.dstack([-dx, dy, np.ones_like(h)])  # OpenGL normals, Roblox's convention
n /= np.linalg.norm(n, axis=2, keepdims=True)
shade = np.clip(1 - 0.16 * np.exp(-((d - R - 0.02) / 0.04) ** 2) - 0.03 * (1 - h), 0, 1)
assert np.allclose(h[:, 0], h[:, -1], atol=1e-3) and np.allclose(h[0], h[-1], atol=1e-3), "does not tile"
Image.fromarray((np.dstack([shade] * 3) * 255).astype("uint8")).save("assets/textures/studs_color.png", optimize=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype("uint8")).save("assets/textures/studs_normal.png", optimize=True)
