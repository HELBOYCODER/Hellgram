#!/usr/bin/env python3
"""Generate the Hellboy TV app icon (1024x1024, opaque PNG) from ios/design/tokens.json.

Original geometric mark: obsidian backdrop, crimson→ember TV frame with antennae and a
stylized flame carrying a play triangle. No copyrighted comic art, no external assets.

Usage: python3 ios/tools/generate_icon.py [output.png]
Requires: Pillow (PIL).
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

S = 4  # supersampling factor
N = 1024
W = N * S

HERE = os.path.dirname(os.path.abspath(__file__))
TOKENS = os.path.join(HERE, "..", "design", "tokens.json")
DEFAULT_OUT = os.path.join(
    HERE, "..", "HellboyTV", "Resources", "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png"
)


def rgb(value):
    h = value.lstrip("#")
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def cubic(p0, p1, p2, p3, steps=28):
    pts = []
    for i in range(steps):
        t = i / steps
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        pts.append((x, y))
    return pts


def bezier_closed(segments, scale):
    pts = []
    for p0, p1, p2, p3 in segments:
        for x, y in cubic(p0, p1, p2, p3):
            pts.append((x * scale, y * scale))
    return pts


def vertical_gradient(size, top, bottom):
    w, h = size
    img = Image.new("RGB", (w, h), top)
    px = img.load()
    for y in range(h):
        t = y / max(h - 1, 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def diagonal_gradient(size, c1, c2):
    w, h = size
    img = Image.new("RGB", (w, h), c1)
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = (x / max(w - 1, 1) + y / max(h - 1, 1)) / 2
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img


def paint_gradient(base, mask, c1, c2, diagonal=False):
    size = base.size
    grad = diagonal_gradient(size, c1, c2) if diagonal else vertical_gradient(size, c1, c2)
    base.paste(grad, (0, 0), mask)


def main(out_path):
    with open(TOKENS, "r", encoding="utf-8") as fh:
        tokens = json.load(fh)
    col = tokens["color"]

    bg = rgb(col["bg"])
    bg_elev = rgb(col["bg-elevated"])
    surface = rgb(col["surface"])
    surface_high = rgb(col["surface-high"])
    crimson = rgb(col["accent"])
    crimson_deep = rgb(col["accent-deep"])
    accent_text = rgb(col["accent-text"])
    ember = rgb(col["ember"])
    s = S

    # 1. Obsidian backdrop (full-bleed, opaque — iOS applies the rounded mask itself).
    canvas = vertical_gradient((W, W), surface_high, bg).convert("RGBA")

    # 2. Crimson ember glow behind the emblem.
    glow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = int(W * 0.5), int(W * 0.49)
    r = int(W * 0.40)
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=crimson + (150,))
    glow = glow.filter(ImageFilter.GaussianBlur(int(W * 0.085)))
    canvas = Image.alpha_composite(canvas, glow)

    # 3. Subtle ember vignette ring for depth.
    ring = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    pad = int(W * 0.055)
    rd.rounded_rectangle(
        [pad, pad, W - pad, W - pad], radius=int(W * 0.19), outline=ember + (36,), width=int(W * 0.012)
    )
    ring = ring.filter(ImageFilter.GaussianBlur(int(W * 0.006)))
    canvas = Image.alpha_composite(canvas, ring)

    # 4. TV frame + antennae mask, filled with a crimson→ember diagonal gradient.
    tv_mask = Image.new("L", (W, W), 0)
    td = ImageDraw.Draw(tv_mask)
    td.rounded_rectangle(
        [182 * s, 300 * s, 842 * s, 764 * s], radius=86 * s, outline=255, width=36 * s
    )
    antenna = 32 * s
    td.line([(442 * s, 302 * s), (374 * s, 222 * s)], fill=255, width=antenna)
    td.line([(582 * s, 302 * s), (650 * s, 222 * s)], fill=255, width=antenna)
    for px, py in ((374, 222), (650, 222)):
        td.ellipse(
            [(px * s) - antenna // 2, (py * s) - antenna // 2, (px * s) + antenna // 2, (py * s) + antenna // 2],
            fill=255,
        )
    paint_gradient(canvas, tv_mask, crimson, ember, diagonal=True)

    # 5. Screen well (smoked glass) inside the TV frame.
    screen_mask = Image.new("L", (W, W), 0)
    sd = ImageDraw.Draw(screen_mask)
    sd.rounded_rectangle([236 * s, 354 * s, 788 * s, 710 * s], radius=52 * s, fill=255)
    screen = diagonal_gradient((W, W), bg_elev, surface)
    canvas.paste(screen, (0, 0), screen_mask)

    # Inner ember hairline around the screen.
    hairline = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hairline)
    hd.rounded_rectangle(
        [236 * s, 354 * s, 788 * s, 710 * s], radius=52 * s, outline=crimson + (110,), width=6 * s
    )
    canvas = Image.alpha_composite(canvas, hairline)

    # 6. Outer flame (crimson→ember), then inner core flame (ember→accent-text).
    outer_segments = [
        ((520, 386), (562, 438), (636, 470), (624, 548)),
        ((624, 548), (614, 612), (574, 660), (512, 660)),
        ((512, 660), (448, 660), (402, 614), (402, 552)),
        ((402, 552), (402, 506), (430, 478), (446, 450)),
        ((446, 450), (454, 472), (470, 482), (482, 470)),
        ((482, 470), (482, 432), (498, 406), (520, 386)),
    ]
    flame_mask = Image.new("L", (W, W), 0)
    fd = ImageDraw.Draw(flame_mask)
    fd.polygon(bezier_closed(outer_segments, s), fill=255)
    paint_gradient(canvas, flame_mask, ember, crimson)

    inner_segments = [
        ((516, 470), (544, 504), (582, 524), (578, 566)),
        ((578, 566), (574, 606), (550, 632), (514, 632)),
        ((514, 632), (476, 632), (448, 604), (448, 566)),
        ((448, 566), (448, 536), (468, 518), (478, 500)),
        ((478, 500), (486, 512), (496, 516), (502, 508)),
        ((502, 508), (502, 492), (508, 480), (516, 470)),
    ]
    core_mask = Image.new("L", (W, W), 0)
    cd = ImageDraw.Draw(core_mask)
    cd.polygon(bezier_closed(inner_segments, s), fill=255)
    paint_gradient(canvas, core_mask, accent_text, ember)

    # 7. Play triangle carved out of the core flame (obsidian).
    play_mask = Image.new("L", (W, W), 0)
    pd = ImageDraw.Draw(play_mask)
    pd.polygon([(500 * s, 536 * s), (548 * s, 562 * s), (500 * s, 588 * s)], fill=255)
    canvas.paste(Image.new("RGB", (W, W), bg), (0, 0), play_mask)

    # 8. Live dot top-right of the TV frame.
    dot = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dot)
    dx, dy, dr = 786 * s, 316 * s, 30 * s
    dd.ellipse([dx - dr * 2, dy - dr * 2, dx + dr * 2, dy + dr * 2], fill=ember + (90,))
    dot = dot.filter(ImageFilter.GaussianBlur(dr // 2))
    canvas = Image.alpha_composite(canvas, dot)
    dd2 = ImageDraw.Draw(canvas)
    dd2.ellipse([dx - dr, dy - dr, dx + dr, dy + dr], fill=ember + (255,), outline=bg + (255,), width=6 * s)

    # 9. Downsample and save opaque RGB PNG (no alpha channel — App Store / iOS requirement).
    final = canvas.convert("RGB").resize((N, N), Image.LANCZOS)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    final.save(out_path, "PNG", optimize=True)
    print(f"wrote {os.path.normpath(out_path)} ({final.size[0]}x{final.size[1]}, mode={final.mode})")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else DEFAULT_OUT)
