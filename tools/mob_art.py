"""Fourteen new monster families, drawn by hand in code: sprout, mushroom,
beetle, bee, snail, mole, wisp, imp, mimic, eyeball, bat, golem, cursed doll
and living candle. Same sheet layout as the CraftPix mobs: 64x64 frames,
rows down/up/left/right, idle 6, walk 8, run 8, attack 10, hurt 5, death 10.
Each creature is a function that draws one pose; the animation comes from
pose parameters (bob, squash, legs, wings, mouth, lunge, fade)."""
import math
import os
import random

from PIL import Image, ImageDraw

FRAME = 64
C = 56                  # creature canvas
FEET = 36               # feet line in creature coordinates (drawn at 1.3x)
S = 1.3                 # drawn a little bigger to match the CraftPix mobs
CX, CY = 28, 50         # where creature (20, FEET) lands on the canvas
FOOT = 44               # feet line in the 64px frame
FRAMES = {"idle": 6, "walk": 8, "run": 8, "attack": 10, "hurt": 5, "death": 10}
DIRS = ["down", "up", "left", "right"]
OUT = (40, 41, 63)     # the CraftPix mobs' outline colour


def sh(c, k):
    """Shade a colour: k > 0 lighter, k < 0 darker."""
    if k > 0:
        return tuple(int(v + (255 - v) * k) for v in c)
    return tuple(int(v * (1 + k)) for v in c)


class P:
    def __init__(self, **kw):
        self.facing = "down"
        self.bob = 0
        self.sq = 0.0       # +: wide and flat, -: tall
        self.step = 0.0     # 0..1 leg cycle
        self.wing = 0.0     # 0..1 wing cycle
        self.open = 0.0     # 0..1 mouth / attack
        self.__dict__.update(kw)

    @property
    def side(self):
        return self.facing in ("left", "right")

    @property
    def back(self):
        return self.facing == "up"


def _x(x):
    return CX + (x - 20) * S


def _y(y):
    return CY + (y - FEET) * S


class D:
    """Painter for one creature (facing right or down). Creature coordinates
    are on a 40-wide grid with feet at y=36, drawn 1.3x larger."""
    def __init__(self):
        self.im = Image.new("RGBA", (C, C), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def ell(self, cx, cy, rx, ry, col):
        rx, ry = rx * S, ry * S
        cx, cy = _x(cx), _y(cy)
        if rx < 0.5 or ry < 0.5:
            self.d.point((round(cx), round(cy)), fill=col)
            return
        self.d.ellipse((round(cx - rx), round(cy - ry), round(cx + rx), round(cy + ry)), fill=col)

    def rect(self, x0, y0, x1, y1, col):
        self.d.rectangle((round(_x(x0)), round(_y(y0)), round(_x(x1 + 1)) - 1, round(_y(y1 + 1)) - 1), fill=col)

    def poly(self, pts, col):
        self.d.polygon([(round(_x(x)), round(_y(y))) for x, y in pts], fill=col)

    def px(self, x, y, col):
        self.d.point((round(_x(x)), round(_y(y))), fill=col)

    def line(self, x0, y0, x1, y1, col, w=1):
        self.d.line((round(_x(x0)), round(_y(y0)), round(_x(x1)), round(_y(y1))), fill=col, width=max(1, round(w * S)))

    def body(self, cx, cy, rx, ry, col):
        """A shaded round body: base, highlight top-left, shadow bottom."""
        self.ell(cx, cy, rx, ry, sh(col, -0.25))
        self.ell(cx - 0.5, cy - 0.8, rx - 0.6, ry - 0.9, col)
        self.ell(cx - rx * 0.35, cy - ry * 0.4, rx * 0.35, ry * 0.3, sh(col, 0.3))

    def eyes(self, cx, cy, p, gap=3, col=(30, 20, 30), shine=True, big=False):
        if p.back:
            return
        if p.side:
            xs = [cx + gap * 0.6]
        else:
            xs = [cx - gap, cx + gap]
        for x in xs:
            self.rect(x, cy - (1 if big else 0), x + (1 if big else 0), cy + 1, col)
            if shine:
                self.px(x, cy - (1 if big else 0), (250, 250, 255))


def _mute(c):
    g = (c[0] + c[1] + c[2]) / 3
    return tuple(int(v * 0.82 + g * 0.18) for v in c)


def outline(im):
    px = im.load()
    w, h = im.size
    # muted colours, a dark rim at the bottom and a light rim on top (base mob style)
    src = im.copy().load()
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            if p[3] < 200:
                continue
            c = _mute(p[:3])
            below = src[x, y + 1] if y + 1 < h else (0, 0, 0, 0)
            above = src[x, y - 1] if y > 0 else (0, 0, 0, 0)
            if below[3] < 200:
                c = sh(c, -0.3)
            elif above[3] < 200:
                c = sh(c, 0.12)
            px[x, y] = c + (p[3],)
    add = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 200:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + dx, y + dy)
                    if 0 <= q[0] < w and 0 <= q[1] < h and px[q][3] >= 200 and px[q][:3] != OUT:
                        add.append((x, y))
                        break
    for q in add:
        px[q] = OUT + (255,)
    return im


def legs(d, cx, y, n, spread, p, col, length=3):
    for i in range(n):
        f = i / max(1, n - 1) - 0.5
        x = cx + f * spread * 2
        ph = math.sin((p.step + i / n) * math.tau)
        lift = 1 if ph > 0.3 else 0
        d.rect(x, y - lift, x + 1, y + length - lift, col)


# ------------------------------------------------------------- creatures

def sprout(d, p, pal):
    g = pal.get("body", (120, 200, 90))
    sq = p.sq
    rx, ry = 9 + sq * 2, 7 - sq * 2
    cy = FEET - ry + p.bob
    d.body(20, cy, rx, ry, g)
    d.rect(20 - rx + 1, FEET - 1 + p.bob, 20 + rx - 1, FEET + p.bob, sh(g, -0.35))
    # sprout
    sy = cy - ry
    d.line(20, sy, 20, sy - 3, (70, 130, 50))
    sw = 1 if p.wing > 0.5 else 0
    d.ell(17 - sw, sy - 4, 2.5, 1.5, (110, 210, 80))
    d.ell(23 + sw, sy - 4, 2.5, 1.5, (90, 180, 70))
    d.eyes(20, cy + 1, p, 3)
    if p.open > 0.3 and not p.back:
        d.rect(19, cy + 3, 21, cy + 3 + p.open * 2, (60, 30, 40))


def shroom(d, p, pal):
    cap = pal.get("cap", (210, 60, 50))
    stem = (240, 226, 200)
    by = FEET + p.bob
    legs(d, 20, by - 3, 2, 3, p, sh(stem, -0.3))
    d.body(20, by - 7, 5, 5 - p.sq, stem)
    capy = by - 13 - p.open * 2 + p.sq
    d.ell(20, capy, 10 + p.sq, 6, sh(cap, -0.3))
    d.ell(20, capy - 1, 9.5 + p.sq, 5, cap)
    d.rect(10 - p.sq, capy + 2, 30 + p.sq, capy + 3, sh(cap, -0.35))
    for sx, sy in ((15, -2), (22, -3), (26, 0), (18, 1)):
        d.ell(20 + (sx - 20) * (0.6 if p.side else 1), capy + sy, 1.2, 1, (250, 245, 235))
    d.eyes(20, by - 7, p, 2)


def beetle(d, p, pal):
    sh_ = pal.get("shell", (110, 70, 40))
    by = FEET + p.bob
    legs(d, 20, by - 3, 3, 7, p, (50, 34, 30))
    if p.side:
        d.body(19, by - 7, 10, 6 - p.sq, sh_)
        d.line(19, by - 13, 19, by - 2, sh(sh_, -0.4))
        hx = 29 + p.open * 3
        d.ell(hx - 2, by - 6, 4, 4, (60, 40, 36))
        d.line(hx, by - 8, hx + 4, by - 14 - p.open * 2, (70, 50, 40), 2)
        d.px(hx + 1, by - 7, (250, 220, 90))
    else:
        d.body(20, by - 8, 9, 8 - p.sq, sh_)
        d.line(20, by - 16, 20, by - 1, sh(sh_, -0.4))
        if not p.back:
            d.ell(20, by - 2, 5, 3, (60, 40, 36))
            d.line(20, by - 3, 20, by - 11 - p.open * 3, (70, 50, 40), 2)
            d.line(17, by - 12, 22, by - 15, (70, 50, 40), 2)
            d.px(18, by - 2, (250, 220, 90))
            d.px(22, by - 2, (250, 220, 90))


def bee(d, p, pal):
    y0 = 22 + p.bob + math.sin(p.wing * math.tau) * 1.5
    body = pal.get("body", (245, 200, 60))
    wl = 4 + 2 * abs(math.sin(p.wing * math.tau * 2))
    d.ell(14, y0 - 7, 3, wl, (230, 240, 255))
    d.ell(26, y0 - 7, 3, wl, (210, 226, 250))
    d.body(20, y0, 8 + p.sq, 7 - p.sq, body)
    for k in (-3, 1):
        d.rect(20 + k, y0 - 6, 20 + k + 1, y0 + 6, (50, 36, 30)) if not p.side else d.rect(14 + k * 2 + 5, y0 - 6, 15 + k * 2 + 5, y0 + 6, (50, 36, 30))
    if p.side:
        d.poly([(11, y0), (7 - p.open * 3, y0 + 1), (11, y0 + 2)], (60, 40, 40))
    else:
        d.line(17, y0 - 7, 15, y0 - 11, (50, 36, 30))
        d.line(23, y0 - 7, 25, y0 - 11, (50, 36, 30))
        d.px(15, y0 - 11, body)
        d.px(25, y0 - 11, body)
    d.eyes(20, y0 - 1, p, 3)
    # shadow on the ground


def snail(d, p, pal):
    shell = pal.get("shell", (120, 180, 90))
    by = FEET + p.bob
    stretch = p.open * 3 + math.sin(p.step * math.tau) * 1
    if p.side:
        d.rect(10, by - 3, 30 + stretch, by, (236, 220, 190))
        d.ell(29 + stretch, by - 6, 3, 4, (236, 220, 190))
        d.line(29 + stretch, by - 9, 30 + stretch, by - 13, (200, 180, 150))
        d.px(30 + stretch, by - 13, (40, 30, 30))
        d.body(17, by - 9, 8, 8 - p.sq, shell)
        d.ell(17, by - 9, 4, 4, sh(shell, -0.25))
        d.ell(17, by - 9, 2, 2, sh(shell, 0.2))
    else:
        d.body(20, by - 9, 9, 8 - p.sq, shell)
        d.ell(20, by - 9, 4.5, 4.5, sh(shell, -0.25))
        d.ell(20, by - 9, 2, 2, sh(shell, 0.25))
        if not p.back:
            d.ell(20, by - 2, 7, 3, (236, 220, 190))
            d.eyes(20, by - 2, p, 3)
            d.line(17, by - 4, 16, by - 8 - stretch, (200, 180, 150))
            d.line(23, by - 4, 24, by - 8 - stretch, (200, 180, 150))


def mole(d, p, pal):
    fur = pal.get("fur", (110, 76, 56))
    by = FEET + p.bob
    if p.open > 0.5:            # diving into the ground
        d.ell(20, by - 1, 9, 2, (90, 64, 44))
    d.body(20, by - 7 + p.open * 4, 9 + p.sq, 7 - p.sq, fur)
    if not p.back:
        nx = 26 if p.side else 20
        d.ell(nx, by - 6 + p.open * 4, 2, 1.5, (240, 150, 160))
        d.eyes(nx - (2 if p.side else 0), by - 9 + p.open * 4, p, 3, shine=False)
        for cx in ((14, 26) if not p.side else (24,)):
            d.ell(cx, by - 2, 2.5, 1.5, (240, 200, 190))


def wisp(d, p, pal):
    col = pal.get("body", (150, 230, 240))
    y0 = 20 + p.bob + math.sin(p.wing * math.tau) * 2
    for i in range(4):          # tail flame
        f = (p.wing + i * 0.25) % 1
        d.ell(20 - (i - 1.5) * 1.5 * (0 if not p.side else (-1 if p.facing == "right" else 1)), y0 + 6 + i * 2, 4 - i, 2.5, sh(col, -0.1 * i))
    d.body(20, y0, 8 + p.sq, 7 - p.sq, col)
    d.ell(20, y0 - 1, 5, 4, sh(col, 0.4))
    d.eyes(20, y0, p, 3, col=(20, 40, 70), big=True)
    if p.open > 0.3 and not p.back:
        d.ell(20, y0 + 3, 1.5, p.open * 2, (20, 40, 70))


def imp(d, p, pal):
    skin = pal.get("skin", (200, 60, 60))
    by = FEET + p.bob
    wf = math.sin(p.wing * math.tau) * 2
    for sx in (-1, 1):          # bat wings
        d.poly([(20 + sx * 5, by - 12), (20 + sx * 13, by - 16 - wf), (20 + sx * 11, by - 9), (20 + sx * 7, by - 8)], (90, 40, 70))
    legs(d, 20, by - 3, 2, 3, p, sh(skin, -0.3))
    d.body(20, by - 9, 7, 7 - p.sq, skin)
    d.poly([(15, by - 14), (13, by - 19), (17, by - 15)], (240, 230, 210))
    d.poly([(25, by - 14), (27, by - 19), (23, by - 15)], (240, 230, 210))
    d.eyes(20, by - 10, p, 2, col=(255, 220, 80), shine=False)
    if not p.back:
        d.line(17, by - 6, 23, by - 6, (90, 20, 30))
        d.px(18, by - 5, (250, 250, 250))
        d.px(22, by - 5, (250, 250, 250))
    # tail
    tx = 12 if p.facing != "left" else 28
    d.line(20, by - 4, tx, by - 1, sh(skin, -0.3))
    d.poly([(tx - 1, by - 2), (tx + 1, by - 2), (tx, by)], sh(skin, -0.3))


def mimic(d, p, pal):
    wood = pal.get("wood", (170, 110, 50))
    gold = (240, 200, 80)
    by = FEET + p.bob
    lid = 2 + p.open * 6 + p.wing * 1
    d.rect(10, by - 9, 30, by, sh(wood, -0.1))
    d.rect(10, by - 9, 30, by - 8, gold)
    d.rect(10, by - 1, 30, by, sh(wood, -0.35))
    if not p.back:
        d.rect(12, by - 9 - lid, 28, by - 9, (60, 20, 30))         # mouth
        for x in range(12, 28, 3):
            d.poly([(x, by - 9), (x + 1.5, by - 11), (x + 3, by - 9)], (250, 246, 230))
            d.poly([(x, by - 9 - lid), (x + 1.5, by - 7 - lid), (x + 3, by - 9 - lid)], (250, 246, 230))
        if p.open > 0.4:
            d.ell(20, by - 9, 3, 2, (240, 110, 140))
    d.rect(9, by - 15 - lid, 31, by - 9 - lid, wood)
    d.rect(9, by - 15 - lid, 31, by - 14 - lid, sh(wood, 0.25))
    d.rect(19, by - 11 - lid, 21, by - 8 - lid, gold)
    if not p.back and p.open < 0.4:
        d.px(15, by - 12 - lid, (255, 60, 60))
        d.px(25, by - 12 - lid, (255, 60, 60))


def eye(d, p, pal):
    iris = pal.get("iris", (220, 60, 60))
    y0 = 19 + p.bob + math.sin(p.wing * math.tau) * 1.5
    for i in range(4):          # tentacles
        a = (i - 1.5) * 3
        sway = math.sin((p.wing + i * 0.3) * math.tau) * 1.5
        d.line(20 + a, y0 + 6, 20 + a + sway, y0 + 12, (110, 60, 120), 2)
    d.body(20, y0, 8 + p.sq, 8 - p.sq, (236, 230, 236))
    if not p.back:
        ox = 3 if p.facing == "right" else (-3 if p.facing == "left" else 0)
        d.ell(20 + ox, y0 + 1, 4, 4, iris)
        d.ell(20 + ox, y0 + 1, 1.5, 2.5 - p.open, (20, 10, 20))
        d.px(19 + ox, y0 - 1, (255, 255, 255))
        for k in (-6, 6):
            d.line(20 + k * 0.8, y0 - 3, 20 + k * 0.6, y0 - 5, (200, 80, 90))


def bat(d, p, pal):
    fur = pal.get("fur", (110, 70, 140))
    y0 = 18 + p.bob + math.sin(p.wing * math.tau) * 2
    wf = math.sin(p.wing * math.tau) * 4
    for sx in (-1, 1):
        d.poly([(20 + sx * 3, y0 - 2), (20 + sx * 14, y0 - 6 - wf), (20 + sx * 12, y0 + 2 - wf / 2), (20 + sx * 8, y0), (20 + sx * 5, y0 + 3)], sh(fur, -0.2))
    d.body(20, y0, 5 + p.sq, 5 - p.sq, fur)
    d.poly([(16, y0 - 3), (16, y0 - 8), (18, y0 - 4)], fur)
    d.poly([(24, y0 - 3), (24, y0 - 8), (22, y0 - 4)], fur)
    d.eyes(20, y0, p, 2, col=(255, 230, 90), shine=False)
    if not p.back and p.open > 0.3:
        d.px(19, y0 + 3, (250, 250, 250))
        d.px(21, y0 + 3, (250, 250, 250))


def golem(d, p, pal):
    rock = pal.get("rock", (130, 124, 120))
    glow = pal.get("glow", (120, 240, 160))
    by = FEET + p.bob
    st = math.sin(p.step * math.tau)
    d.rect(13, by - 5 - max(0, st), 17, by - max(0, st), sh(rock, -0.25))
    d.rect(23, by - 5 - max(0, -st), 27, by - max(0, -st), sh(rock, -0.25))
    d.body(20, by - 13 + p.sq, 10, 9 - p.sq, rock)
    arm = p.open * 4
    d.body(9, by - 11 - arm, 3, 5, sh(rock, -0.1))
    d.body(31, by - 11 - arm, 3, 5, sh(rock, -0.1))
    d.ell(16, by - 21 + p.sq, 4, 2, (100, 170, 80))     # moss
    d.ell(22, by - 22 + p.sq, 3, 1.5, (120, 190, 90))
    if not p.back:
        for x in ((16, 23) if not p.side else (24,)):
            d.rect(x, by - 15, x + 1, by - 14, glow)
    d.px(19, by - 10, sh(rock, -0.4))
    d.px(22, by - 8, sh(rock, -0.4))


def doll(d, p, pal):
    cloth = pal.get("cloth", (220, 196, 170))
    by = FEET + p.bob
    legs(d, 20, by - 4, 2, 3, p, sh(cloth, -0.3), 4)
    d.body(20, by - 8, 5 + p.sq, 5 - p.sq, cloth)
    d.body(20, by - 16, 7, 6, cloth)
    arm = p.open * 3
    d.line(14, by - 9, 11, by - 6 - arm, sh(cloth, -0.2), 2)
    d.line(26, by - 9, 29, by - 6 - arm, sh(cloth, -0.2), 2)
    d.line(16, by - 21, 24, by - 21, (150, 120, 100))        # stitches
    if not p.back:
        d.px(17, by - 17, (30, 20, 30))
        d.line(22, by - 18, 24, by - 16, (150, 40, 90))
        d.line(24, by - 18, 22, by - 16, (150, 40, 90))
        d.line(18, by - 13, 22, by - 13, (130, 60, 60))
        d.rect(18, by - 11, 22, by - 10, (200, 50, 60))        # bow tie
    d.line(26, by - 22, 29, by - 25, (180, 180, 190))          # pin
    d.px(29, by - 25, (220, 50, 50))


def candle(d, p, pal):
    wax = pal.get("wax", (236, 226, 200))
    flame = pal.get("flame", (190, 120, 255))
    by = FEET + p.bob
    d.rect(13, by - 2, 27, by, (90, 80, 90))
    d.rect(19, by - 10, 21, by - 2, (90, 80, 90))
    d.rect(12, by - 11, 28, by - 10, (90, 80, 90))
    for i, x in enumerate((13, 20, 27)):
        h = 9 if i == 1 else 6
        top = by - 11 - h - (p.sq * -1)
        d.rect(x - 2, top, x + 1, by - 11, wax)
        d.px(x - 2, top + 2, sh(wax, -0.2))
        fl = 2 + abs(math.sin((p.wing + i * 0.33) * math.tau)) * 2 + p.open * 2
        d.ell(x - 0.5, top - fl, 1.6, fl, flame)
        d.ell(x - 0.5, top - fl + 1, 0.8, fl * 0.5, (255, 240, 255))
    if not p.back:
        d.px(18, by - 15, (40, 20, 40))
        d.px(22, by - 15, (40, 20, 40))


CREATURES = {
    "sprout1": (sprout, {}), "shroom1": (shroom, {}), "beetle1": (beetle, {}), "bee1": (bee, {}),
    "snail1": (snail, {}), "mole1": (mole, {}), "wisp1": (wisp, {}), "imp1": (imp, {}),
    "mimic1": (mimic, {}), "eye1": (eye, {}), "bat1": (bat, {}), "golem1": (golem, {}),
    "doll1": (doll, {}), "candle1": (candle, {}),
}


# ------------------------------------------------------------- animation

def pose(anim, i, n, facing):
    p = P(facing=facing)
    t = i / n
    p.wing = t
    lunge = 0
    alpha = 1.0
    if anim == "idle":
        p.bob = [0, 0, -1, -1, 0, 0][i]
        p.sq = [0, 0.15, 0, -0.15, 0, 0.1][i]
    elif anim in ("walk", "run"):
        k = 2 if anim == "run" else 1
        p.step = t
        p.bob = -round(abs(math.sin(math.pi * t * 2)) * k)
        p.sq = 0.1 * math.cos(math.pi * t * 4)
        p.wing = (t * 2) % 1
    elif anim == "attack":
        p.open = [0, 0, 0.2, 0.4, 1, 1, 1, 0.6, 0.3, 0][i]
        p.sq = [0, 0.2, 0.35, 0.35, -0.3, -0.3, -0.2, 0, 0, 0][i]
        lunge = [0, -1, -2, -2, 3, 4, 3, 1, 0, 0][i]
        p.wing = (t * 3) % 1
    elif anim == "hurt":
        lunge = [-2, -3, -2, -1, 0][i]
        p.sq = [0.3, 0.2, 0.1, 0, 0][i]
    elif anim == "death":
        p.sq = min(1.0, i * 0.15)
        p.bob = 0
        alpha = 1.0 if i < 5 else max(0.0, 1.0 - (i - 4) / 5)
    return p, lunge, alpha


def frame(fn, pal, anim, i, n, facing):
    p, lunge, alpha = pose(anim, i, n, facing)
    draw_facing = "right" if facing == "left" else facing
    p.facing = draw_facing
    d = D()
    fn(d, p, pal)
    im = outline(d.im)
    if facing == "left":
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    dx, dy = {"down": (0, lunge), "up": (0, -lunge), "left": (-lunge, 0), "right": (lunge, 0)}[facing]
    out = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    if anim != "death" or i < 6:
        ImageDraw.Draw(out).ellipse((32 - 9, FOOT - 2, 32 + 9, FOOT + 2), fill=(70, 70, 90, 110))
    out.alpha_composite(im, (32 - CX + dx, FOOT - CY + dy))
    if anim == "death" and i >= 4:
        dr = ImageDraw.Draw(out)
        rnd = random.Random(i)
        for k in range(6):
            a = k / 6 * math.tau
            r = 4 + (i - 4) * 3
            x, y = 32 + math.cos(a) * r, FOOT - 8 + math.sin(a) * r * 0.6
            dr.point((x, y), fill=(240, 236, 250, int(220 * max(0.0, 1 - (i - 4) / 6))))
    if alpha < 1.0:
        a = out.getchannel("A").point(lambda v: int(v * alpha))
        out.putalpha(a)
    return out


def build(assets):
    import json
    meta = {}
    for mid, (fn, pal) in CREATURES.items():
        d = os.path.join(assets, "mobs", mid)
        os.makedirs(d, exist_ok=True)
        for anim, n in FRAMES.items():
            sheet = Image.new("RGBA", (FRAME * n, FRAME * 4), (0, 0, 0, 0))
            for r, facing in enumerate(DIRS):
                for i in range(n):
                    sheet.paste(frame(fn, pal, anim, i, n, facing), (i * FRAME, r * FRAME))
            sheet.save(os.path.join(d, anim + ".png"))
        meta[mid] = {"frames": dict(FRAMES), "foot": FOOT}
    path = os.path.join(assets, "data", "mob_sheets.json")
    allm = json.load(open(path))
    allm.update(meta)
    json.dump(allm, open(path, "w"), indent=1)


if __name__ == "__main__":
    import sys
    build(sys.argv[1])
