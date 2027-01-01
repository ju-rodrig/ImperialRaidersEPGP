# Dibuja los íconos propios del addon en media/i-*.tga (64 x 64). Uso: python3 iconos.py [carpeta para PNG de revisión]
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw

OUT, K, N = Path(__file__).parent.parent / "media", 16, 64
GOLD, GREEN, RED, BLUE, VIOLET, BONE, DARK = "#f2c230", "#7fd67f", "#e8695a", "#6fb4ee", "#c48bf0", "#efe6d0", "#1a150c"


class Pen:
    def __init__(self):
        self.im = Image.new("RGBA", (N * K, N * K), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def dot(self, x, y, r, c):
        self.d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=c)

    def line(self, pts, w, c):  # puntas y esquinas redondas
        self.d.line([(x * K, y * K) for x, y in pts], fill=c, width=int(w * K), joint="curve")
        for x, y in pts:
            self.dot(x, y, w / 2, c)

    def poly(self, pts, c, round_=0):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=c)
        if round_:
            self.line(pts + pts[:1], round_, c)

    def ring(self, x, y, r, w, c):
        self.d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], outline=c, width=int(w * K))

    def box(self, x, y, w, h, r, c):
        self.d.rounded_rectangle([x * K, y * K, (x + w) * K, (y + h) * K], r * K, fill=c)


def up(p):
    p.line([(13, 32), (32, 13), (51, 32)], 9, GREEN)
    p.line([(13, 51), (32, 32), (51, 51)], 9, GREEN)

def minor(p):
    p.line([(13, 42), (32, 23), (51, 42)], 9, GREEN)

def off(p):  # cambiar de rol
    p.line([(11, 22), (50, 22)], 7, BLUE)
    p.line([(39, 11), (51, 22), (39, 33)], 7, BLUE)
    p.line([(14, 43), (53, 43)], 7, BLUE)
    p.line([(25, 32), (13, 43), (25, 54)], 7, BLUE)

def mog(p):  # camiseta
    p.poly([(22, 12), (42, 12), (57, 22), (51, 34), (44, 30), (44, 53), (20, 53), (20, 30), (13, 34), (7, 22)], VIOLET, 4)
    p.dot(32, 9, 8, (0, 0, 0, 0))

def pass_(p):
    p.line([(16, 16), (48, 48)], 8, RED)
    p.line([(48, 16), (16, 48)], 8, RED)

def roll(p):  # dado
    p.box(8, 8, 48, 48, 10, GOLD)
    for x, y in ((21, 21), (43, 21), (32, 32), (21, 43), (43, 43)):
        p.dot(x, y, 5, DARK)

def time(p):
    p.ring(32, 32, 25, 6, GOLD)
    p.line([(32, 18), (32, 33), (42, 39)], 5.5, GOLD)

def stay(p):  # reloj de arena
    p.line([(15, 9), (49, 9)], 7, GOLD)
    p.line([(15, 55), (49, 55)], 7, GOLD)
    p.line([(19, 11), (19, 19), (45, 45), (45, 53)], 4.5, GOLD)
    p.line([(45, 11), (45, 19), (19, 45), (19, 53)], 4.5, GOLD)
    p.poly([(24, 20), (40, 20), (32, 29)], BONE)
    p.poly([(23, 52), (41, 52), (32, 41)], BONE)

def boss(p):  # calavera
    p.dot(32, 27, 21, BONE)
    p.box(20, 38, 24, 17, 4, BONE)
    p.dot(23.5, 29, 6, DARK)
    p.dot(40.5, 29, 6, DARK)
    p.poly([(32, 36), (28.5, 42), (35.5, 42)], DARK)
    for x in (28, 36):
        p.line([(x, 49), (x, 55)], 2.5, DARK)

def shot(p):  # blanco con flecha al centro
    p.ring(29, 35, 23, 5, RED)
    p.ring(29, 35, 12, 5, BONE)
    p.line([(29, 35), (50, 14)], 5, GOLD)
    p.line([(44, 9), (44, 20), (55, 20)], 4.5, GOLD)

def first(p):  # copa
    p.ring(18, 21, 10, 4.5, GOLD)
    p.ring(46, 21, 10, 4.5, GOLD)
    p.poly([(17, 9), (47, 9), (45, 27), (38, 36), (26, 36), (19, 27)], GOLD, 3)
    p.line([(32, 36), (32, 50)], 6, GOLD)
    p.box(18, 49, 28, 8, 3, GOLD)
    p.line([(28, 17), (33, 13.5), (33, 28)], 4, DARK)

def prog(p):  # barras que suben
    for x, h in ((9, 16), (25.5, 29), (42, 44)):
        p.box(x, 54 - h, 13, h, 3, GREEN)

def end(p):  # bandera de meta
    p.line([(13, 9), (13, 56)], 5, BONE)
    p.box(16, 9, 40, 30, 0, BONE)
    for i in range(4):
        for j in range(3):
            if (i + j) % 2:
                p.box(16 + i * 10, 9 + j * 10, 10, 10, 0, DARK)
    p.line([(17, 10), (55, 10), (55, 38), (17, 38)], 2, BONE)

def ench(p):  # escudo con visto bueno
    p.poly([(32, 8), (53, 15), (51, 35), (32, 56), (13, 35), (11, 15)], BLUE, 4)
    p.line([(21, 31), (29, 39), (43, 23)], 6, DARK)

def fix(p):  # lápiz
    p.poly([(41, 10), (54, 23), (26, 51), (13, 38)], GOLD, 2)
    p.poly([(11, 41), (23, 53), (8, 56)], BONE, 2)
    p.line([(35, 17), (47, 29)], 3, DARK)

def decay(p):  # línea que baja
    p.line([(9, 15), (25, 31), (34, 23), (53, 46)], 7, RED)
    p.line([(36, 49), (54, 49), (54, 31)], 7, RED)

def start(p):
    p.ring(32, 32, 26, 5, GREEN)
    p.poly([(26, 21), (26, 43), (44, 32)], GREEN, 3)

def stop(p):
    p.ring(32, 32, 26, 5, RED)
    p.box(22, 22, 20, 20, 3, RED)


review = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for draw in (up, minor, off, mog, pass_, roll, time, stay, boss, shot, first, prog, end, ench, fix, decay, start, stop):
    pen = Pen()
    draw(pen)
    name = "i-" + draw.__name__.strip("_")
    small = pen.im.resize((N, N), Image.LANCZOS)
    # el color sigue bajo los píxeles transparentes: sin borde negro al achicar
    px, solid = small.load(), [c for c in small.getdata() if c[3] > 250]
    base = max(set(solid), key=solid.count)
    for y in range(N):
        for x in range(N):
            if px[x, y][3] == 0:
                px[x, y] = base[:3] + (0,)
    small.save(OUT / (name + ".tga"))
    if review:
        small.save(review / (name + ".png"))
