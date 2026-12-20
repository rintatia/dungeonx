#!/usr/bin/env python3
"""Build DungeonX game assets from the raw CraftPix packs.

Usage:
    python3 tools/build_assets.py <folder with the unzipped packs>

The raw packs stay outside the repo. This script copies only the sheets the
game uses into assets/ under short names, and generates:
  - assets/tiles/dungeon_atlas.png  (floor, wall faces and 128 wall-top variants)
  - assets/sprites/torch.png        (wall torch, 6 frames, glow removed)
  - assets/sprites/brazier.png      (brazier, 6 frames, glow removed)
  - assets/sprites/spike_trap.png   (spike trap, 5 frames of 16x32)

Atlas layout (16x16 cells), mirrored in scripts/tiles.gd:
  row 0      floor variants (0 plain, 1-4 marked, 5 dark, 6-9 dark marked)
  row 1      wall faces: cols 0-3 top, 4-7 mid, 8-11 bottom; each [none, L, R, LR]
  rows 2-9   wall tops ("void"), index = bits, bits: 1=N 2=E 4=W 8=dNE 16=dNW 32=dSE 64=dSW
             where a bit means "floor on that side".
"""
import glob
import os
import shutil
import sys

from PIL import Image

T = 16
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
VOID = (29, 28, 43, 255)


def find(raw, pattern):
    hits = [h for h in glob.glob(os.path.join(raw, "**", pattern), recursive=True) if "__MACOSX" not in h]
    if not hits:
        sys.exit(f"missing in packs: {pattern}")
    return sorted(hits)[0]


def tile(sheet, tx, ty):
    return sheet.crop((tx * T, ty * T, tx * T + T, ty * T + T))


def overlay(base, src, box=(0, 0, T, T)):
    """Copy every non-void pixel of src inside box onto base (a union of rims)."""
    x0, y0, x1, y1 = box
    bp, sp = base.load(), src.load()
    for y in range(y0, y1):
        for x in range(x0, x1):
            if sp[x, y] != VOID:
                bp[x, y] = sp[x, y]


def build_atlas(walls):
    atlas = Image.new("RGBA", (16 * T, 10 * T), (0, 0, 0, 0))

    floors = [(1, 6), (11, 21), (12, 21), (11, 22), (12, 22), (1, 10), (0, 21), (1, 21), (0, 22), (1, 22)]
    for i, (tx, ty) in enumerate(floors):
        atlas.paste(tile(walls, tx, ty), (i * T, 0))

    for row_i, sy in enumerate((2, 3, 4)):  # face top, mid, bottom
        left, mid, right = tile(walls, 0, sy), tile(walls, 1, sy), tile(walls, 2, sy)
        both = mid.copy()
        both.paste(left.crop((0, 0, 8, T)), (0, 0))
        both.paste(right.crop((8, 0, T, T)), (8, 0))
        for v, img in enumerate((mid, left, right, both)):
            atlas.paste(img, ((row_i * 4 + v) * T, T))

    c = tile(walls, 1, 1)
    top, left, right = tile(walls, 1, 0), tile(walls, 0, 1), tile(walls, 2, 1)
    tl, tr = tile(walls, 0, 0), tile(walls, 2, 0)
    for bits in range(128):
        n, e, w = bits & 1, bits & 2, bits & 4
        img = c.copy()
        if w:
            overlay(img, left, (0, 0, 10, T))
        if e:
            overlay(img, right, (6, 0, T, T))
        if n:
            overlay(img, top, (0, 0, T, 6))
        if n and w:
            img.paste(tl.crop((0, 0, 10, T)), (0, 0))
            overlay(img, top, (10, 0, T, 6))
        if n and e:
            img.paste(tr.crop((6, 0, T, T)), (6, 0))
            if not w:
                overlay(img, top, (0, 0, 6, 6))
        if bits & 8 and not n and not e:  # inner corner, floor at NE
            overlay(img, right, (6, 0, T, 6))
            overlay(img, top, (6, 0, T, 6))
        if bits & 16 and not n and not w:  # floor at NW
            overlay(img, left, (0, 0, 10, 6))
            overlay(img, top, (0, 0, 10, 6))
        if bits & 32 and not e:  # floor at SE
            overlay(img, right, (6, 10, T, T))
        if bits & 64 and not w:  # floor at SW
            overlay(img, left, (0, 10, 10, T))
        atlas.paste(img, ((bits % 16) * T, (2 + bits // 16) * T))
    return atlas


def strip_glow(img, min_alpha=200):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3] < min_alpha:
                px[x, y] = (0, 0, 0, 0)
    return img


def strip_frames(sheet, x0, x1, fh, frames, out):
    w = x1 - x0
    img = Image.new("RGBA", (w * frames, fh), (0, 0, 0, 0))
    for k in range(frames):
        img.paste(sheet.crop((x0, k * fh, x1, k * fh + fh)), (k * w, 0))
    strip_glow(img).save(out)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    raw = sys.argv[1]
    for sub in ("tiles", "sprites", "characters/male", "characters/female", "enemies"):
        os.makedirs(os.path.join(ASSETS, sub), exist_ok=True)

    walls = Image.open(find(raw, "walls_floor.png")).convert("RGBA")
    build_atlas(walls).save(os.path.join(ASSETS, "tiles", "dungeon_atlas.png"))
    # raised platform (dais): 3x3 top 9-slice, a brick face row, and a stair tile
    dais = Image.new("RGBA", (4 * T, 4 * T), (0, 0, 0, 0))
    for ty in range(3):
        for tx in range(3):
            dais.paste(tile(walls, tx, 5 + ty), (tx * T, ty * T))
    for tx in range(3):
        dais.paste(tile(walls, tx, 8), (tx * T, 3 * T))
    dais.paste(tile(walls, 10, 8), (3 * T, 3 * T))
    dais.save(os.path.join(ASSETS, "tiles", "dais.png"))

    fire = Image.open(find(raw, "fire_animation.png")).convert("RGBA")
    strip_frames(fire, 39, 71, 48, 6, os.path.join(ASSETS, "sprites", "torch.png"))
    strip_frames(fire, 80, 128, 48, 6, os.path.join(ASSETS, "sprites", "brazier.png"))

    trap = Image.open(find(raw, "trap_animation.png")).convert("RGBA")
    spikes = Image.new("RGBA", (T * 5, T * 2), (0, 0, 0, 0))
    for k in range(5):
        spikes.paste(trap.crop((6 * T, (3 + 5 * k) * T, 7 * T, (5 + 5 * k) * T)), (k * T, 0))
    spikes.save(os.path.join(ASSETS, "sprites", "spike_trap.png"))

    shutil.copy(find(raw, "Objects.png"), os.path.join(ASSETS, "sprites", "objects.png"))
    shutil.copy(find(raw, "doors_lever_chest_animation.png"), os.path.join(ASSETS, "sprites", "doors_chest.png"))

    anims = ["Idle", "Walk", "Run", "attack", "Hurt", "Death"]
    for hero, pack in (("male", "*male-character*"), ("female", "*female-character*")):
        for a in anims:
            src = [p for p in glob.glob(os.path.join(raw, pack, "PNG", "Sword", "With_shadow", f"Sword_{a}_with_shadow.png"))
                   if "__MACOSX" not in p and (hero == "female" or "female" not in p)]
            if not src:
                sys.exit(f"missing {hero} {a}")
            shutil.copy(src[0], os.path.join(ASSETS, "characters", hero, f"{a.lower()}.png"))

    for i in (1, 2, 3):
        d = os.path.join(ASSETS, "enemies", f"slime{i}")
        os.makedirs(d, exist_ok=True)
        for a in ["Idle", "Walk", "Run", "Attack", "Hurt", "Death"]:
            shutil.copy(find(raw, f"Slime{i}_{a}_with_shadow.png"), os.path.join(d, f"{a.lower()}.png"))
    build_mobs(raw)
    build_icons(raw)
    build_nodes_and_decor(raw)
    print("assets built in", ASSETS)


# ---------------------------------------------------------------- v0.2 builders

import json

DATA = os.path.join(ASSETS, "data")

# mob id -> (file prefix used in the pack, folder hint)
MOB_SOURCES = {
    "slime1": "Slime1", "slime2": "Slime2", "slime3": "Slime3",
    "orc1": "orc1", "orc2": "orc2", "orc3": "orc3",
    "vamp1": "Vampires1", "vamp2": "Vampires2", "vamp3": "Vampires3",
    "plant1": "Plant1", "plant2": "Plant2", "plant3": "Plant3",
}
MOB_ANIMS = ["idle", "walk", "run", "attack", "hurt", "death"]


def _find_ci(raw, prefix, anim):
    want = f"{prefix}_{anim}_with_shadow.png".lower()
    for h in glob.glob(os.path.join(raw, "**", "*.png"), recursive=True):
        if "__MACOSX" in h or "Tiled" in h:
            continue
        if os.path.basename(h).lower() == want:
            return h
    sys.exit(f"missing mob sheet {want}")


def build_mobs(raw):
    os.makedirs(DATA, exist_ok=True)
    info = {}
    for mid, prefix in MOB_SOURCES.items():
        d = os.path.join(ASSETS, "mobs", mid)
        os.makedirs(d, exist_ok=True)
        frames = {}
        foot = 0
        for a in MOB_ANIMS:
            src = _find_ci(raw, prefix, a)
            img = Image.open(src).convert("RGBA")
            img.save(os.path.join(d, f"{a}.png"))
            frames[a] = img.width // 64
            if a == "idle":
                bb = img.crop((0, 0, 64, 64)).getbbox()
                foot = bb[3] if bb else 44
        info[mid] = {"frames": frames, "foot": foot}
    with open(os.path.join(DATA, "mob_sheets.json"), "w") as f:
        json.dump(info, f, indent=1)


# --- 12x12 hand-drawn icon shapes, recoloured per item -------------------------
OUT = (20, 15, 30, 255)
SHAPES = {
    "potion": ["....####....", "....#ww#....", ".....##.....", "....#cc#....", "...#cccc#...", "..#ccllcc#..",
               "..#cllccc#..", "..#cccccc#..", "..#dccccd#..", "...#dddd#...", "....####....", "............"],
    "book": ["............", "..#########.", "..#cccccc##.", "..#cllccc#w#", "..#ccsscc#w#", "..#csccsc#w#",
             "..#ccsscc#w#", "..#cccccc#w#", "..#dddddd#w#", "..#########.", "............", "............"],
    "gel": ["............", "............", ".....###....", "...##ccl#...", "..#ccccll#..", "..#cccccc#..",
            ".#cccccccd#.", ".#ccccccdd#.", "..##dddd##..", "....####....", "............", "............"],
    "fang": ["............", "...######...", "..#wwwwww#..", "..#wwwwwl#..", "...#wwwl#...", "...#wwl#....",
             "....#wl#....", "....#w#.....", ".....#......", "............", "............", "............"],
    "leaf": ["........##..", ".......#cc#.", "......#cllc#", ".....#clcc#.", "....#clcc#..", "...#cccc#...",
             "..#ccdd#....", "..#cdd#.....", ".#d##.......", "#d#.........", "............", "............"],
    "cloth": ["............", "..########..", ".#cccccccc#.", ".#cllccccc#.", ".#cccccdcc#.", ".#ccccccdc#.",
              ".#cdcccccc#.", "..#ccc#ccc#.", "...#c#.#c#..", "....#...#...", "............", "............"],
    "orb": ["............", "............", "....####....", "...#llcc#...", "..#lccccd#..", "..#ccccdd#..",
            "..#cccddd#..", "...#cddd#...", "....####....", "............", "............", "............"],
    "fish": ["............", "............", "...#####....", "..#llccc#.#.", ".#lc#cccc#c#", "#cccccccccc#",
             ".#ccccddd#c#", "..#ddddd#.#.", "...#####....", "............", "............", "............"],
    "seed": ["............", "............", "............", ".....##.....", "....#cl#....", "...#cccc#...",
             "...#ccdd#...", "....#dd#....", ".....##.....", "............", "............", "............"],
}


def _shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def _shape_icon(shape, color, extra=(235, 225, 200)):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rows = SHAPES[shape]
    col = {"#": OUT, "c": color + (255,), "l": _shade(color, 1.45), "d": _shade(color, 0.62),
           "w": extra + (255,), "s": _shade(color, 1.8)}
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x + 2, y + 2), col[ch])
    return img


def _crop_center(img, box):
    c = img.crop(box)
    out = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    out.alpha_composite(c, ((16 - c.width) // 2, (16 - c.height) // 2))
    return out


ELEMENT_COLORS = {"fire": (226, 84, 46), "water": (64, 132, 224), "earth": (150, 112, 62),
                  "wind": (120, 206, 150), "light": (240, 214, 110), "dark": (128, 72, 176)}


def build_icons(raw):
    crys = Image.open([h for h in glob.glob(os.path.join(raw, "**", "Assets_source.png"), recursive=True)
                       if "crystals" in h][0]).convert("RGBA")
    supp = Image.open(find(raw, "Supplies.png")).convert("RGBA")
    objs = Image.open(find(raw, "Objects.png")).convert("RGBA")  # dungeon pack objects (key)
    icons = {}

    def add(name, img):
        icons[name] = img

    ore_boxes = {
        "ore_iron": (194, 112, 204, 126), "ore_gold": (308, 112, 318, 126), "ore_mithril": (227, 114, 238, 126),
        "ore_adamant": (161, 113, 174, 125), "ore_sulfur": (178, 112, 191, 126), "ore_frost": (242, 114, 254, 125),
        "ore_amethyst": (259, 112, 269, 126), "ore_quartz": (274, 112, 286, 126), "ore_blood": (291, 113, 303, 126),
        "ore_ember": (209, 113, 222, 127),
    }
    for k, b in ore_boxes.items():
        add(k, _crop_center(crys, b))
    food_boxes = {
        "mushroom": (197, 195, 205, 204), "mushroom_brown": (147, 210, 158, 221), "chili": (192, 163, 208, 171),
        "grape": (276, 211, 283, 220), "banana": (35, 178, 43, 189), "pumpkin": (64, 168, 80, 183),
        "broccoli": (36, 197, 43, 204), "tomato": (196, 147, 205, 156), "lemon": (244, 132, 251, 139),
    }
    for k, b in food_boxes.items():
        add(k, _crop_center(supp, b))
    add("key", _crop_center(objs, (50, 0, 62, 8)))

    add("gel_green", _shape_icon("gel", (92, 196, 140)))
    add("gel_bone", _shape_icon("gel", (126, 120, 210)))
    add("gel_lava", _shape_icon("gel", (226, 110, 46)))
    add("fang", _shape_icon("fang", (230, 220, 200)))
    add("fang_red", _shape_icon("fang", (230, 220, 200), (232, 196, 196)))
    add("cloth_brown", _shape_icon("cloth", (126, 92, 62)))
    add("cloth_red", _shape_icon("cloth", (160, 42, 52)))
    add("leaf", _shape_icon("leaf", (84, 168, 72)))
    add("seed", _shape_icon("seed", (150, 70, 170)))
    add("bone", _shape_icon("fang", (220, 214, 190)))
    for fid, fc in (("fish_cave", (120, 140, 170)), ("fish_moss", (96, 160, 110)), ("fish_frost", (150, 210, 240)),
                    ("fish_ember", (236, 120, 60)), ("fish_void", (150, 90, 200)), ("fish_gold", (246, 200, 70))):
        add(fid, _shape_icon("fish", fc))
    add("potion_red", _shape_icon("potion", (214, 52, 70)))
    add("potion_big", _shape_icon("potion", (240, 90, 120)))
    add("potion_green", _shape_icon("potion", (80, 190, 90)))
    for el, c in ELEMENT_COLORS.items():
        add("book_" + el, _shape_icon("book", c))
        add("core_" + el, _shape_icon("orb", c))

    names = list(icons.keys())
    cols = 16
    sheet = Image.new("RGBA", (cols * 16, ((len(names) + cols - 1) // cols) * 16), (0, 0, 0, 0))
    for i, n in enumerate(names):
        sheet.paste(icons[n], ((i % cols) * 16, (i // cols) * 16))
    sheet.save(os.path.join(ASSETS, "sprites", "icons.png"))
    with open(os.path.join(DATA, "icons.json"), "w") as f:
        json.dump({n: i for i, n in enumerate(names)}, f, indent=1)


def _pack_strip(images, out_png):
    """Packs images into one row; returns [x, y, w, h] rects."""
    w = sum(i.width for i in images) + len(images)
    h = max(i.height for i in images)
    sheet = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rects = []
    x = 0
    for im in images:
        sheet.paste(im, (x, h - im.height))
        rects.append([x, h - im.height, im.width, im.height])
        x += im.width + 1
    sheet.save(out_png)
    return rects


def _autocrop(path):
    im = Image.open(path).convert("RGBA")
    bb = im.getbbox()
    return im.crop(bb) if bb else None


DECOR = {
    "crypt": ["*undead*/**/Objects_separately/Bones_shadow1_*.png", "*undead*/**/Objects_separately/Grave_shadow1_*.png",
              "*undead*/**/Objects_separately/Rock_shadow1_*.png"],
    "sewer": ["*cursed*/**/Objects_separetely/Meat_flower_shadow1_*.png", "*cursed*/**/Objects_separetely/Pustules_shadow1_*.png",
              "*cursed*/**/Objects_separetely/Eye_plant_shadow1_*.png", "*cursed*/**/Objects_separetely/Veins_shadow1_*.png",
              "*cursed*/**/Objects_separetely/Bones_shadow1_*.png"],
    "frost": ["*undead*/**/Objects_separately/Bones_shadow2_*.png", "*undead*/**/Objects_separately/Crystal_shadow2_*.png",
              "*undead*/**/Objects_separately/Grave_shadow2_*.png"],
    "forge": ["*cursed*/**/Objects_separetely/Rock3_shadow1_*.png", "*cursed*/**/Objects_separetely/Rock_eyes_shadow1_*.png",
              "*undead*/**/Objects_separately/Bones_shadow3_*.png"],
    "void": ["*cursed*/**/Objects_separetely/Tentacle_plant_shadow2_*.png", "*cursed*/**/Objects_separetely/Many_eyes_plant_shadow2_*.png",
             "*undead*/**/Objects_separately/Crystal_shadow3_*.png", "*undead*/**/Objects_separately/Grave_shadow3_*.png"],
}

# medium crystal boxes in the crystals sheet: gather nodes, keyed by the ore they give
NODE_BOXES = {
    "ore_adamant": (8, 73, 41, 103), "ore_sulfur": (52, 68, 92, 105), "ore_iron": (106, 69, 135, 107),
    "ore_ember": (151, 69, 184, 108), "ore_mithril": (200, 72, 230, 103), "ore_frost": (244, 70, 283, 104),
    "ore_amethyst": (293, 68, 331, 105), "ore_quartz": (341, 71, 379, 108), "ore_blood": (391, 69, 428, 104),
    "ore_gold": (441, 67, 475, 106),
}


def build_nodes_and_decor(raw):
    crys = Image.open([h for h in glob.glob(os.path.join(raw, "**", "Assets_source.png"), recursive=True)
                       if "crystals" in h][0]).convert("RGBA")
    names = list(NODE_BOXES.keys())
    rects = _pack_strip([crys.crop(NODE_BOXES[n]) for n in names], os.path.join(ASSETS, "sprites", "nodes.png"))
    out = {"nodes": {n: r for n, r in zip(names, rects)}, "decor": {}}
    for theme, pats in DECOR.items():
        imgs = []
        for pat in pats:
            for p in sorted(glob.glob(os.path.join(raw, pat), recursive=True)):
                if "__MACOSX" in p:
                    continue
                im = _autocrop(p)
                if im and im.width <= 34 and im.height <= 34:
                    imgs.append(im)
        imgs = imgs[:24]
        out["decor"][theme] = _pack_strip(imgs, os.path.join(ASSETS, "sprites", f"decor_{theme}.png")) if imgs else []
    # floor stamps: worn patches, cracks and framed slabs, laid over the plain floor
    dcf = Image.open(find(raw, "decorative_cracks_floor.png")).convert("RGBA")
    stamp_tiles = {  # name: (col, row, width, height) in 16 px tiles
        "patch_a": (0, 8, 3, 3), "patch_b": (3, 8, 2, 3), "patch_c": (5, 8, 3, 3),
        "spot_a": (0, 12, 2, 2), "spot_b": (2, 12, 2, 2), "spot_c": (4, 12, 2, 2), "spot_d": (6, 12, 2, 2),
        "slab_a": (3, 3, 2, 4), "slab_b": (0, 3, 1, 4), "slab_c": (1, 3, 1, 4), "slab_d": (5, 3, 3, 4),
    }
    names = list(stamp_tiles.keys())
    imgs = []
    for n in names:
        c, r, w, h = stamp_tiles[n]
        im = dcf.crop((c * T, r * T, (c + w) * T, (r + h) * T))
        if n.startswith("spot"):  # keep only the crack lines, drop the dark floor fill
            px = im.load()
            for y in range(im.height):
                for x in range(im.width):
                    if px[x, y][:3] == (92, 105, 127):
                        px[x, y] = (0, 0, 0, 0)
        imgs.append(im)
    rects = _pack_strip(imgs, os.path.join(ASSETS, "sprites", "floor_stamps.png"))
    out["stamps"] = {n: {"rect": rc, "w": stamp_tiles[n][2], "h": stamp_tiles[n][3]} for n, rc in zip(names, rects)}
    with open(os.path.join(DATA, "atlas.json"), "w") as f:
        json.dump(out, f, indent=1)



if __name__ == "__main__":
    main()
