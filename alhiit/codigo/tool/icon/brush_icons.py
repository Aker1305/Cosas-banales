"""Builds AlHiit's brush-painted icon font.

Each icon is painted with brush strokes on a 1024 x 1024 bitmap, traced to
vector outlines (potrace) and stored as a glyph of an OpenType font.

Usage: python3 brush_icons.py <project_dir> [preview.png]
Writes:
  <project_dir>/assets/fonts/AlHiitIcons.otf
  <project_dir>/lib/core/ui/brush_icons.dart
Requires: pillow, numpy, potracer, fonttools.
"""
import math
import sys
from pathlib import Path

import numpy as np
import potrace
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.t2CharStringPen import T2CharStringPen
from PIL import Image, ImageDraw, ImageFilter

N = 1024          # canvas = em size
W = 92            # default stroke width
FIRST_CODEPOINT = 0xE000


# ---------------------------------------------------------------- painting

class Painter:
    """Brush-like primitives on a 1024 x 1024 mask."""

    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.img = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.img)

    def _noise(self, n, scale):
        k = max(2, int(n / scale) + 2)
        pts = self.rng.uniform(-1, 1, k)
        return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)

    def stroke(self, points, w=W, dry=0.12):
        """Brush stroke along a polyline: solid core + frayed bristles."""
        pts = np.array(points, float)
        seg = np.sqrt(((pts[1:] - pts[:-1]) ** 2).sum(1))
        cum = np.concatenate([[0], np.cumsum(seg)])
        n = max(20, int(cum[-1] / 4))
        t = np.linspace(0, cum[-1], n)
        path = np.stack([np.interp(t, cum, pts[:, 0]), np.interp(t, cum, pts[:, 1])], 1)
        d = np.gradient(path, axis=0)
        nrm = np.stack([-d[:, 1], d[:, 0]], 1)
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
        wob = self._noise(n, 40) * w * 0.05

        core = [tuple(path[i] + nrm[i] * wob[i]) for i in range(n)]
        self.d.line(core, fill=255, width=int(w * 0.78), joint="curve")
        r = w * 0.39
        for p in (core[0], core[-1]):
            self.d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)

        for _ in range(26):
            off = self.rng.uniform(-0.5, 0.5)
            jit = self._noise(n, 25) * w * 0.05
            s = int(n * self.rng.uniform(0, dry)) if abs(off) > 0.3 else 0
            e = n - (int(n * self.rng.uniform(0, dry * 1.5)) if abs(off) > 0.3 else 0)
            line = [tuple(path[i] + nrm[i] * (off * w + jit[i] + wob[i])) for i in range(s, e)]
            if len(line) > 1:
                self.d.line(line, fill=255, width=max(6, int(w * 0.12)), joint="curve")

    def arc(self, cx, cy, r, a0, a1, w=W):
        a = np.radians(np.linspace(a0, a1, max(12, int(abs(a1 - a0) / 4))))
        self.stroke(list(zip(cx + r * np.cos(a), cy + r * np.sin(a))), w)

    def circle(self, cx, cy, r, w=W):
        self.arc(cx, cy, r, -80, 285, w)

    def dot(self, cx, cy, r):
        a = np.linspace(0, 2 * math.pi, 48, endpoint=False)
        rr = r * (1 + 0.06 * self._noise(48, 6))
        self.d.polygon(list(zip(cx + rr * np.cos(a), cy + rr * np.sin(a))), fill=255)

    def fill(self, poly, w=W):
        """Filled shape with brushed outline."""
        self.d.polygon(poly, fill=255)
        self.stroke(list(poly) + [poly[0]], w * 0.55, dry=0.05)

    def erase(self, poly):
        self.d.polygon(poly, fill=0)

    def mask(self):
        m = self.img.filter(ImageFilter.GaussianBlur(3))
        return m.point(lambda v: 255 if v > 120 else 0)


# ---------------------------------------------------------------- icons
# Canvas 1024; Material icons keep ~2/24 padding, so draw in ~[90, 934].

def arrow_head(p, x, y, dx, dy, size=170, w=W):
    """Open arrow head at (x, y) pointing to (dx, dy)."""
    a = math.atan2(dy, dx)
    for s in (-1, 1):
        b = a + math.pi + s * math.radians(42)
        p.stroke([(x + size * math.cos(b), y + size * math.sin(b)), (x, y)], w)


def i_add(p):
    p.stroke([(512, 190), (512, 834)], 110)
    p.stroke([(190, 512), (834, 512)], 110)


def i_add_circle(p):
    p.circle(512, 512, 370)
    p.stroke([(512, 320), (512, 704)])
    p.stroke([(320, 512), (704, 512)])


def i_arrow_back(p):
    p.stroke([(830, 512), (210, 512)])
    arrow_head(p, 200, 512, -1, 0, 260)


def i_chevron_right(p):
    p.stroke([(380, 200), (680, 512), (380, 824)], 110)


def i_close(p):
    p.stroke([(230, 230), (794, 794)], 110)
    p.stroke([(794, 230), (230, 794)], 110)


def i_code(p):
    p.stroke([(360, 260), (130, 512), (360, 764)])
    p.stroke([(664, 260), (894, 512), (664, 764)])
    p.stroke([(580, 200), (444, 824)], 70)


def i_palette(p):
    p.arc(512, 512, 370, 20, 330)
    p.stroke([(860, 420), (760, 520), (820, 640), (840, 700)], 80)
    for x, y in [(330, 420), (470, 300), (640, 330), (330, 620)]:
        p.dot(x, y, 60)


def i_copy(p):
    p.stroke([(330, 190), (840, 190), (840, 700)], 80)
    p.stroke([(180, 330), (690, 330), (690, 840), (180, 840), (180, 330)], 80)


def i_delete(p):
    p.stroke([(170, 260), (854, 260)])
    p.stroke([(400, 250), (420, 150), (604, 150), (624, 250)], 70)
    p.stroke([(250, 330), (300, 880), (724, 880), (774, 330)])
    p.stroke([(430, 420), (440, 780)], 66)
    p.stroke([(594, 420), (584, 780)], 66)


def i_download(p):
    p.stroke([(512, 130), (512, 640)])
    arrow_head(p, 512, 650, 0, 1, 230)
    p.stroke([(160, 880), (864, 880)])


def i_upload(p):
    p.stroke([(512, 690), (512, 170)])
    arrow_head(p, 512, 160, 0, -1, 230)
    p.stroke([(160, 880), (864, 880)])


def i_drag_handle(p):
    p.stroke([(170, 400), (854, 400)])
    p.stroke([(170, 624), (854, 624)])


def i_edit(p):
    p.stroke([(780, 180), (300, 660)], 150)
    p.fill([(240, 640), (380, 780), (170, 860)])


def i_emoji_people(p):
    p.dot(512, 190, 95)
    p.stroke([(160, 300), (512, 420), (864, 300)])
    p.stroke([(512, 420), (512, 620)], 110)
    p.stroke([(512, 600), (340, 880)])
    p.stroke([(512, 600), (684, 880)])


def i_error_outline(p):
    p.circle(512, 512, 370)
    p.stroke([(512, 290), (512, 580)], 100)
    p.dot(512, 720, 62)


def i_fitness_center(p):
    p.stroke([(220, 512), (804, 512)], 80)
    for x in (300, 724):
        p.stroke([(x, 300), (x, 724)], 120)
    for x in (150, 874):
        p.stroke([(x, 390), (x, 634)], 90)


def i_flag(p):
    p.stroke([(240, 120), (240, 910)])
    p.fill([(250, 170), (800, 230), (680, 380), (800, 530), (250, 520)])


def i_info_outline(p):
    p.circle(512, 512, 370)
    p.dot(512, 320, 62)
    p.stroke([(512, 450), (512, 740)], 100)


def i_more_horiz(p):
    for x in (220, 512, 804):
        p.dot(x, 512, 85)


def i_more_vert(p):
    for y in (220, 512, 804):
        p.dot(512, y, 85)


def i_music_note(p):
    p.stroke([(600, 140), (600, 700)], 90)
    p.stroke([(600, 150), (800, 250), (820, 380)], 90)
    p.dot(440, 730, 170)


def i_queue_music(p):
    for y in (220, 400):
        p.stroke([(130, y), (680, y)], 80)
    p.stroke([(130, 580), (470, 580)], 80)
    p.stroke([(780, 230), (780, 720)], 80)
    p.stroke([(780, 240), (900, 300)], 70)
    p.dot(670, 760, 125)


def i_open_in_new(p):
    p.stroke([(450, 170), (170, 170), (170, 854), (854, 854), (854, 574)], 80)
    p.stroke([(450, 574), (850, 174)], 80)
    p.stroke([(600, 170), (854, 170), (854, 424)], 80)


def i_pause(p):
    p.stroke([(360, 190), (360, 834)], 170)
    p.stroke([(664, 190), (664, 834)], 170)


def i_play_arrow(p):
    p.fill([(300, 160), (860, 512), (300, 864)])


def i_skip_next(p):
    p.fill([(180, 200), (640, 512), (180, 824)])
    p.stroke([(800, 200), (800, 824)], 120)


def i_skip_previous(p):
    p.fill([(844, 200), (384, 512), (844, 824)])
    p.stroke([(224, 200), (224, 824)], 120)


def i_record_voice_over(p):
    p.dot(380, 400, 160)
    p.stroke([(120, 880), (170, 680), (380, 610), (590, 680), (640, 880)], 100)
    p.arc(380, 400, 330, -50, 50, 70)
    p.arc(380, 400, 470, -45, 45, 70)


def i_remove_circle_outline(p):
    p.circle(512, 512, 370)
    p.stroke([(320, 512), (704, 512)])


def i_replay(p):
    # Circular arrow, open at the top right; the head points along the arc.
    cx, cy, r, end = 512, 545, 330, 235
    p.arc(cx, cy, r, -55, end, 90)
    a = math.radians(end)
    arrow_head(p, cx + r * math.cos(a), cy + r * math.sin(a),
               -math.sin(a), math.cos(a), 210)


def i_save(p):
    p.stroke([(170, 170), (700, 170), (854, 324), (854, 854), (170, 854), (170, 170)], 80)
    p.stroke([(330, 180), (330, 380), (640, 380), (640, 180)], 70)
    p.dot(512, 650, 110)


def i_settings(p):
    for k in range(8):
        a = math.radians(k * 45)
        p.stroke([(512 + 250 * math.cos(a), 512 + 250 * math.sin(a)),
                  (512 + 400 * math.cos(a), 512 + 400 * math.sin(a))], 130)
    p.circle(512, 512, 255, 110)
    p.dot(512, 512, 70)


def i_share(p):
    a, b, c = (760, 220), (260, 512), (760, 804)
    p.stroke([a, b, c], 70)
    for x, y in (a, b, c):
        p.dot(x, y, 120)


def i_snooze(p):
    p.stroke([(140, 250), (440, 250), (140, 560), (440, 560)], 80)
    p.stroke([(520, 520), (860, 520), (520, 860), (860, 860)], 90)


def i_stacked_bar_chart(p):
    # Three bars of different height: "serie asimétrica".
    p.stroke([(230, 880), (230, 160)], 150)
    p.stroke([(512, 880), (512, 420)], 150)
    p.stroke([(794, 880), (794, 640)], 150)


def i_timer(p):
    p.circle(512, 570, 320)
    p.stroke([(400, 120), (624, 120)], 90)
    p.stroke([(512, 130), (512, 240)], 80)
    p.stroke([(512, 570), (650, 420)], 80)
    p.stroke([(790, 250), (860, 180)], 70)


def i_volume_up(p):
    p.fill([(130, 400), (300, 400), (500, 200), (500, 824), (300, 624), (130, 624)])
    p.arc(470, 512, 190, -50, 50, 75)
    p.arc(470, 512, 360, -50, 50, 75)


def i_ac_unit(p):
    for k in range(3):
        a = math.radians(90 + k * 60)
        dx, dy = 380 * math.cos(a), 380 * math.sin(a)
        p.stroke([(512 - dx, 512 - dy), (512 + dx, 512 + dy)], 80)
        for s in (-1, 1):
            ex, ey = 512 + s * dx * 0.72, 512 + s * dy * 0.72
            for t in (-1, 1):
                b = a + (0 if s > 0 else math.pi) + t * math.radians(140)
                p.stroke([(ex, ey), (ex - 120 * math.cos(b), ey - 120 * math.sin(b))], 60)


def i_brightness(p):
    p.circle(512, 512, 230, 80)
    p.fill([(512, 300), (512, 724), (420, 700), (330, 620), (300, 512), (330, 400), (420, 320)], 40)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        p.stroke([(512 + 330 * math.cos(a), 512 + 330 * math.sin(a)),
                  (512 + 430 * math.cos(a), 512 + 430 * math.sin(a))], 70)


def i_arrow_forward_ios(p):
    i_chevron_right(p)


# name -> painter. Order fixes the code points: only append new icons.
ICONS = [
    ("add", i_add), ("add_circle", i_add_circle), ("arrow_back", i_arrow_back),
    ("arrow_forward_ios", i_arrow_forward_ios), ("chevron_right", i_chevron_right),
    ("close", i_close), ("code", i_code), ("color_lens", i_palette),
    ("palette_outlined", i_palette), ("content_copy", i_copy), ("copy", i_copy),
    ("delete", i_delete), ("download", i_download), ("upload", i_upload),
    ("drag_handle", i_drag_handle), ("edit", i_edit), ("emoji_people", i_emoji_people),
    ("error_outline", i_error_outline), ("fitness_center", i_fitness_center),
    ("flag", i_flag), ("info_outline", i_info_outline), ("more_horiz", i_more_horiz),
    ("more_vert", i_more_vert), ("music_note", i_music_note),
    ("queue_music", i_queue_music), ("open_in_new", i_open_in_new),
    ("pause", i_pause), ("play_arrow", i_play_arrow), ("skip_next", i_skip_next),
    ("skip_previous", i_skip_previous),
    ("record_voice_over_outlined", i_record_voice_over),
    ("remove_circle_outline", i_remove_circle_outline), ("replay", i_replay),
    ("restart_alt", i_replay), ("save", i_save), ("settings", i_settings),
    ("share", i_share), ("snooze", i_snooze), ("stacked_bar_chart", i_stacked_bar_chart),
    ("timer", i_timer), ("timer_10_select_rounded", i_timer), ("volume_up", i_volume_up),
    ("ac_unit", i_ac_unit), ("brightness_6_outlined", i_brightness),
]


# ---------------------------------------------------------------- font

def trace(mask):
    # potracer traces the False pixels as shapes: pass the icon as False.
    bm = potrace.Bitmap(np.array(mask) <= 127)
    return bm.trace(turdsize=40, alphamax=1.0, opticurve=True, opttolerance=0.3)


def glyph_charstring(path):
    pen = T2CharStringPen(N, None)
    fy = lambda pt: (pt.x, N - pt.y)
    for curve in path:
        pen.moveTo(fy(curve.start_point))
        for seg in curve.segments:
            if seg.is_corner:
                pen.lineTo(fy(seg.c))
                pen.lineTo(fy(seg.end_point))
            else:
                pen.curveTo(fy(seg.c1), fy(seg.c2), fy(seg.end_point))
        pen.closePath()
    return pen.getCharString()


def build(project, preview=None):
    project = Path(project)
    names = [".notdef"]
    cmap, charstrings, masks = {}, {".notdef": T2CharStringPen(N, None).getCharString()}, {}
    for i, (name, painter) in enumerate(ICONS):
        p = Painter(seed=1000 + i)
        painter(p)
        mask = p.mask()
        masks[name] = mask
        gname = f"icon_{name}"
        names.append(gname)
        cmap[FIRST_CODEPOINT + i] = gname
        charstrings[gname] = glyph_charstring(trace(mask))

    fb = FontBuilder(N, isTTF=False)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap(cmap)
    fb.setupCFF("AlHiitIcons", {"FullName": "AlHiit Icons"}, charstrings, {})
    fb.setupHorizontalMetrics({g: (N, 0) for g in names})
    fb.setupHorizontalHeader(ascent=N, descent=0)
    fb.setupNameTable({"familyName": "AlHiitIcons", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=N, sTypoDescender=0, usWinAscent=N, usWinDescent=0)
    fb.setupPost()
    out = project / "assets" / "fonts" / "AlHiitIcons.otf"
    out.parent.mkdir(parents=True, exist_ok=True)
    fb.save(str(out))

    dart = ["// Generated by tool/icon/brush_icons.py. Do not edit by hand.",
            "// Names match Material's Icons (snake_case).",
            "// ignore_for_file: constant_identifier_names",
            "import 'package:flutter/widgets.dart';", "",
            "/// AlHiit's brush-painted icons, same names as Material [Icons].",
            "class BrushIcons {", "  BrushIcons._();", "",
            "  static const String _family = 'AlHiitIcons';", ""]
    for i, (name, _) in enumerate(ICONS):
        dart.append(f"  static const IconData {name} =\n"
                    f"      IconData(0x{FIRST_CODEPOINT + i:X}, fontFamily: _family);")
    dart.append("}")
    dart_out = project / "lib" / "core" / "ui" / "brush_icons.dart"
    dart_out.parent.mkdir(parents=True, exist_ok=True)
    dart_out.write_text("\n".join(dart) + "\n")

    if preview:
        cols, cell = 8, 150
        rows = math.ceil(len(ICONS) / cols)
        sheet = Image.new("RGB", (cols * cell, rows * (cell + 20) * 2), (0, 0, 0))
        d = ImageDraw.Draw(sheet)
        for i, (name, _) in enumerate(ICONS):
            x, y = (i % cols) * cell, (i // cols) * (cell + 20)
            big = masks[name].resize((110, 110), Image.LANCZOS)
            sheet.paste((214, 0, 18), (x + 20, y + 5), big)
            small = masks[name].resize((24, 24), Image.LANCZOS)
            sheet.paste((255, 255, 255), (x + 120, y + 90), small)
            d.text((x + 5, y + 120), name[:20], fill=(160, 160, 160))
        sheet.crop((0, 0, cols * cell, rows * (cell + 20))).save(preview)
    print(f"{len(ICONS)} icons -> {out}")


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
