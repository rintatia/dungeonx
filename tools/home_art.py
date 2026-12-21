"""Home base art: furniture cut from the CraftPix 'main characters home' pack,
and the three crafting stations drawn by hand in the same palette (that pack has
no stove, cauldron or anvil). Writes assets/home/*.png and assets/data/home.json
(name -> frame count, frame width)."""
import json
import os

from PIL import Image, ImageDraw

PACK = "main-characters-home-free-top-down-pixel-art-asset"

# name: (x, y, w, h) in PNG/Interior.png
FURNITURE = {
    "bed": (51, 0, 23, 39), "wardrobe": (86, 2, 19, 27), "cabinet": (123, 7, 13, 19), "barrel": (157, 2, 16, 24),
    "drawer": (178, 7, 13, 17), "potion_table": (84, 36, 26, 30), "table": (116, 42, 26, 24),
    "cabinets": (53, 49, 26, 24), "barrel_cabinet": (144, 51, 32, 24), "shelf_empty": (115, 81, 42, 44),
    "bookshelf": (163, 81, 26, 44), "pantry": (6, 85, 51, 55), "shelf": (65, 85, 46, 52),
    "rack": (116, 136, 24, 32), "rack_swords": (146, 136, 34, 32), "dining": (21, 146, 39, 55),
    "chair_l": (9, 159, 11, 25), "chair_r": (61, 159, 11, 25), "armchair": (91, 149, 18, 36),
    "table_oval": (117, 176, 39, 35), "garlic": (173, 188, 14, 40), "herbs": (83, 202, 22, 31),
    "sacks": (112, 231, 16, 22), "rug_runner": (126, 256, 36, 32), "rug_round": (12, 280, 90, 79),
    "rug_square": (126, 297, 52, 62), "plant": (8, 375, 16, 17), "plant2": (39, 377, 16, 17),
    "vase": (66, 373, 10, 19), "jug": (82, 376, 14, 16),
}

K = (24, 16, 26)            # outline


def _px(d, pts, c):
    for p in pts:
        d.point(p, fill=c)


def _fire(d, cx, by, w, h, f):
    """A small flickering flame, frame f."""
    sway = (0, 1, -1)[f % 3]
    cols = [(150, 40, 30), (230, 90, 30), (255, 170, 60), (255, 236, 150)]
    for i, c in enumerate(cols):
        ww = w - i * (w // 4 + 1)
        hh = h - i * (h // 4) + (1 if f == 1 else 0)
        if ww <= 0 or hh <= 0:
            continue
        x0 = cx - ww // 2 + (sway if i > 0 else 0)
        d.polygon([(x0, by), (x0 + ww, by), (cx + sway * (i + 1) // 2, by - hh)], fill=c)


def stove(f):
    """Kitchen hearth: stone body, arched fire mouth, hood, a pot on top. 32x38."""
    im = Image.new("RGBA", (32, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # hood / chimney
    d.rectangle((9, 0, 22, 9), fill=(88, 92, 108), outline=K)
    d.line((10, 1, 21, 1), fill=(118, 124, 140))
    d.polygon([(4, 9), (27, 9), (29, 13), (2, 13)], fill=(70, 74, 90), outline=K)
    # body
    d.rectangle((2, 13, 29, 36), fill=(104, 108, 124), outline=K)
    for y in range(15, 36, 4):
        off = 0 if (y // 4) % 2 else 3
        for x in range(3 + off, 29, 7):
            d.line((x, y, x + 5, y), fill=(122, 128, 146))
            d.line((x, y + 3, x + 5, y + 3), fill=(80, 84, 98))
    # fire mouth
    d.rectangle((8, 24, 23, 35), fill=(30, 18, 22))
    d.ellipse((8, 19, 23, 30), fill=(30, 18, 22))
    d.arc((7, 18, 24, 31), 180, 360, fill=K)
    _fire(d, 16, 35, 12, 10, f)
    d.line((8, 35, 23, 35), fill=(60, 40, 40))
    # top slab and pot
    d.rectangle((1, 12, 30, 14), fill=(140, 120, 100), outline=K)
    d.ellipse((10, 6, 22, 13), fill=(60, 60, 70), outline=K)
    d.line((12, 8, 20, 8), fill=(200, 190, 170))
    steam = [(14, 3), (15, 1), (18, 4), (17, 2)] if f % 2 == 0 else [(15, 3), (14, 1), (17, 4), (18, 2)]
    _px(d, steam, (220, 220, 230, 160))
    return im


def cauldron(f):
    """Brewing cauldron on a fire. 26x28."""
    im = Image.new("RGBA", (26, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _fire(d, 13, 27, 14, 7, f)
    # legs
    d.line((6, 22, 4, 26), fill=K, width=2)
    d.line((20, 22, 22, 26), fill=K, width=2)
    # pot
    d.ellipse((2, 8, 24, 25), fill=(46, 44, 54), outline=K)
    d.arc((4, 10, 22, 23), 200, 260, fill=(96, 94, 110))
    d.ellipse((3, 6, 23, 13), fill=(56, 54, 66), outline=K)
    # brew
    d.ellipse((5, 7, 21, 12), fill=(80, 200, 110))
    d.ellipse((7, 8, 19, 11), fill=(130, 236, 140))
    bub = [[(9, 9), (15, 8)], [(12, 9), (17, 10)], [(8, 10), (14, 9)]][f % 3]
    _px(d, bub, (220, 255, 210))
    vap = [[(10, 4), (14, 2)], [(11, 3), (15, 1)], [(9, 2), (13, 4)]][f % 3]
    _px(d, vap, (150, 240, 160, 170))
    return im


def anvil(f=0):
    """Anvil on a tree stump, with a hammer resting on it. 28x22."""
    im = Image.new("RGBA", (28, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # stump
    d.rectangle((7, 12, 21, 21), fill=(112, 74, 44), outline=K)
    d.line((9, 13, 9, 20), fill=(136, 92, 56))
    d.line((15, 13, 15, 20), fill=(92, 60, 36))
    # anvil body
    d.polygon([(2, 3), (24, 3), (26, 5), (20, 7), (18, 10), (20, 12), (8, 12), (10, 10), (8, 7), (2, 6)], fill=(78, 80, 92), outline=K)
    d.line((3, 4, 23, 4), fill=(150, 154, 170))
    d.line((9, 8, 17, 8), fill=(60, 62, 72))
    # hammer
    d.line((14, 1, 22, 1), fill=(120, 84, 50), width=1)
    d.rectangle((20, 0, 23, 2), fill=(110, 112, 124), outline=K)
    return im


def furnace(f):
    """Smithing furnace: brick dome with a glowing mouth. 30x36."""
    im = Image.new("RGBA", (30, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((11, 0, 19, 8), fill=(120, 70, 56), outline=K)
    d.ellipse((1, 4, 29, 28), fill=(140, 76, 58), outline=K)
    d.rectangle((1, 16, 29, 35), fill=(140, 76, 58), outline=K)
    d.line((2, 16, 28, 16), fill=(140, 76, 58))
    for y in range(10, 35, 4):
        off = 0 if (y // 4) % 2 else 3
        for x in range(3 + off, 28, 7):
            d.line((x, y, x + 5, y), fill=(168, 98, 74))
            d.line((x, y + 3, x + 5, y + 3), fill=(104, 54, 44))
    glow = [(255, 140, 40), (255, 170, 60), (255, 120, 30)][f % 3]
    d.ellipse((7, 17, 23, 31), fill=(40, 20, 20))
    d.rectangle((7, 24, 23, 33), fill=(40, 20, 20))
    d.ellipse((9, 21, 21, 31), fill=glow)
    d.rectangle((9, 26, 21, 33), fill=glow)
    _fire(d, 15, 33, 10, 8, f)
    d.line((6, 34, 24, 34), fill=(70, 40, 36))
    return im


def build(raw, assets):
    out = os.path.join(assets, "home")
    os.makedirs(out, exist_ok=True)
    src = Image.open(os.path.join(raw, PACK, "PNG", "Interior.png")).convert("RGBA")
    meta = {}
    for k, (x, y, w, h) in FURNITURE.items():
        piece = src.crop((x, y, x + w, y + h))
        if k == "rug_round":       # drop the corner marks of the tiled sheet
            mask = Image.new("L", piece.size, 0)
            ImageDraw.Draw(mask).ellipse((1, 1, w - 2, h - 2), fill=255)
            piece.putalpha(Image.composite(piece.getchannel("A"), Image.new("L", piece.size, 0), mask))
        piece.save(os.path.join(out, k + ".png"))
        meta[k] = [1, w]
    for name, fn, frames in (("stove", stove, 3), ("cauldron", cauldron, 3), ("anvil", anvil, 1), ("furnace", furnace, 3)):
        ims = [fn(i) for i in range(frames)]
        w, h = ims[0].size
        sheet = Image.new("RGBA", (w * frames, h), (0, 0, 0, 0))
        for i, im in enumerate(ims):
            sheet.paste(im, (i * w, 0))
        sheet.save(os.path.join(out, name + ".png"))
        meta[name] = [frames, w]
    with open(os.path.join(assets, "data", "home.json"), "w") as fh:
        json.dump(meta, fh, indent=1)


if __name__ == "__main__":
    import sys
    build(sys.argv[1], sys.argv[2])
