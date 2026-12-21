"""Town art. Buildings start from the CraftPix house ('main characters home',
exterior.png): the roof is recoloured per building and each gets its own
sign, so the guild, the grocer, the tavern and your house read apart at a
glance. Market stall, notice board and street lamp are drawn in the same
palette. Outdoor props are cut from the same sheet.
Writes assets/town/*.png and assets/data/town.json."""
import colorsys
import json
import os

from PIL import Image, ImageDraw

PACK = "main-characters-home-free-top-down-pixel-art-asset"
HOUSE = (14, 0, 147, 126)
PROPS = {
    "well": (1, 498, 36, 539), "well_grass": (48, 498, 86, 536), "scarecrow": (4, 547, 56, 603),
    "tree_big": (155, 467, 227, 544), "tree_round": (179, 558, 236, 623), "tree_tall": (65, 320, 127, 398),
    "tree_apple": (1, 324, 62, 397), "tree_small": (135, 336, 186, 400), "tree_young": (164, 192, 217, 256),
    "bush": (2, 178, 47, 223), "bush2": (3, 227, 46, 271), "bush_flower": (209, 134, 239, 174), "bush_pine": (124, 545, 165, 587),
    "bush_round": (198, 358, 234, 395), "crates": (119, 464, 144, 501), "log": (91, 464, 107, 488), "crate": (216, 436, 229, 453),
    "rock_big": (0, 656, 54, 719), "rock_big2": (69, 656, 122, 716), "rock": (132, 672, 170, 717), "stones": (178, 729, 207, 759),
    "stump": (165, 635, 202, 663), "mushrooms": (179, 672, 219, 719), "fence": (208, 0, 240, 64),
    "flowers": (35, 770, 60, 794), "flowers2": (67, 770, 92, 795), "flower": (149, 774, 158, 792), "grass": (128, 775, 144, 798),
    
}
K = (24, 16, 26)


def _hue(im, test, hue, sat=1.0, val=1.0, skip=(0, 0, 0, 0)):
    """Recolours pixels that pass test(r, g, b) to the given hue (not inside skip)."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if skip[0] <= x < skip[2] and skip[1] <= y < skip[3]:
                continue
            if a == 0 or not test(r, g, b):
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            r2, g2, b2 = colorsys.hsv_to_rgb(hue, min(1.0, s * sat), min(1.0, v * val))
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return im


def _is_roof(r, g, b):
    return r > 60 and r > g * 1.45 and r > b * 1.3


def _sign(kind):
    """Hanging sign board, 20x18."""
    im = Image.new("RGBA", (20, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((2, 0, 17, 0), fill=(60, 44, 36))
    d.line((5, 0, 5, 3), fill=(90, 90, 100))
    d.line((14, 0, 14, 3), fill=(90, 90, 100))
    d.rectangle((1, 3, 18, 17), fill=(132, 90, 54), outline=K)
    d.line((2, 4, 17, 4), fill=(168, 118, 72))
    if kind == "guild":          # crossed swords on a shield
        d.polygon([(6, 6), (13, 6), (13, 11), (9, 15), (6, 11)], fill=(60, 90, 170), outline=K)
        d.line((7, 7, 12, 13), fill=(230, 230, 240))
        d.line((12, 7, 7, 13), fill=(230, 230, 240))
    elif kind == "shop":         # red potion
        d.rectangle((9, 6, 10, 8), fill=(200, 200, 210))
        d.ellipse((6, 8, 13, 15), fill=(210, 50, 60), outline=K)
        d.point((8, 10), fill=(255, 220, 220))
    elif kind == "tavern":       # mug of ale
        d.rectangle((6, 7, 12, 15), fill=(210, 160, 60), outline=K)
        d.rectangle((6, 6, 12, 8), fill=(250, 245, 230))
        d.arc((11, 9, 15, 13), 270, 90, fill=K)
    elif kind == "home":         # a little house
        d.polygon([(5, 10), (10, 6), (15, 10)], fill=(190, 60, 50), outline=K)
        d.rectangle((6, 10, 14, 15), fill=(220, 200, 170), outline=K)
        d.rectangle((9, 12, 11, 15), fill=(110, 70, 40))
    return im


def _banner(col):
    im = Image.new("RGBA", (8, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((0, 0, 7, 0), fill=(70, 50, 36))
    d.polygon([(0, 1), (7, 1), (7, 20), (3, 16), (0, 20)], fill=col, outline=K)
    d.line((1, 3, 6, 3), fill=(240, 200, 90))
    d.point((3, 8), fill=(240, 200, 90))
    d.point((4, 8), fill=(240, 200, 90))
    return im


def building(sheet, kind):
    im = sheet.crop(HOUSE).copy()
    hues = {"home": None, "guild": 0.61, "shop": 0.30, "tavern": 0.08}
    if hues[kind] is not None:
        _hue(im, _is_roof, hues[kind], 0.9, 0.95 if kind != "tavern" else 0.85, skip=(78, 86, 116, 126))
    door_x = 96         # the arched door, in the house image
    im.alpha_composite(_sign(kind), (door_x - 34, 78))
    if kind == "guild":
        im.alpha_composite(_banner((50, 80, 160)), (24, 76))
        im.alpha_composite(_banner((50, 80, 160)), (118, 76))
    if kind == "tavern":
        im.alpha_composite(_banner((150, 60, 40)), (118, 76))
    return im


def stall():
    """Trader's market stall with a striped canopy. 52x46."""
    im = Image.new("RGBA", (52, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((4, 8, 4, 44), fill=(90, 60, 36), width=2)
    d.line((47, 8, 47, 44), fill=(90, 60, 36), width=2)
    for i in range(8):
        col = (150, 60, 130) if i % 2 == 0 else (236, 220, 190)
        d.polygon([(i * 6 + 2, 4), (i * 6 + 8, 4), (i * 6 + 8, 14), (i * 6 + 2, 14)], fill=col)
    d.polygon([(0, 4), (51, 4), (49, 0), (2, 0)], fill=(120, 40, 100), outline=K)
    d.rectangle((0, 4, 51, 14), outline=K)
    for i in range(9):
        d.ellipse((i * 6 - 1, 12, i * 6 + 5, 17), fill=(150, 60, 130) if i % 2 == 0 else (236, 220, 190))
    d.rectangle((2, 28, 49, 44), fill=(132, 90, 54), outline=K)
    d.line((3, 29, 48, 29), fill=(168, 118, 72))
    d.line((3, 36, 48, 36), fill=(100, 66, 40))
    # goods on the counter
    d.ellipse((8, 22, 15, 28), fill=(210, 60, 60), outline=K)
    d.rectangle((19, 21, 26, 28), fill=(220, 190, 90), outline=K)
    d.ellipse((30, 22, 36, 28), fill=(120, 200, 230), outline=K)
    d.polygon([(39, 28), (42, 20), (45, 28)], fill=(170, 110, 230), outline=K)
    return im


def board():
    """Guild notice board. 30x34."""
    im = Image.new("RGBA", (30, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((5, 10, 5, 33), fill=(90, 60, 36), width=2)
    d.line((24, 10, 24, 33), fill=(90, 60, 36), width=2)
    d.rectangle((1, 2, 28, 24), fill=(132, 90, 54), outline=K)
    d.polygon([(0, 3), (15, 0), (29, 3)], fill=(90, 56, 40), outline=K)
    for (x, y, c) in ((4, 6, (240, 232, 210)), (13, 5, (250, 240, 200)), (21, 7, (236, 226, 214)), (6, 15, (250, 244, 224)), (16, 14, (240, 228, 196))):
        d.rectangle((x, y, x + 6, y + 7), fill=c, outline=(150, 130, 110))
        d.line((x + 1, y + 2, x + 5, y + 2), fill=(120, 110, 110))
        d.line((x + 1, y + 4, x + 4, y + 4), fill=(120, 110, 110))
        d.point((x + 3, y), fill=(200, 50, 50))
    return im


def lamp():
    """Street lamp. 10x36."""
    im = Image.new("RGBA", (10, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((4, 10, 5, 34), fill=(50, 50, 60))
    d.rectangle((2, 33, 7, 35), fill=(60, 60, 70), outline=K)
    d.rectangle((1, 3, 8, 11), fill=(255, 210, 120), outline=K)
    d.line((2, 4, 7, 4), fill=(255, 240, 190))
    d.polygon([(0, 3), (5, 0), (9, 3)], fill=(50, 50, 60))
    return im


def build(raw, assets):
    out = os.path.join(assets, "town")
    os.makedirs(out, exist_ok=True)
    sheet = Image.open(os.path.join(raw, PACK, "PNG", "exterior.png")).convert("RGBA")
    meta = {}
    for kind in ("home", "guild", "shop", "tavern"):
        im = building(sheet, kind)
        im.save(os.path.join(out, "house_" + kind + ".png"))
        meta["house_" + kind] = list(im.size)
    for name, fn in (("stall", stall), ("board", board), ("lamp", lamp)):
        im = fn()
        im.save(os.path.join(out, name + ".png"))
        meta[name] = list(im.size)
    for k, b in PROPS.items():
        im = sheet.crop(b)
        im.save(os.path.join(out, k + ".png"))
        meta[k] = list(im.size)
    # chimney smoke from the same pack
    Image.open(os.path.join(raw, PACK, "PNG", "Smoke_animation.png")).convert("RGBA").save(os.path.join(out, "smoke.png"))
    with open(os.path.join(assets, "data", "town.json"), "w") as fh:
        json.dump(meta, fh, indent=1)


if __name__ == "__main__":
    import sys
    build(sys.argv[1], sys.argv[2])
