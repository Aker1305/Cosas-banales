"""Paints AlRun's icons with AlHiit's brush and writes them as Android PNGs.

Reuses AlHiit's Painter and icons (alhiit_icons.py) and adds the ones a
running app needs. Each icon is written per density as a coloured PNG with
transparency, under the resource name the app already uses.

Usage: python3 brush_icons_android.py <repo_dir> [preview.png]
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import alhiit_icons as A  # noqa: E402
from alhiit_icons import Painter, arrow_head  # noqa: E402

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

WHITE = (255, 255, 255)
PRIMARY = (255, 180, 170)      # AlHiit dark scheme primary, #FFB4AA
ON_SURFACE_VAR = (232, 188, 183)  # #E8BCB7


# ---------------------------------------------------------------- new icons

def i_run(p):
    """Running figure."""
    p.dot(620, 170, 100)
    p.stroke([(560, 330), (450, 600)], 110)                      # body
    p.stroke([(560, 340), (700, 470), (830, 470)], 80)           # front arm
    p.stroke([(540, 350), (380, 420), (280, 560)], 80)           # back arm
    p.stroke([(450, 600), (620, 720), (600, 900)], 90)           # front leg
    p.stroke([(450, 600), (330, 760), (160, 760)], 90)           # back leg


def i_walk(p):
    p.dot(540, 160, 100)
    p.stroke([(530, 320), (500, 620)], 110)
    p.stroke([(525, 340), (650, 480), (720, 560)], 80)
    p.stroke([(520, 350), (400, 470), (360, 600)], 80)
    p.stroke([(500, 620), (620, 760), (660, 900)], 90)
    p.stroke([(500, 620), (420, 780), (360, 900)], 90)


def i_bike(p):
    p.circle(250, 680, 170, 70)
    p.circle(774, 680, 170, 70)
    p.stroke([(250, 680), (430, 420), (680, 420), (774, 680)], 70)
    p.stroke([(430, 420), (520, 680), (680, 420)], 70)
    p.stroke([(400, 330), (500, 330)], 70)
    p.stroke([(660, 300), (740, 300)], 70)
    p.stroke([(680, 300), (680, 420)], 70)


def i_compass(p):
    """Orienteering: map square with a north needle."""
    p.stroke([(170, 170), (854, 170), (854, 854), (170, 854), (170, 170)], 80)
    p.fill([(700, 300), (560, 560), (450, 450)])
    p.fill([(320, 720), (450, 450), (560, 560)], 60)


def i_dot(p):
    p.dot(512, 512, 200)


def i_history(p):
    """Clock with an anticlockwise arrow."""
    cx, cy, r = 540, 512, 340
    p.arc(cx, cy, r, 200, 520, 85)
    a = math.radians(200)
    arrow_head(p, cx + r * math.cos(a), cy + r * math.sin(a), math.sin(a), -math.cos(a), 190)
    p.stroke([(540, 320), (540, 530), (680, 620)], 85)


def i_heart(p):
    pts = []
    for k in range(60):
        t = 2 * math.pi * k / 60
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((512 + x * 23, 470 - y * 23))
    p.fill(pts)


def i_watch(p):
    p.stroke([(380, 120), (400, 280)], 90)
    p.stroke([(644, 120), (624, 280)], 90)
    p.stroke([(380, 904), (400, 744)], 90)
    p.stroke([(644, 904), (624, 744)], 90)
    p.circle(512, 512, 250, 80)
    p.stroke([(512, 400), (512, 520), (590, 580)], 60)


def i_stop(p):
    p.fill([(230, 230), (794, 230), (794, 794), (230, 794)])


def i_expand_more(p):
    p.stroke([(200, 380), (512, 680), (824, 380)], 110)


def i_expand_less(p):
    p.stroke([(200, 644), (512, 344), (824, 644)], 110)


def i_arrow_up(p):
    p.stroke([(512, 860), (512, 220)], 100)
    arrow_head(p, 512, 200, 0, -1, 260, 100)


def i_arrow_down(p):
    p.stroke([(512, 164), (512, 804)], 100)
    arrow_head(p, 512, 824, 0, 1, 260, 100)


def i_square(p):
    p.stroke([(240, 240), (784, 240), (784, 784), (240, 784), (240, 240)], 110)




# ---------------------------------------------------------------- output

def render(painter, seed):
    p = Painter(seed)
    painter(p)
    return p.mask()


def colorize(mask, color, size, alpha=255):
    m = mask.resize((size, size), Image.LANCZOS)
    if alpha != 255:
        m = m.point(lambda v: v * alpha // 255)
    img = Image.new("RGBA", (size, size), color + (0,))
    img.putalpha(m)
    return img


def gps_image(level, size, color):
    """Bars painted separately so each can have its own opacity."""
    bars = [(260, 880, 600), (512, 880, 420), (764, 880, 180)]
    out = Image.new("RGBA", (size, size), color + (0,))
    for k, (x, y0, y1) in enumerate(bars):
        p = Painter(4000 + k)
        p.stroke([(x, y0), (x, y1)], 170)
        a = 255 if k < level else 70
        out.alpha_composite(colorize(p.mask(), color, size, a))
    return out


# name, painter, size in dp, colour (None = white)
ICONS = [
    ("ic_add_white_24dp", A.i_add, 24, WHITE),
    ("ic_expand_down_white_24dp", i_expand_more, 24, WHITE),
    ("ic_expand_up_white_24dp", i_expand_less, 24, WHITE),
    ("ic_heartrate_white_24dp", i_heart, 24, WHITE),
    ("ic_start_white_24dp", A.i_play_arrow, 24, WHITE),
    ("ic_watch_white_24dp", i_watch, 24, WHITE),
    ("ic_tab_main_white_24dp", i_run, 24, ON_SURFACE_VAR),
    ("ic_tab_main_seccolor_24dp", i_run, 24, PRIMARY),
    ("ic_tab_history_white_24dp", i_history, 24, ON_SURFACE_VAR),
    ("ic_tab_history_seccolor_24dp", i_history, 24, PRIMARY),
    ("ic_tab_settings_white_24dp", A.i_settings, 24, ON_SURFACE_VAR),
    ("ic_tab_settings_seccolor_24dp", A.i_settings, 24, PRIMARY),
    ("sport_running", i_run, 16, (0x46, 0xFF, 0xBE)),
    ("sport_biking", i_bike, 16, (0xFE, 0xBC, 0x5A)),
    ("sport_walking", i_walk, 16, (0xAC, 0xBF, 0xFF)),
    ("sport_orienteering", i_compass, 16, (0xFF, 0xB3, 0x8E)),
    ("sport_other", i_dot, 16, (0xFF, 0xD9, 0x5C)),
    ("step_active", A.i_play_arrow, 16, (0xFF, 0x97, 0x8E)),
    ("step_resting", A.i_pause, 16, (0x75, 0xD4, 0xFF)),
    ("step_recovery", i_square, 16, (0xDC, 0xE7, 0x75)),
    ("step_warmup", i_arrow_up, 16, (0xFF, 0xB7, 0x4D)),
    ("step_cooldown", i_arrow_down, 16, (0x80, 0xDE, 0xEA)),
    ("step_repeat", A.i_replay, 16, (0xE0, 0xE0, 0xE0)),
]

# Run screen buttons and notification actions (module common)
COMMON_ICONS = [
    ("ic_av_play_arrow", A.i_play_arrow, 32, WHITE),
    ("ic_av_pause", A.i_pause, 32, WHITE),
    ("ic_av_stop", i_stop, 32, WHITE),
    ("ic_av_newlap", A.i_flag, 32, WHITE),
]


def write(res_dir, name, img_for_size, dp):
    for dens, f in DENSITIES.items():
        d = res_dir / f"drawable-{dens}"
        d.mkdir(parents=True, exist_ok=True)
        img_for_size(round(dp * f)).save(d / f"{name}.png", optimize=True)


def build(repo, preview=None):
    repo = Path(repo)
    app_res = repo / "app" / "res"
    common_res = repo / "common" / "src" / "main" / "res"
    sheet_items = []
    for i, (name, painter, dp, color) in enumerate(ICONS + COMMON_ICONS):
        mask = render(painter, 2000 + i)
        res = common_res if (name, painter, dp, color) in COMMON_ICONS else app_res
        write(res, name, lambda px, m=mask, c=color: colorize(m, c, px), dp)
        sheet_items.append((name, colorize(mask, color, 96)))
    for level in range(4):
        name = f"ic_gps_{level}"
        write(app_res, name, lambda px, lv=level: gps_image(lv, px, WHITE), 14)
        sheet_items.append((name, gps_image(level, 96, WHITE)))

    if preview:
        cols, cell = 8, 140
        rows = math.ceil(len(sheet_items) / cols)
        sheet = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 255))
        d = ImageDraw.Draw(sheet)
        for i, (name, img) in enumerate(sheet_items):
            x, y = (i % cols) * cell, (i // cols) * cell
            sheet.alpha_composite(img, (x + 22, y + 8))
            d.text((x + 4, y + 112), name[:22], fill=(150, 150, 150, 255))
        sheet.convert("RGB").save(preview)
    print(f"{len(sheet_items)} icons")


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
