"""Forage and food, drawn full size (the farm pack's are only 6-8 px and hard
to read): the nine old foods redrawn, twelve new forage drops, and six new
dishes. Same canvas and auto-shading as item_art.py."""
from item_art import C, render


# ---------------------------------------------------------------- old foods, redrawn

def mushroom():                 # pale mushroom
    c = C()
    c.rect(6, 8, 9, 14, "@")
    c.ell(7.5, 6.5, 6, 3.6, "#")
    c.rect(1, 6, 14, 7, "#")
    c.pts([(5, 4), (9, 5), (11, 7)], "w")
    return render(c, (226, 222, 210), (236, 226, 204))


def mushroom_brown():
    c = C()
    c.rect(6, 9, 9, 14, "@")
    c.ell(7.5, 7, 6.5, 4, "#")
    c.rect(1, 7, 14, 8, "#")
    c.pts([(5, 5), (6, 4)], "3")
    return render(c, (150, 96, 60), (236, 222, 196))


def tomato():
    c = C()
    c.disc(7.5, 9, 5.6, "#")
    c.pts([(5, 3), (7, 4), (8, 3), (10, 4), (7, 2)], "@")
    c.pts([(5, 7), (5, 8)], "w")
    return render(c, (196, 52, 48), (80, 140, 60))


def chili():
    c = C()
    c.curve((3, 4), (6, 13), (13, 13), 2.4, 0.8, "#")
    c.pts([(2, 2), (3, 3), (4, 2), (3, 1)], "@")
    c.pts([(5, 7), (6, 9)], "w")
    return render(c, (210, 50, 40), (80, 140, 60))


def grape():
    c = C()
    for (x, y) in ((5, 5), (9, 5), (3, 8), (7, 8), (11, 8), (5, 11), (9, 11), (7, 14)):
        c.disc(x, y, 2.2, "#")
    c.line(7, 1, 7, 4, 0.8, "@")
    c.pts([(9, 2), (10, 1)], "a")
    c.pts([(4, 4), (8, 7)], "w")
    return render(c, (110, 60, 150), (90, 150, 60))


def banana():
    c = C()
    c.curve((3, 3), (3, 12), (13, 12), 2.2, 1.6, "#")
    c.curve((5, 3), (6, 10), (13, 10), 1.6, 1.2, "#")
    c.pts([(2, 2), (3, 2)], "k")
    c.pts([(13, 11), (14, 11)], "k")
    return render(c, (246, 206, 70))


def pumpkin():
    c = C()
    c.ell(7.5, 9.5, 6.8, 5.2, "#")
    for x in (5, 10):
        c.line(x, 5, x, 14, 0.5, "2")
    c.rect(7, 2, 8, 5, "@")
    c.pts([(9, 3), (10, 2)], "a")
    return render(c, (236, 150, 40), (90, 120, 50))


def broccoli():
    c = C()
    c.rect(6, 9, 9, 14, "@")
    for (x, y, r) in ((5, 6, 3), (10, 6, 3), (7.5, 4, 3), (7.5, 8, 2.6)):
        c.disc(x, y, r, "#")
    c.pts([(6, 3), (9, 4), (4, 5)], "4")
    return render(c, (80, 150, 70), (170, 200, 120))


def lemon():
    c = C()
    c.ell(7.5, 8, 6, 4.4, "#")
    c.pts([(1, 8), (14, 8)], "#")
    c.pts([(5, 6), (6, 5)], "w")
    c.pts([(9, 3), (10, 3), (11, 2)], "@")
    return render(c, (246, 220, 70), (90, 150, 60))


# ---------------------------------------------------------------- new forage

def morel():
    c = C()
    c.rect(6, 10, 9, 14, "@")
    c.ell(7.5, 6, 3.8, 5, "#")
    for (x, y) in ((6, 4), (8, 6), (6, 8), (9, 3), (8, 9)):
        c.put(x, y, "1")
    return render(c, (200, 160, 90), (236, 222, 196))


def chanterelle():
    c = C()
    c.poly([(2, 4), (13, 4), (9, 9), (9, 14), (6, 14), (6, 9)], "#")
    c.rect(2, 3, 13, 4, "#")
    c.pts([(4, 4), (11, 4)], "4")
    return render(c, (244, 170, 50))


def bluecap():
    c = C()
    c.rect(6, 9, 9, 14, "@")
    c.ell(7.5, 7, 6, 4, "#")
    c.pts([(4, 6), (8, 5), (11, 7)], "w")
    c.pts([(1, 3), (14, 2), (13, 12)], "c")
    return render(c, (70, 120, 220), (210, 220, 240))


def truffle():
    c = C()
    c.disc(7.5, 8.5, 5.6, "#")
    for (x, y) in ((5, 6), (9, 7), (7, 10), (10, 11), (4, 10)):
        c.put(x, y, "4")
    c.pts([(13, 3), (14, 4), (12, 4)], "w")
    return render(c, (60, 44, 40))


def acorn():
    c = C()
    c.ell(7.5, 10, 4.6, 4.4, "#")
    c.ell(7.5, 6, 5.4, 3, "@")
    c.rect(7, 1, 8, 3, "@")
    c.pts([(5, 9), (5, 10)], "w")
    return render(c, (176, 110, 60), (110, 80, 50))


def berries():
    c = C()
    for (x, y) in ((5, 9), (10, 8), (7, 12), (11, 12)):
        c.disc(x, y, 2.6, "#")
    c.poly([(3, 3), (9, 4), (12, 2), (8, 6)], "@")
    c.pts([(4, 8), (9, 7), (6, 11)], "w")
    return render(c, (200, 40, 60), (80, 140, 60))


def strawberry():
    c = C()
    c.poly([(2, 5), (13, 5), (12, 9), (7.5, 15), (3, 9)], "#")
    c.poly([(3, 4), (7, 2), (8, 4), (12, 3), (12, 5), (3, 5)], "@")
    for (x, y) in ((5, 7), (9, 7), (7, 9), (10, 10), (5, 10), (7, 12)):
        c.put(x, y, "y")
    return render(c, (220, 50, 60), (80, 150, 60), (250, 230, 150))


def honeycomb():
    c = C()
    for (x, y) in ((4, 5), (9, 5), (6.5, 9), (11.5, 9), (4, 13), (9, 13)):
        c.poly([(x - 2.5, y), (x - 1, y - 2.5), (x + 1.5, y - 2.5), (x + 3, y), (x + 1.5, y + 2.5), (x - 1, y + 2.5)], "#")
        c.put(int(x), int(y), "2")
    c.pts([(3, 4), (8, 4)], "w")
    return render(c, (240, 176, 50))


def corn():
    c = C()
    c.ell(8, 8, 3.4, 6.4, "#")
    for y in range(3, 14, 2):
        for x in (6, 8, 10):
            c.put(x, y, "4")
    c.poly([(4, 15), (3, 7), (6, 13)], "@")
    c.poly([(12, 15), (13, 6), (10, 13)], "@")
    return render(c, (246, 206, 70), (110, 160, 70))


def carrot():
    c = C()
    c.poly([(9, 3), (13, 6), (4, 15)], "#")
    for (x, y) in ((8, 8), (10, 6), (7, 11)):
        c.put(x, y, "2")
    c.pts([(10, 1), (11, 2), (12, 1), (13, 3), (11, 3), (14, 2)], "@")
    return render(c, (240, 130, 40), (90, 160, 70))


def potato():
    c = C()
    c.ell(7.5, 9, 6.2, 4.6, "#")
    for (x, y) in ((5, 8), (9, 10), (11, 7)):
        c.put(x, y, "2")
    c.pts([(4, 7), (5, 6)], "4")
    return render(c, (190, 140, 90))


def frostbloom():
    c = C()
    for (dx, dy) in ((0, -4), (4, 0), (0, 4), (-4, 0), (3, -3), (3, 3), (-3, 3), (-3, -3)):
        c.disc(7.5 + dx, 7.5 + dy, 1.8, "#")
    c.disc(7.5, 7.5, 2.2, "@")
    c.pts([(2, 2), (13, 13), (13, 2)], "w")
    return render(c, (200, 230, 255), (240, 220, 120))


# ---------------------------------------------------------------- new dishes

def dish_berry_tart():
    c = C()
    c.ell(8, 11, 7, 3.2, "$")
    c.ell(8, 9.5, 6, 2.4, "#")
    for (x, y) in ((5, 9), (8, 8), (11, 9), (7, 10), (10, 10)):
        c.disc(x, y, 1.2, "@")
    c.pts([(6, 8), (9, 7)], "w")
    return render(c, (230, 190, 120), (200, 40, 60), (210, 200, 210))


def dish_honey_toast():
    c = C()
    c.rect(3, 4, 12, 13, "#")
    c.ell(7.5, 4, 4.8, 2, "#")
    c.rect(5, 6, 10, 11, "@")
    c.pts([(6, 12), (6, 13), (9, 12)], "@")
    c.pts([(6, 7), (7, 7)], "w")
    return render(c, (210, 150, 80), (246, 190, 60))


def dish_shroom_skewer():
    c = C()
    c.line(1.5, 14.5, 14.5, 1.5, 0.9, "$")
    for i, (x, y) in enumerate(((5, 11), (8, 8), (11, 5))):
        c.ell(x, y, 2.6, 1.8, "#" if i % 2 == 0 else "@")
    return render(c, (150, 96, 60), (236, 220, 190), (170, 130, 80))


def dish_truffle_risotto():
    c = C()
    c.ell(8, 10.2, 6.8, 3.6, "@")
    c.rect(1, 6, 15, 9, ".")
    c.ell(8, 9.4, 6.8, 2.2, "@")
    c.ell(8, 9.3, 5.6, 1.6, "#")
    c.pts([(5, 9), (8, 8), (11, 9)], "k")
    c.pts([(6, 5), (8, 4), (10, 5)], "w")
    return render(c, (240, 230, 200), (110, 80, 130))


def dish_corn_chowder():
    c = C()
    c.ell(8, 10.2, 6.8, 3.6, "@")
    c.rect(1, 6, 15, 9, ".")
    c.ell(8, 9.4, 6.8, 2.2, "@")
    c.ell(8, 9.3, 5.6, 1.6, "#")
    c.pts([(5, 9), (7, 10), (10, 9), (11, 10)], "y")
    c.pts([(6, 5), (9, 4)], "w")
    return render(c, (246, 220, 150), (150, 100, 70), (246, 200, 60))


def dish_hearty_sandwich():
    c = C()
    c.ell(8, 5, 6.6, 2.6, "#")
    c.rect(2, 6, 14, 7, "@")
    c.rect(2, 8, 14, 9, "$")
    c.rect(2, 10, 14, 11, "2")
    c.ell(8, 12, 6.6, 2, "#")
    c.pts([(5, 4), (8, 3), (11, 4)], "w")
    return render(c, (210, 150, 80), (100, 170, 70), (200, 70, 60))


DRAWN = {k: v for k, v in globals().items() if callable(v) and not k.startswith("_") and k not in ("C", "render")}
