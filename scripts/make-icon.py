#!/usr/bin/env python3
"""Draws the Melo app icon (melon identity: cut melon, ring of seeds, play symbol).

Writes Melo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png (1024 px, no alpha)
and icon.png at the repository root (used by the SideStore source).
Run: python3 scripts/make-icon.py  (needs Pillow)
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 2  # drawn larger, then reduced, for smooth edges
S = SIZE * SCALE
C = S / 2
ROOT = Path(__file__).resolve().parent.parent
BG, RIND, EDGE = (12, 23, 18), (62, 143, 99), (221, 235, 190)
FLESH, SEED = (255, 150, 100), (43, 18, 6)

img = Image.new("RGB", (S, S), BG)
d = ImageDraw.Draw(img)


def disc(radius, color):
    r = radius * S
    d.ellipse([C - r, C - r, C + r, C + r], fill=color)


disc(0.41, RIND)
disc(0.37, EDGE)
disc(0.335, FLESH)

# Ring of seeds, pointing outwards.
SEEDS = 14
for i in range(SEEDS):
    angle = 2 * math.pi * i / SEEDS
    points = []
    for step in range(60):
        t = 2 * math.pi * step / 60
        along = math.cos(t) * 0.036
        across = math.sin(t) * 0.017 * (1 - 0.45 * math.cos(t))
        r = 0.258 + along
        x = C + S * (r * math.sin(angle) + across * math.cos(angle))
        y = C - S * (r * math.cos(angle) - across * math.sin(angle))
        points.append((x, y))
    d.polygon(points, fill=SEED)

# Play symbol, nudged right to look centered.
d.polygon([(C - 0.075 * S, C - 0.115 * S), (C - 0.075 * S, C + 0.115 * S), (C + 0.125 * S, C)], fill=SEED)

img = img.resize((SIZE, SIZE), Image.LANCZOS)
out = ROOT / "Melo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
img.save(out)
img.resize((512, 512), Image.LANCZOS).save(ROOT / "icon.png")
print(out.relative_to(ROOT), "and icon.png written")
