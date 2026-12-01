"""Draws a brush-painted red "A" on black for the AlHiit app icon.

Usage: python3 brush_a.py <out_dir>
Writes:
  a_circle.png / a_plain.png        1024x1024 full icons (red on black)
  a_circle_fg.png / a_plain_fg.png  1024x1024 transparent foreground (red)
  a_circle_mono.png / ...           1024x1024 white silhouette (monochrome)
  preview.png                        both variants, large + small + round mask
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 2048          # supersampled canvas
OUT = 1024
RED = (214, 0, 18)


def smooth_noise(n, scale, rng, octaves=3):
    """1D smooth noise in [-1, 1] with n samples."""
    out = np.zeros(n)
    amp = 1.0
    for o in range(octaves):
        k = max(2, int(n / (scale / (2 ** o))) + 2)
        pts = rng.uniform(-1, 1, k)
        xs = np.linspace(0, k - 1, n)
        out += amp * np.interp(xs, np.arange(k), pts)
        amp *= 0.5
    return out / 1.75


def polyline(points, steps):
    """Resample a polyline to `steps` evenly spaced points."""
    pts = np.array(points, dtype=float)
    seg = np.sqrt(((pts[1:] - pts[:-1]) ** 2).sum(1))
    cum = np.concatenate([[0], np.cumsum(seg)])
    t = np.linspace(0, cum[-1], steps)
    x = np.interp(t, cum, pts[:, 0])
    y = np.interp(t, cum, pts[:, 1])
    return np.stack([x, y], 1)


def brush_stroke(draw, points, width, rng, bristles=70, wobble=10, dry=0.25):
    """Paint a stroke made of many thin bristle lines."""
    path = polyline(points, 400)
    d = np.gradient(path, axis=0)
    norm = np.stack([-d[:, 1], d[:, 0]], 1)
    norm /= np.linalg.norm(norm, axis=1, keepdims=True) + 1e-9
    n = len(path)
    center_wobble = smooth_noise(n, 120, rng) * wobble
    # Pressure: thicker in the middle, a bit thinner at the ends.
    pressure = 0.75 + 0.25 * np.sin(np.linspace(0.15, math.pi - 0.15, n))
    pressure *= 1 + 0.12 * smooth_noise(n, 80, rng)

    for b in range(bristles):
        off = rng.uniform(-0.58, 0.58)
        bw = max(3, int(width / bristles * rng.uniform(2.0, 4.0)))
        jitter = smooth_noise(n, 40, rng) * width * 0.06
        start = int(n * rng.uniform(0, dry * 0.4)) if abs(off) > 0.25 else 0
        end = n - (int(n * rng.uniform(0, dry * 1.6)) if abs(off) > 0.3 else int(n * rng.uniform(0, 0.05)))
        # Some bristles skip a stretch (dry brush gaps).
        gap = None
        if rng.random() < 0.35 and abs(off) > 0.2:
            g0 = int(rng.uniform(start, max(start + 1, end)))
            gap = (g0, g0 + int(n * rng.uniform(0.03, 0.12)))
        segs, pts = [], []
        for i in range(start, end):
            if gap and gap[0] <= i < gap[1]:
                if len(pts) > 1:
                    segs.append(pts)
                pts = []
                continue
            o = off * width * pressure[i] + jitter[i] + center_wobble[i]
            pts.append(tuple(path[i] + norm[i] * o))
        if len(pts) > 1:
            segs.append(pts)
        for sg in segs:
            draw.line(sg, fill=255, width=bw, joint="curve")

    # Solid core so the stroke reads clearly at small sizes.
    core = [tuple(path[i] + norm[i] * center_wobble[i]) for i in range(n)]
    draw.line(core, fill=255, width=int(width * 0.48), joint="curve")
    return path


def drip(draw, x, y, length, width, rng):
    """Paint running down from (x, y)."""
    n = 80
    sway = smooth_noise(n, 40, rng) * width * 0.18
    left, right = [], []
    for i in range(n):
        t = i / (n - 1)
        half = width * (0.5 - 0.22 * t) * (1 + 0.6 * (1 - t) ** 6)
        cx, cy = x + sway[i], y + t * length
        left.append((cx - half, cy))
        right.append((cx + half, cy))
    draw.polygon(left + right[::-1], fill=255)
    ex, ey = x + sway[-1], y + length
    r = width * rng.uniform(0.42, 0.6)
    draw.ellipse([ex - r, ey - r * 0.9, ex + r, ey + r * 1.1], fill=255)


def splatter(draw, cx, cy, spread, count, rng):
    for _ in range(count):
        a = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(0.3, 1.0) * spread
        r = rng.uniform(3, 12)
        x, y = cx + math.cos(a) * dist, cy + math.sin(a) * dist
        draw.ellipse([x - r, y - r, x + r, y + r], fill=255)


def render(with_circle, seed):
    rng = np.random.default_rng(seed)
    random.seed(seed)
    mask = Image.new("L", (SS, SS), 0)
    draw = ImageDraw.Draw(mask)
    s = SS / 1024  # design in 1024 units, draw supersampled
    P = lambda x, y: (x * s, y * s)

    if with_circle:
        # Hand-drawn circle, starting top-right and overlapping a little.
        cx, cy, r = 512, 520, 330
        pts = []
        wob = smooth_noise(200, 60, rng) * 14
        for i in range(200):
            a = math.radians(-60 + i * (372 / 199))
            rr = r + wob[i]
            pts.append(P(cx + rr * math.cos(a), cy + rr * math.sin(a)))
        brush_stroke(draw, pts, 58 * s, rng, bristles=60, wobble=6 * s, dry=0.35)
        apex, left, right, bar_y = (520, 95), (245, 905), (790, 905), 590
        bar = [(130, bar_y + 8), (900, bar_y - 10)]
        stroke_w = 92
    else:
        apex, left, right, bar_y = (515, 55), (225, 815), (805, 815), 555
        bar = [(175, bar_y + 10), (865, bar_y - 12)]
        stroke_w = 118

    # Left leg (bottom -> apex), right leg (apex -> bottom), crossbar.
    brush_stroke(draw, [P(*left), P((left[0] + apex[0]) / 2 - 6, (left[1] + apex[1]) / 2), P(*apex)],
                 stroke_w * s, rng, wobble=8 * s)
    brush_stroke(draw, [P(apex[0] - 10, apex[1] + 10), P((apex[0] + right[0]) / 2 + 8, (apex[1] + right[1]) / 2), P(*right)],
                 stroke_w * s, rng, wobble=8 * s)
    brush_stroke(draw, [P(*bar[0]), P((bar[0][0] + bar[1][0]) / 2, bar_y - 4), P(*bar[1])],
                 stroke_w * 0.78 * s, rng, wobble=6 * s, dry=0.4)

    # Drips from the bottom of the legs and under the crossbar.
    for x, y, length, w in [
        (left[0] - 6, left[1] - 30, 150, 22), (left[0] + 30, left[1] - 40, 95, 15),
        (left[0] + 58, left[1] - 60, 50, 10),
        (right[0] + 6, right[1] - 30, 165, 22), (right[0] - 30, right[1] - 45, 80, 14),
        (bar[0][0] + 40, bar_y + 18, 120, 15), (bar[0][0] + 160, bar_y + 22, 60, 10),
        (bar[1][0] - 70, bar_y + 12, 140, 16), (bar[1][0] - 200, bar_y + 18, 55, 10),
        (apex[0] - 30, apex[1] + 250, 45, 9),
    ]:
        drip(draw, x * s, y * s, length * s, w * s, rng)
    splatter(draw, *P(right[0] - 60, right[1] - 160), 50 * s, 6, rng)
    splatter(draw, *P(left[0] + 90, bar_y + 120), 40 * s, 4, rng)

    # Slightly rough, not blurry edges.
    mask = mask.filter(ImageFilter.GaussianBlur(1.2 * s)).point(lambda v: 255 if v > 110 else 0)
    return mask.resize((OUT, OUT), Image.LANCZOS)


def compose(mask, bg=(0, 0, 0)):
    img = Image.new("RGB", mask.size, bg)
    img.paste(Image.new("RGB", mask.size, RED), (0, 0), mask)
    return img


def fit(mask, scale):
    """Shrink the drawing to `scale` of the canvas, centred (safe zone)."""
    m = mask.resize((int(OUT * scale), int(OUT * scale)), Image.LANCZOS)
    out = Image.new("L", (OUT, OUT), 0)
    out.paste(m, ((OUT - m.width) // 2, (OUT - m.height) // 2))
    return out


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    tiles = []
    for name, circle, seed in [("a_circle", True, 7), ("a_plain", False, 11)]:
        mask = render(circle, seed)
        full = compose(fit(mask, 0.9))
        full.save(out / f"{name}.png")
        fg = Image.new("RGBA", (OUT, OUT), (0, 0, 0, 0))
        fg_mask = fit(mask, 0.84)
        fg.paste(Image.new("RGBA", (OUT, OUT), RED + (255,)), (0, 0), fg_mask)
        fg.save(out / f"{name}_fg.png")
        mono = Image.new("RGBA", (OUT, OUT), (0, 0, 0, 0))
        mono.paste(Image.new("RGBA", (OUT, OUT), (255, 255, 255, 255)), (0, 0), fg_mask)
        mono.save(out / f"{name}_mono.png")
        tiles.append(full)
        # Status bar notification icon: white silhouette, trimmed.
        box = mask.getbbox()
        side = max(box[2] - box[0], box[3] - box[1])
        cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
        half = int(side * 0.54)
        crop = mask.crop((cx - half, cy - half, cx + half, cy + half))
        for dpi, px in [("mdpi", 24), ("hdpi", 36), ("xhdpi", 48), ("xxhdpi", 72), ("xxxhdpi", 96)]:
            small = crop.resize((px, px), Image.LANCZOS)
            icon = Image.new("RGBA", (px, px), (255, 255, 255, 0))
            icon.putalpha(small)
            icon.save(out / f"{name}_notif_{dpi}.png")

    # Preview: big icon, launcher-size icon and round (adaptive) crop.
    W = 1300
    prev = Image.new("RGB", (W, 1400), (40, 40, 40))
    d = ImageDraw.Draw(prev)
    for row, (title, img) in enumerate(zip(["1: A con circulo", "2: A sola"], tiles)):
        y = 40 + row * 680
        d.text((40, y - 30), title, fill=(255, 255, 255))
        prev.paste(img.resize((600, 600), Image.LANCZOS), (40, y))
        small = img.resize((144, 144), Image.LANCZOS)
        prev.paste(small, (700, y + 40))
        round_mask = Image.new("L", (300, 300), 0)
        ImageDraw.Draw(round_mask).ellipse([0, 0, 299, 299], fill=255)
        prev.paste(img.resize((300, 300), Image.LANCZOS), (900, y + 40), round_mask)
        tiny = img.resize((48, 48), Image.LANCZOS)
        prev.paste(tiny, (740, y + 260))
    prev.save(out / "preview.png")


if __name__ == "__main__":
    main(sys.argv[1])
