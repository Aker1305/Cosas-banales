"""Draws a brush-painted red lightning bolt on black for the AlRun app icon.

Same brush, colour and output set as AlHiit's brush_a.py.

Usage: python3 brush_bolt.py <out_dir>
Writes:
  bolt.png          1024x1024 full icon (red on black)
  bolt_fg.png       1024x1024 transparent foreground (red), adaptive icon safe zone
  bolt_mono.png     1024x1024 white silhouette (monochrome / themed icon)
  bolt_notif_*.png  status bar icons (white silhouette) per density
  preview.png       large, launcher size, round mask and small sizes
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from brush_common import OUT, RED, SS, brush_stroke, drip, splatter  # noqa: E402


def render(seed):
    rng = np.random.default_rng(seed)
    mask = Image.new("L", (SS, SS), 0)
    draw = ImageDraw.Draw(mask)
    s = SS / 1024
    P = lambda x, y: (x * s, y * s)  # noqa: E731

    # Zig-zag bolt: top-right -> middle-left, short step right, then down to a sharp tip.
    top, mid_l, mid_r, tip = (690, 40), (380, 560), (650, 470), (330, 985)
    w = 128

    brush_stroke(draw, [P(*top), P((top[0] + mid_l[0]) / 2 + 6, (top[1] + mid_l[1]) / 2), P(*mid_l)],
                 w * s, rng, wobble=8 * s)
    brush_stroke(draw, [P(mid_l[0] - 45, mid_l[1] + 10), P((mid_l[0] + mid_r[0]) / 2, (mid_l[1] + mid_r[1]) / 2 + 4),
                        P(mid_r[0] + 40, mid_r[1] - 10)],
                 w * 0.85 * s, rng, wobble=6 * s, dry=0.35)
    # Lower leg tapering to a point: several strokes, each thinner and longer.
    for frac, width, dry in [(0.55, 1.0, 0.25), (0.8, 0.62, 0.3), (1.0, 0.3, 0.2)]:
        end = (mid_r[0] + (tip[0] - mid_r[0]) * frac, mid_r[1] + (tip[1] - mid_r[1]) * frac)
        brush_stroke(draw, [P(*mid_r), P((mid_r[0] + end[0]) / 2 - 4, (mid_r[1] + end[1]) / 2), P(*end)],
                     w * width * s, rng, wobble=6 * s, dry=dry)

    # Paint running down, like the A of AlHiit.
    for x, y, length, dw in [
        (mid_l[0] - 20, mid_l[1] + 45, 150, 22), (mid_l[0] + 60, mid_l[1] + 30, 75, 13),
        (mid_r[0] + 45, mid_r[1] + 25, 165, 20), (mid_r[0] + 5, mid_r[1] + 60, 60, 11),
        (top[0] - 120, top[1] + 210, 45, 9),
    ]:
        drip(draw, x * s, y * s, length * s, dw * s, rng)
    splatter(draw, *P(tip[0] + 150, tip[1] - 150), 50 * s, 6, rng)
    splatter(draw, *P(top[0] - 160, top[1] + 120), 40 * s, 4, rng)

    mask = mask.filter(ImageFilter.GaussianBlur(1.2 * s)).point(lambda v: 255 if v > 110 else 0)
    return mask.resize((OUT, OUT), Image.LANCZOS)


def compose(mask, bg=(0, 0, 0)):
    img = Image.new("RGB", mask.size, bg)
    img.paste(Image.new("RGB", mask.size, RED), (0, 0), mask)
    return img


def fit(mask, scale):
    """Shrink the drawing to `scale` of the canvas, centred."""
    m = mask.resize((int(OUT * scale), int(OUT * scale)), Image.LANCZOS)
    out = Image.new("L", (OUT, OUT), 0)
    out.paste(m, ((OUT - m.width) // 2, (OUT - m.height) // 2))
    return out


def main(out_dir, seed=5):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    mask = render(seed)

    full = compose(fit(mask, 0.9))
    full.save(out / "bolt.png")
    fg_mask = fit(mask, 0.84)
    fg = Image.new("RGBA", (OUT, OUT), (0, 0, 0, 0))
    fg.paste(Image.new("RGBA", (OUT, OUT), RED + (255,)), (0, 0), fg_mask)
    fg.save(out / "bolt_fg.png")
    mono = Image.new("RGBA", (OUT, OUT), (0, 0, 0, 0))
    mono.paste(Image.new("RGBA", (OUT, OUT), (255, 255, 255, 255)), (0, 0), fg_mask)
    mono.save(out / "bolt_mono.png")

    box = mask.getbbox()
    side = max(box[2] - box[0], box[3] - box[1])
    cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
    half = int(side * 0.54)
    crop = mask.crop((cx - half, cy - half, cx + half, cy + half))
    for dpi, px in [("mdpi", 24), ("hdpi", 36), ("xhdpi", 48), ("xxhdpi", 72), ("xxxhdpi", 96)]:
        small = crop.resize((px, px), Image.LANCZOS)
        icon = Image.new("RGBA", (px, px), (255, 255, 255, 0))
        icon.putalpha(small)
        icon.save(out / f"bolt_notif_{dpi}.png")

    prev = Image.new("RGB", (1300, 700), (40, 40, 40))
    prev.paste(full.resize((600, 600), Image.LANCZOS), (40, 50))
    prev.paste(full.resize((144, 144), Image.LANCZOS), (700, 90))
    round_mask = Image.new("L", (300, 300), 0)
    ImageDraw.Draw(round_mask).ellipse([0, 0, 299, 299], fill=255)
    adaptive = compose(fg_mask)
    prev.paste(adaptive.resize((300, 300), Image.LANCZOS), (900, 90), round_mask)
    prev.paste(full.resize((48, 48), Image.LANCZOS), (740, 310))
    prev.save(out / "preview.png")


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 5)
