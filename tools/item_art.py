#!/usr/bin/env python3
"""Hand-drawn 16x16 item icons for DungeonX, in the CraftPix look:
dark tinted outline, light from the top left, hue-shifted ramps.

Each icon is drawn on a char canvas. Auto chars '#', '@', '$' use the main,
accent and third colour and are shaded from their own silhouette; '1'-'5',
'a'-'e', 'v'-'z' pick a fixed ramp step; 'w' is a white glint, 'k' near black.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

N = 16
DARK = (24, 14, 24)


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def ramp(c):
    return [None, mix(c, (22, 12, 40), 0.62), mix(c, (40, 26, 72), 0.33), c,
            mix(c, (255, 242, 210), 0.30), mix(c, (255, 252, 236), 0.62)]


class C:
    def __init__(self):
        self.g = [["."] * N for _ in range(N)]

    def put(self, x, y, ch):
        if 0 <= x < N and 0 <= y < N:
            self.g[y][x] = ch

    def pts(self, pts, ch):
        for x, y in pts:
            self.put(x, y, ch)

    def _each(self, f, ch):
        for y in range(N):
            for x in range(N):
                if f(x + 0.5, y + 0.5):
                    self.g[y][x] = ch

    def ell(self, cx, cy, rx, ry, ch):
        self._each(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0, ch)

    def disc(self, cx, cy, r, ch):
        self.ell(cx, cy, r, r, ch)

    def ring(self, cx, cy, rx, ry, w, ch):
        def f(x, y):
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            return 1.0 - w / min(rx, ry) <= d <= 1.0
        self._each(f, ch)

    def line(self, x0, y0, x1, y1, w, ch):
        def f(x, y):
            dx, dy = x1 - x0, y1 - y0
            L = dx * dx + dy * dy
            t = 0 if L == 0 else max(0.0, min(1.0, ((x - x0) * dx + (y - y0) * dy) / L))
            return math.hypot(x - (x0 + t * dx), y - (y0 + t * dy)) <= w / 2
        self._each(f, ch)

    def curve(self, p0, p1, p2, r0, r1, ch, steps=40):
        for i in range(steps + 1):
            t = i / steps
            x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
            y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
            self.disc(x, y, r0 + (r1 - r0) * t, ch)

    def poly(self, pts, ch):
        m = Image.new("L", (N, N), 0)
        ImageDraw.Draw(m).polygon([(x - 0.5, y - 0.5) for x, y in pts], fill=255)
        for y in range(N):
            for x in range(N):
                if m.getpixel((x, y)):
                    self.g[y][x] = ch

    def rect(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, ch)

    def erase(self, pts):
        self.pts(pts, ".")


def render(c, main, acc=(128, 128, 128), third=(128, 128, 128), outline=True):
    ramps = {"#": ramp(main), "@": ramp(acc), "$": ramp(third)}
    fixed = {}
    for i, ch in enumerate("12345"):
        fixed[ch] = ramps["#"][i + 1]
    for i, ch in enumerate("abcde"):
        fixed[ch] = ramps["@"][i + 1]
    for i, ch in enumerate("vwxyz"):
        fixed[ch] = ramps["$"][i + 1]
    fixed["w"] = (255, 250, 236)
    fixed["k"] = DARK
    g = np.array(c.g)
    img = np.zeros((N, N, 4), np.uint8)
    for ch, rp in ramps.items():
        m = (g == ch)
        if not m.any():
            continue
        b = ndimage.gaussian_filter(m.astype(float), 1.1)
        gy, gx = np.gradient(b)
        lit = (gx + gy) / math.sqrt(2)
        lit = lit / (np.abs(lit[m]).max() + 1e-6)
        er = ndimage.binary_erosion(m)
        for y, x in zip(*np.nonzero(m)):
            v = lit[y, x]
            lv = 3 + (1 if v > 0.25 else 0) + (1 if v > 0.75 else 0) - (1 if v < -0.2 else 0)
            if not er[y, x] and v < -0.45:
                lv = 1
            img[y, x] = rp[max(1, min(5, lv))] + (255,)
    for ch, col in fixed.items():
        for y, x in zip(*np.nonzero(g == ch)):
            img[y, x] = col + (255,)
    if outline:
        a = img[:, :, 3] > 0
        out = img.copy()
        for y in range(N):
            for x in range(N):
                if a[y, x]:
                    continue
                nb = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                      if 0 <= x + dx < N and 0 <= y + dy < N and a[y + dy, x + dx]]
                if nb:
                    cols = np.mean([img[ny, nx, :3] for nx, ny in nb], axis=0)
                    out[y, x] = mix(tuple(cols), DARK, 0.78) + (255,)
        img = out
    return Image.fromarray(img, "RGBA")


# ----------------------------------------------------------------- materials

def old_bone():
    c = C()
    c.line(4.6, 11.4, 11.4, 4.6, 2.4, "#")
    for x, y in ((3.0, 10.0), (5.9, 12.9), (10.0, 3.0), (12.9, 5.9)):
        c.disc(x, y, 1.75, "#")
    c.pts([(6, 9), (7, 8)], "w")
    return render(c, (226, 214, 186))


def tomb_candle():
    c = C()
    c.ell(7.5, 13.2, 5.6, 1.7, "$")
    c.rect(5, 6, 10, 12, "#")
    c.pts([(5, 7), (5, 8), (10, 7), (8, 6), (9, 6)], "5")
    c.pts([(4, 8), (11, 8)], "4")
    c.put(7, 5, "k")
    c.pts([(7, 1), (7, 2), (8, 2), (6, 3), (7, 3), (8, 3), (7, 4), (8, 4)], "c")
    c.pts([(7, 3), (7, 2)], "e")
    c.pts([(6, 2), (8, 1)], "d")
    return render(c, (222, 210, 182), (255, 150, 50), (110, 96, 100))


def warden_crown():
    c = C()
    c.poly([(1.5, 13.5), (1.5, 5), (4.6, 8.5), (7.5, 3), (10.4, 8.5), (13.5, 5), (13.5, 13.5)], "#")
    c.rect(2, 10, 13, 10, "2")
    c.rect(2, 12, 13, 12, "2")
    c.pts([(5, 11), (10, 11)], "a")
    c.put(7, 11, "c"), c.put(8, 11, "c")
    c.pts([(1, 4), (7, 2), (14, 4)], "e")
    c.put(7, 6, "c")
    return render(c, (226, 176, 58), (200, 36, 64))


def toad_spawn():
    c = C()
    eggs = [(5, 5.5), (10, 4.5), (12.2, 9), (7.6, 9.4), (3.6, 10.6), (9.8, 12.8), (5.8, 13.4)]
    for x, y in eggs:
        c.disc(x, y, 2.35, "#")
    for x, y in eggs:
        c.put(int(x), int(y), "a")
        c.put(int(x) - 1, int(y) - 1, "w")
    return render(c, (196, 214, 120), (52, 62, 34))


def spore_pod():
    c = C()
    c.curve((7.5, 6), (8, 2), (12, 1.5), 0.8, 0.6, "@")
    c.ell(7.5, 10, 4.3, 4.6, "#")
    c.pts([(7, 9), (7, 10), (7, 11), (8, 12)], "2")
    c.pts([(2, 3), (3, 6), (12, 7), (13, 10), (2, 13)], "y")
    c.pts([(3, 3), (13, 8)], "z")
    return render(c, (226, 140, 164), (120, 84, 60), (220, 232, 140))


def watcher_eye():
    c = C()
    c.curve((8, 10), (9, 13), (6, 15), 1.0, 0.8, "$")
    c.disc(8, 6.5, 4.6, "#")
    c.disc(9, 7, 2.3, "@")
    c.pts([(9, 7), (9, 6)], "k")
    c.put(8, 5, "w")
    c.pts([(4, 7), (5, 9), (12, 9), (11, 3)], "x")
    return render(c, (232, 226, 214), (70, 190, 150), (150, 48, 56))


def bloom_heart():
    c = C()
    for a in range(5):
        t = a / 5 * 2 * math.pi - math.pi / 2
        c.ell(8 + math.cos(t) * 4.2, 8 + math.sin(t) * 4.2, 2.6, 2.6, "#")
    c.disc(6.6, 7.4, 1.9, "@")
    c.disc(9.4, 7.4, 1.9, "@")
    c.poly([(4.8, 8), (11.2, 8), (8, 11.6)], "@")
    c.pts([(6, 7)], "w")
    return render(c, (226, 120, 148), (180, 26, 48))


def frozen_hand():
    c = C()
    c.ell(8, 11, 3.6, 3.0, "#")
    for x, top in ((5.0, 4.5), (7.2, 3.0), (9.4, 3.4), (11.4, 5.2)):
        c.line(x, top, x, 10, 1.7, "#")
    c.line(4.6, 11.5, 2.2, 8.0, 1.7, "#")
    for x, top in ((5, 4), (7, 2), (9, 3), (11, 5)):
        c.put(x, top, "b")
    c.rect(6, 14, 10, 14, "$")
    c.pts([(5, 13), (11, 13), (8, 15)], "z")
    return render(c, (168, 196, 226), (70, 88, 150), (220, 240, 255))


def ice_tusk():
    c = C()
    c.curve((3.6, 12), (12.5, 13.5), (11.5, 1.5), 3.2, 0.7, "#", 60)
    c.curve((2.6, 11.4), (4, 12.6), (5.6, 12.8), 3.0, 2.9, "@")
    c.pts([(9, 10), (10, 8), (11, 6)], "w")
    return render(c, (180, 222, 246), (222, 208, 176))


def rime_shard():
    c = C()
    c.poly([(8, 0.6), (12.6, 6), (10.4, 14.4), (5.6, 14), (4, 6.2)], "#")
    c.poly([(8, 0.6), (8.8, 7), (10.4, 14.4), (12.6, 6)], "@")
    c.poly([(1.5, 10), (3.6, 8.6), (4.4, 14.4), (2.2, 14)], "#")
    c.pts([(6, 4), (6, 5), (7, 3)], "w")
    return render(c, (164, 230, 244), (70, 140, 206))


def frost_heart():
    c = C()
    c.disc(5.0, 5.8, 3.4, "#")
    c.disc(11.0, 5.8, 3.4, "#")
    c.poly([(1.7, 6.6), (14.3, 6.6), (8, 14.2)], "#")
    c.pts([(9, 5), (8, 6), (8, 7), (9, 8), (8, 9)], "a")
    c.pts([(4, 5), (5, 4)], "w")
    c.pts([(1, 1), (14, 2), (2, 13), (13, 13)], "e")
    return render(c, (110, 180, 246), (230, 246, 255))


def molten_slag():
    c = C()
    for x, y, r in ((7, 7, 4.2), (10.5, 9.5, 3.4), (5, 11, 3.0), (9, 4.6, 2.4)):
        c.disc(x, y, r, "#")
    c.pts([(6, 6), (7, 7), (7, 8), (8, 9), (9, 9), (10, 10), (5, 10), (6, 9)], "c")
    c.pts([(7, 8), (9, 9)], "e")
    c.pts([(9, 13), (9, 14), (12, 13)], "d")
    return render(c, (78, 64, 68), (250, 120, 36))


def burnt_horn():
    c = C()
    c.curve((3.5, 13), (2.5, 3), (12.5, 2.5), 2.8, 0.7, "#", 60)
    for x, y in ((3, 10), (4, 10), (2, 7), (3, 7), (4, 4), (5, 4)):
        c.put(x, y, "2")
    c.pts([(12, 2), (11, 2), (13, 3)], "d")
    c.pts([(10, 3)], "c")
    return render(c, (104, 80, 66), (255, 140, 40))


def broken_chain():
    c = C()
    c.ring(4.5, 4.5, 3.2, 3.2, 1.5, "#")
    c.ring(8, 8, 3.2, 3.2, 1.5, "#")
    c.ring(11.5, 11.5, 3.2, 3.2, 1.5, "#")
    c.erase([(13, 13), (14, 12), (14, 13), (13, 14)])
    c.pts([(3, 2), (6, 6), (10, 9)], "w")
    return render(c, (150, 146, 160))


def kings_ember():
    c = C()
    c.rect(3, 12, 12, 13, "@")
    c.rect(4, 14, 11, 14, "a")
    c.poly([(8, 1), (12, 7), (11.5, 11.9), (4.5, 11.9), (4, 7), (6, 4.5), (7, 6)], "#")
    c.poly([(8, 5), (10.5, 9), (10, 11.9), (6, 11.9), (5.8, 9)], "d")
    c.poly([(8, 8.5), (9.2, 10.5), (8.8, 11.9), (7.2, 11.9), (7, 10.5)], "e")
    return render(c, (240, 90, 34), (170, 120, 60))


def void_egg():
    c = C()
    c.ell(8, 8.6, 4.7, 5.9, "#")
    c.pts([(6, 3), (7, 4), (6, 5), (7, 6), (8, 7), (9, 8), (8, 9), (9, 10), (10, 11), (9, 12)], "d")
    c.pts([(8, 8), (9, 9)], "e")
    c.put(5, 5, "w")
    return render(c, (74, 52, 108), (110, 236, 210))


def many_eye_pod():
    c = C()
    c.disc(8, 8.6, 5.9, "#")
    for x, y in ((5, 6), (9, 4), (11, 9), (7, 10), (4, 10), (9, 13)):
        c.rect(x, y, x + 1, y + 1, "d")
        c.put(x + 1, y + 1, "k")
    return render(c, (112, 140, 62), (240, 214, 86))


def black_thorn():
    c = C()
    c.line(2.5, 13.5, 13.5, 2.5, 2.0, "#")
    for (x0, y0, x1, y1) in ((5, 11, 4.2, 7.2), (7.5, 8.5, 10.8, 9.5), (9.8, 6.2, 9.3, 2.6), (4.2, 12.5, 7.4, 13.8)):
        c.line(x0, y0, x1, y1, 1.1, "#")
    c.pts([(4, 7), (11, 9), (9, 2), (7, 14), (13, 2), (14, 2)], "c")
    return render(c, (66, 44, 80), (214, 40, 64))


def priests_eye():
    c = C()
    c.line(4.5, 1, 7.4, 4.4, 1.0, "$")
    c.line(11.5, 1, 8.6, 4.4, 1.0, "$")
    c.disc(8, 9.4, 5.4, "#")
    c.ell(8, 9.4, 3.6, 2.4, "w")
    c.disc(8, 9.4, 1.9, "@")
    c.pts([(8, 9), (8, 10)], "k")
    c.pts([(5, 5), (11, 5)], "5")
    return render(c, (218, 166, 56), (190, 60, 220), (150, 140, 150))


# ---------------------------------------------------------------------- fish

def fish_cave():
    c = C()
    c.ell(7.4, 8.4, 6.4, 2.9, "#")
    c.poly([(12.5, 8.4), (15, 5.8), (14.4, 8.4), (15, 11)], "#")
    c.pts([(4, 7), (4, 8), (4, 9)], "b")
    c.pts([(3, 7)], "w")
    return render(c, (206, 208, 220), (226, 140, 156))


def fish_moss():
    c = C()
    c.ell(7.4, 8, 5.2, 4.4, "#")
    c.poly([(11.5, 8), (15, 4), (15, 12.4)], "#")
    c.ell(7, 10.6, 3.6, 1.6, "@")
    c.pts([(6, 6), (8, 7), (10, 6), (7, 8), (9, 9)], "2")
    c.pts([(4, 6)], "k")
    c.pts([(1, 9), (1, 10), (2, 11)], "a")
    return render(c, (100, 148, 76), (204, 200, 120))


def fish_frost():
    c = C()
    c.ell(7, 9, 5, 2.8, "#")
    c.poly([(11, 9), (15, 6), (14, 9), (15, 12)], "#")
    for x in (5, 7.5, 10):
        c.poly([(x - 1.4, 6.6), (x + 0.4, 2.2), (x + 1.4, 6.6)], "@")
    c.poly([(6, 11), (8, 14.2), (9, 11)], "@")
    c.pts([(4, 8)], "k")
    return render(c, (130, 186, 230), (230, 246, 255))


def fish_ember():
    c = C()
    c.poly([(9, 8), (14.6, 2.6), (13, 8), (15, 14), (12, 12)], "@")
    c.ell(6.2, 8, 5.0, 3.4, "#")
    c.ell(6.6, 6.4, 2.0, 1.4, "@")
    c.ell(9, 9.4, 1.4, 1.2, "@")
    c.poly([(5, 11), (6.6, 14), (8, 11)], "#")
    c.pts([(2, 7)], "k")
    return render(c, (234, 100, 36), (242, 236, 224))


def fish_void():
    c = C()
    c.curve((8, 4.5), (6, 0.5), (2.5, 2.5), 0.5, 0.5, "$")
    c.disc(2.4, 2.8, 1.5, "@")
    c.disc(7.4, 9.4, 4.9, "#")
    c.poly([(11, 9.4), (15, 6), (15, 13)], "#")
    c.poly([(2.2, 9), (6.6, 10), (2.2, 12.6)], "k")
    c.pts([(3, 9), (5, 10), (3, 12)], "w")
    c.pts([(7, 7)], "e")
    return render(c, (70, 52, 104), (120, 242, 206), (90, 76, 120))


def fish_gold():
    c = C()
    c.ell(6.6, 8, 4.6, 3.9, "#")
    c.poly([(10, 8), (15, 3), (13.5, 8), (15, 13)], "#")
    c.poly([(6, 4.4), (9, 2.4), (9.6, 5)], "#")
    c.pts([(3, 7)], "k")
    c.pts([(1, 1), (0, 2), (1, 2), (2, 2), (1, 3)], "w")
    c.pts([(5, 6), (6, 5)], "5")
    return render(c, (240, 186, 46))


# ------------------------------------------------------------------- potions

def potion_small():
    c = C()
    c.rect(7, 1, 8, 2, "$")
    c.rect(7, 3, 8, 5, "@")
    c.disc(7.9, 10, 4.5, "#")
    c.poly([(3, 6), (13, 6), (13, 8), (3, 8)], ".")
    c.ell(7.9, 10, 4.5, 4.5, ".") if False else None
    c2 = C()
    c2.disc(7.9, 10, 4.5, "@")
    for y in range(N):
        for x in range(N):
            if c2.g[y][x] == "@" and y <= 7:
                c.g[y][x] = "@"
    c.pts([(5, 8), (5, 9)], "w")
    return render(c, (214, 44, 64), (188, 206, 228), (150, 100, 60))


def potion_big():
    c = C()
    c.rect(7, 0, 8, 1, "$")
    c.rect(7, 2, 8, 4, "@")
    c.poly([(4, 6), (6.5, 4.6), (9.5, 4.6), (12, 6), (12, 15), (4, 15)], "#")
    c.rect(5, 9, 10, 12, "y")
    c.rect(6, 10, 9, 11, "x")
    c.pts([(5, 6), (5, 7)], "w")
    return render(c, (232, 76, 116), (188, 206, 228), (226, 210, 170))


def antidote():
    c = C()
    c.rect(7, 1, 8, 2, "$")
    c.rect(7, 3, 8, 5, "@")
    c.poly([(6.5, 5.5), (9.5, 5.5), (13.5, 14.5), (2.5, 14.5)], "#")
    c.poly([(6.5, 5.5), (9.5, 5.5), (10.6, 8.6), (5.4, 8.6)], "@")
    c.pts([(7, 11), (8, 10), (8, 11), (9, 12), (7, 12)], "5")
    c.pts([(6, 7)], "w")
    return render(c, (78, 186, 88), (188, 206, 228), (150, 100, 60))


# --------------------------------------------------------------------- cores

def core_fire():
    c = C()
    c.poly([(8, 0.6), (12.4, 7), (12.4, 11), (8, 14.6), (3.6, 11), (3.6, 7)], "#")
    c.poly([(8, 5), (10.4, 9), (8, 12.4), (5.6, 9)], "d")
    c.pts([(8, 8), (8, 9)], "e")
    c.pts([(6, 4), (5, 6)], "w")
    return render(c, (220, 64, 40), (255, 180, 60))


def core_water():
    c = C()
    c.disc(8, 8, 6, "#")
    c.pts([(3, 9), (4, 8), (5, 8), (6, 9), (7, 9), (8, 8), (9, 8), (10, 9), (11, 9), (12, 8)], "e")
    c.pts([(4, 11), (5, 10), (6, 11), (7, 11), (8, 10), (9, 10), (10, 11), (11, 11)], "d")
    c.pts([(5, 4), (6, 4), (5, 5)], "w")
    return render(c, (52, 110, 214), (140, 210, 255))


def core_earth():
    c = C()
    c.poly([(8, 1.5), (14, 4.8), (14, 11.2), (8, 14.5), (2, 11.2), (2, 4.8)], "#")
    c.poly([(8, 1.5), (14, 4.8), (8, 8), (2, 4.8)], "4")
    c.poly([(8, 8), (14, 4.8), (14, 11.2), (8, 14.5)], "2")
    c.pts([(4, 8), (5, 9), (4, 10), (5, 11), (11, 9), (11, 10), (10, 11), (12, 11)], "c")
    return render(c, (150, 108, 60), (120, 210, 110))


def core_wind():
    c = C()
    pts = []
    for i in range(80):
        t = i / 79
        a = t * 4.2 * math.pi
        r = 0.6 + t * 5.8
        c.disc(8 + math.cos(a) * r, 8 + math.sin(a) * r, 0.85 + t * 0.5, "#")
    c.pts([(8, 8)], "w")
    return render(c, (110, 206, 144))


def core_light():
    c = C()
    c.poly([(8, 0.5), (9.6, 6.4), (15.5, 8), (9.6, 9.6), (8, 15.5), (6.4, 9.6), (0.5, 8), (6.4, 6.4)], "#")
    c.poly([(3.2, 3.2), (8, 6.6), (12.8, 3.2), (9.4, 8), (12.8, 12.8), (8, 9.4), (3.2, 12.8), (6.6, 8)], "#")
    c.disc(8, 8, 1.6, "w")
    return render(c, (244, 208, 92))


def core_dark():
    c = C()
    c.disc(8, 8, 6.2, "#")
    c.disc(10.4, 6.4, 5.0, ".")
    c.disc(10.6, 8.6, 2.6, "@")
    c.pts([(10, 8), (11, 9)], "k")
    c.pts([(3, 8), (3, 9)], "5")
    return render(c, (130, 70, 186), (40, 22, 56))


# --------------------------------------------------------------------- books

def book_fire():
    c = C()
    c.rect(3, 2, 13, 14, "#")
    c.rect(3, 2, 4, 14, "2")
    c.pts([(12, 2), (13, 2), (13, 3), (12, 14), (13, 14), (13, 13)], "d")
    c.poly([(9, 4), (11.6, 8.6), (10.6, 11.6), (7.4, 11.6), (6.4, 8.6), (8, 7)], "c")
    c.pts([(9, 8), (9, 9), (8, 10), (9, 10)], "e")
    return render(c, (176, 40, 40), (255, 160, 50))


def book_water():
    c = C()
    c.poly([(0.5, 4), (7.5, 5.5), (8.5, 5.5), (15.5, 4), (15.5, 13), (8.5, 14.5), (7.5, 14.5), (0.5, 13)], "@")
    c.poly([(1.5, 3.4), (7.5, 4.8), (7.5, 13.2), (1.5, 11.8)], "$")
    c.poly([(8.5, 4.8), (14.5, 3.4), (14.5, 11.8), (8.5, 13.2)], "$")
    c.pts([(2, 7), (3, 6), (4, 7), (5, 8), (6, 7)], "c")
    c.pts([(9, 7), (10, 6), (11, 7), (12, 8), (13, 7)], "c")
    c.pts([(3, 9), (4, 10), (5, 10), (10, 9), (11, 10), (12, 10)], "b")
    return render(c, (0, 0, 0), (54, 104, 200), (232, 222, 196))


def book_earth():
    c = C()
    c.poly([(2, 4), (10, 1.5), (14, 3.4), (14, 12), (6, 14.6), (2, 12.6)], "#")
    c.poly([(2, 4), (10, 1.5), (14, 3.4), (6, 6)], "y")
    c.poly([(6, 6), (14, 3.4), (14, 12), (6, 14.6)], "#")
    c.poly([(2, 4), (6, 6), (6, 14.6), (2, 12.6)], "2")
    c.pts([(9, 7), (10, 7), (11, 7), (10, 8), (10, 9), (9, 10), (11, 10)], "c")
    return render(c, (122, 92, 60), (130, 214, 110), (180, 170, 150))


def book_wind():
    c = C()
    c.rect(3, 4, 12, 12, "$")
    c.ell(3, 8, 1.6, 4.8, "#")
    c.ell(12.6, 8, 1.6, 4.8, "#")
    c.rect(7, 4, 8, 12, "@")
    c.poly([(6.4, 12), (5.4, 15), (7.4, 13)], "@")
    c.poly([(8.6, 12), (9.6, 15), (7.6, 13)], "@")
    c.pts([(4, 6), (5, 7), (10, 6), (9, 9), (10, 10)], "x")
    return render(c, (150, 110, 70), (100, 200, 130), (230, 216, 180))


def book_light():
    c = C()
    c.rect(4, 3, 12, 13, "#")
    c.rect(4, 3, 5, 13, "3")
    c.poly([(8.5, 5), (9.4, 7.6), (11.6, 8), (9.4, 8.6), (8.5, 11.4), (7.6, 8.6), (5.6, 8), (7.6, 7.6)], "@")
    c.put(8, 8, "w")
    c.pts([(1, 1), (14, 1), (1, 15), (14, 15), (2, 2), (13, 2), (2, 14), (13, 14), (0, 8), (15, 8)], "e")
    return render(c, (236, 232, 214), (232, 186, 60))


def book_dark():
    c = C()
    c.rect(2, 2, 13, 14, "#")
    c.rect(2, 2, 3, 14, "1")
    c.ell(8.4, 8, 3.4, 2.2, "@")
    c.rect(8, 7, 9, 8, "k")
    c.pts([(14, 6), (14, 7), (14, 8), (14, 9), (14, 10)], "$")
    c.pts([(12, 8), (13, 8)], "$")
    return render(c, (52, 38, 64), (190, 90, 230), (150, 146, 160))


# ---------------------------------------------------------------------- keys

def _shaft(c, teeth, ch="#"):
    c.line(7.5, 8, 14.6, 8, 1.8, ch)
    for x0, x1, h in teeth:
        c.rect(x0, 9, x1, 9 + h, ch)


def key_sewer():
    c = C()
    c.poly([(4, 1.5), (7.8, 5), (7.8, 10.5), (4, 14.5), (0.6, 10.5), (0.6, 5)], "@")
    c.disc(4.2, 8, 1.5, ".")
    _shaft(c, [(10, 11, 2), (13, 14, 3)])
    c.pts([(9, 7), (12, 7), (10, 6), (13, 6)], "a")
    return render(c, (150, 112, 70), (88, 150, 70))


def key_frost():
    c = C()
    for a in range(6):
        t = a * math.pi / 3
        c.line(4.5, 8, 4.5 + math.cos(t) * 4, 8 + math.sin(t) * 4, 1.3, "#")
    c.disc(4.5, 8, 1.4, "w")
    _shaft(c, [(10, 10, 3), (12, 12, 2), (14, 14, 3)])
    return render(c, (150, 210, 246))


def key_forge():
    c = C()
    c.poly([(4.5, 0.6), (8, 5.5), (8.2, 10.2), (4.5, 14), (0.8, 10.2), (1.6, 6), (3, 7.4)], "@")
    c.poly([(4.5, 6), (6.4, 9.6), (4.5, 12), (2.6, 9.6)], "d")
    _shaft(c, [(10, 12, 2), (14, 14, 3)])
    return render(c, (214, 160, 60), (230, 80, 30))


def key_void():
    c = C()
    c.ring(4, 8, 3.6, 3.6, 1.4, "#")
    c.disc(4, 8, 1.1, "@")
    c.line(7.5, 8, 15, 8, 1.2, "#")
    c.rect(11, 9, 11, 11, "#")
    c.rect(13, 9, 14, 10, "#")
    c.pts([(1, 3), (7, 13)], "c")
    return render(c, (130, 76, 196), (120, 240, 210))


DRAWN = {
    "crypt_bone": old_bone, "crypt_candle": tomb_candle, "crypt_crown": warden_crown,
    "sewer_spawn": toad_spawn, "sewer_pod": spore_pod, "sewer_eye": watcher_eye, "sewer_bloom": bloom_heart,
    "frost_hand": frozen_hand, "frost_tusk": ice_tusk, "frost_shard": rime_shard, "frost_heart": frost_heart,
    "forge_slag": molten_slag, "forge_horn": burnt_horn, "forge_chain": broken_chain, "forge_ember": kings_ember,
    "void_egg": void_egg, "void_pod": many_eye_pod, "void_thorn": black_thorn, "void_eye": priests_eye,
    "fish_cave": fish_cave, "fish_moss": fish_moss, "fish_frost": fish_frost, "fish_ember": fish_ember,
    "fish_void": fish_void, "fish_gold": fish_gold,
    "potion_red": potion_small, "potion_big": potion_big, "potion_green": antidote,
    "core_fire": core_fire, "core_water": core_water, "core_earth": core_earth,
    "core_wind": core_wind, "core_light": core_light, "core_dark": core_dark,
    "book_fire": book_fire, "book_water": book_water, "book_earth": book_earth,
    "book_wind": book_wind, "book_light": book_light, "book_dark": book_dark,
    "key_sewer": key_sewer, "key_frost": key_frost, "key_forge": key_forge, "key_void": key_void,
}


def draw_all():
    import item_art2
    import item_art3
    import item_art4
    out = {k: f() for k, f in DRAWN.items()}
    out.update({k: f() for k, f in item_art2.DRAWN.items()})
    out.update({k: f() for k, f in item_art3.DRAWN.items()})
    out.update({k: f() for k, f in item_art4.DRAWN.items()})
    return out


if __name__ == "__main__":
    import sys
    icons = draw_all()
    S, cols = 4, 9
    from PIL import ImageDraw as D
    sheet = Image.new("RGBA", (cols * 22 * S, ((len(icons) + cols - 1) // cols) * 24 * S), (44, 40, 56, 255))
    d = D.Draw(sheet)
    for i, (k, im) in enumerate(icons.items()):
        x, y = (i % cols) * 22 * S, (i // cols) * 24 * S
        sheet.alpha_composite(im.resize((16 * S, 16 * S), Image.NEAREST), (x + 3 * S, y + S))
        d.text((x + 4, y + 17 * S + 4), k, fill=(255, 255, 255))
    sheet.save(sys.argv[1] if len(sys.argv) > 1 else "/tmp/icons.png")
