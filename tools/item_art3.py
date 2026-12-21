"""Phase 4 icons: the thirteen sword tiers forged at the home anvil, and the ten
dishes cooked in the home kitchen. Same canvas and shading as item_art.py."""
from item_art import C, render


# ------------------------------------------------------------------ swords
# All swords point to the top right. '#' blade, '@' guard, '$' grip.

def _sword(blade, guard, grip, width=1.6, tip=(13.6, 2.4), guard_w=6.0, fuller=True,
           extra=None, glints=((11, 4),)):
    c = C()
    bx, by = 5.2, 10.8
    c.line(bx, by, tip[0], tip[1], width, "#")
    if fuller:
        c.line(bx + 1.2, by - 1.2, tip[0] - 1.6, tip[1] + 1.6, 0.5, "d" if False else "4")
    # guard: across the blade
    g = guard_w / 2.0
    c.line(bx - g * 0.7, by - g * 0.7, bx + g * 0.7, by + g * 0.7, 1.7, "@")
    c.line(2.4, 13.6, bx - 0.4, by + 0.4, 1.5, "$")
    c.disc(1.9, 14.1, 1.2, "@")
    if extra:
        extra(c)
    for x, y in glints:
        c.put(x, y, "w")
    return render(c, blade, guard, grip)


def sword_wood():
    return _sword((150, 104, 62), (112, 76, 44), (90, 60, 40), width=2.0, fuller=False, glints=())


def sword_iron():
    return _sword((176, 182, 196), (120, 96, 70), (96, 66, 44))


def sword_quartz():
    def ex(c):
        c.pts([(8, 7), (10, 5), (12, 3)], "w")
    return _sword((236, 160, 196), (200, 200, 214), (110, 70, 90), width=1.9, extra=ex, glints=())


def sword_rime():
    def ex(c):
        c.pts([(7, 7), (9, 5), (11, 5), (12, 2)], "c")
    return _sword((150, 214, 246), (200, 236, 255), (60, 90, 130), width=2.0, extra=ex)


def sword_ember():
    def ex(c):
        c.pts([(8, 9), (10, 7), (12, 5)], "e")
        c.pts([(7, 6), (9, 4)], "d")
    return _sword((210, 90, 40), (60, 50, 50), (70, 40, 30), width=2.2, extra=ex, glints=((13, 2),))


def sword_amethyst():
    def ex(c):
        c.disc(5.2, 10.8, 1.3, "d")
    return _sword((170, 110, 230), (220, 190, 120), (70, 50, 90), width=1.8, extra=ex)


def sword_mithril():
    return _sword((206, 232, 236), (130, 190, 200), (60, 90, 100), width=1.7, guard_w=7.0, glints=((10, 5), (12, 3)))


def sword_adamant():
    return _sword((110, 140, 128), (200, 170, 90), (60, 60, 60), width=2.5, guard_w=7.5, glints=((11, 4),))


def sword_moon():
    def ex(c):
        c.ring(12.2, 3.8, 2.6, 2.6, 1.0, "@")
    return _sword((210, 214, 250), (240, 236, 200), (70, 70, 120), width=1.6, extra=ex)


def sword_blood():
    def ex(c):
        c.pts([(7, 9), (9, 8), (10, 6), (12, 5), (9, 6)], "e")
    return _sword((150, 30, 50), (40, 30, 40), (90, 30, 40), width=2.3, extra=ex, glints=((12, 3),))


def sword_storm():
    def ex(c):
        c.pts([(6, 6), (7, 5), (7, 4), (8, 3)], "y")
        c.pts([(12, 9), (13, 8), (13, 7), (14, 6)], "y")
    return _sword((150, 170, 236), (250, 220, 90), (60, 60, 100), width=2.0, extra=ex)


def sword_inferno():
    def ex(c):
        c.line(6, 7.5, 10.5, 3, 1.0, "e")
        c.pts([(14, 1), (15, 2), (12, 1)], "e")
    return _sword((240, 120, 30), (90, 40, 30), (60, 30, 30), width=2.6, extra=ex, glints=((13, 3),))


def sword_night():
    def ex(c):
        c.pts([(8, 7), (11, 4)], "d")
        c.disc(5.2, 10.8, 1.2, "d")
    return _sword((60, 50, 90), (170, 110, 255), (30, 26, 40), width=2.4, guard_w=8.0, extra=ex, glints=((13, 2), (10, 5)))


# ------------------------------------------------------------------ dishes
# Bowls: '@' bowl, '#' food. Plates: '$' plate.

def _bowl(c):
    c.ell(8, 10.2, 6.8, 3.6, "@")
    c.rect(1, 6, 15, 9, ".")
    c.ell(8, 9.4, 6.8, 2.2, "@")


def dish_mushroom_soup():
    c = C()
    _bowl(c)
    c.ell(8, 9.3, 5.6, 1.5, "#")
    c.pts([(5, 9), (9, 9), (11, 10)], "3")
    c.pts([(6, 5), (7, 4), (10, 4), (9, 3)], "x")
    return render(c, (200, 160, 110), (120, 90, 140), (220, 220, 230))


def dish_banana_bread():
    c = C()
    c.ell(8, 12, 7, 2.6, "$")
    c.rect(3, 6, 13, 11, "#")
    c.ell(8, 6.4, 5, 2.4, "#")
    c.pts([(5, 6), (8, 5), (11, 6)], "4")
    c.pts([(6, 9), (10, 8)], "2")
    return render(c, (186, 120, 60), (0, 0, 0), (200, 200, 210))


def dish_veggie_stew():
    c = C()
    _bowl(c)
    c.ell(8, 9.3, 5.6, 1.6, "#")
    c.pts([(5, 9), (7, 8), (10, 9)], "a")
    c.pts([(6, 9), (11, 9)], "e")
    return render(c, (110, 160, 70), (150, 100, 70), (0, 0, 0))


def dish_grilled_fish():
    c = C()
    c.ell(8, 11.6, 7.4, 3, "$")
    c.ell(7.6, 9.4, 5, 2.2, "#")
    c.poly([(12, 9.4), (15, 7.4), (15, 11.4)], "#")
    c.pts([(5, 9), (7, 10), (9, 9)], "2")
    c.pts([(3, 9)], "k")
    c.disc(3.2, 12.2, 1.4, "@")
    return render(c, (210, 150, 80), (240, 220, 80), (210, 214, 226))


def dish_chili_skewer():
    c = C()
    c.line(1.5, 14.5, 14.5, 1.5, 0.9, "$")
    for i, (x, y) in enumerate(((5, 11), (8, 8), (11, 5))):
        c.disc(x, y, 2.1, "#" if i % 2 == 0 else "@")
    return render(c, (200, 120, 70), (220, 50, 40), (170, 130, 80))


def dish_frost_sashimi():
    c = C()
    c.rect(1, 9, 14, 13, "$")
    for x in (3, 7, 11):
        c.ell(x + 1, 9.2, 1.9, 1.5, "#")
        c.put(x, 9, "w")
    c.pts([(2, 12), (13, 12)], "y")
    return render(c, (240, 160, 160), (0, 0, 0), (120, 180, 220))


def dish_pumpkin_roast():
    c = C()
    c.ell(8, 12.4, 7.4, 2.6, "$")
    c.ell(8, 8.6, 5.6, 4.4, "#")
    c.pts([(6, 6), (6, 7), (6, 8), (6, 9), (10, 6), (10, 7), (10, 8), (10, 9)], "2")
    c.rect(7, 3, 8, 4, "@")
    return render(c, (236, 150, 40), (90, 130, 50), (200, 200, 210))


def dish_ember_curry():
    c = C()
    _bowl(c)
    c.ell(8, 9.3, 5.6, 1.6, "#")
    c.disc(9.5, 8.4, 1.6, "e")
    c.pts([(5, 9), (7, 10)], "4")
    c.pts([(7, 5), (8, 4), (10, 5), (9, 3)], "e")
    return render(c, (226, 160, 40), (110, 70, 50), (0, 0, 0))


def dish_void_broth():
    c = C()
    _bowl(c)
    c.ell(8, 9.3, 5.6, 1.6, "#")
    c.pts([(5, 9), (9, 8), (11, 9), (7, 10)], "w")
    c.pts([(6, 5), (8, 3), (10, 5)], "d")
    return render(c, (60, 40, 90), (150, 110, 200), (0, 0, 0))


def dish_golden_feast():
    c = C()
    c.ell(8, 12.4, 7.6, 2.6, "$")
    c.ell(6, 9, 4, 2.6, "#")
    c.disc(11.4, 8.4, 2.6, "@")
    c.pts([(4, 8), (6, 8)], "5")
    c.pts([(11, 7)], "w")
    c.pts([(2, 5), (14, 4), (8, 3)], "w")
    return render(c, (240, 196, 70), (210, 70, 70), (230, 200, 120))


DRAWN = {k: v for k, v in globals().items()
         if callable(v) and (k.startswith("sword_") or k.startswith("dish_"))}
