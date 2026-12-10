#!/usr/bin/env python3
"""Kojalytics app icons: one letter tile per Koja app, with the K mark's leg at the bottom right.

Office apps (Write, Tables, Present, PDF, Mail) are bright tiles with a white letter and, faint on
the right, what the document holds. Creative apps are dark tiles with a letter in the app's colour
and, faint behind it, what the app works with.

    python3 make_icons.py      writes <id>.svg (full tile) and <id>-macos.svg (macOS icon grid:
                               824/1024 tile with a soft shadow) next to this file

Letters are Archivo (fonts/Archivo-Variable.ttf, OFL) turned into paths, so the icons need no font.
Only writing them needs fontTools; apply_icons.py and preview.py just read the tables below.
Every id inside an icon is prefixed with the app id, so several icons can sit inline on one page.
"""
import colorsys
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
FONT = HERE.parent / "fonts" / "Archivo-Variable.ttf"

# id: (name, letter, light, dark), white letter on a light→dark gradient
OFFICE = {
    "wordcraft": ("Koja Write", "W", "#3C82FF", "#1440B8"),
    "gridcraft": ("Koja Tables", "T", "#2EC27E", "#0B6E3F"),
    "deckcraft": ("Koja Present", "P", "#FF8A47", "#D2400F"),
    "pdfcraft": ("Koja PDF", "PDF", "#FF5A5F", "#B0101D"),
    "mailcraft": ("Koja Mail", "M", "#22C3E6", "#0A6FA8"),
}
# id: (name, letter, hue), letter in the hue's colour on a dark tile of the same hue
CREATIVE = {
    "photocraft": ("Koja Photo", "P", 210),
    "lightcraft": ("Koja RAW", "R", 46),
    "vectorcraft": ("Koja Vector", "V", 28),
    "designcraft": ("Koja Layout", "L", 345),
    "figcraft": ("Koja Interface", "I", 190),
    "filmcraft": ("Koja Video", "V", 302),
    "effectcraft": ("Koja Motion", "M", 262),
    "soundcraft": ("Koja Audio", "A", 160),
    "cadcraft": ("Koja CAD", "C", 92),
}


def hsl(h, s, l):
    r, g, b = colorsys.hls_to_rgb(h / 360, l, s)
    return f"#{round(r * 255):02X}{round(g * 255):02X}{round(b * 255):02X}"


ICONS = list(OFFICE) + list(CREATIVE)
APPS = {**{k: (v[0], v[3]) for k, v in OFFICE.items()},                      # id → (name, label colour)
        **{k: (v[0], hsl(v[2], 0.8, 0.38)) for k, v in CREATIVE.items()}}


def squircle(n: float = 5.0, samples: int = 72) -> str:
    """Apple-like continuous-corner tile on 0..100 (superellipse), smoothed with Catmull-Rom."""
    pts = []
    for i in range(samples):
        t = 2 * math.pi * i / samples
        c, s = math.cos(t), math.sin(t)
        pts.append((50 + 50 * math.copysign(abs(c) ** (2 / n), c), 50 + 50 * math.copysign(abs(s) ** (2 / n), s)))
    d = f"M{pts[0][0]:.2f} {pts[0][1]:.2f}"
    for i in range(samples):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % samples], pts[(i + 2) % samples]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f"C{c1[0]:.2f} {c1[1]:.2f} {c2[0]:.2f} {c2[1]:.2f} {p2[0]:.2f} {p2[1]:.2f}"
    return d + "Z"


SQ = squircle()

# The Koja leg: the K mark's lower leg, leaving every tile at its bottom-right corner.
LEG = "M70 79H83L100 97.48V100H89.32Z"   # cut at the tile's edge: tools that size an icon by its outline see the tile

# Office: what the document holds, faint on the right (white, drawn at 20 % opacity).
OFFICE_MOTIF = {
    "wordcraft": "".join(f'<rect x="60" y="{y}" width="{w}" height="4.2" rx="2.1"/>'
                         for y, w in [(22, 26), (31, 21), (40, 26), (49, 18), (58, 26), (67, 14)]),
    "gridcraft": '<path d="M58 20h32v50H58Z M58 32.5h32 M58 45h32 M58 57.5h32 M74 20v50" fill="none" stroke-width="3"/>',
    "deckcraft": '<rect x="56" y="22" width="34" height="25" rx="3" fill="none" stroke-width="3.2"/>'
                 '<rect x="63" y="53" width="20" height="4" rx="2"/><rect x="67" y="62" width="12" height="4" rx="2"/>',
    "pdfcraft": '<path d="M52 12h26l14 14v52H52Z M78 12v14h14" fill="none" stroke-width="3.2" stroke-linejoin="round"/>',
    "mailcraft": '<path d="M56 26h34v32H56Z M56 27l17 14 17-14" fill="none" stroke-width="3.2" stroke-linejoin="round"/>',
}


def _wave():
    bars = [5, 9, 15, 10, 20, 28, 18, 34, 24, 14, 26, 19, 11, 16, 8, 12, 6]
    return "".join(f'<rect x="{9 + i * 5:.1f}" y="{50 - h / 2:.1f}" width="2.6" height="{h}" rx="1.3"/>'
                   for i, h in enumerate(bars))


def _aperture():
    blades = []
    for i in range(6):
        a = math.radians(60 * i + 15)
        x1, y1 = 50 + 34 * math.cos(a), 50 + 34 * math.sin(a)
        b = a + math.radians(100)
        x2, y2 = 50 + 13 * math.cos(b), 50 + 13 * math.sin(b)
        blades.append(f"M{x1:.1f} {y1:.1f}L{x2:.1f} {y2:.1f}")
    return f'<circle cx="50" cy="50" r="34" fill="none" stroke-width="2.4"/><path d="{"".join(blades)}" fill="none" stroke-width="2.4" stroke-linecap="round"/>'


# Creative: what the app works with, faint behind the letter (in the app's colour, 24 % opacity).
CREATIVE_MOTIF = {
    "photocraft": _aperture(),
    "lightcraft": '<path d="M6 86C16 84 18 62 27 60C34 59 36 74 44 72C53 70 55 38 64 36C73 35 76 66 84 70C89 72 92 80 96 86Z"/>',
    "vectorcraft": '<path d="M12 72C26 20 74 20 88 72" fill="none" stroke-width="2.4"/>'
                   '<path d="M12 72L30 34M88 72L70 34" stroke-width="1.6"/>'
                   '<rect x="8.5" y="68.5" width="7" height="7"/><rect x="84.5" y="68.5" width="7" height="7"/>'
                   '<circle cx="30" cy="34" r="3"/><circle cx="70" cy="34" r="3"/>',
    "designcraft": '<path d="M14 12V88 M38 12V88 M62 12V88 M86 12V88 M8 20H92 M8 80H92" fill="none" stroke-width="1.8" stroke-dasharray="3 3"/>',
    "figcraft": '<rect x="22" y="22" width="56" height="54" fill="none" stroke-width="1.8"/>'
                + "".join(f'<rect x="{x - 3.5}" y="{y - 3.5}" width="7" height="7" fill="none" stroke-width="1.8"/>'
                          for x in (22, 78) for y in (22, 76)),
    "filmcraft": "".join(f'<rect x="{6 + i * 12}" y="{y}" width="7" height="6" rx="1.5"/>'
                         for i in range(8) for y in (7, 87)),
    "effectcraft": '<path d="M8 82H92" fill="none" stroke-width="1.8"/>'
                   + "".join(f'<path d="M{x} {82 - r}L{x + r} 82L{x} {82 + r}L{x - r} 82Z"/>' for x, r in [(18, 4), (40, 5), (64, 4), (84, 5)])
                   + '<path d="M14 30H36 M10 40H30 M16 50H34" fill="none" stroke-width="2.4" stroke-linecap="round"/>',
    "soundcraft": _wave(),
    "cadcraft": '<path d="' + "".join(f"M{v} 0V100M0 {v}H100" for v in range(10, 100, 10)) + '" fill="none" stroke-width="0.6"/>'
                '<path d="M20 88H80 M20 84V92 M80 84V92 M20 88l5-2.5v5Z M80 88l-5-2.5v5Z" stroke-width="1.6"/>',
}

# Interface's I is an I-beam text cursor rather than the font's bar.
IBEAM = "M33 27h30v7.5h-10.5v27h10.5V69H33v-7.5h10.5v-27H33Z"


class Letters:
    """Archivo, heavy and a little wide, as SVG paths."""

    def __init__(self):
        from fontTools.ttLib import TTFont
        from fontTools.varLib.instancer import instantiateVariableFont
        font = instantiateVariableFont(TTFont(FONT), {"wght": 860, "wdth": 108})
        self.glyphs = font.getGlyphSet()
        self.cmap = font.getBestCmap()
        self.cap = font["OS/2"].sCapHeight

    def path(self, text: str, cap: float, cx: float, cy: float, max_w: float, tracking: float = 0.0) -> str:
        """`text` centred on (`cx`, `cy`): cap height `cap`, less if it would be wider than `max_w`."""
        from fontTools.pens.svgPathPen import SVGPathPen
        from fontTools.pens.transformPen import TransformPen
        names = [self.cmap[ord(ch)] for ch in text]
        widths = [self.glyphs[n].width for n in names]
        cap = min(cap, (max_w - tracking * (len(text) - 1)) * self.cap / sum(widths))
        s = cap / self.cap
        x = cx - (sum(widths) * s + tracking * (len(text) - 1)) / 2
        baseline = cy + cap / 2
        d = []
        for n, w in zip(names, widths):
            pen = SVGPathPen(self.glyphs)
            self.glyphs[n].draw(TransformPen(pen, (s, 0, 0, -s, x, baseline)))
            d.append(pen.getCommands())
            x += w * s + tracking
        return " ".join(d)


def office(a, letter, light, dark, glyph):
    return (
        f'<defs>'
        f'<linearGradient id="{a}-bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{light}"/><stop offset="1" stop-color="{dark}"/></linearGradient>'
        f'<linearGradient id="{a}-sheen" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF" stop-opacity="0.26"/><stop offset="0.55" stop-color="#FFF" stop-opacity="0"/></linearGradient>'
        f'<linearGradient id="{a}-edge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF" stop-opacity="0.45"/><stop offset="0.45" stop-color="#FFF" stop-opacity="0.05"/><stop offset="1" stop-color="#000" stop-opacity="0.16"/></linearGradient>'
        f'<filter id="{a}-sh" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="1.6" stdDeviation="1.8" flood-color="#000" flood-opacity="0.28"/></filter>'
        f'<path id="{a}-q" d="{SQ}"/><clipPath id="{a}-c"><use href="#{a}-q"/></clipPath>'
        f'</defs>'
        f'<g clip-path="url(#{a}-c)">'
        f'<rect width="100" height="100" fill="url(#{a}-bg)"/>'
        f'<g fill="#FFF" stroke="#FFF" fill-opacity="0.2" stroke-opacity="0.2">{OFFICE_MOTIF[a]}</g>'
        f'<rect width="100" height="100" fill="url(#{a}-sheen)"/>'
        f'<path d="{glyph}" fill="#FFF" filter="url(#{a}-sh)"/>'
        f'<path d="{LEG}" fill="#FFF" fill-opacity="0.92"/>'
        f'</g>'
        f'<use href="#{a}-q" fill="none" stroke="url(#{a}-edge)" stroke-width="1.1"/>'
    )


def creative(a, hue, glyph):
    accent, accent_hi = hsl(hue, 0.95, 0.62), hsl(hue, 1.0, 0.78)
    bg_hi, bg_lo = hsl(hue, 0.55, 0.17), hsl(hue, 0.65, 0.06)
    return (
        f'<defs>'
        f'<linearGradient id="{a}-bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg_hi}"/><stop offset="1" stop-color="{bg_lo}"/></linearGradient>'
        f'<radialGradient id="{a}-glow" cx="0.78" cy="0.86" r="0.62"><stop offset="0" stop-color="{accent}" stop-opacity="0.34"/><stop offset="1" stop-color="{accent}" stop-opacity="0"/></radialGradient>'
        f'<linearGradient id="{a}-ink" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{accent_hi}"/><stop offset="1" stop-color="{accent}"/></linearGradient>'
        f'<linearGradient id="{a}-edge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF" stop-opacity="0.24"/><stop offset="0.4" stop-color="#FFF" stop-opacity="0"/></linearGradient>'
        f'<filter id="{a}-sh" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="1.4" stdDeviation="1.6" flood-color="#000" flood-opacity="0.45"/></filter>'
        f'<path id="{a}-q" d="{SQ}"/><clipPath id="{a}-c"><use href="#{a}-q"/></clipPath>'
        f'</defs>'
        f'<g clip-path="url(#{a}-c)">'
        f'<rect width="100" height="100" fill="url(#{a}-bg)"/>'
        f'<rect width="100" height="100" fill="url(#{a}-glow)"/>'
        f'<g fill="{accent}" stroke="{accent}" fill-opacity="0.24" stroke-opacity="0.24">{CREATIVE_MOTIF[a]}</g>'
        f'<path d="{glyph}" fill="url(#{a}-ink)" filter="url(#{a}-sh)"/>'
        f'<path d="{LEG}" fill="{accent}"/>'
        f'</g>'
        f'<use href="#{a}-q" fill="none" stroke="url(#{a}-edge)" stroke-width="2"/>'
    )


def svg(inner):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">{inner}</svg>\n'


def flat(app_id: str, letters: Letters) -> str:
    if app_id in OFFICE:
        _name, letter, light, dark = OFFICE[app_id]
        if len(letter) > 1:
            glyph = letters.path(letter, 30, 40, 52, 60, tracking=0.6)
        else:
            glyph = letters.path(letter, 38, 35, 48, 46)
        return office(app_id, letter, light, dark, glyph)
    _name, letter, hue = CREATIVE[app_id]
    glyph = IBEAM if app_id == "figcraft" else letters.path(letter, 42, 48, 48, 54)
    return creative(app_id, hue, glyph)


def main():
    letters = Letters()
    for app_id in ICONS:
        tile = flat(app_id, letters)
        (HERE / f"{app_id}.svg").write_text(svg(tile))
        mac = (
            f'<defs><filter id="{app_id}-m" x="-20%" y="-20%" width="140%" height="140%">'
            '<feDropShadow dx="0" dy="1.3" stdDeviation="1.7" flood-color="#000" flood-opacity="0.3"/></filter></defs>'
            f'<g transform="translate(10 9.3) scale(0.8)" filter="url(#{app_id}-m)">{tile}</g>'
        )
        (HERE / f"{app_id}-macos.svg").write_text(svg(mac))
    print(f"{len(ICONS)} icons written to {HERE}")


if __name__ == "__main__":
    main()
