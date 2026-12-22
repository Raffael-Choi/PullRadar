"""Draws the PullRadar icon: a dark radar with a green sweep and a red mob with its aggro ring.

Writes
  Media/PullRadar.tga         64x64, used by the game (addon list, addon compartment)
  Media/PullRadarMinimap.tga  64x64, round, for the minimap button
  Media/Chain.tga             32x32, gold link for recurring dungeon packs
  Media/logo.png              400x400, for CurseForge and GitHub (not packaged)

Usage:  pip install pillow
        python tools/make_icon.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SIZE = 1024  # drawn large, then scaled down for smooth edges

TEAL = (51, 214, 160)
RED = (255, 74, 46)


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def draw_icon() -> Image.Image:
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))

    # rounded square background with a soft vertical gradient
    background = Image.new("RGBA", (SIZE, SIZE))
    top, bottom = (29, 37, 50), (11, 14, 20)
    bg_draw = ImageDraw.Draw(background)
    for y in range(SIZE):
        bg_draw.line([(0, y), (SIZE, y)], fill=lerp(top, bottom, y / SIZE) + (255,))
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, SIZE - 1, SIZE - 1], radius=int(SIZE * 0.18), fill=255)
    img.paste(background, (0, 0), mask)

    cx, cy, radius = SIZE // 2, SIZE // 2, int(SIZE * 0.40)

    # radar disc with a radial gradient
    disc = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    disc_draw = ImageDraw.Draw(disc)
    for r in range(radius, 0, -4):
        color = lerp((10, 30, 28), (16, 64, 54), 1 - r / radius)
        disc_draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (255,))
    img.alpha_composite(disc)

    # sweep: a fading wedge behind the leading edge
    sweep = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sweep_draw = ImageDraw.Draw(sweep)
    lead_angle = -35
    for i in range(70):
        alpha = int(150 * (1 - i / 70) ** 1.6)
        start = lead_angle - i - 1
        sweep_draw.pieslice([cx - radius, cy - radius, cx + radius, cy + radius],
                            start, start + 1.2, fill=TEAL + (alpha,))
    img.alpha_composite(sweep)

    # rings and crosshair
    lines = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    lines_draw = ImageDraw.Draw(lines)
    for r, alpha, width in ((radius, 230, 14), (int(radius * 0.66), 90, 6), (int(radius * 0.33), 90, 6)):
        lines_draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=TEAL + (alpha,), width=width)
    lines_draw.line([(cx - radius, cy), (cx + radius, cy)], fill=TEAL + (55,), width=5)
    lines_draw.line([(cx, cy - radius), (cx, cy + radius)], fill=TEAL + (55,), width=5)
    angle = math.radians(lead_angle)
    lines_draw.line([(cx, cy), (cx + radius * math.cos(angle), cy + radius * math.sin(angle))],
                    fill=TEAL + (230,), width=10)
    img.alpha_composite(lines)

    # the mob: aggro ring with a soft glow, and a bright dot
    mx, my, ring = int(SIZE * 0.66), int(SIZE * 0.37), int(SIZE * 0.13)
    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([mx - ring - 30, my - ring - 30, mx + ring + 30, my + ring + 30], fill=RED + (90,))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(28)))
    mob = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    mob_draw = ImageDraw.Draw(mob)
    mob_draw.ellipse([mx - ring, my - ring, mx + ring, my + ring], fill=RED + (55,), outline=RED + (235,), width=12)
    dot = int(SIZE * 0.035)
    mob_draw.ellipse([mx - dot, my - dot, mx + dot, my + dot], fill=(255, 112, 82, 255))
    mob_draw.ellipse([mx - dot // 2 - 6, my - dot // 2 - 6, mx - 4, my - 4], fill=(255, 210, 195, 200))
    img.alpha_composite(mob)

    # you, in the middle
    player = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    p = int(SIZE * 0.024)
    ImageDraw.Draw(player).ellipse([cx - p, cy - p, cx + p, cy + p], fill=(232, 255, 246, 255))
    img.alpha_composite(player)

    return img


def round_icon(icon: Image.Image) -> Image.Image:
    """Just the radar disc, cut out as a circle, for the round minimap button."""
    c, r = SIZE // 2, int(SIZE * 0.40) + 8
    disc = icon.crop((c - r, c - r, c + r, c + r))
    mask = Image.new("L", disc.size, 0)
    ImageDraw.Draw(mask).ellipse([0, 0, disc.size[0] - 1, disc.size[1] - 1], fill=255)
    out = Image.new("RGBA", disc.size, (0, 0, 0, 0))
    out.paste(disc, (0, 0), mask)
    return out


def draw_chain():
    """Two open links and a solid center, legible at nameplate size."""
    size = 320
    image = Image.new("RGBA", (size, size))
    draw = ImageDraw.Draw(image)
    paths = []
    for sign in (-1, 1):
        points = [(sign * 36, -52)]
        for i in range(41):
            angle = i * math.pi / 40
            points.append((sign * (102 + 52 * math.sin(angle)), -52 * math.cos(angle)))
        points.append((sign * 36, 52))
        paths.append(points)
    paths.append([(-64, 0), (64, 0)])
    for width, color, lift in ((68, "#130A03", 2), (43, "#B56413", 3),
                               (35, "#FFD02C", -2), (13, "#FFF3A1", -10)):
        for path in paths:
            points = [(round(160 + (x+y)/math.sqrt(2)), round(160 + (y-x)/math.sqrt(2)) + lift)
                      for x, y in path]
            draw.line(points, fill=color, width=width, joint="curve")
            r = width // 2
            for x, y in (points[0], points[-1]):
                draw.ellipse((x-r, y-r, x+r, y+r), fill=color)
    return image.resize((32, 32), Image.LANCZOS)


def main():
    icon = draw_icon()
    media = ROOT / "Media"
    media.mkdir(exist_ok=True)
    icon.resize((64, 64), Image.LANCZOS).save(media / "PullRadar.tga")
    round_icon(icon).resize((64, 64), Image.LANCZOS).save(media / "PullRadarMinimap.tga")
    draw_chain().save(media / "Chain.tga")
    icon.resize((400, 400), Image.LANCZOS).save(media / "logo.png")
    print("wrote PullRadar.tga, PullRadarMinimap.tga, Chain.tga and logo.png in", media)


if __name__ == "__main__":
    main()
