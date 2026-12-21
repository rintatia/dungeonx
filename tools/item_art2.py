"""Item icons for themes 6-20, the Red and Black keys and the Myth items.
Same style and canvas helpers as item_art.py."""
import math

from item_art import C, render


def _key(bow, main, acc, third=(128, 128, 128), teeth=((10, 11, 2), (13, 14, 3))):
    c = C()
    bow(c)
    c.line(7.5, 8, 14.6, 8, 1.8, "#")
    for x0, x1, h in teeth:
        c.rect(x0, 9, x1, 9 + h, "#")
    return render(c, main, acc, third)


# ------------------------------------------------------------------ keys

def key_grove():
    def bow(c):
        c.ell(4, 9.5, 3.2, 3.8, "@")
        c.ell(4, 5.4, 3.9, 2.2, "$")
        c.line(4, 3, 5, 1, 1.0, "$")
    return _key(bow, (150, 112, 60), (186, 130, 70), (110, 84, 46))


def key_sunken():
    def bow(c):
        c.line(4, 13, 4, 3, 1.5, "@")
        c.line(1.5, 9, 1.5, 4, 1.3, "@")
        c.line(6.5, 9, 6.5, 4, 1.3, "@")
        c.line(1.5, 9, 6.5, 9, 1.3, "@")
        c.pts([(1, 3), (4, 2), (6, 3)], "e")
    return _key(bow, (110, 170, 170), (70, 190, 200))


def key_bones():
    def bow(c):
        c.disc(4, 7, 3.7, "@")
        c.rect(2, 10, 5, 11, "@")
        c.pts([(3, 7), (5, 7)], "k")
        c.pts([(3, 11), (5, 11)], "k")
    return _key(bow, (214, 204, 176), (236, 228, 204))


def key_hive():
    def bow(c):
        c.disc(2.7, 6.2, 2.4, "@")
        c.disc(5.9, 6.2, 2.4, "@")
        c.poly([(0.4, 7), (8.2, 7), (4.3, 12.6)], "@")
        c.put(2, 5, "w")
    return _key(bow, (150, 70, 70), (210, 50, 70))


def key_manor():
    def bow(c):
        c.disc(4, 8, 4.0, "@")
        c.disc(5.6, 6.8, 3.2, ".")
        c.pts([(1, 3), (7, 12)], "e")
    return _key(bow, (190, 196, 220), (230, 232, 250))


def key_crystal():
    def bow(c):
        c.poly([(4, 1.5), (8, 8), (4, 14.5), (0.2, 8)], "@")
        c.poly([(4, 1.5), (8, 8), (4, 8)], "e")
        c.put(3, 5, "w")
    return _key(bow, (120, 200, 230), (110, 220, 255))


def key_ashen():
    def bow(c):
        c.rect(0, 4, 7, 12, "@")
        c.pts([(2, 5), (3, 6), (3, 7), (4, 8), (5, 9), (5, 10)], "k")
    return _key(bow, (130, 110, 96), (150, 128, 110), teeth=((9, 10, 3), (12, 14, 2)))


def key_moat():
    def bow(c):
        c.poly([(0.2, 3), (3, 5.5), (4.4, 3.4), (6, 5.5), (8.4, 3), (7.6, 9), (4.3, 12), (0.9, 9)], "@")
        c.pts([(3, 7), (5, 7)], "e")
    return _key(bow, (120, 40, 50), (90, 20, 30))


def key_thorn():
    def bow(c):
        c.disc(4.2, 6.5, 3.6, "@")
        c.pts([(4, 5), (5, 6), (4, 7), (3, 6), (3, 5)], "a")
        c.ell(2, 11.5, 2, 1.1, "$")
        c.ell(6.4, 11.5, 2, 1.1, "$")
    return _key(bow, (90, 110, 60), (190, 30, 60), (80, 150, 60))


def key_storm():
    def bow(c):
        c.poly([(5, 0.5), (1, 8), (4, 8), (2.5, 15), (8, 6), (5, 6), (7, 0.5)], "@")
    return _key(bow, (150, 160, 190), (250, 230, 90))


def key_shore():
    def bow(c):
        c.ring(4.2, 3.2, 1.8, 1.8, 0.9, "@")
        c.line(4.2, 4.5, 4.2, 13.5, 1.5, "@")
        c.line(1.5, 7, 7, 7, 1.2, "@")
        c.curve((0.8, 10.5), (4.2, 15.5), (7.6, 10.5), 0.75, 0.75, "@")
    return _key(bow, (120, 130, 140), (90, 110, 130))


def key_gold():
    def bow(c):
        c.ring(4.2, 4.5, 2.4, 3.2, 1.2, "@")
        c.line(4.2, 7.5, 4.2, 14.5, 1.6, "@")
        c.line(0.8, 9, 7.6, 9, 1.6, "@")
    return _key(bow, (230, 190, 70), (250, 210, 80))


def key_glacier():
    def bow(c):
        c.rect(0, 3, 8, 5, "@")
        for x in (1, 4, 7):
            c.poly([(x - 1.2, 5.5), (x + 1.2, 5.5), (x, 13 - (x % 3) * 2)], "@")
    return _key(bow, (160, 210, 240), (200, 236, 255))


def key_inferno():
    def bow(c):
        c.disc(4.2, 9, 3.4, "@")
        c.curve((1.4, 7), (0, 3), (1.6, 0.8), 1.1, 0.5, "@")
        c.curve((7, 7), (8.4, 3), (6.8, 0.8), 1.1, 0.5, "@")
        c.pts([(3, 9), (5, 9)], "e")
    return _key(bow, (110, 40, 30), (220, 60, 30))


def key_throne():
    def bow(c):
        for a in range(8):
            t = a * math.pi / 4
            c.line(4.2, 8, 4.2 + math.cos(t) * 4.4, 8 + math.sin(t) * 4.4, 1.2, "@")
        c.disc(4.2, 8, 2.5, "$")
    return _key(bow, (70, 56, 96), (150, 110, 220), (20, 14, 30))


def key_red():
    def bow(c):
        c.ring(4.2, 8, 4.2, 4.6, 1.6, "#")
        c.poly([(4.2, 4.6), (6.6, 8), (4.2, 11.4), (1.8, 8)], "@")
        c.put(3, 6, "w")
    return _key(bow, (200, 40, 50), (255, 70, 80))


def key_black():
    def bow(c):
        c.disc(4.2, 7.6, 4.2, "#")
        c.pts([(2, 7), (3, 7), (5, 7), (6, 7)], "c")
        c.rect(3, 10, 5, 10, "k")
        c.pts([(0, 3), (8, 3)], "@")
    return _key(bow, (40, 34, 46), (170, 80, 255), teeth=((9, 10, 3), (12, 12, 2), (14, 14, 3)))


# ------------------------------------------------------------- materials

def rotten_petal():
    c = C()
    c.poly([(3, 13), (2, 6), (7, 1.5), (13, 3), (12, 10)], "#")
    c.line(3.5, 12.5, 10, 5, 1.0, "2")
    c.pts([(6, 4), (11, 8), (5, 10)], "a")
    return render(c, (130, 80, 110), (90, 110, 50))


def strangle_vine():
    c = C()
    for i in range(70):
        t = i / 69
        a = t * 5.5 * math.pi
        c.disc(8 + math.cos(a) * (6 - t * 3.5), 8 + math.sin(a) * (6 - t * 3.5) * 0.8, 1.0, "#")
    c.pts([(2, 4), (13, 11), (8, 2)], "@")
    return render(c, (80, 120, 50), (120, 170, 70))


def moss_clump():
    c = C()
    for x, y, r in ((6, 9, 4), (10, 8, 3.6), (8, 5.5, 3.2), (11, 11.5, 2.6)):
        c.disc(x, y, r, "#")
    for p in ((4, 6), (9, 3), (13, 8), (5, 12), (10, 13), (7, 8)):
        c.put(*p, "4")
    c.pts([(6, 9), (9, 7)], "a")
    return render(c, (70, 130, 60), (200, 220, 120))


def heart_of_rot():
    c = C()
    c.disc(5.3, 6.4, 3.4, "#")
    c.disc(10.7, 6.4, 3.4, "#")
    c.poly([(1.9, 7.4), (14.1, 7.4), (8, 14.4)], "#")
    for p in ((4, 5), (6, 9), (11, 6), (9, 11), (12, 8)):
        c.disc(p[0], p[1], 0.9, "@")
    c.pts([(3, 4), (4, 4)], "e")
    return render(c, (110, 76, 50), (170, 220, 110))


def silt_pearl():
    c = C()
    c.ell(8, 11, 6.6, 3.4, "@")
    c.ell(8, 6.6, 6.0, 3.0, "$")
    c.disc(8, 9.4, 2.6, "#")
    c.pts([(7, 8)], "w")
    return render(c, (236, 226, 240), (110, 120, 130), (90, 100, 110))


def drowned_rosary():
    c = C()
    for i in range(14):
        a = i / 14 * 2 * math.pi
        c.disc(8 + math.cos(a) * 5, 6.5 + math.sin(a) * 4.5, 1.2, "#")
    c.line(8, 11, 8, 15, 1.2, "@")
    c.line(6, 13, 10, 13, 1.2, "@")
    return render(c, (90, 140, 140), (200, 190, 140))


def coral_fang():
    c = C()
    c.line(8, 15, 8, 6, 2.2, "#")
    c.line(8, 10, 3.5, 5, 1.6, "#")
    c.line(8, 9, 12.5, 3.5, 1.6, "#")
    c.line(3.5, 5, 3, 1.5, 1.2, "#")
    c.line(8, 6, 8.5, 1.5, 1.4, "#")
    c.pts([(3, 1), (8, 1), (12, 3)], "w")
    return render(c, (240, 120, 120))


def hierophant_conch():
    c = C()
    c.poly([(2, 13), (3, 6), (8, 2), (14, 4), (13, 11), (8, 14)], "#")
    for i in range(30):
        t = i / 29
        a = t * 3.6 * math.pi
        c.put(int(9 + math.cos(a) * (4.4 - t * 3.6)), int(8 + math.sin(a) * (4 - t * 3.2)), "2")
    c.poly([(2, 13), (5, 11), (6, 14.5)], "@")
    return render(c, (236, 200, 170), (240, 140, 150))


def marrow_jelly():
    c = C()
    c.ell(8, 10, 6.4, 3.4, "@")
    c.ell(8, 9.3, 4.6, 2.2, "#")
    c.pts([(6, 9), (9, 8)], "w")
    c.line(2, 4, 6, 7, 1.8, "@")
    c.disc(1.8, 3.4, 1.4, "@")
    return render(c, (226, 200, 120), (232, 222, 200))


def finger_bones():
    c = C()
    for i, (x, y) in enumerate(((4, 12), (8, 13), (12, 12))):
        a = (i - 1) * 0.35
        c.line(x, y, x + math.sin(a) * 9, y - 9, 1.6, "#")
        c.disc(x + math.sin(a) * 9, y - 9, 1.3, "#")
        c.disc(x + math.sin(a) * 4.5, y - 4.5, 1.2, "#")
    c.rect(3, 12, 13, 13, "@")
    return render(c, (230, 222, 200), (140, 100, 70))


def ribcage():
    c = C()
    c.line(8, 1.5, 8, 14.5, 1.6, "#")
    for k in range(4):
        y = 3.5 + k * 3
        c.curve((8, y), (2, y), (3, y + 3.6), 0.65, 0.55, "#")
        c.curve((8, y), (14, y), (13, y + 3.6), 0.65, 0.55, "#")
    return render(c, (226, 218, 196))


def tyrant_skull():
    c = C()
    c.disc(8, 8, 5, "#")
    c.rect(5, 11, 11, 14, "#")
    c.curve((4, 5), (0.5, 4), (1, 0.5), 1.4, 0.6, "@")
    c.curve((12, 5), (15.5, 4), (15, 0.5), 1.4, 0.6, "@")
    c.rect(5, 7, 6, 9, "k")
    c.rect(10, 7, 11, 9, "k")
    c.pts([(6, 13), (8, 13), (10, 13), (8, 10)], "k")
    return render(c, (232, 226, 210), (120, 90, 70))


def flesh_petal():
    c = C()
    c.ell(8, 8, 6.4, 4.2, "#")
    c.ell(8, 8, 2.6, 1.6, "@")
    c.pts([(3, 7), (12, 9), (6, 11), (10, 5)], "x")
    return render(c, (228, 140, 140), (120, 20, 40), (170, 40, 60))


def pus_sac():
    c = C()
    c.disc(8, 9, 5.6, "#")
    c.line(8, 3, 8, 1, 1.4, "@")
    c.pts([(6, 7), (7, 6)], "w")
    c.pts([(10, 11), (5, 11), (11, 7)], "2")
    return render(c, (226, 206, 120), (170, 70, 70))


def black_vein():
    c = C()
    for i in range(40):
        t = i / 39
        c.disc(1.5 + t * 13, 8 + math.sin(t * 7) * 3.6, 1.15, "#")
    c.line(5, 9, 4, 14, 0.9, "#")
    c.line(10, 6, 12, 1.5, 0.9, "#")
    c.pts([(4, 7), (10, 9)], "c")
    return render(c, (60, 24, 40), (200, 40, 70))


def mothers_heart():
    c = C()
    c.ell(8, 9.5, 5.4, 5.2, "#")
    c.line(5, 4.5, 4, 1, 1.6, "@")
    c.line(8, 4.5, 8.5, 1, 1.6, "@")
    c.line(11, 5, 13, 2, 1.6, "$")
    c.pts([(6, 8), (9, 10), (7, 12), (10, 7)], "2")
    c.pts([(5, 7)], "w")
    return render(c, (200, 50, 60), (220, 140, 150), (90, 90, 180))


def silver_spoon():
    c = C()
    c.ell(4.5, 4.5, 3.2, 3.8, "#")
    c.line(6, 7, 13.5, 14, 1.6, "#")
    c.pts([(3, 3), (4, 3)], "w")
    return render(c, (200, 206, 220))


def lace_ribbon():
    c = C()
    c.poly([(8, 7), (1.5, 2.5), (1.5, 11.5)], "#")
    c.poly([(8, 7), (14.5, 2.5), (14.5, 11.5)], "#")
    c.disc(8, 7, 1.8, "@")
    c.poly([(7, 8), (4.5, 15), (6.6, 14), (8, 9)], "#")
    c.poly([(9, 8), (11.5, 15), (9.4, 14), (8, 9)], "#")
    return render(c, (150, 30, 60), (230, 210, 220))


def corked_wine():
    c = C()
    c.rect(7, 0, 8, 1, "$")
    c.rect(6, 2, 9, 5, "#")
    c.poly([(4, 7), (6, 5), (9.9, 5), (12, 7), (12, 15), (4, 15)], "#")
    c.rect(5, 9, 10, 12, "@")
    c.pts([(5, 7), (5, 8)], "w")
    return render(c, (60, 30, 50), (220, 200, 160), (150, 100, 60))


def moon_signet():
    c = C()
    c.ring(8, 9.5, 5.2, 4.6, 1.6, "#")
    c.disc(8, 4.4, 3.1, "@")
    c.disc(9.2, 3.6, 2.2, "$")
    c.pts([(5, 9), (5, 10)], "5")
    return render(c, (200, 206, 224), (230, 234, 250), (60, 50, 90))


def prism_shard():
    c = C()
    c.poly([(9, 0.6), (13.6, 6), (8, 15.4), (3, 9)], "#")
    c.poly([(9, 0.6), (13.6, 6), (8.6, 7.6)], "y")
    c.poly([(3, 9), (8.6, 7.6), (8, 15.4)], "b")
    c.pts([(8, 3), (7, 5)], "w")
    return render(c, (200, 160, 250), (120, 220, 250), (250, 220, 130))


def rainbow_dust():
    c = C()
    c.poly([(4, 15), (2.5, 8), (5.5, 5), (10.5, 5), (13.5, 8), (12, 15)], "#")
    c.rect(6, 3, 10, 4, "#")
    c.pts([(6, 1), (8, 0), (10, 2), (4, 2), (12, 1)], "e")
    c.pts([(5, 9), (8, 10), (11, 9), (7, 12), (10, 13)], "y")
    return render(c, (150, 110, 160), (250, 120, 200), (120, 230, 250))


def geode_half():
    c = C()
    c.disc(8, 8, 6.6, "#")
    c.disc(8, 8, 4.4, "@")
    c.disc(8, 8, 2.2, "c")
    for a in range(8):
        t = a * math.pi / 4
        c.put(int(8 + math.cos(t) * 3.4), int(8 + math.sin(t) * 3.4), "e")
    return render(c, (120, 110, 100), (110, 200, 170))


def colossus_core():
    c = C()
    c.poly([(8, 0.5), (14, 4), (15, 10), (8, 15.5), (1, 10), (2, 4)], "#")
    c.poly([(8, 0.5), (14, 4), (8, 7)], "4")
    c.poly([(2, 4), (8, 7), (8, 15.5), (1, 10)], "2")
    c.disc(8, 8.4, 2.2, "@")
    c.put(7, 7, "w")
    return render(c, (110, 210, 240), (250, 250, 220))


def ash_totem():
    c = C()
    c.rect(5, 1, 10, 14, "#")
    c.rect(4, 14, 11, 15, "@")
    c.pts([(6, 3), (9, 3), (6, 8), (9, 8)], "k")
    c.rect(6, 5, 9, 5, "k")
    c.rect(6, 10, 9, 11, "k")
    c.pts([(3, 2), (12, 2)], "c")
    return render(c, (130, 110, 96), (80, 70, 64), )


def cinder_arrow():
    c = C()
    c.poly([(1, 1), (8, 3.5), (5.5, 5.5), (3.5, 8)], "@")
    c.line(4.5, 4.5, 14, 14, 1.5, "#")
    c.poly([(11, 14.5), (14.5, 11), (15, 15)], "$")
    c.pts([(2, 2), (3, 3)], "e")
    return render(c, (130, 96, 64), (90, 70, 70), (220, 120, 60))


def cracked_helm():
    c = C()
    c.ell(8, 8, 6.4, 6.2, "#")
    c.rect(2, 9, 14, 14, "#")
    c.rect(4, 8, 7, 9, "k")
    c.rect(9, 8, 12, 9, "k")
    c.rect(7, 9, 8, 13, "k")
    c.pts([(9, 2), (10, 3), (10, 4), (11, 5)], "k")
    c.put(4, 4, "w")
    return render(c, (140, 130, 120))


def warhorn():
    c = C()
    c.curve((2, 4), (5, 14), (14, 11), 1.0, 3.0, "#", 60)
    c.ell(14, 10.5, 1.4, 3.2, "@")
    c.pts([(3, 6), (5, 10), (8, 12)], "2")
    c.line(2, 4, 1, 2, 1.0, "$")
    return render(c, (200, 180, 140), (140, 110, 70), (230, 190, 80))


def bat_wing():
    c = C()
    c.poly([(1, 3), (15, 2), (14, 7), (12, 6), (11, 10), (9, 8), (7, 13), (5, 9), (2, 11)], "#")
    c.line(1, 3, 15, 2, 1.2, "2")
    c.pts([(14, 1)], "a")
    return render(c, (90, 40, 60), (210, 200, 200))


def iron_collar():
    c = C()
    c.ring(8, 8, 6.4, 5.2, 2.0, "#")
    for p in ((2, 8), (14, 8), (8, 3), (8, 13), (4, 4), (12, 12)):
        c.put(*p, "@")
    c.erase([(7, 13), (8, 13), (9, 13)])
    c.pts([(4, 5)], "w")
    return render(c, (110, 110, 124), (220, 220, 230))


def blood_clot():
    c = C()
    for x, y, r in ((7, 8, 4.6), (11, 10, 3), (5, 11.5, 2.4), (9, 4.5, 2.2)):
        c.disc(x, y, r, "#")
    c.pts([(6, 6), (7, 6)], "w")
    c.pts([(8, 9), (10, 11)], "1")
    return render(c, (150, 20, 34))


def barons_goblet():
    c = C()
    c.poly([(2.5, 1.5), (13.5, 1.5), (11.5, 7), (4.5, 7)], "#")
    c.rect(7, 7, 8, 12, "#")
    c.ell(8, 13.6, 4, 1.6, "#")
    c.rect(3, 2, 12, 3, "@")
    c.pts([(7, 5)], "e")
    return render(c, (220, 176, 60), (180, 20, 40))


def thorn_spike():
    c = C()
    c.poly([(1, 15), (6, 6), (15, 1), (9, 10)], "#")
    c.poly([(3, 12), (1, 8), (5, 9.6)], "#")
    c.poly([(10, 5), (14, 6), (11, 8)], "#")
    c.pts([(14, 1), (13, 2)], "w")
    return render(c, (110, 90, 60))


def briar_knot():
    c = C()
    c.ring(6, 7, 4.4, 4.4, 1.6, "#")
    c.ring(10, 9, 4.4, 4.4, 1.6, "#")
    for p in ((1, 5), (6, 1), (14, 8), (11, 14), (3, 11), (15, 11)):
        c.put(*p, "@")
    return render(c, (110, 70, 50), (190, 170, 120))


def black_rose():
    c = C()
    c.line(8, 9, 6, 15, 1.3, "@")
    c.ell(4.5, 12, 2, 1.1, "@")
    c.disc(8, 6.5, 5.2, "#")
    for i in range(24):
        t = i / 23
        a = t * 4 * math.pi
        c.put(int(8 + math.cos(a) * (4 - t * 3.4)), int(6.5 + math.sin(a) * (4 - t * 3.4)), "2")
    return render(c, (56, 34, 60), (70, 120, 60))


def bramble_crown():
    c = C()
    c.ring(8, 9.5, 6.6, 3.8, 1.8, "#")
    for x, y in ((2, 7), (5, 5), (9, 5), (13, 7), (4, 13), (12, 13), (8, 14)):
        c.poly([(x - 1, y + 1), (x + 1, y + 1), (x, y - 2.5)], "#")
    c.pts([(3, 4), (10, 2), (14, 4)], "c")
    return render(c, (90, 110, 60), (200, 30, 60))


def storm_plate():
    c = C()
    c.poly([(2, 2), (14, 2), (13.5, 10), (8, 15), (2.5, 10)], "#")
    c.poly([(9, 3), (6, 8), (8.5, 8), (6.5, 13), (11, 7), (8.5, 7), (10.5, 3)], "e")
    return render(c, (110, 120, 150), (250, 230, 90))


def charged_rod():
    c = C()
    c.line(2.5, 13.5, 11, 5, 2.0, "#")
    c.disc(12, 4, 2.6, "@")
    c.pts([(14, 1), (15, 2), (14, 6), (9, 1)], "e")
    return render(c, (110, 90, 70), (150, 200, 255))


def spark_gel():
    c = C()
    c.ell(8, 10, 6, 4.4, "#")
    c.poly([(9, 3), (7, 7), (9, 7), (7, 11), (11, 6), (9, 6), (10.5, 3)], "e")
    c.pts([(4, 8)], "w")
    return render(c, (240, 220, 90), (255, 255, 200))


def storm_banner():
    c = C()
    c.line(3, 1, 3, 15, 1.4, "$")
    c.poly([(3.5, 1.5), (14, 1.5), (11.5, 5.5), (14, 9.5), (3.5, 9.5)], "#")
    c.poly([(9, 2.5), (6.5, 6), (8.5, 6), (7, 9), (10.5, 5), (8.5, 5), (10, 2.5)], "e")
    return render(c, (60, 80, 140), (250, 230, 90), (130, 100, 70))


def salt_crystals():
    c = C()
    for x, y, s in ((5, 9, 3.2), (10, 7, 3.6), (8, 12, 2.6), (12, 12, 2.2)):
        c.poly([(x - s, y), (x, y - s), (x + s, y), (x, y + s)], "#")
    c.pts([(9, 5), (4, 8)], "w")
    return render(c, (230, 232, 236))


def sea_urchin():
    c = C()
    for a in range(12):
        t = a * math.pi / 6
        c.line(8, 8.5, 8 + math.cos(t) * 7, 8.5 + math.sin(t) * 6.6, 0.9, "@")
    c.disc(8, 8.5, 3.6, "#")
    c.pts([(7, 7)], "w")
    return render(c, (90, 50, 110), (60, 30, 80))


def rusty_anchor():
    c = C()
    c.ring(8, 2.6, 1.8, 1.8, 0.9, "#")
    c.line(8, 4, 8, 13.5, 1.8, "#")
    c.line(4, 6, 12, 6, 1.4, "#")
    c.curve((2, 9), (8, 17), (14, 9), 1.0, 1.0, "#")
    c.pts([(9, 7), (8, 10), (5, 12)], "a")
    return render(c, (110, 100, 96), (170, 90, 50))


def tide_pearl():
    c = C()
    c.disc(8, 8, 6.2, "#")
    c.pts([(5, 5), (6, 4), (5, 6)], "w")
    c.ring(8, 8, 7.2, 7.2, 0.6, "@") if False else None
    return render(c, (180, 236, 230), (120, 200, 220))


def gold_leaf():
    c = C()
    c.poly([(2, 14), (3, 6), (9, 1.5), (14, 3), (12, 10), (6, 13)], "#")
    c.line(2.5, 13.5, 11, 4.5, 1.0, "2")
    c.pts([(5, 6), (10, 9)], "w")
    return render(c, (240, 196, 70))


def scarab():
    c = C()
    c.ell(8, 9, 4.6, 5.4, "#")
    c.ell(8, 3.6, 2.6, 1.8, "#")
    c.line(8, 4, 8, 14, 0.9, "2")
    for y in (6, 9, 12):
        c.line(3.6, y, 0.5, y - 1.5, 0.9, "@")
        c.line(12.4, y, 15.5, y - 1.5, 0.9, "@")
    c.pts([(6, 7)], "w")
    return render(c, (40, 130, 120), (60, 40, 30))


def mummy_wrap():
    c = C()
    c.ell(8, 8, 6.2, 5.8, "#")
    for k in range(5):
        c.line(2, 4 + k * 2.4, 14, 3 + k * 2.4, 0.9, "2")
    c.line(12, 12, 15, 15, 1.6, "#")
    return render(c, (226, 214, 180))


def pharaoh_mask():
    c = C()
    c.poly([(2, 3), (14, 3), (15, 13), (11, 15), (5, 15), (1, 13)], "@")
    c.ell(8, 8, 4.4, 5.2, "#")
    c.rect(5, 6, 6, 7, "k")
    c.rect(10, 6, 11, 7, "k")
    c.rect(7, 11, 8, 14, "c")
    for y in (5, 8, 11):
        c.put(2, y, "c"), c.put(13, y, "c")
    return render(c, (236, 190, 70), (40, 70, 160))


def frozen_tear():
    c = C()
    c.poly([(8, 0.6), (12, 8), (12, 11)], "#")
    c.poly([(8, 0.6), (4, 8), (4, 11)], "#")
    c.disc(8, 10.6, 4.2, "#")
    c.pts([(6, 9), (6, 10), (7, 8)], "w")
    return render(c, (160, 216, 250))


def yeti_fur():
    c = C()
    for i in range(9):
        x = 2 + i * 1.5
        c.line(x, 14, x + 1.2, 3 + (i % 3) * 1.5, 1.4, "#")
    c.rect(2, 12, 14, 14, "@")
    return render(c, (232, 236, 244), (150, 160, 180))


def icicle():
    c = C()
    c.rect(1, 1, 14, 3, "@")
    for x, l in ((3, 12), (7, 15), (11, 10), (13.5, 7)):
        c.poly([(x - 1.6, 3.5), (x + 1.6, 3.5), (x, l)], "#")
    return render(c, (190, 230, 250), (230, 244, 255))


def queens_snowflake():
    c = C()
    for a in range(6):
        t = a * math.pi / 3 + math.pi / 6
        ex, ey = 8 + math.cos(t) * 7, 8 + math.sin(t) * 7
        c.line(8, 8, ex, ey, 1.4, "#")
        mx, my = 8 + math.cos(t) * 4.4, 8 + math.sin(t) * 4.4
        c.line(mx, my, mx + math.cos(t + 0.9) * 2.2, my + math.sin(t + 0.9) * 2.2, 0.9, "#")
        c.line(mx, my, mx + math.cos(t - 0.9) * 2.2, my + math.sin(t - 0.9) * 2.2, 0.9, "#")
    c.disc(8, 8, 1.8, "@")
    return render(c, (170, 220, 255), (250, 250, 255))


def hellfire_gel():
    c = C()
    c.ell(8, 10.5, 6.2, 4.2, "#")
    c.poly([(4, 8), (5, 3), (6.5, 6), (8, 1), (9.5, 6), (11, 3), (12, 8)], "@")
    c.pts([(6, 10), (9, 11)], "e")
    return render(c, (180, 30, 20), (255, 140, 40))


def brimstone():
    c = C()
    c.poly([(2, 10), (4, 4), (9, 2), (14, 6), (13, 12), (7, 14.5)], "#")
    c.pts([(5, 7), (9, 5), (11, 9), (7, 11), (6, 9)], "e")
    return render(c, (210, 190, 60), (255, 240, 140))


def ember_seed():
    c = C()
    c.ell(8, 9.5, 4.4, 5.4, "#")
    c.ell(8, 9.5, 2, 3, "d")
    c.put(8, 9, "e")
    c.line(8, 4, 10, 1, 1.2, "@")
    return render(c, (90, 40, 30), (255, 120, 40))


def maws_fang():
    c = C()
    c.poly([(3, 1.5), (13, 1.5), (11, 6), (8, 15), (5, 6)], "#")
    c.rect(3, 1, 12, 2, "@")
    c.line(8, 4, 8, 12, 0.9, "4")
    return render(c, (240, 220, 190), (200, 50, 30))


def night_steel():
    c = C()
    c.poly([(3, 6), (6, 3.5), (15, 3.5), (13, 6), (13, 12), (3, 12)], "#")
    c.poly([(3, 6), (6, 3.5), (15, 3.5), (13, 6)], "4")
    c.pts([(5, 8), (6, 8), (10, 10)], "c")
    return render(c, (60, 56, 80), (160, 120, 240))


def shadow_cloth():
    c = C()
    c.poly([(2, 2), (14, 2), (14, 11), (12, 14), (10, 11), (8, 14.5), (6, 11), (4, 14), (2, 11)], "#")
    c.line(2, 5, 14, 5, 0.9, "2")
    c.pts([(5, 8), (11, 9)], "c")
    return render(c, (44, 36, 60), (130, 90, 200))


def doom_sigil():
    c = C()
    c.disc(8, 8, 6.6, "#")
    c.ring(8, 8, 5, 5, 0.9, "@")
    c.poly([(8, 4), (11, 11), (4.5, 6.6), (11.5, 6.6), (5, 11)], "@")
    return render(c, (40, 30, 40), (230, 60, 60))


def night_scepter():
    c = C()
    c.line(3, 14, 11, 6, 1.6, "$")
    c.disc(12, 4.4, 3.2, "#")
    c.disc(12, 4.4, 1.6, "@")
    c.pts([(9, 1), (15, 1), (15, 7)], "#")
    return render(c, (70, 50, 110), (210, 160, 255), (220, 180, 70))


# ------------------------------------------------------------------ myth

def dragon_heart():
    c = C()
    c.disc(5.3, 6.6, 3.6, "#")
    c.disc(10.7, 6.6, 3.6, "#")
    c.poly([(1.7, 7.6), (14.3, 7.6), (8, 15)], "#")
    c.poly([(6, 6), (10, 6), (8, 12)], "@")
    for x, y in ((1, 2), (14, 2), (8, 1)):
        c.put(x, y, "e")
    return render(c, (170, 20, 40), (255, 170, 60))


def phoenix_plume():
    c = C()
    c.curve((3, 15), (3, 5), (13, 1), 2.6, 0.8, "#", 60)
    c.curve((4, 13), (5, 6), (12, 2.5), 1.2, 0.5, "@", 40)
    c.line(2, 15, 4, 12, 1.0, "$")
    c.pts([(14, 1), (12, 6), (9, 9)], "w")
    return render(c, (240, 90, 30), (255, 210, 80), (200, 180, 160))


def fallen_star():
    c = C()
    c.poly([(8, 0.5), (10, 6), (15.5, 6), (11, 9.6), (13, 15.5), (8, 12), (3, 15.5), (5, 9.6), (0.5, 6), (6, 6)], "#")
    c.disc(8, 8.4, 2.2, "w")
    return render(c, (250, 230, 120))


def crown_of_ages():
    c = C()
    c.poly([(1.5, 13.5), (1.5, 4), (4, 7.5), (6, 2), (8, 6.5), (10, 2), (12, 7.5), (14.5, 4), (14.5, 13.5)], "#")
    c.rect(2, 10, 13, 11, "2")
    for x, ch in ((4, "c"), (8, "x"), (12, "c")):
        c.put(x, 12, ch)
        c.put(x, 11, ch)
    c.pts([(6, 1), (10, 1), (1, 3), (14, 3)], "w")
    return render(c, (230, 230, 240), (80, 200, 255), (255, 70, 90))


def eternal_soul():
    c = C()
    c.disc(8, 10, 4.6, "#")
    c.poly([(4, 9), (6, 2), (8, 6), (10, 0.5), (12, 9)], "#")
    c.disc(8, 10, 2.2, "@")
    c.pts([(7, 9)], "w")
    return render(c, (110, 220, 230), (240, 255, 255))


def godblade_shard():
    c = C()
    c.poly([(2, 14), (10, 3), (13, 2), (12, 5), (4, 15.5)], "#")
    c.poly([(10, 3), (13, 2), (12, 5)], "w")
    c.line(3, 14, 1, 15.5, 1.2, "@")
    c.pts([(6, 10), (8, 8)], "e")
    return render(c, (210, 220, 240), (255, 200, 80))


DRAWN = {k: v for k, v in globals().items() if callable(v) and not k.startswith("_") and k not in ("render", "C")}
DRAWN.pop("math", None)


# ------------------------------------------------------------ stat potions

def _stat_bottle(shape, main, mark):
    c = C()
    c.rect(7, 0, 8, 1, "$")
    c.rect(7, 2, 8, 3, "@")
    shape(c)
    mark(c)
    c.pts([(5, 7), (5, 8)], "w")
    return render(c, main, (188, 206, 228), (150, 100, 60))


def potion_might():
    return _stat_bottle(lambda c: c.poly([(4, 4), (11.9, 4), (13, 14.5), (3, 14.5)], "#"),
                        (220, 90, 40), lambda c: (c.line(6, 12.5, 10.5, 7, 1.2, "e"), c.line(6.5, 9, 8.5, 11, 1.0, "e")))


def potion_fortune():
    def mark(c):
        for x, y in ((6.6, 8.6), (9.4, 8.6), (8, 7.2), (8, 10)):
            c.disc(x, y, 1.3, "y")
        c.line(8, 10, 9, 12.5, 0.9, "y")
    return _stat_bottle(lambda c: c.disc(8, 9.6, 5.4, "#"), (70, 160, 80), mark)


def potion_vigor():
    def shape(c):
        c.disc(5.6, 8, 3.4, "#")
        c.disc(10.4, 8, 3.4, "#")
        c.poly([(2.4, 9), (13.6, 9), (8, 15)], "#")
        c.rect(6, 4, 9, 6, "#")
    return _stat_bottle(shape, (226, 80, 130), lambda c: c.pts([(8, 9), (7, 10), (9, 10), (8, 11)], "e"))


def potion_swift():
    def mark(c):
        c.poly([(4.6, 11), (11, 7), (9.6, 9.4), (12, 9), (6.4, 12)], "e")
    return _stat_bottle(lambda c: c.poly([(6, 4), (9.9, 4), (13, 9), (8, 15), (3, 9)], "#"), (60, 190, 220), mark)


def potion_insight():
    def mark(c):
        c.ell(8, 9.6, 3, 1.8, "e")
        c.disc(8, 9.6, 1.0, "k")
    return _stat_bottle(lambda c: c.ell(8, 9.6, 5.2, 5.4, "#"), (90, 110, 220), mark)


def potion_precision():
    def mark(c):
        c.ring(8, 10, 3.2, 3.2, 1.0, "e")
        c.pts([(8, 10), (8, 6), (8, 14), (4, 10), (12, 10)], "e")
    return _stat_bottle(lambda c: c.poly([(5, 4), (10.9, 4), (12.5, 8), (12.5, 14.5), (3.5, 14.5), (3.5, 8)], "#"), (200, 170, 60), mark)


for _n in ("potion_might", "potion_insight", "potion_precision", "potion_fortune", "potion_vigor", "potion_swift"):
    DRAWN[_n] = globals()[_n]


# ---------------------------------------------------------------- elixirs

def _elixir(main, mark):
    c = C()
    c.rect(7, 0, 8, 1, "$")
    c.line(7.5, 2, 7.5, 5, 2.2, "@")
    c.disc(8, 10.4, 5.2, "#")
    c.ell(8, 8.2, 4.2, 1.2, "@")
    mark(c)
    c.pts([(5, 9), (5, 10)], "w")
    c.pts([(13, 3), (2, 5), (14, 14)], "e")
    return render(c, main, (200, 226, 240), (220, 190, 90))


def elixir_str():
    return _elixir((230, 120, 40), lambda c: c.poly([(6.5, 12.5), (9.5, 9), (10.5, 10)], "e"))


def elixir_mind():
    return _elixir((100, 110, 230), lambda c: (c.ell(8, 11, 2.6, 1.5, "e"), c.put(8, 11, "k")))


def elixir_focus():
    return _elixir((210, 170, 50), lambda c: (c.ring(8, 11, 2.6, 2.6, 0.9, "e"), c.put(8, 11, "e")))


def elixir_luck():
    return _elixir((80, 200, 110), lambda c: c.poly([(8, 9), (9, 11), (11, 11), (9.4, 12.2), (10, 14), (8, 13), (6, 14), (6.6, 12.2), (5, 11), (7, 11)], "y"))


def elixir_life():
    return _elixir((230, 60, 100), lambda c: (c.disc(7, 10.6, 1.3, "e"), c.disc(9.4, 10.6, 1.3, "e"), c.poly([(5.7, 11), (10.7, 11), (8.2, 13.6)], "e")))


def elixir_wind():
    return _elixir((90, 210, 230), lambda c: (c.line(5, 10, 10.5, 10, 0.9, "e"), c.line(6, 12, 11.5, 12, 0.9, "e")))


for _n in ("elixir_str", "elixir_mind", "elixir_focus", "elixir_luck", "elixir_life", "elixir_wind"):
    DRAWN[_n] = globals()[_n]


# ------------------------------------------------------------- skill icons

def _skill_bg(c, col):
    c.disc(8, 8, 7.4, "$")


def skill_fireball():
    c = C()
    c.curve((2, 14), (5, 10), (8, 8), 1.0, 3.0, "@")
    c.disc(10, 6, 4.4, "#")
    c.disc(9, 5, 2.2, "d")
    c.put(8, 4, "w")
    return render(c, (230, 90, 30), (255, 170, 60))


def skill_flame_pillar():
    c = C()
    c.ell(8, 13.5, 6.5, 1.8, "@")
    for x, h in ((4, 6), (8, 1), (12, 5)):
        c.poly([(x - 2.4, 13.5), (x + 2.4, 13.5), (x, h)], "#")
        c.poly([(x - 1.0, 13.5), (x + 1.0, 13.5), (x, h + 4)], "d")
    return render(c, (230, 80, 30), (255, 200, 80))


def skill_frost_nova():
    c = C()
    c.ring(8, 8, 7, 7, 1.5, "@")
    for a in range(8):
        t = a * math.pi / 4
        c.poly([(8 + math.cos(t) * 7.5, 8 + math.sin(t) * 7.5), (8 + math.cos(t + 0.3) * 4, 8 + math.sin(t + 0.3) * 4), (8 + math.cos(t - 0.3) * 4, 8 + math.sin(t - 0.3) * 4)], "#")
    c.disc(8, 8, 1.6, "w")
    return render(c, (150, 210, 250), (90, 150, 230))


def skill_healing_rain():
    c = C()
    for x, y, r in ((5, 5, 3.2), (9, 4, 3.6), (12, 6, 2.8)):
        c.disc(x, y, r, "$")
    for x, y in ((4, 10), (8, 12), (12, 10), (6, 14), (10, 15)):
        c.line(x, y, x, y + 1.6, 1.0, "@")
    return render(c, (0, 0, 0), (110, 200, 255), (200, 214, 230))


def skill_stone_spikes():
    c = C()
    for x, h in ((3, 8), (8, 2), (13, 6)):
        c.poly([(x - 3, 14.5), (x + 3, 14.5), (x, h)], "#")
    c.rect(0, 14, 15, 15, "@")
    return render(c, (160, 130, 96), (110, 86, 64))


def skill_earth_shield():
    c = C()
    c.poly([(2, 3), (14, 3), (13, 10), (8, 15), (3, 10)], "#")
    c.poly([(5, 5), (11, 5), (10.4, 9.6), (8, 12), (5.6, 9.6)], "@")
    c.pts([(4, 4), (5, 4)], "w")
    return render(c, (150, 120, 80), (110, 160, 90))


def skill_gale_blade():
    c = C()
    c.curve((3, 14), (13, 13), (13, 2), 2.4, 0.5, "#", 50)
    c.curve((2, 9), (8, 8), (9, 3), 1.2, 0.4, "@", 30)
    return render(c, (150, 240, 180), (230, 255, 240))


def skill_wind_dash():
    c = C()
    c.poly([(9, 2), (13, 2), (13, 10), (15, 12), (15, 14), (8, 14)], "#")
    for y in (5, 9, 13):
        c.line(1, y, 6, y, 1.0, "@")
    return render(c, (110, 200, 150), (220, 255, 230))


def skill_holy_light():
    c = C()
    c.rect(6, 0, 9, 13, "@")
    c.ell(8, 13, 6.5, 2.2, "#")
    for x in (2, 14):
        c.line(x, 3, x, 7, 1.0, "@")
    c.pts([(7, 2), (7, 5), (7, 8)], "w")
    return render(c, (250, 220, 110), (255, 245, 190))


def skill_soul_drain():
    c = C()
    c.disc(5, 6, 3.6, "#")
    c.pts([(4, 6), (6, 6)], "k")
    c.curve((8, 8), (12, 4), (14, 12), 1.4, 0.8, "@", 30)
    c.disc(13.5, 12.5, 1.8, "@")
    return render(c, (200, 190, 230), (170, 90, 240))


for _n in ("skill_fireball", "skill_flame_pillar", "skill_frost_nova", "skill_healing_rain", "skill_stone_spikes",
           "skill_earth_shield", "skill_gale_blade", "skill_wind_dash", "skill_holy_light", "skill_soul_drain"):
    DRAWN[_n] = globals()[_n]
