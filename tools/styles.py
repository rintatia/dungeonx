"""Map styles for DungeonX: one tile atlas per style, all in the same layout as
the dungeon atlas (see build_assets.py), plus liquids and bridges.

Wall styles (bricks, temple, manor, forest) draw a 3-tile wall face above the
floor. Cliff styles (rock, flesh) are plateaus over a chasm: the "wall" is the
drop, and the cliff face hangs below the floor edge instead.
"""
import os
import random

from PIL import Image

T = 16


def tile(sheet, tx, ty):
    return sheet.crop((tx * T, ty * T, tx * T + T, ty * T + T))


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def on(color, img):
    """img composited over a solid colour (fills transparent pixels)."""
    base = Image.new("RGBA", img.size, color + (255,))
    base.alpha_composite(img)
    return base


# ------------------------------------------------------------- floor variants

def speckle(base, rnd, dark, light, n_dark=6, n_light=4, crack=False):
    img = base.copy()
    px = img.load()
    for _ in range(n_dark):
        x, y = rnd.randrange(16), rnd.randrange(16)
        px[x, y] = dark + (255,)
    for _ in range(n_light):
        x, y = rnd.randrange(16), rnd.randrange(16)
        px[x, y] = light + (255,)
    if crack:
        x, y = rnd.randrange(3, 13), rnd.randrange(3, 13)
        for _ in range(rnd.randrange(4, 8)):
            px[x, y] = dark + (255,)
            x = max(0, min(15, x + rnd.choice((-1, 0, 1))))
            y = max(0, min(15, y + rnd.choice((0, 1))))
    return img


def darker(img, k=0.82):
    out = img.copy()
    px = out.load()
    for y in range(T):
        for x in range(T):
            r, g, b, a = px[x, y]
            px[x, y] = (int(r * k), int(g * k), int(b * k), a)
    return out


def floor_row(bases, dark, light, seed):
    """10 floor tiles: 0 plain, 1-4 marked, 5 dark, 6-9 dark marked."""
    rnd = random.Random(seed)
    out = [bases[0]]
    for i in range(4):
        out.append(speckle(bases[(i + 1) % len(bases)], rnd, dark, light, crack=i % 2 == 0))
    d = darker(bases[0])
    out.append(d)
    for i in range(4):
        out.append(speckle(darker(bases[(i + 1) % len(bases)]), rnd, dark, light, crack=i % 2 == 1))
    return out


# ------------------------------------------------------------- wall tops

def void_tile(spec, rnd):
    img = Image.new("RGBA", (T, T), spec["void"] + (255,))
    px = img.load()
    kind = spec.get("void_kind", "flat")
    if kind == "canopy":
        leaves = spec["leaves"]
        for _ in range(26):
            cx, cy, r = rnd.randrange(16), rnd.randrange(16), rnd.randrange(2, 4)
            col = rnd.choice(leaves)
            for y in range(cy - r, cy + r + 1):
                for x in range(cx - r, cx + r + 1):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                        px[x % 16, y % 16] = col + (255,)
            px[(cx - 1) % 16, (cy - 1) % 16] = mix(col, (255, 255, 220), 0.25) + (255,)
    elif kind == "abyss":
        for _ in range(5):
            px[rnd.randrange(16), rnd.randrange(16)] = mix(spec["void"], (90, 80, 120), 0.35) + (255,)
    else:
        for _ in range(3):
            px[rnd.randrange(16), rnd.randrange(16)] = mix(spec["void"], (0, 0, 0), 0.3) + (255,)
    return img


def rim(img, side, spec, rnd):
    """Draws the rim along one side where the floor is (n, e, w, s)."""
    px = img.load()
    width = spec.get("rim_w", 2)
    jag = spec.get("jagged", False)
    for i in range(T):
        w = width + (rnd.randrange(0, 2) if jag else 0)
        for k in range(w + 1):
            col = spec["rim_dark"] if k == w else spec["rim"] if k > 0 or not spec.get("rim_hi") else spec["rim_hi"]
            if side == "n":
                x, y = i, k
            elif side == "s":
                x, y = i, T - 1 - k
            elif side == "w":
                x, y = k, i
            else:
                x, y = T - 1 - k, i
            px[x, y] = col + (255,)


def corner(img, cx, cy, spec):
    px = img.load()
    for y in range(3):
        for x in range(3):
            xx = cx * (T - 3) + (x if cx == 0 else x)
            yy = cy * (T - 3) + (y if cy == 0 else y)
            px[xx, yy] = (spec["rim"] if (x + y) % 2 == 0 else spec["rim_dark"]) + (255,)


# ------------------------------------------------------------- faces

def edge_variants(face, spec):
    """[none, L, R, LR] versions of a face tile: a dark side line + shade."""
    out = []
    for left, right in ((0, 0), (1, 0), (0, 1), (1, 1)):
        img = face.copy()
        px = img.load()
        for y in range(T):
            if left:
                px[0, y] = spec["rim_dark"] + (255,)
                r, g, b, a = px[1, y]
                px[1, y] = (int(r * 0.7), int(g * 0.7), int(b * 0.7), a)
            if right:
                px[T - 1, y] = spec["rim_dark"] + (255,)
                r, g, b, a = px[T - 2, y]
                px[T - 2, y] = (int(r * 0.7), int(g * 0.7), int(b * 0.7), a)
        out.append(img)
    return out


def forest_faces(rnd):
    """Canopy underside, trunks, roots in grass."""
    leaves = [(26, 44, 30), (34, 58, 36), (46, 74, 42)]
    faces = []
    for row in range(3):
        img = Image.new("RGBA", (T, T), (14, 22, 18, 255))
        px = img.load()
        for x0 in (1, 9):
            for y in range(T):
                for x in range(x0, x0 + 5):
                    shade = 0.75 + 0.25 * ((x - x0) / 4)
                    px[x, y] = mix((92, 64, 44), (40, 26, 20), 1 - shade) + (255,)
                px[x0, y] = (40, 26, 20, 255)
                px[x0 + 4, y] = (30, 20, 16, 255)
                if rnd.random() < 0.25:
                    px[x0 + rnd.randrange(1, 4), y] = (60, 42, 30, 255)
        if row == 0:
            for _ in range(30):
                cx, cy = rnd.randrange(16), rnd.randrange(0, 8)
                for y in range(cy - 2, cy + 3):
                    for x in range(cx - 2, cx + 3):
                        if 0 <= y < T and (x - cx) ** 2 + (y - cy) ** 2 <= 4:
                            px[x % 16, y] = rnd.choice(leaves) + (255,)
        if row == 2:
            for x in range(T):
                for y in range(11, T):
                    if rnd.random() < 0.55:
                        px[x, y] = rnd.choice([(58, 96, 50), (72, 114, 56), (44, 78, 40)]) + (255,)
        faces.append(img)
    return faces


# ------------------------------------------------------------- atlas

def make_atlas(spec, faces3, floors10, seed):
    rnd = random.Random(seed)
    atlas = Image.new("RGBA", (16 * T, 10 * T), (0, 0, 0, 0))
    for i, f in enumerate(floors10):
        atlas.paste(f, (i * T, 0))
    for row_i, face in enumerate(faces3):
        for v, img in enumerate(edge_variants(on(spec["void"], face), spec)):
            atlas.paste(img, ((row_i * 4 + v) * T, T))
    cliff = spec.get("cliff", False)
    # cliff lip: the far edge of the chasm, seen where the floor is just below
    for v in range(4):
        img = void_tile(spec, rnd)
        rim(img, "s", spec, rnd)
        if v & 1:
            rim(img, "w", spec, rnd)
        if v & 2:
            rim(img, "e", spec, rnd)
        atlas.paste(img, ((12 + v) * T, T))
    for bits in range(128):
        img = void_tile(spec, rnd)
        n, e, w = bits & 1, bits & 2, bits & 4
        if n and not cliff:
            rim(img, "n", spec, rnd)
        if e:
            rim(img, "e", spec, rnd)
        if w:
            rim(img, "w", spec, rnd)
        if bits & 8 and not n and not e:
            corner(img, 1, 0, spec)
        if bits & 16 and not n and not w:
            corner(img, 0, 0, spec)
        if bits & 32 and not e:
            corner(img, 1, 1, spec)
        if bits & 64 and not w:
            corner(img, 0, 1, spec)
        atlas.paste(img, ((bits % 16) * T, (2 + bits // 16) * T))
    return atlas


def build_styles(raw, out_dir, find):
    """Writes atlas_<style>.png for every style but the classic dungeon one."""
    made = {}
    temple = Image.open(find(raw, "Walls_floor.png")).convert("RGBA")   # ruined temple (capital W)
    manor = Image.open(os.path.join(raw, "main-characters-home-free-top-down-pixel-art-asset", "PNG", "walls_floor.png")).convert("RGBA")
    rock = Image.open(find(raw, "Ground_rocks.png")).convert("RGBA")
    flesh = Image.open(os.path.join(raw, "free-cursed-land-top-down-pixel-art-tileset", "PNG", "Ground.png")).convert("RGBA")
    grass = Image.open(find(raw, "Ground_grass.png")).convert("RGBA")

    specs = {
        "temple": ({"void": (38, 32, 30), "rim": (214, 204, 172), "rim_hi": (240, 232, 206), "rim_dark": (60, 50, 44)},
                   [tile(temple, 3, 6), tile(temple, 3, 7), tile(temple, 3, 8)],
                   [tile(temple, x, 14) for x in (2, 3, 5, 6)], (120, 92, 60), (226, 196, 150)),
        "manor": ({"void": (30, 26, 34), "rim": (226, 214, 180), "rim_hi": (246, 238, 214), "rim_dark": (52, 44, 50)},
                  [tile(manor, 0, 6), tile(manor, 1, 6), tile(manor, 1, 7)],
                  [tile(manor, 7, 4), tile(manor, 8, 4), tile(manor, 7, 5), tile(manor, 8, 5)], (96, 74, 50), (186, 160, 120)),
        "rock": ({"void": (14, 12, 20), "void_kind": "abyss", "cliff": True, "rim": (70, 72, 80), "rim_dark": (22, 20, 28)},
                 [tile(rock, 0, 21), tile(rock, 0, 22), tile(rock, 0, 23)],
                 [tile(rock, 2, 9), tile(rock, 25, 22), tile(rock, 24, 22), tile(rock, 23, 22)], (110, 106, 92), (186, 180, 158)),
        "flesh": ({"void": (34, 12, 18), "void_kind": "abyss", "cliff": True, "rim": (120, 52, 48), "rim_dark": (40, 12, 16)},
                  [tile(flesh, 10, 16), tile(flesh, 10, 17), tile(flesh, 10, 18)],
                  [tile(flesh, 3, 2)] * 4, (150, 96, 78), (232, 186, 150)),
        "forest": ({"void": (18, 30, 22), "void_kind": "canopy", "leaves": [(24, 42, 28), (32, 56, 34), (44, 72, 40)],
                    "rim": (46, 80, 44), "rim_hi": (70, 112, 58), "rim_dark": (16, 26, 18), "jagged": True},
                   None, [tile(grass, 3, 20)] * 4, (40, 84, 50), (120, 178, 96)),
        # variants: same walls or cliffs, a different ground and void
        "snow": ({"void": (10, 14, 26), "void_kind": "abyss", "cliff": True, "rim": (200, 214, 230), "rim_dark": (30, 36, 52)},
                 [tile(rock, 0, 21), tile(rock, 0, 22), tile(rock, 0, 23)],
                 [tile(grass, 10, 14)] * 4, (170, 182, 200), (255, 255, 255)),
        "ash": ({"void": (20, 10, 8), "void_kind": "abyss", "cliff": True, "rim": (96, 70, 56), "rim_dark": (26, 14, 10)},
                [tile(rock, 0, 21), tile(rock, 0, 22), tile(rock, 0, 23)],
                [tile(grass, 10, 2)] * 4, (88, 58, 40), (200, 150, 100)),
        "swamp": ({"void": (16, 24, 18), "void_kind": "canopy", "leaves": [(30, 40, 26), (40, 52, 30), (54, 66, 34)],
                   "rim": (60, 70, 40), "rim_hi": (84, 96, 52), "rim_dark": (14, 20, 14), "jagged": True},
                  None, [tile(grass, 10, 26)] * 4, (70, 64, 30), (150, 160, 80)),
        "desert": ({"void": (44, 32, 24), "rim": (226, 200, 150), "rim_hi": (246, 226, 180), "rim_dark": (70, 50, 36)},
                   [tile(temple, 3, 6), tile(temple, 3, 7), tile(temple, 3, 8)],
                   [tile(grass, 10, 20)] * 4, (160, 140, 100), (240, 226, 190)),
    }
    for name, (spec, faces, floors, dark, light) in specs.items():
        if faces is None:
            faces = forest_faces(random.Random(5 if name == "forest" else 9))
        floors = [on(spec["void"], f) for f in floors]
        atlas = make_atlas(spec, faces, floor_row(floors, dark, light, hash(name) & 0xffff), 11)
        atlas.save(os.path.join(out_dir, f"atlas_{name}.png"))
        made[name] = spec.get("cliff", False)
    return made


# ------------------------------------------------------------- liquids

LIQUIDS = {
    "water": ((34, 70, 96), (52, 104, 132), (120, 180, 200)),
    "lava": ((150, 40, 20), (226, 96, 30), (255, 210, 90)),
    "blood": ((70, 8, 18), (120, 20, 32), (200, 70, 80)),
    "void": ((12, 8, 22), (34, 20, 60), (150, 110, 230)),
    "ice": ((120, 160, 190), (170, 206, 228), (236, 248, 255)),
    "slime": ((40, 70, 30), (70, 112, 40), (170, 210, 90)),
}


def build_liquids(out_dir):
    """liquids.png: one row per liquid, 4 frames open + 4 frames bank (floor
    above). Row after the liquids: bridge planks (h, v)."""
    names = list(LIQUIDS)
    img = Image.new("RGBA", (8 * T, (len(names) + 1) * T), (0, 0, 0, 0))
    for r, name in enumerate(names):
        deep, mid, hi = LIQUIDS[name]
        rnd = random.Random(r)
        for f in range(4):
            for bank in (0, 1):
                t = Image.new("RGBA", (T, T), mid + (255,))
                px = t.load()
                for y in range(T):
                    for x in range(T):
                        if (x + y * 3 + f * 4) % 11 < 3:
                            px[x, y] = deep + (255,)
                for k in range(3):
                    x = (rnd.randrange(16) + f * 3) % 16
                    y = (k * 5 + f) % 16
                    for d in range(3):
                        px[(x + d) % 16, y] = hi + (255,)
                if bank:
                    for y in range(4):
                        for x in range(T):
                            px[x, y] = mix(deep, (0, 0, 0), 0.45 - y * 0.1) + (255,)
                    for x in range(T):
                        px[x, 4] = hi + (255,) if (x + f) % 4 else mid + (255,)
                img.paste(t, ((f + 4 * bank) * T, r * T))
    # bridges: planks across (h) and along (v)
    wood, dark, rail = (138, 98, 60), (82, 56, 34), (60, 40, 26)
    for k, horiz in enumerate((True, False)):
        t = Image.new("RGBA", (T, T), (0, 0, 0, 0))
        px = t.load()
        for y in range(T):
            for x in range(T):
                a, b = (x, y) if horiz else (y, x)
                if 2 <= b <= 13:
                    px[x, y] = (dark if a % 4 == 3 else mix(wood, (255, 230, 180), 0.12 if a % 4 == 0 else 0)) + (255,)
                if b in (1, 14):
                    px[x, y] = rail + (255,)
        img.paste(t, (k * T, len(names) * T))
    img.save(os.path.join(out_dir, "liquids.png"))
    return names
