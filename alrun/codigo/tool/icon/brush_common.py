"""Brush helpers copied from AlHiit (tool/icon/brush_a.py) so both icons share one style."""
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


