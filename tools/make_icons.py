#!/usr/bin/env python3
"""The 48 gadget icons in one picture, 4 a row (the gadgets of a weapon) in the order of Gadgets.LIST. White on nothing. Usage: make_icons.py OUT.png"""
import math, sys
from PIL import Image, ImageDraw

CELL, S = 96, 4                                               # drawn four times larger, then reduced
W = 5.5                                                       # usual thickness, on a 100 x 100 sheet


class Pen:
    def __init__(self):
        self.im = Image.new("L", (CELL * S, CELL * S)); self.d = ImageDraw.Draw(self.im); self.k = CELL * S / 100
    def p(self, *xy): return [v * self.k for v in xy]
    def line(self, *xy, w=W, c=255):
        q = self.p(*xy); r = w * self.k / 2; self.d.line(q, fill=c, width=int(2 * r), joint="curve")
        for i in range(0, len(q), 2): self.d.ellipse((q[i] - r, q[i + 1] - r, q[i] + r, q[i + 1] + r), fill=c)
    def poly(self, *xy, c=255): self.d.polygon(self.p(*xy), fill=c)
    def box(self, a, b, c, d, r=4, fill=255): self.d.rounded_rectangle(self.p(a, b, c, d), r * self.k, fill=fill)
    def frame(self, a, b, c, d, r=4, w=W): self.d.rounded_rectangle(self.p(a, b, c, d), r * self.k, outline=255, width=int(w * self.k))
    def dot(self, x, y, r, c=255): self.d.ellipse(self.p(x - r, y - r, x + r, y + r), fill=c)
    def ring(self, x, y, r, w=W): self.d.ellipse(self.p(x - r, y - r, x + r, y + r), outline=255, width=int(w * self.k))
    def arc(self, x, y, r, a, b, w=W): self.d.arc(self.p(x - r, y - r, x + r, y + r), a, b, fill=255, width=int(w * self.k))
    def arrow(self, x, y, u, v, w=W, h=13):
        self.line(x, y, u, v, w=w); a = math.atan2(v - y, u - x)
        self.poly(u + math.cos(a) * h * .7, v + math.sin(a) * h * .7, *[f for s in (2.3, -2.3) for f in (u + math.cos(a + s) * h, v + math.sin(a + s) * h)])
    def star(self, x, y, r, n=8, k=.45, c=255): self.poly(*[f for i in range(2 * n) for f in (x + math.cos(math.pi * i / n - 1.57) * (r if i % 2 == 0 else r * k), y + math.sin(math.pi * i / n - 1.57) * (r if i % 2 == 0 else r * k))], c=c)
    def bolt(self, x, y, s, c=255): self.poly(*[f for a, b in ((.15, -1), (-.55, .15), (-.05, .15), (-.2, 1), (.55, -.2), (.05, -.2), (.45, -1)) for f in (x + a * s, y + b * s)], c=c)
    def flame(self, x, y, s, c=255): self.poly(*[f for a, b in ((0, -1), (.2, -.5), (.5, -.65), (.7, .1), (.6, .65), (.2, 1), (-.25, 1), (-.62, .65), (-.7, .1), (-.4, -.3), (-.2, -.1)) for f in (x + a * s, y + b * s)], c=c)
    def head(self, x, y, s, c=255): self.dot(x, y - s * .55, s * .42, c); self.d.pieslice(self.p(x - s * .8, y, x + s * .8, y + s * 1.6), 180, 360, fill=c)


def draw(p):
    """One function per icon, in order."""
    def laser(): p.box(10, 40, 42, 60); p.line(42, 50, 78, 50, w=3); p.dot(82, 50, 7); p.ring(82, 50, 14, 3)
    def bands(): p.ring(38, 50, 24); p.d.ellipse(p.p(36, 34, 88, 66), outline=255, width=int(W * p.k))
    def receipt(): p.box(26, 10, 74, 84, 1); [p.poly(x, 84, x + 12, 84, x + 6, 93) for x in (26, 38, 50, 62)]; p.line(36, 44, 46, 56, 64, 28, c=0)
    def reply(): p.poly(8, 46, 34, 20, 34, 72); p.poly(30, 46, 56, 20, 56, 72); p.line(56, 46, 74, 46, 88, 62, 90, 82, w=11)
    def postit(): p.box(18, 18, 72, 72); p.star(72, 72, 24, 8, .5, 0); p.star(72, 72, 19)
    def shredder(): p.box(16, 26, 84, 46); [p.line(x, 56, x + (3 if i % 2 else -3), 86, w=5) for i, x in enumerate(range(24, 84, 13))]; p.box(30, 8, 70, 22, 1)
    def feed(): p.frame(30, 32, 70, 86); [p.line(40, y, 60, y, w=4) for y in (48, 60, 72)]; p.arrow(50, 6, 50, 20)
    def storm(): p.arc(50, 50, 36, 200, 20); p.arc(50, 50, 22, 20, 200); p.box(64, 60, 84, 76, 1); p.box(14, 24, 32, 40, 1); p.dot(50, 50, 6)
    def slam(): p.box(8, 28, 26, 72, 2); [p.line(36, y, 86, y, w=4) for y in (32, 44, 56, 68)]
    def confetti(): p.poly(12, 88, 30, 46, 54, 70); [p.dot(x, y, r) for x, y, r in ((56, 40, 5), (70, 56, 5), (60, 18, 4), (84, 34, 6), (86, 66, 4), (38, 22, 5), (76, 14, 4))]
    def punch(): p.box(18, 14, 82, 86, 2); p.dot(36, 34, 8, 0); p.dot(64, 34, 8, 0); p.box(30, 58, 70, 63, 1, 0); p.box(30, 70, 70, 75, 1, 0)
    def party(): p.poly(10, 40, 62, 26, 62, 74, 10, 60); [p.line(70, 50 + k * 9, 90, 50 + k * 20, w=5) for k in (-1, 0, 1)]
    def pencils(): p.line(14, 86, 50, 50, w=13); p.star(66, 34, 28)
    def sender(): p.arc(50, 52, 30, 190, 80, 7); p.poly(6, 46, 34, 46, 20, 68)
    def spike(): p.line(50, 8, 50, 80); p.box(24, 80, 76, 90, 3); [p.box(26, y, 74, y + 9, 1) for y in (36, 50, 64)]
    def tape(): p.dot(24, 34, 9); p.dot(76, 66, 9); p.poly(24, 26, 76, 58, 76, 74, 24, 42)
    def handy(): p.line(28, 88, 58, 38, w=9); p.box(36, 12, 86, 34, 5)
    def loose(): [(p.line(x, y, x + 5, y - 24, w=4), p.line(x - 3, y - 26, x + 13, y - 23, w=5)) for x, y in ((18, 56), (46, 88), (70, 58), (44, 40))]
    def magnet(): p.arc(50, 44, 34, 180, 360, 15); p.box(16, 42, 31, 70, 0); p.box(69, 42, 84, 70, 0); p.box(16, 76, 31, 88, 0); p.box(69, 76, 84, 88, 0)
    def human(): p.head(28, 40, 20); p.head(72, 40, 20); p.head(50, 48, 24, 0); p.head(50, 50, 21); p.line(10, 90, 90, 90)
    def leave(): p.frame(48, 12, 88, 88); p.arrow(66, 50, 22, 50, 8)
    def shells(): p.box(12, 38, 34, 62, 3); p.flame(66, 52, 34)
    def sever(): p.frame(20, 10, 80, 90); p.line(34, 32, 66, 32); p.line(34, 48, 66, 48); p.line(36, 62, 64, 82); p.line(64, 62, 36, 82)
    def golden(): [(p.ring(x, y, 17, 7)) for x in (31, 69) for y in (31, 69)]
    def desk(): p.box(10, 46, 90, 56, 2); p.line(20, 56, 20, 88); p.line(80, 56, 80, 88); p.dot(50, 28, 13); p.line(50, 16, 58, 6)
    def fill(): p.line(8, 30, 30, 30); p.dot(42, 30, 8); p.arrow(52, 36, 78, 70); p.dot(20, 74, 4); p.dot(36, 74, 4); p.dot(52, 74, 4)
    def marker(): p.poly(58, 8, 84, 34, 46, 72, 20, 46); p.poly(16, 52, 40, 76, 18, 78); p.line(12, 90, 88, 90, w=8)
    def results(): p.line(12, 12, 12, 88, 88, 88); p.arrow(24, 72, 80, 26); p.line(24, 72, 42, 52); p.dot(46, 54, 6)
    def domino(): [p.poly(x, 84, x + 10, 84, x + 10 + t, 26 + abs(t) * .5, x + t, 24 + abs(t) * .5) for x, t in ((14, 26), (38, 17), (62, 6))]; p.line(8, 90, 90, 90, w=4)
    def openplan(): p.box(44, 8, 58, 36, 0); p.box(44, 64, 58, 92, 0); p.arrow(8, 50, 80, 50, 6)
    def review(): p.box(38, 10, 62, 46, 10); p.box(18, 46, 82, 66, 4); p.box(18, 76, 82, 86, 1)
    def printer(): p.box(14, 40, 86, 70); p.box(28, 16, 72, 34, 1); p.line(50, 70, 50, 94, w=7); p.dot(74, 50, 4, 0)
    def cord(): p.box(34, 14, 66, 44, 6); p.line(42, 14, 42, 2); p.line(58, 14, 58, 2); p.line(50, 44, 50, 60, 24, 70, 40, 90, 86, 90)
    def strip(): p.ring(50, 50, 36); p.bolt(50, 50, 24)
    def carpet(): p.line(10, 88, 90, 88, w=8); p.bolt(68, 40, 26); [p.line(x, 40 + i * 14, x + 24, 40 + i * 14, w=4) for i, x in enumerate((22, 14, 20))]
    def blackout(): p.dot(50, 38, 27); p.box(38, 62, 62, 76, 2); p.line(42, 84, 58, 84); p.line(14, 90, 88, 10, w=13, c=0); p.line(18, 90, 90, 12, w=5)
    def mount(): p.line(14, 24, 88, 24, w=9); p.line(50, 26, 34, 58); p.line(50, 26, 66, 58); p.box(10, 60, 90, 70, 2); p.line(22, 70, 22, 90); p.line(78, 70, 78, 90)
    def heat(): p.box(42, 10, 58, 62, 8); p.dot(50, 74, 16); [p.line(68, y, 82, y, w=4) for y in (18, 32, 46)]
    def riot(): p.poly(16, 14, 84, 14, 84, 52, 50, 92, 16, 52); p.poly(30, 28, 70, 28, 70, 48, 50, 72, 30, 48, c=0); p.box(38, 6, 62, 18, 3)
    def overtime(): p.ring(50, 50, 38, 7); p.line(50, 26, 50, 50, 68, 62)
    def mix(): p.flame(30, 54, 28); p.flame(72, 62, 20); p.line(44, 24, 64, 30, w=4)
    def spilled(): p.poly(18, 14, 52, 14, 47, 52, 23, 52); p.arc(54, 30, 12, 270, 90); p.d.ellipse(p.p(10, 66, 92, 92), fill=255); p.dot(35, 60, 5)
    def air(): p.box(12, 34, 36, 88, 7); p.box(18, 22, 30, 32, 2); p.ring(68, 38, 20); p.line(44, 72, 62, 66, w=4)
    def evergreen(): [p.poly(50, y, 50 + s, y + 28, 50 - s, y + 28) for y, s in ((8, 20), (26, 28), (46, 36))]; p.box(44, 74, 56, 92, 0)
    def sticky(): p.box(14, 14, 74, 74, 2); p.poly(74, 50, 74, 76, 48, 76, c=0); p.poly(50, 74, 74, 50, 52, 52); p.dot(76, 80, 10)
    def folders(): [(p.box(x, y, x + 16, y + 10, 2), p.box(x, y + 5, x + 34, y + 28, 2)) for x in (12, 54) for y in (16, 56)]
    def office(): p.arc(50, 74, 34, 180, 360, 9); p.box(10, 74, 90, 86, 3); p.dot(50, 34, 7); p.line(30, 16, 24, 8, w=4); p.line(70, 16, 76, 8, w=4); p.line(50, 16, 50, 6, w=4)
    def hands(): [p.arrow(50 + 44 * math.cos(a), 50 + 44 * math.sin(a), 50 + 25 * math.cos(a), 50 + 25 * math.sin(a), 5, 10) for a in [math.pi * k / 4 for k in range(8)]]; p.dot(50, 50, 9)
    return [f for f in list(locals().values()) if callable(f)]


names = draw(Pen())
assert len(names) == 48, len(names)
sheet = Image.new("L", (CELL * 4, CELL * 12))
for i in range(48):
    p = Pen(); draw(p)[i]()
    sheet.paste(p.im.resize((CELL, CELL), Image.LANCZOS), (i % 4 * CELL, i // 4 * CELL))
out = Image.new("RGBA", sheet.size, (255, 255, 255, 255)); out.putalpha(sheet); out.save(sys.argv[1], optimize=True)
