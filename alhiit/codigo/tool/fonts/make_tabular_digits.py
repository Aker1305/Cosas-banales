"""Makes the digits of a TrueType font equal width (tabular), centred.

Used so the workout timer does not shift sideways every second.
Usage: python3 make_tabular_digits.py <in.ttf> <out.ttf>
"""
import sys

from fontTools.ttLib import TTFont

src, dst = sys.argv[1], sys.argv[2]
font = TTFont(src)
cmap = font.getBestCmap()
hmtx = font["hmtx"]
glyf = font["glyf"]

digits = [cmap[ord(c)] for c in "0123456789"]
width = max(hmtx[g][0] for g in digits)

for name in digits:
    adv, lsb = hmtx[name]
    shift = (width - adv) // 2
    glyph = glyf[name]
    if glyph.numberOfContours > 0:
        coords = glyph.coordinates
        coords.translate((shift, 0))
        glyph.recalcBounds(glyf)
        hmtx[name] = (width, glyph.xMin)
    else:
        hmtx[name] = (width, lsb + shift)

# Mark the font as modified (Apache 2.0, section 4b).
for rec in font["name"].names:
    if rec.nameID in (3, 5):
        rec.string = rec.toUnicode() + " (AlHiit: tabular digits)"

font.save(dst)
print(f"digits set to width {width}: {dst}")
