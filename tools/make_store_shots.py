#!/usr/bin/env python3
"""Compose App Store screenshot frames for NEON BREACH.

Usage: python3 tools/make_store_shots.py <shots-tall> <shots-wide> <out_dir>
Outputs 8 iPhone 6.9-inch frames (1320x2868) and 8 iPad 13-inch frames (2064x2752).
"""
import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts")
SANS_BOLD = os.path.join(FONTS, "Lato-Bold.ttf")
SANS_SEMI = os.path.join(FONTS, "Lato-Semibold.ttf")

BG_TOP = (7, 4, 22)
BG_MID = (22, 9, 50)
BG_BOTTOM = (8, 5, 24)
DEEP = (5, 3, 16)
WHITE = (248, 245, 255)
MUTED = (168, 172, 205)
PINK = (255, 59, 129)
CYAN = (46, 230, 255)
AMBER = (255, 210, 63)
VIOLET = (165, 110, 255)
HOT = (255, 108, 180)

KICKER = "NEON BREACH  ·  A CYBER-DECK ROGUELIKE"
FOOTER = "41 protocols  ·  3 operators  ·  3 acts  ·  Daily Breach  ·  Offline  ·  No ads  ·  No IAP"

SHOTS = [
    ("01_title.png", "BREACH THE\nARCORLOGY.", PINK),
    ("02_operator_select.png", "THREE GHOSTS.\nTHREE PLAYSTYLES.", CYAN),
    ("03_map.png", "THREE ACTS.\nTWELVE TARGETS.", AMBER),
    ("05_combat_link.png", "CHAIN COLOURS.\nDOUBLE EVERYTHING.", PINK),
    ("06_combat_boss.png", "READ THE INTENT.\nBREAK THE BOSS.", CYAN),
    ("08_reward.png", "DRAFT PROTOCOLS.\nBUILD YOUR RUN.", AMBER),
    ("09_relic.png", "RECOVER MODULES.\nREWRITE THE RUN.", PINK),
    ("12_victory.png", "ROOT ACCESS\nGRANTED.", CYAN),
]


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def hexagon(draw, cx, cy, r, fill=None, outline=None, width=1):
    pts = []
    for i in range(6):
        a = math.pi / 6.0 + i * math.tau / 6.0
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    if fill is not None:
        draw.polygon(pts, fill=fill)
    if outline is not None:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def background(size):
    w, h = size
    img = Image.new("RGB", size, BG_TOP)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.55:
            col = lerp(BG_TOP, BG_MID, t / 0.55)
        else:
            col = lerp(BG_MID, BG_BOTTOM, (t - 0.55) / 0.45)
        d.line([(0, y), (w, y)], fill=col)

    # Neon atmospheric glows.
    for cx, cy, rr, col in (
        (w * 0.86, h * 0.10, w * 0.42, PINK + (26,)),
        (w * 0.12, h * 0.54, w * 0.38, CYAN + (24,)),
        (w * 0.50, h * 0.36, w * 0.46, VIOLET + (26,)),
        (w * 0.50, h * 0.78, w * 0.52, HOT + (22,)),
    ):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)

    # Retro sun behind the phone with scanline cuts.
    sun_r = int(w * 0.42)
    sun_cx, sun_cy = w // 2, int(h * 0.56)
    sun = Image.new("RGBA", size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sun)
    for k in range(40):
        t = k / 39.0
        col = lerp((255, 170, 60), (255, 59, 129), t)
        y0 = sun_cy - sun_r + int(2 * sun_r * k / 40.0)
        y1 = sun_cy - sun_r + int(2 * sun_r * (k + 1) / 40.0) + 1
        sd.rectangle([sun_cx - sun_r, y0, sun_cx + sun_r, y1], fill=col + (34,))
    # Cut horizontal slots in the lower half of the sun.
    for k in range(8):
        yy = sun_cy + int(sun_r * (0.02 + k * 0.115))
        thick = max(3, int(sun_r * (0.015 + k * 0.006)))
        sd.rectangle([0, yy, w, yy + thick], fill=(0, 0, 0, 0))
    sun_mask = Image.new("L", size, 0)
    ImageDraw.Draw(sun_mask).ellipse([sun_cx - sun_r, sun_cy - sun_r, sun_cx + sun_r, sun_cy + sun_r], fill=255)
    # Apply mask then cut slots again so slots are transparent.
    sun.putalpha(Image.composite(sun.getchannel("A"), Image.new("L", size, 0), sun_mask))
    cut = ImageDraw.Draw(sun)
    for k in range(8):
        yy = sun_cy + int(sun_r * (0.02 + k * 0.115))
        thick = max(3, int(sun_r * (0.015 + k * 0.006)))
        cut.rectangle([0, yy, w, yy + thick], fill=(0, 0, 0, 0))
    img = Image.alpha_composite(img.convert("RGBA"), sun).convert("RGB")
    d = ImageDraw.Draw(img, "RGBA")

    # Perspective grid along the bottom.
    horizon = int(h * 0.835)
    vp_x = w * 0.5
    grid_col = PINK + (72,)
    for i in range(-14, 15):
        x_bottom = vp_x + i * (w * 0.115)
        d.line([(vp_x, horizon), (x_bottom, h)], fill=grid_col, width=max(1, w // 900))
    yy = horizon
    step = max(6, h // 120)
    while yy < h:
        t = (yy - horizon) / max(1.0, h - horizon)
        a = int(18 + 72 * t)
        d.line([(0, yy), (w, yy)], fill=CYAN + (a,), width=max(1, w // 950))
        yy += step
        step = int(step * 1.28)
    d.line([(0, horizon), (w, horizon)], fill=CYAN + (130,), width=max(2, w // 600))

    # Distant skyline silhouettes at the horizon.
    rng = random.Random(20261223)
    bw = max(42, w // 28)
    for x in range(-bw, w + bw, bw):
        bh = int(h * rng.uniform(0.035, 0.105))
        col = (9, 5, 24, 235)
        d.rectangle([x, horizon - bh, x + bw - 4, h], fill=col)
        # Neon windows / antenna.
        for row in range(int(bh / max(10, h // 150))):
            for cidx in range(2):
                if rng.random() < 0.55:
                    wx = x + 10 + cidx * (bw // 2 - 6)
                    wy = horizon - bh + 12 + row * max(12, h // 120)
                    wc = rng.choice([CYAN, PINK, AMBER])
                    d.rectangle([wx, wy, wx + max(4, bw // 10), wy + max(3, h // 420)], fill=wc + (rng.randint(60, 150),))

    # Stars and glitch flecks.
    for _ in range(80):
        x = rng.uniform(0.02, 0.98) * w
        y = rng.uniform(0.03, 0.78) * h
        r = rng.choice([2, 2, 3, 4]) * max(1, w // 660)
        col = rng.choice([CYAN, PINK, AMBER, WHITE, VIOLET])
        d.ellipse([x - r, y - r, x + r, y + r], fill=col + (rng.randint(35, 110),))
    for _ in range(12):
        gx = rng.uniform(0.02, 0.86) * w
        gy = rng.uniform(0.04, 0.90) * h
        gw = rng.uniform(0.03, 0.11) * w
        gh = max(2, w // 520)
        col = rng.choice([CYAN, PINK, AMBER])
        d.rectangle([gx, gy, gx + gw, gy + gh], fill=col + (rng.randint(44, 100),))

    # Corner circuit ticks.
    lw = max(2, w // 480)
    for cx, cy, sx, sy, col in ((w * 0.045, h * 0.03, 1, 1, CYAN), (w * 0.955, h * 0.03, -1, 1, PINK)):
        d.line([(cx, cy), (cx + sx * w * 0.10, cy)], fill=col + (120,), width=lw)
        d.line([(cx, cy), (cx, cy + sy * h * 0.03)], fill=col + (120,), width=lw)
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return mask


def fit_head(draw, text, size, max_w, gap, max_h):
    while size > 36:
        fnt = font(SANS_BOLD, size)
        widest = max(draw.textlength(line, font=fnt) for line in text.split("\n"))
        bbox = draw.multiline_textbbox((0, 0), text, font=fnt, align="center", spacing=gap)
        if widest <= max_w and (bbox[3] - bbox[1]) <= max_h:
            return fnt, size
        size -= 2
    return font(SANS_BOLD, size), size


def compose(shot_path, caption, accent, canvas_size, layout):
    w, h = canvas_size
    img = background((w, h))
    draw = ImageDraw.Draw(img, "RGBA")

    # Kicker with flanking neon rules.
    small_font = font(SANS_BOLD, layout["kicker"])
    sw = draw.textlength(KICKER, font=small_font)
    sx = (w - sw) / 2
    ky = layout["kicker_y"]
    draw.text((sx, ky), KICKER, font=small_font, fill=(225, 225, 250, 238))
    line_y = ky + layout["kicker"] * 0.55
    lw = max(2, layout["kicker"] // 11)
    gap = layout["kicker"] * 0.85
    for side in (-1, 1):
        x1 = sx - gap - layout["kicker"] * 2.5 if side < 0 else sx + sw + gap
        x2 = sx - gap if side < 0 else sx + sw + gap + layout["kicker"] * 2.5
        draw.line([(x1, line_y), (x2, line_y)], fill=accent + (190,), width=lw)

    # Headline: white first lines, accent final line, with a soft neon glow.
    head_font, used_size = fit_head(draw, caption, layout["head"], w - 140, layout["head_gap"], layout["head_max_h"])
    lines = caption.split("\n")
    heights = []
    for ln in lines:
        bbox = draw.textbbox((0, 0), ln, font=head_font)
        heights.append(bbox[3] - bbox[1])
    total_h = sum(heights) + layout["head_gap"] * (len(lines) - 1)
    cur_y = layout["head_y"] + max(0, (layout["head_max_h"] - total_h) / 2.0)
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    positions = []
    for idx, ln in enumerate(lines):
        lw2 = draw.textlength(ln, font=head_font)
        tx = (w - lw2) / 2
        colour = accent if idx == len(lines) - 1 else WHITE
        positions.append((tx, cur_y, ln, colour))
        gd.text((tx, cur_y), ln, font=head_font, fill=colour + (135,))
        cur_y += heights[idx] + layout["head_gap"]
    glow = glow.filter(ImageFilter.GaussianBlur(max(10, used_size // 7)))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    draw = ImageDraw.Draw(img, "RGBA")
    for tx, ty, ln, colour in positions:
        sh = max(4, used_size // 28)
        draw.text((tx + sh, ty + sh), ln, font=head_font, fill=(0, 0, 0, 170))
        draw.text((tx, ty), ln, font=head_font, fill=colour + (255,))

    # Rule with three hex studs.
    rule_y = layout["head_y"] + layout["head_max_h"] + layout["rule_gap"]
    cx = w // 2
    bw = max(2, layout["border"] - 2)
    for side in (-1, 1):
        x1 = cx + side * layout["border"] * 10
        x2 = cx + side * layout["rule_half"]
        col = CYAN if side < 0 else PINK
        draw.line([(min(x1, x2), rule_y), (max(x1, x2), rule_y)], fill=col + (165,), width=bw)
    for i, col in enumerate((PINK, AMBER, CYAN)):
        px = cx + (i - 1) * layout["border"] * 5.2
        rr = layout["border"] * 2.2
        hexagon(draw, px, rule_y, rr, fill=col + (255,))
        hexagon(draw, px, rule_y, rr, outline=(255, 255, 255, 170), width=max(1, bw // 3))

    # Screenshot in a neon frame.
    shot = Image.open(shot_path).convert("RGB")
    sh = layout["shot_h"]
    sw2 = round(shot.width * sh / shot.height)
    if sw2 > layout["shot_max_w"]:
        sw2 = layout["shot_max_w"]
        sh = round(shot.height * sw2 / shot.width)
    shot = shot.resize((sw2, sh), Image.LANCZOS)
    x = (w - sw2) // 2
    y = layout["shot_y"]
    radius = layout["radius"]

    # Glow behind the frame.
    glow2 = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    g2 = ImageDraw.Draw(glow2)
    g2.rounded_rectangle([x - 26, y - 16, x + sw2 + 26, y + sh + 28], radius=radius + 24, fill=accent + (75,))
    glow2 = glow2.filter(ImageFilter.GaussianBlur(max(26, layout["head"] // 3)))
    img = Image.alpha_composite(img.convert("RGBA"), glow2).convert("RGB")

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x - 18, y + 28, x + sw2 + 18, y + sh + 46], radius=radius + 16, fill=(0, 0, 0, 185))
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(22, layout["head"] // 3)))
    img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")
    img.paste(shot, (x, y), rounded_mask((sw2, sh), radius))
    draw = ImageDraw.Draw(img, "RGBA")

    # Bezel: dark outer, neon gradient-inspired cyan/pink edges, dark hairline.
    draw.rounded_rectangle([x - 14, y - 14, x + sw2 + 13, y + sh + 13], radius=radius + 14,
                           outline=DEEP + (255,), width=max(8, layout["border"] + 2))
    draw.rounded_rectangle([x - 11, y - 11, x + sw2 + 10, y + sh + 10], radius=radius + 11,
                           outline=PINK + (245,), width=max(4, layout["border"] - 2))
    draw.rounded_rectangle([x - 11, y - 11, x + sw2 + 10, y + sh + 10], radius=radius + 11,
                           outline=CYAN + (190,), width=max(2, layout["border"] // 3))
    draw.rounded_rectangle([x - 2, y - 2, x + sw2 + 1, y + sh + 1], radius=radius, outline=(6, 4, 20, 235),
                           width=max(2, layout["border"] // 3))

    # Hex corner studs.
    stud_r = layout["border"] * 2.35
    for cxx, cyy, col in ((x, y, CYAN), (x + sw2, y, PINK), (x, y + sh, AMBER), (x + sw2, y + sh, VIOLET)):
        hexagon(draw, cxx, cyy, stud_r + 5, fill=DEEP + (255,))
        hexagon(draw, cxx, cyy, stud_r + 5, outline=col + (245,), width=max(2, layout["border"] // 2))
        hexagon(draw, cxx, cyy, stud_r * 0.62, fill=col + (255,))

    # Footer caption with tiny hex pips.
    foot_font = font(SANS_SEMI, layout["foot"])
    fw = draw.textlength(FOOTER, font=foot_font)
    draw.text(((w - fw) / 2, layout["foot_y"]), FOOTER, font=foot_font, fill=(178, 182, 214, 255))
    for side in (-1, 1):
        px = w / 2 + side * (fw / 2 + layout["foot"] * 1.8)
        hexagon(draw, px, layout["foot_y"] + layout["foot"] * 0.58,
                layout["foot"] * 0.38, fill=(AMBER if side > 0 else CYAN) + (230,))
    return img


def main():
    if len(sys.argv) < 4:
        print("usage: make_store_shots.py <shots-tall> <shots-wide> <out>")
        sys.exit(2)
    src, src_ipad, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    iphone_layout = dict(kicker=20, kicker_y=56, head=84, head_y=114, head_gap=12,
                         head_max_h=236, rule_gap=28, rule_half=390, shot_y=454, shot_h=2150,
                         shot_max_w=1110, radius=50, border=7, foot=18, foot_y=2808)
    ipad_layout = dict(kicker=27, kicker_y=60, head=96, head_y=122, head_gap=14,
                       head_max_h=244, rule_gap=30, rule_half=560, shot_y=480, shot_h=1940,
                       shot_max_w=1500, radius=52, border=9, foot=24, foot_y=2688)
    for i, (name, caption, accent) in enumerate(SHOTS, 1):
        ip = compose(os.path.join(src, name), caption, accent, (1320, 2868), iphone_layout)
        ip.save(os.path.join(out, "iphone-%02d.png" % i), optimize=True)
        pd = compose(os.path.join(src_ipad, name), caption, accent, (2064, 2752), ipad_layout)
        pd.save(os.path.join(out, "ipad-%02d.png" % i), optimize=True)
        print("wrote", i, name, "iphone", ip.size, "ipad", pd.size)


if __name__ == "__main__":
    main()