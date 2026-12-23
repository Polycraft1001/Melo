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


# ---------------------------------------------------------------------------
# One alternate icon per theme (AppIconVinyl, AppIconPoster, AppIconArcade,
# AppIconAurora), plus the small previews shown in the settings.
# ---------------------------------------------------------------------------
import json

from PIL import ImageChops, ImageFilter

ASSETS = ROOT / "Melo/Resources/Assets.xcassets"
INFO = {"author": "xcode", "version": 1}


def gradient(top, bottom):
    ramp = Image.linear_gradient("L").resize((S, S))
    return Image.composite(Image.new("RGB", (S, S), bottom), Image.new("RGB", (S, S), top), ramp)


def circle(draw, x, y, radius, **style):
    draw.ellipse([(x - radius) * S, (y - radius) * S, (x + radius) * S, (y + radius) * S], **style)


def play(draw, x, y, size, color):
    points = [(x - 0.36 * size, y - 0.5 * size), (x - 0.36 * size, y + 0.5 * size), (x + 0.54 * size, y)]
    draw.polygon([(px * S, py * S) for px, py in points], fill=color)


def glow(image, radius):
    """Light added around the bright parts of `image` (drawn on black)."""
    small = image.resize((512, 512))
    return small.filter(ImageFilter.GaussianBlur(radius * 512)).resize((S, S), Image.BICUBIC)


def vinyl():
    image = gradient((92, 54, 28), (30, 19, 12))
    draw = ImageDraw.Draw(image)
    circle(draw, 0.5, 0.5, 0.41, fill=(16, 13, 11))
    for index in range(9):
        shade = 58 if index % 3 == 0 else 36
        circle(draw, 0.5, 0.5, 0.385 - index * 0.022, outline=(shade, shade - 6, shade - 10), width=int(0.004 * S))
    circle(draw, 0.5, 0.5, 0.18, fill=(233, 162, 59))
    circle(draw, 0.5, 0.5, 0.155, outline=(154, 67, 13), width=int(0.006 * S))
    play(draw, 0.5, 0.5, 0.15, (42, 23, 3))
    return image


def poster():
    image = Image.new("RGB", (S, S), (244, 241, 232))
    draw = ImageDraw.Draw(image)
    draw.rectangle([0, 0.72 * S, S, S], fill=(255, 217, 59))
    draw.rectangle([0, 0.71 * S, S, 0.73 * S], fill=(17, 17, 17))
    draw.rectangle([0.14 * S, 0.30 * S, 0.66 * S, 0.84 * S], fill=(31, 68, 214), outline=(17, 17, 17), width=int(0.02 * S))
    circle(draw, 0.56, 0.44, 0.30, fill=(255, 90, 64), outline=(17, 17, 17), width=int(0.024 * S))
    play(draw, 0.56, 0.44, 0.27, (17, 17, 17))
    return image


def arcade():
    image = gradient((40, 18, 84), (8, 6, 26))
    draw = ImageDraw.Draw(image)
    for index in range(1, 12):
        at = index * S / 12
        draw.line([(at, 0), (at, S)], fill=(52, 34, 104), width=int(0.003 * S))
        draw.line([(0, at), (S, at)], fill=(52, 34, 104), width=int(0.003 * S))
    neon = Image.new("RGB", (S, S))
    pen = ImageDraw.Draw(neon)
    # Pixel play symbol: a cyan copy behind the pink one.
    cell = 0.075
    for shift, color in ((0.03, (53, 240, 224)), (0, (255, 92, 200))):
        for row, count in enumerate([2, 4, 6, 7, 6, 4, 2]):
            for column in range(count):
                x, y = 0.24 + shift + column * cell, 0.2375 + shift + row * cell
                pen.rectangle([x * S, y * S, (x + cell * 0.88) * S, (y + cell * 0.88) * S], fill=color)
    image = ImageChops.screen(image, glow(neon, 0.035))
    image.paste(neon, mask=neon.convert("L").point(lambda value: 255 if value else 0))
    return image


def hardtekk():
    """Steel speaker with acid green warning stripes."""
    image = gradient((58, 65, 58), (14, 17, 14))
    draw = ImageDraw.Draw(image)
    for x in range(-2, 14):
        left = x * 0.12
        for top in (0, 0.88):
            points = [(left, top + 0.12), (left + 0.12, top), (left + 0.18, top), (left + 0.06, top + 0.12)]
            draw.polygon([(px * S, py * S) for px, py in points], fill=(182, 255, 26))
    circle(draw, 0.5, 0.5, 0.35, fill=(9, 11, 9), outline=(120, 132, 120), width=int(0.02 * S))
    circle(draw, 0.5, 0.5, 0.285, outline=(48, 56, 48), width=int(0.02 * S))
    circle(draw, 0.5, 0.5, 0.21, fill=(182, 255, 26))
    play(draw, 0.5, 0.5, 0.2, (13, 20, 0))
    return image


def heart(draw, x, y, size, color):
    points = []
    for step in range(200):
        t = 2 * math.pi * step / 200
        px = 16 * math.sin(t) ** 3
        py = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        points.append(((x + px * size / 32) * S, (y - (py + 2.5) * size / 32) * S))
    draw.polygon(points, fill=color)


def sparkle(draw, x, y, size, color):
    points = []
    for step in range(120):
        t = 2 * math.pi * step / 120
        px, py = math.cos(t), math.sin(t)
        points.append(((x + math.copysign(abs(px) ** 3, px) * size) * S, (y + math.copysign(abs(py) ** 3, py) * size) * S))
    draw.polygon(points, fill=color)


def whitegirl():
    """Glossy pink heart with sparkles."""
    image = gradient((255, 226, 237), (255, 158, 199))
    draw = ImageDraw.Draw(image)
    heart(draw, 0.5, 0.53, 0.76, (255, 255, 255))
    heart(draw, 0.5, 0.53, 0.68, (240, 72, 143))
    play(draw, 0.5, 0.52, 0.22, (255, 255, 255))
    sparkle(draw, 0.82, 0.2, 0.12, (255, 255, 255))
    sparkle(draw, 0.17, 0.82, 0.08, (255, 255, 255))
    sparkle(draw, 0.16, 0.2, 0.055, (201, 140, 84))
    return image


def disco():
    """Gold mirror ball on a plum night."""
    image = gradient((84, 36, 122), (23, 10, 36))
    ball = Image.new("RGB", (S, S), (60, 34, 20))
    pen = ImageDraw.Draw(ball)
    tones = [(255, 209, 102), (214, 150, 50), (255, 236, 184), (255, 122, 224), (235, 180, 76), (178, 116, 36), (255, 255, 255)]
    rows = 11
    for row in range(rows):
        # Latitude bands: tiles get narrower near the edges, like on a sphere.
        high, low = (0.54 - 0.33 * math.cos(math.pi * (row + end) / rows) for end in (0, 1))
        half = 0.33 * math.sin(math.pi * (row + 0.5) / rows) + 0.02
        for column in range(rows):
            left, right = (0.5 - half * math.cos(math.pi * (column + end) / rows) for end in (0, 1))
            pen.rectangle([(left + 0.003) * S, (high + 0.003) * S, max(right - 0.003, left + 0.003) * S, (low - 0.003) * S],
                          fill=tones[(row * 5 + column * 3) % len(tones)])
    mask = Image.new("L", (S, S))
    circle(ImageDraw.Draw(mask), 0.5, 0.54, 0.33, fill=255)
    light = Image.new("RGB", (S, S))
    circle(ImageDraw.Draw(light), 0.5, 0.54, 0.33, fill=(190, 90, 170))
    image = ImageChops.screen(image, glow(light, 0.07))
    ImageDraw.Draw(image).rectangle([0.49 * S, 0, 0.51 * S, 0.23 * S], fill=(255, 209, 102))
    image.paste(ball, mask=mask)
    draw = ImageDraw.Draw(image)
    circle(draw, 0.5, 0.54, 0.15, fill=(23, 10, 36))
    play(draw, 0.5, 0.54, 0.15, (255, 209, 102))
    sparkle(draw, 0.76, 0.3, 0.11, (255, 255, 255))
    return image


def lofi():
    """Cassette in the rain."""
    image = gradient((59, 81, 70), (26, 33, 30))
    draw = ImageDraw.Draw(image)
    for index in range(40):
        x, y = (index * 61 % 103) / 102, (index * 37 % 89) / 88
        draw.line([(x * S, y * S), ((x - 0.012) * S, (y + 0.065) * S)], fill=(92, 120, 104), width=int(0.005 * S))
    box = lambda a, b, c, d: [a * S, b * S, c * S, d * S]
    draw.rounded_rectangle(box(0.12, 0.25, 0.88, 0.76), radius=0.05 * S, fill=(169, 214, 180))
    draw.rounded_rectangle(box(0.18, 0.31, 0.82, 0.63), radius=0.03 * S, fill=(250, 247, 236))
    draw.rectangle(box(0.18, 0.36, 0.82, 0.40), fill=(240, 168, 140))
    draw.rounded_rectangle(box(0.26, 0.44, 0.74, 0.59), radius=0.075 * S, fill=(44, 55, 50))
    for x in (0.34, 0.66):
        circle(draw, x, 0.515, 0.05, fill=(250, 247, 236))
        circle(draw, x, 0.515, 0.02, fill=(44, 55, 50))
    play(draw, 0.5, 0.515, 0.08, (240, 168, 140))
    draw.polygon([(px * S, py * S) for px, py in ((0.28, 0.76), (0.32, 0.67), (0.68, 0.67), (0.72, 0.76))], fill=(120, 164, 134))
    return image


def aurora():
    image = gradient((12, 24, 52), (8, 14, 30))
    lights = Image.new("RGB", (S, S))
    pen = ImageDraw.Draw(lights)
    for offset, color in ((0.20, (40, 190, 150)), (0.40, (110, 80, 220)), (0.62, (30, 120, 170))):
        wave = [(x / 40, offset + 0.09 * math.sin(x / 40 * 6 + offset * 9)) for x in range(41)]
        band = wave + [(x, y + 0.13) for x, y in reversed(wave)]
        pen.polygon([(x * S, y * S) for x, y in band], fill=color)
    image = ImageChops.screen(image, glow(lights, 0.06))
    mask = Image.new("L", (S, S))
    circle(ImageDraw.Draw(mask), 0.5, 0.5, 0.29, fill=255)
    halo = Image.merge("RGB", [mask.point(lambda value, k=k: int(value * k)) for k in (0.35, 0.60, 0.55)])
    image = ImageChops.screen(image, glow(halo, 0.05))
    image.paste(gradient((143, 240, 208), (183, 164, 255)), mask=mask)
    play(ImageDraw.Draw(image), 0.5, 0.5, 0.25, (10, 28, 44))
    return image


def write_set(folder, filename, image, entry):
    folder.mkdir(parents=True, exist_ok=True)
    image.save(folder / filename)
    contents = {"images": [{"filename": filename, "idiom": "universal", **entry}], "info": INFO}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def write_preview(name, image):
    write_set(ASSETS / f"IconPreview{name}.imageset", f"IconPreview{name}.png",
       image.resize((180, 180), Image.LANCZOS), {})


write_preview("Melon", img)
for name, draw_icon in (("Vinyl", vinyl), ("Poster", poster), ("Arcade", arcade), ("Aurora", aurora),
   ("Hardtekk", hardtekk), ("Whitegirl", whitegirl), ("Disco", disco), ("Lofi", lofi)):
    icon = draw_icon().resize((SIZE, SIZE), Image.LANCZOS)
    write_set(ASSETS / f"AppIcon{name}.appiconset", f"AppIcon{name}.png", icon,
       {"platform": "ios", "size": "1024x1024"})
    write_preview(name, icon)
    print(f"AppIcon{name} written")
