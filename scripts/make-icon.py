#!/usr/bin/env python3
"""Draws the Melo app icon (terminal style: blue-black background, crimson accent, square edges).

Writes Melo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png (1024 px, no alpha)
and icon.png at the repository root (used by the SideStore source).
Run: python3 scripts/make-icon.py  (needs Pillow)
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 1024
ROOT = Path(__file__).resolve().parent.parent
BG, ACCENT, DEEP, BORDER = (11, 12, 16), (255, 59, 59), (143, 31, 36), (179, 43, 43)

img = Image.new("RGB", (S, S), BG)
d = ImageDraw.Draw(img)

# Subtle scanlines, like a terminal screen.
for y in range(0, S, 8):
    d.line([(0, y), (S, y)], fill=(16, 18, 24), width=2)

# Inset 1 px-style frame (scaled) with a "title bar".
m = 112
d.rectangle([m, m, S - m, S - m], outline=BORDER, width=10)
d.rectangle([m, m, S - m, m + 64], fill=DEEP)
for i in range(3):
    x = m + 44 + i * 44
    d.rectangle([x - 12, m + 20, x + 12, m + 44], fill=BG)

# Equalizer bars, with a soft glow underneath.
heights = [260, 430, 330, 520, 390, 220]
bar_w, gap = 68, 30
total = len(heights) * bar_w + (len(heights) - 1) * gap
x0, base = (S - total) // 2, S - m - 150

glow = Image.new("RGB", (S, S), (0, 0, 0))
g = ImageDraw.Draw(glow)
for i, h in enumerate(heights):
    x = x0 + i * (bar_w + gap)
    g.rectangle([x, base - h, x + bar_w, base], fill=ACCENT)
glow = glow.filter(ImageFilter.GaussianBlur(40))
img = Image.blend(img, Image.composite(glow, img, glow.convert("L")), 0.45)
d = ImageDraw.Draw(img)

for i, h in enumerate(heights):
    x = x0 + i * (bar_w + gap)
    d.rectangle([x, base - h, x + bar_w, base], fill=ACCENT)
    # Segment cuts give the bars a VU-meter look.
    for y in range(base - 26, base - h, -26):
        d.line([(x, y), (x + bar_w, y)], fill=BG, width=6)

# Prompt cursor under the bars: "_".
d.rectangle([x0, base + 48, x0 + 120, base + 76], fill=ACCENT)

out = ROOT / "Melo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
img.save(out)
img.resize((512, 512), Image.LANCZOS).save(ROOT / "icon.png")
print(out.relative_to(ROOT), "and icon.png written")
