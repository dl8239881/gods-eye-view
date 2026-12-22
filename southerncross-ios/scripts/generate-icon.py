#!/usr/bin/env python3
"""Render the Southern Cross Bank app icon set (navy field, gold constellation)."""
from __future__ import annotations

import math
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "SouthernCross", "Assets.xcassets", "AppIcon.appiconset")

NAVY_TOP = (10, 28, 58)
NAVY_MID = (7, 18, 40)
NAVY_BOT = (4, 10, 24)
GOLD = (212, 175, 86)
GOLD_BRIGHT = (242, 214, 138)
WHITE = (248, 246, 238)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def star_polygon(cx, cy, outer, inner, points=4, rotation=-math.pi / 2):
    verts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        ang = rotation + i * math.pi / points
        verts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    return verts


def draw_icon(size: int) -> Image.Image:
    img = Image.new("RGB", (size, size), NAVY_BOT)
    px = img.load()
    for y in range(size):
        t = y / max(size - 1, 1)
        if t < 0.55:
            c = lerp(NAVY_TOP, NAVY_MID, t / 0.55)
        else:
            c = lerp(NAVY_MID, NAVY_BOT, (t - 0.55) / 0.45)
        for x in range(size):
            px[x, y] = c

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    # Soft gold halo behind the constellation.
    halo = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    r = size * 0.38
    hd.ellipse(
        (size * 0.5 - r, size * 0.48 - r, size * 0.5 + r, size * 0.48 + r),
        fill=(212, 175, 86, 38),
    )
    halo = halo.filter(ImageFilter.GaussianBlur(radius=size * 0.08))
    overlay = Image.alpha_composite(overlay, halo)
    draw = ImageDraw.Draw(overlay)

    # Classic Southern Cross layout, slightly tilted.
    stars = [
        (0.50, 0.20, 0.078, True),   # Gacrux
        (0.27, 0.46, 0.092, True),   # Mimosa
        (0.74, 0.50, 0.074, True),   # Delta Crucis
        (0.50, 0.78, 0.108, True),   # Acrux
        (0.61, 0.62, 0.038, False),  # Ginan
    ]
    pts = [(size * x, size * y, size * s, bright) for x, y, s, bright in stars]

    # Faint gold arms of the cross.
    arms = [(0, 3), (1, 2)]
    for a, b in arms:
        draw.line(
            (pts[a][0], pts[a][1], pts[b][0], pts[b][1]),
            fill=(212, 175, 86, 70),
            width=max(1, int(size * 0.008)),
        )

    for x, y, s, bright in pts:
        glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gr = s * 2.4
        gd.ellipse((x - gr, y - gr, x + gr, y + gr), fill=(242, 214, 138, 90 if bright else 50))
        glow = glow.filter(ImageFilter.GaussianBlur(radius=max(1, size * 0.018)))
        overlay = Image.alpha_composite(overlay, glow)
        draw = ImageDraw.Draw(overlay)
        color = GOLD_BRIGHT + (255,) if bright else GOLD + (230,)
        draw.polygon(star_polygon(x, y, s, s * 0.38), fill=color)
        core = s * 0.22
        draw.ellipse((x - core, y - core, x + core, y + core), fill=WHITE + (255,))

    # Thin gold ring, original emblem frame.
    ring_w = max(2, int(size * 0.018))
    inset = size * 0.08
    draw.ellipse(
        (inset, inset, size - inset, size - inset),
        outline=GOLD + (210,),
        width=ring_w,
    )
    inner = inset + ring_w + size * 0.012
    draw.ellipse(
        (inner, inner, size - inner, size - inner),
        outline=(242, 214, 138, 70),
        width=max(1, int(size * 0.006)),
    )

    composed = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    return composed


def main():
    os.makedirs(OUT, exist_ok=True)
    sizes = {
        "AppIcon.png": 1024,
        "icon-20@2x.png": 40,
        "icon-20@3x.png": 60,
        "icon-29@2x.png": 58,
        "icon-29@3x.png": 87,
        "icon-40@2x.png": 80,
        "icon-40@3x.png": 120,
        "icon-60@2x.png": 120,
        "icon-60@3x.png": 180,
    }
    master = draw_icon(1024)
    master.save(os.path.join(OUT, "AppIcon.png"), "PNG")
    for name, size in sizes.items():
        if name == "AppIcon.png":
            continue
        master.resize((size, size), Image.Resampling.LANCZOS).save(os.path.join(OUT, name), "PNG")
    print(f"Wrote icons to {OUT}")


if __name__ == "__main__":
    main()
