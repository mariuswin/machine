#!/usr/bin/env python3
"""Build the Schemium logo SVGs from the machine's own fonts.

Every letter is converted to an SVG path here, so the SVGs embed no font
and need none to render. The fonts are the ones my/settings.scm names
(Libertinus, Cascadia Code), both under the SIL Open Font License;
outlines drawn from them in a logo are artwork, not font software.

Run from the repository root (see logo/README.md for the nix shell):

Fonts are found with fc-match unless LIBERTINUS_DIR / CASCADIA_DIR say
where the .otf files are.
"""

import os
import subprocess
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

OUT = Path(__file__).resolve().parent.parent

# Ink and paper, the machine's paper-light theme.
INK = "#16161a"
PAPER = "#f4f2ed"


def find_font(pattern, env, name):
    d = os.environ.get(env)
    if d:
        return str(Path(d) / name)
    return subprocess.run(["fc-match", "-f", "%{file}", pattern],
                          capture_output=True, text=True, check=True).stdout


FONTS = {
    "serif-semibold": find_font("Libertinus Serif:style=Semibold",
                                "LIBERTINUS_DIR", "LibertinusSerif-Semibold.otf"),
    "sans": find_font("Libertinus Sans:style=Regular",
                      "LIBERTINUS_DIR", "LibertinusSans-Regular.otf"),
    "sans-bold": find_font("Libertinus Sans:style=Bold",
                           "LIBERTINUS_DIR", "LibertinusSans-Bold.otf"),
    "code": find_font("Cascadia Code:style=Regular",
                      "CASCADIA_DIR", "CascadiaCode-Regular.otf"),
    "code-semibold": find_font("Cascadia Code:style=SemiBold",
                               "CASCADIA_DIR", "CascadiaCode-SemiBold.otf"),
}
_cache = {}


def font(key):
    if key not in _cache:
        _cache[key] = TTFont(FONTS[key])
    return _cache[key]


def num(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def measure(key, text, size, tracking=0.0):
    f = font(key)
    upm = f["head"].unitsPerEm
    cmap = f.getBestCmap()
    hmtx = f["hmtx"]
    w = sum(hmtx[cmap[ord(c)]][0] for c in text) * size / upm
    return w + tracking * size * (len(text) - 1)


def ink_box(key, text, size, tracking=0.0):
    """Horizontal ink extent (left, right) of TEXT set at x=0."""
    f = font(key)
    upm = f["head"].unitsPerEm
    cmap = f.getBestCmap()
    gs = f.getGlyphSet()
    from fontTools.pens.boundsPen import BoundsPen
    x, lo, hi = 0.0, None, None
    for c in text:
        g = cmap[ord(c)]
        bp = BoundsPen(gs)
        gs[g].draw(bp)
        if bp.bounds:
            a = x + bp.bounds[0] * size / upm
            b = x + bp.bounds[2] * size / upm
            lo = a if lo is None else min(lo, a)
            hi = b if hi is None else max(hi, b)
        x += f["hmtx"][g][0] * size / upm + tracking * size
    return lo, hi


def text(key, s, size, x, y, tracking=0.0, anchor="start", optical=True):
    """Path data for S with its baseline at Y. With OPTICAL the anchor uses
    the ink extent, not the advance widths, so centred text is centred."""
    if optical:
        lo, hi = ink_box(key, s, size, tracking)
    else:
        lo, hi = 0.0, measure(key, s, size, tracking)
    if anchor == "middle":
        x -= (lo + hi) / 2
    elif anchor == "end":
        x -= hi
    else:
        x -= lo
    f = font(key)
    upm = f["head"].unitsPerEm
    cmap = f.getBestCmap()
    gs = f.getGlyphSet()
    k = size / upm
    out = []
    for c in s:
        g = cmap[ord(c)]
        pen = SVGPathPen(gs, ntos=num)
        gs[g].draw(TransformPen(pen, (k, 0, 0, -k, x, y)))
        out.append(pen.getCommands())
        x += f["hmtx"][g][0] * k + tracking * size
    return "".join(out)


def fit(key, s, width, tracking=0.0):
    """The size at which S's ink is WIDTH wide."""
    lo, hi = ink_box(key, s, 100, tracking)
    return width * 100 / (hi - lo)


def cap_height(key, size):
    f = font(key)
    return f["OS/2"].sCapHeight * size / f["head"].unitsPerEm


def svg(w, h, body, title, bg=None):
    rect = f'<rect width="{num(w)}" height="{num(h)}" fill="{bg}"/>\n' if bg else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {num(w)} {num(h)}" '
            f'width="{num(w * 4)}" height="{num(h * 4)}" role="img" aria-label="{title}">\n'
            f'<title>{title}</title>\n{rect}{body}</svg>\n')


def write(name, content):
    p = OUT / name
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content)
    print(p.relative_to(OUT.parent))


# The element. 75: Scheme was born in 1975. 349: MIT AI Memo 349,
# "Scheme: An Interpreter for Extended Lambda Calculus" (Sussman, Steele).
NUMBER = "75"
MASS = "349"
NAME = "SCHEMIUM"

# ---------------------------------------------------------------------------
# Concept A: the element tile. An outlined square in the way a periodic
# table prints one: number top left, mass top right, symbol, name.


def tile_a(ink, size=100, full=True):
    s = size
    b = 3.0          # border
    parts = [f'<rect x="{num(b/2)}" y="{num(b/2)}" width="{num(s-b)}" '
             f'height="{num(s-b)}" fill="none" stroke="{ink}" stroke-width="{num(b)}"/>']
    if full:
        d = text("code", NUMBER, 12, 11, 22)
        d += text("code", MASS, 12, s - 11, 22, anchor="end")
        d += text("serif-semibold", "Scm", 40, s / 2, 66, tracking=0.0, anchor="middle")
        d += text("sans", NAME, 8.2, s / 2, 86, tracking=0.16, anchor="middle")
    else:
        # Favicon cut: symbol only, larger and heavier, thicker frame.
        parts = [f'<rect x="4" y="4" width="{num(s-8)}" height="{num(s-8)}" fill="none" '
                 f'stroke="{ink}" stroke-width="8"/>']
        d = text("serif-semibold", "Scm", fit("serif-semibold", "Scm", 68), s / 2, 66, anchor="middle")
    parts.append(f'<path fill="{ink}" d="{d}"/>')
    return "\n".join(parts) + "\n"


# ---------------------------------------------------------------------------
# Concept B: the file. A solid tile whose symbol is the file name ending,
# .scm, in the code font; the dot sits where a chemist's charge would.


def tile_b(ink, paper, size=100, full=True, transparent=True):
    s = size
    mid = "m"
    if full:
        d = text("code", NUMBER, 12, 11, 22)
        d += text("code-semibold", ".scm", 36, s / 2, 63, anchor="middle")
        d += text("code", NAME, 8.4, s / 2, 86, tracking=0.08, anchor="middle")
    else:
        d = text("code-semibold", ".scm", fit("code-semibold", ".scm", 80), s / 2, 64, anchor="middle")
    if transparent:
        # The letters are cut out of the tile, so it sits on any background.
        return (f'<mask id="{mid}"><rect width="{s}" height="{s}" fill="#fff"/>'
                f'<path fill="#000" d="{d}"/></mask>\n'
                f'<rect width="{s}" height="{s}" fill="{ink}" mask="url(#{mid})"/>\n')
    return (f'<rect width="{s}" height="{s}" fill="{ink}"/>\n'
            f'<path fill="{paper}" d="{d}"/>\n')


# ---------------------------------------------------------------------------
# Concept C: the list. The tile's left and right sides are a Lisp's
# parentheses; the symbol sits inside them like an expression.


def paren(ink, x, top, bottom, bulge, w, left=True):
    """A parenthesis as a filled crescent: an outer and an inner arc."""
    h = bottom - top
    sgn = -1 if left else 1
    xo = x + sgn * bulge          # outer arc's apex
    xi = x + sgn * (bulge - w)    # inner arc's apex
    # Quadratic-free: two circular arcs through the ends and an apex.
    def radius(sag):
        return (sag * sag + (h / 2) ** 2) / (2 * sag)
    ro, ri = radius(bulge), radius(bulge - w)
    sweep_o = 0 if left else 1
    sweep_i = 1 - sweep_o
    return (f'M{num(x)} {num(top)}A{num(ro)} {num(ro)} 0 0 {sweep_o} {num(x)} {num(bottom)}'
            f'A{num(ri)} {num(ri)} 0 0 {sweep_i} {num(x)} {num(top)}Z')


def tile_c(ink, size=100, full=True):
    s = size
    if full:
        d = paren(ink, 22, 10, 90, 15, 4.2, left=True)
        d += paren(ink, s - 22, 10, 90, 15, 4.2, left=False)
        d += text("code", NUMBER, 10, s / 2, 26, anchor="middle")
        d += text("sans-bold", "Scm", 34, s / 2, 63, anchor="middle")
        d += text("sans", NAME, 6.6, s / 2, 80, tracking=0.14, anchor="middle")
    else:
        d = paren(ink, 17, 8, 92, 14, 9, left=True)
        d += paren(ink, s - 17, 8, 92, 14, 9, left=False)
        d += text("sans-bold", "Scm", fit("sans-bold", "Scm", 60), s / 2, 64, anchor="middle")
    return f'<path fill="{ink}" d="{d}"/>\n'


# ---------------------------------------------------------------------------
# Wordmarks: the tile beside the name.


def wordmark(tile_body, ink, name_font, tracking, h=100):
    gap = 22
    size = 34
    y = h / 2 + cap_height(name_font, size) / 2
    lo, hi = ink_box(name_font, NAME, size, tracking)
    w = h + gap + (hi - lo) + 2
    body = tile_body + f'<path fill="{ink}" d="{text(name_font, NAME, size, h + gap, y, tracking)}"/>\n'
    return w, h, body


def build():
    themes = {"light": (INK, PAPER), "dark": (PAPER, INK)}
    for theme, (ink, paper) in themes.items():
        # A
        write(f"a-tile/schemium-tile-{theme}.svg",
              svg(100, 100, tile_a(ink), "Schemium"))
        write(f"a-tile/schemium-icon-{theme}.svg",
              svg(100, 100, tile_a(ink, full=False), "Schemium"))
        w, h, body = wordmark(tile_a(ink), ink, "sans", 0.16)
        write(f"a-tile/schemium-wordmark-{theme}.svg", svg(w, h, body, "Schemium"))
        # B
        write(f"b-file/schemium-tile-{theme}.svg",
              svg(100, 100, tile_b(ink, paper), "Schemium"))
        write(f"b-file/schemium-icon-{theme}.svg",
              svg(100, 100, tile_b(ink, paper, full=False), "Schemium"))
        w, h, body = wordmark(tile_b(ink, paper), ink, "code", 0.06)
        write(f"b-file/schemium-wordmark-{theme}.svg", svg(w, h, body, "Schemium"))
        # C
        write(f"c-list/schemium-tile-{theme}.svg",
              svg(100, 100, tile_c(ink), "Schemium"))
        write(f"c-list/schemium-icon-{theme}.svg",
              svg(100, 100, tile_c(ink, full=False), "Schemium"))
        w, h, body = wordmark(tile_c(ink), ink, "sans", 0.16)
        write(f"c-list/schemium-wordmark-{theme}.svg", svg(w, h, body, "Schemium"))
    # Monochrome on an opaque ground, for places without transparency
    # (GitHub avatar, splash): ink on paper and paper on ink.
    write("a-tile/schemium-avatar.svg",
          svg(100, 100, tile_a(INK), "Schemium", bg=PAPER))
    write("b-file/schemium-avatar.svg",
          svg(100, 100, tile_b(INK, PAPER, transparent=False), "Schemium"))
    write("c-list/schemium-avatar.svg",
          svg(100, 100, tile_c(PAPER), "Schemium", bg=INK))


if __name__ == "__main__":
    build()
