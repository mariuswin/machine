"""The two charts in the series' note, as SVG in the colours of a flavour.

    python3 charts.py FOLDER BACKGROUND INK DIM
"""
import sys

folder, paper, ink, dim = sys.argv[1:5]
FONT = "font-family='Libertinus Serif' font-size='22'"


def text(x, y, s, anchor="middle", colour=ink):
    return f"<text x='{x:.0f}' y='{y:.0f}' {FONT} text-anchor='{anchor}' fill='{colour}'>{s}</text>"


def chart(name, height, parts):
    with open(f"{folder}/{name}.svg", "w", encoding="utf-8") as f:
        f.write(f"<svg xmlns='http://www.w3.org/2000/svg' width='1100' height='{height}' viewBox='0 0 1100 {height}'>"
                f"<rect width='1100' height='{height}' fill='{paper}'/>{''.join(parts)}</svg>\n")


# The height along the walk: kilometres, metres.
walk = [(0, 212), (0.8, 218), (1.6, 246), (2.4, 301), (3.2, 338), (4, 352), (4.8, 401), (5.6, 468), (6.4, 512),
        (7.1, 547), (7.8, 521), (8.6, 498), (9.4, 455), (10.2, 372), (11, 296), (11.7, 241), (12.4, 214)]
X = lambda km: 80 + km / 12.4 * 960
Y = lambda m: 330 - (m - 200) / 400 * 260
points = [(X(a), Y(b)) for a, b in walk]
path = f"M{points[0][0]:.1f},{points[0][1]:.1f}"
for i in range(len(points) - 1):  # a smooth line through the points
    p0, p1, p2, p3 = points[max(0, i - 1)], points[i], points[i + 1], points[min(len(points) - 1, i + 2)]
    path += (f"C{p1[0] + (p2[0] - p0[0]) / 6:.1f},{p1[1] + (p2[1] - p0[1]) / 6:.1f} "
             f"{p2[0] - (p3[0] - p1[0]) / 6:.1f},{p2[1] - (p3[1] - p1[1]) / 6:.1f} {p2[0]:.1f},{p2[1]:.1f}")
parts = []
for m in (200, 300, 400, 500, 600):
    parts.append(f"<path d='M80,{Y(m):.0f}H1040' stroke='{dim}' stroke-opacity='.3'/>")
    parts.append(text(68, Y(m) + 7, f"{m} m" if m == 600 else m, "end", dim))
parts.append(f"<path d='{path}L{X(12.4):.0f},330L80,330Z' fill='{ink}' fill-opacity='.09'/>")
parts.append(f"<path d='{path}' fill='none' stroke='{ink}' stroke-width='3' stroke-linejoin='round'/>")
for km in (0, 2, 4, 6, 8, 10, 12):
    parts.append(text(X(km), 362, f"{km} km" if km == 12 else km, colour=dim))
for km, m, label, anchor, dx in ((3.2, 338, "Mill", "end", -14), (7.1, 547, "Ridge, 547 m", "middle", 0),
                                 (9.4, 455, "Chapel", "start", 14)):
    parts.append(f"<circle cx='{X(km):.0f}' cy='{Y(m):.0f}' r='6' fill='{ink}' stroke='{paper}' stroke-width='2'/>")
    parts.append(text(X(km) + dx, Y(m) - 16, label, anchor))
chart("profile", 380, parts)

# Kilometres on foot, by month.
months = dict(Jan=31, Feb=28, Mar=46, Apr=62, May=88, Jun=74, Jul=51, Aug=39, Sep=83, Oct=97, Nov=44, Dec=36)
most = max(months, key=months.get)
parts = [f"<path d='M80,270H1040' stroke='{dim}' stroke-opacity='.6'/>"]
for i, (month, km) in enumerate(months.items()):
    x, h = 80 + i * 80 + 20, km * 2.1
    parts.append(f"<path d='M{x},270v{4 - h:.0f}q0,-4 4,-4h32q4,0 4,4V270Z' fill='{ink}' "
                 f"fill-opacity='{1 if month == most else .55}'/>")
    parts.append(text(x + 20, 298, month, colour=dim))
    if month in (most, "Feb"):
        parts.append(text(x + 20, 258 - h, f"{km} km" if month == most else km))
chart("months", 312, parts)
