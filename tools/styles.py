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
    elif kind == "rocktop":
        # the top of a solid rock mass: lumpy stone, lighter than the floor's shadow
        top = spec["top"]
        for y in range(T):
            for x in range(T):
                px[x, y] = top + (255,)
        for _ in range(7):
            cx, cy, r = rnd.randrange(16), rnd.randrange(16), rnd.randrange(2, 5)
            for y in range(cy - r, cy + r + 1):
                for x in range(cx - r, cx + r + 1):
                    d = (x - cx) ** 2 + (y - cy) ** 2
                    if d <= r * r:
                        k = 0.18 if d < (r - 1) ** 2 else -0.25
                        px[x % 16, y % 16] = mix(top, (255, 255, 255) if k > 0 else (0, 0, 0), abs(k)) + (255,)
        for _ in range(4):
            px[rnd.randrange(16), rnd.randrange(16)] = mix(top, (0, 0, 0), 0.4) + (255,)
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


def tint(img, dark, light):
    """Recolours by brightness onto a dark..light ramp (keeps the shading)."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            l = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
            px[x, y] = mix(dark, light, min(1.0, l * 1.15)) + (a,)
    return out


def build_styles(raw, out_dir, find):
    """Writes atlas_<style>.png for every style but the classic dungeon one."""
    made = {}
    # rock styles stand as real walls: the dungeon's stone faces, tinted per style
    dun = Image.open(os.path.join(out_dir, "dungeon_atlas.png")).convert("RGBA")
    stone = [dun.crop((c * T, T, c * T + T, 2 * T)) for c in (0, 4, 8)]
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
        "rock": ({"top": (58, 56, 64), "void": (14, 12, 20), "void_kind": "rocktop", "rim": (70, 72, 80), "rim_dark": (22, 20, 28)},
                 [tint(f, (26, 26, 34), (150, 148, 160)) for f in stone],
                 [tile(rock, 2, 9), tile(rock, 25, 22), tile(rock, 24, 22), tile(rock, 23, 22)], (110, 106, 92), (186, 180, 158)),
        "flesh": ({"top": (86, 40, 40), "void": (34, 12, 18), "void_kind": "rocktop", "rim": (120, 52, 48), "rim_dark": (40, 12, 16)},
                  [tint(f, (50, 16, 22), (200, 110, 100)) for f in stone],
                  [tile(flesh, 3, 2)] * 4, (150, 96, 78), (232, 186, 150)),
        "forest": ({"void": (18, 30, 22), "void_kind": "canopy", "leaves": [(24, 42, 28), (32, 56, 34), (44, 72, 40)],
                    "rim": (46, 80, 44), "rim_hi": (70, 112, 58), "rim_dark": (16, 26, 18), "jagged": True},
                   None, [tile(grass, 3, 20)] * 4, (40, 84, 50), (120, 178, 96)),
        # variants: same walls or cliffs, a different ground and void
        "snow": ({"top": (150, 164, 186), "void": (10, 14, 26), "void_kind": "rocktop", "rim": (200, 214, 230), "rim_dark": (30, 36, 52)},
                 [tint(f, (36, 50, 74), (206, 222, 240)) for f in stone],
                 [tile(grass, 10, 14)] * 4, (170, 182, 200), (255, 255, 255)),
        "ash": ({"top": (70, 52, 44), "void": (20, 10, 8), "void_kind": "rocktop", "rim": (96, 70, 56), "rim_dark": (26, 14, 10)},
                [tint(f, (34, 20, 16), (168, 110, 80)) for f in stone],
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
    # shade under the bank, base, glint: water matches the fishing pools
    "water": ((31, 64, 116), (43, 90, 150), (140, 204, 255)),
    "lava": ((150, 40, 20), (226, 96, 30), (255, 210, 90)),
    "blood": ((70, 8, 18), (120, 20, 32), (200, 70, 80)),
    "void": ((12, 8, 22), (34, 20, 60), (150, 110, 230)),
    "ice": ((120, 160, 190), (170, 206, 228), (236, 248, 255)),
    "slime": ((40, 70, 30), (70, 112, 40), (170, 210, 90)),
}


def build_liquids(out_dir, bridges_png=None):
    """liquids.png: one row per liquid, 4 frames open + 4 frames bank (floor
    above). Still water like the fishing pools: flat colour, drifting glints,
    a stone lip and shade under the bank. Row after the liquids: bridge tiles
    h-top, h-bottom, v-left, v-right (wooden bridge from the CraftPix pack)."""
    names = list(LIQUIDS)
    img = Image.new("RGBA", (8 * T, (len(names) + 1) * T), (0, 0, 0, 0))
    for r, name in enumerate(names):
        deep, mid, hi = LIQUIDS[name]
        for f in range(4):
            for bank in (0, 1):
                t = Image.new("RGBA", (T, T), mid + (255,))
                px = t.load()
                rnd = random.Random(r * 7 + 3)
                for k in range(3):
                    y = 2 + k * 5 + rnd.randrange(2)
                    x0 = (rnd.randrange(16) + f * (1 + k)) % 16
                    w = 3 + (k % 2) * 2
                    for d in range(w):
                        px[(x0 + d) % 16, y] = mix(mid, hi, 0.6) + (255,)
                if bank:
                    lip, lip_hi, line = (110, 120, 148), (154, 163, 189), (29, 28, 43)
                    for x in range(T):
                        px[x, 0] = lip_hi + (255,)
                        px[x, 1] = lip + (255,)
                        px[x, 2] = line + (255,)
                        for y in range(3, 7):
                            px[x, y] = deep + (255,)
                img.paste(t, ((f + 4 * bank) * T, r * T))
    row = len(names) * T
    if bridges_png and os.path.exists(bridges_png):
        src = Image.open(bridges_png).convert("RGBA")
        cut = src.crop((268, 350, 420, 395))
        seg = Image.new("RGBA", (T, 32), (0, 0, 0, 0))
        seg.paste(cut.crop((65, 8, 81, 18)), (0, 0))      # top rail
        seg.paste(cut.crop((65, 18, 81, 30)), (0, 10))    # planks
        seg.paste(cut.crop((65, 30, 81, 40)), (0, 22))    # bottom rail
        img.paste(seg.crop((0, 0, T, T)), (0, row))
        img.paste(seg.crop((0, T, T, 2 * T)), (T, row))
        vert = seg.rotate(90, expand=True)              # 32 x 16
        img.paste(vert.crop((0, 0, T, T)), (2 * T, row))
        img.paste(vert.crop((T, 0, 2 * T, T)), (3 * T, row))
    img.save(os.path.join(out_dir, "liquids.png"))
    return names


# ------------------------------------------------------------- floor decals

DECAL_SETS = {
    # style -> decal family
    "dungeon": "stone", "temple": "sand", "desert": "sand", "manor": "manor", "forest": "leaf", "swamp": "leaf",
    "rock": "rock", "snow": "snow", "ash": "ash", "flesh": "flesh",
}


def _decals(family, rnd):
    from PIL import ImageDraw
    out = []

    def new(w=16, h=16):
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    def pebbles(cols, n=4):
        im, d = new()
        for _ in range(n):
            x, y, r = rnd.randrange(2, 13), rnd.randrange(3, 13), rnd.choice((1, 1, 2))
            c = rnd.choice(cols)
            d.ellipse((x - r, y - r, x + r, y + r), fill=c + (255,))
            d.point((x - r + 1, y - r + 1) if r > 1 else (x, y), fill=mix(c, (255, 255, 255), 0.35) + (255,))
            d.point((x, y + r), fill=mix(c, (0, 0, 0), 0.45) + (200,))
        return im

    def crack(col):
        im, d = new()
        x, y = rnd.randrange(3, 13), 1
        for _ in range(9):
            nx, ny = max(0, min(15, x + rnd.choice((-2, -1, 1, 2)))), y + rnd.randrange(1, 3)
            d.line((x, y, nx, ny), fill=col + (220,))
            if rnd.random() < 0.3:
                d.line((nx, ny, nx + rnd.choice((-3, 3)), ny + 1), fill=col + (160,))
            x, y = nx, ny
            if y > 14:
                break
        return im

    def blob(col, hi, w=16, h=12, alpha=170):
        im, d = new(w, h)
        for _ in range(5):
            cx, cy = rnd.randrange(3, w - 3), rnd.randrange(3, h - 2)
            rx, ry = rnd.randrange(2, 5), rnd.randrange(1, 3)
            d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col + (alpha,))
        d.point((rnd.randrange(3, w - 3), rnd.randrange(2, h - 3)), fill=hi + (255,))
        d.point((rnd.randrange(3, w - 3), rnd.randrange(2, h - 3)), fill=hi + (255,))
        return im

    def tufts(cols, n=3):
        im, d = new()
        for _ in range(n):
            x, y = rnd.randrange(3, 13), rnd.randrange(8, 15)
            c = rnd.choice(cols)
            for dx, h in ((-1, 3), (0, 5), (1, 4), (2, 2)):
                d.line((x + dx, y, x + dx + rnd.choice((-1, 0, 1)), y - h), fill=c + (255,))
        return im

    def dots(cols, n=8):
        im, d = new()
        for _ in range(n):
            d.point((rnd.randrange(1, 15), rnd.randrange(1, 15)), fill=rnd.choice(cols) + (255,))
        return im

    def lines(col, n=3, wavy=True):
        im, d = new()
        for k in range(n):
            y = 3 + k * 4 + rnd.randrange(0, 2)
            pts = [(x, y + (1 if wavy and (x // 3) % 2 else 0)) for x in range(1, 15)]
            d.line(pts, fill=col + (150,))
        return im

    def bones():
        im, d = new()
        bone = (220, 212, 190)
        x, y = rnd.randrange(3, 8), rnd.randrange(5, 11)
        d.line((x, y, x + 7, y - 3), fill=bone + (255,), width=1)
        for px, py in ((x, y), (x + 7, y - 3)):
            d.ellipse((px - 1, py - 1, px + 1, py + 1), fill=bone + (255,))
        d.point((x + 3, y + 3), fill=bone + (255,))
        d.point((x + 5, y + 4), fill=bone + (255,))
        return im

    def leaves(cols, n=4):
        im, d = new()
        for _ in range(n):
            x, y = rnd.randrange(2, 13), rnd.randrange(2, 13)
            c = rnd.choice(cols)
            d.polygon([(x, y), (x + 2, y - 1), (x + 3, y + 1), (x + 1, y + 2)], fill=c + (255,))
            d.point((x + 1, y), fill=mix(c, (0, 0, 0), 0.4) + (255,))
        return im

    def rug():
        im, d = new(48, 32)
        base, border, pat = (120, 30, 40), (200, 160, 70), (160, 50, 60)
        d.rectangle((1, 1, 46, 30), fill=base + (235,))
        d.rectangle((1, 1, 46, 30), outline=border + (255,))
        d.rectangle((4, 4, 43, 27), outline=border + (200,))
        for i in range(6, 42, 6):
            d.polygon([(i, 16), (i + 3, 12), (i + 6, 16), (i + 3, 20)], fill=pat + (255,))
        for i in range(2, 46, 3):
            d.point((i, 0), fill=border + (255,))
            d.point((i, 31), fill=border + (255,))
        return im

    if family == "stone":
        out += [pebbles([(110, 112, 130), (90, 92, 110)]), crack((40, 38, 52)), crack((50, 48, 64)),
                blob((60, 80, 100), (140, 170, 200), alpha=120), tufts([(60, 110, 60), (80, 130, 70)], 2), bones(),
                dots([(70, 120, 70), (90, 140, 80), (60, 90, 60)], 10), pebbles([(130, 126, 120)], 3)]
    elif family == "sand":
        out += [lines((180, 150, 100)), lines((170, 140, 92), 2), pebbles([(160, 140, 110), (130, 110, 90)]),
                crack((120, 96, 70)), tufts([(150, 150, 80), (120, 130, 70)], 2), bones(),
                blob((150, 120, 80), (200, 180, 130), alpha=110), dots([(200, 170, 110), (120, 100, 70)], 12)]
    elif family == "manor":
        out += [rug(), blob((90, 20, 30), (150, 40, 50), alpha=150), crack((60, 44, 34)), pebbles([(200, 200, 210)], 3),
                dots([(230, 220, 200), (200, 190, 170)], 6), lines((90, 70, 50), 2, False)]
    elif family == "leaf":
        out += [tufts([(70, 130, 60), (90, 150, 70), (50, 110, 50)], 4), tufts([(110, 150, 70), (70, 120, 60)], 3),
                leaves([(190, 90, 40), (210, 150, 50), (140, 60, 40)]), leaves([(90, 150, 60), (60, 120, 50)]),
                dots([(240, 220, 90), (230, 120, 160), (250, 250, 240), (150, 120, 230)], 6),
                pebbles([(110, 104, 90), (90, 86, 74)], 3), blob((40, 70, 40), (90, 130, 70), alpha=150)]
    elif family == "rock":
        out += [pebbles([(120, 116, 102), (96, 92, 80)], 5), crack((60, 56, 50)), crack((70, 66, 58)), bones(),
                dots([(150, 146, 130), (90, 86, 76)], 10), tufts([(110, 100, 70)], 2)]
    elif family == "snow":
        out += [blob((236, 244, 252), (255, 255, 255), alpha=230), blob((200, 228, 246), (240, 250, 255), alpha=170),
                pebbles([(170, 186, 204), (140, 156, 176)], 3), crack((150, 170, 196)),
                dots([(255, 255, 255), (210, 230, 250)], 12), lines((210, 226, 240), 2)]
    elif family == "ash":
        out += [dots([(255, 140, 40), (255, 200, 80), (200, 70, 30)], 7), blob((70, 64, 62), (120, 110, 104), alpha=200),
                crack((255, 110, 40)), crack((40, 26, 20)), pebbles([(60, 50, 46), (90, 76, 70)], 4), bones()]
    elif family == "flesh":
        out += [crack((150, 30, 40)), crack((120, 20, 34)), blob((120, 20, 30), (200, 60, 70), alpha=180),
                dots([(230, 200, 120), (200, 60, 70)], 8), pebbles([(220, 170, 140), (180, 110, 100)], 4), bones()]
    return out


def build_decals(out_dir):
    """decals_<family>.png strips + their rects (for atlas.json)."""
    rnd = random.Random(42)
    rects = {}
    for fam in sorted(set(DECAL_SETS.values())):
        imgs = _decals(fam, rnd)
        w = sum(i.width for i in imgs) + len(imgs)
        h = max(i.height for i in imgs)
        sheet = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        x = 0
        rr = []
        for im in imgs:
            sheet.paste(im, (x, 0))
            rr.append([x, 0, im.width, im.height])
            x += im.width + 1
        sheet.save(os.path.join(out_dir, f"decals_{fam}.png"))
        rects[fam] = rr
    return rects


# ------------------------------------------------------------- terrain blends
# A second ground (mud, moss, dirt path, ice, cobble, cracked lava...) laid in
# natural patches with a corner-based autotile: 16 tiles per style, index =
# corners that are "second ground" (1 TL, 2 TR, 4 BL, 8 BR).

def _second_ground(style, atlas, grass, rock, temple, manor, rnd):
    def tint(img, k, add=(0, 0, 0)):
        out = img.copy()
        px = out.load()
        for y in range(T):
            for x in range(T):
                r, g, b, a = px[x, y]
                px[x, y] = (min(255, int(r * k[0]) + add[0]), min(255, int(g * k[1]) + add[1]), min(255, int(b * k[2]) + add[2]), 255)
        return out

    def with_specks(img, cols, n=10):
        out = img.copy()
        px = out.load()
        for _ in range(n):
            px[rnd.randrange(16), rnd.randrange(16)] = rnd.choice(cols) + (255,)
        return out

    if style == "dungeon":
        return with_specks(tint(tile(grass, 10, 26), (0.55, 0.6, 0.55)), [(60, 90, 50), (80, 110, 60), (40, 60, 36)], 18)
    if style in ("temple", "desert"):
        return tile(temple, 6, 13) if style == "temple" else tile(grass, 10, 8)
    if style == "manor":
        return tile(manor, 7, 10)
    if style == "forest":
        return tile(grass, 10, 2)
    if style == "swamp":
        return with_specks(tint(tile(grass, 3, 26), (0.8, 0.85, 0.7)), [(40, 70, 40), (90, 110, 60)], 8)
    if style == "rock":
        return tile(rock, 5, 13)
    if style == "snow":
        return with_specks(tint(tile(grass, 10, 14), (0.78, 0.9, 1.0)), [(255, 255, 255), (150, 200, 240)], 14)
    if style == "ash":
        img = tint(tile(grass, 10, 2), (0.42, 0.36, 0.34))
        px = img.load()
        for _ in range(2):   # two short glowing cracks in dark basalt
            x, y = rnd.randrange(3, 13), rnd.randrange(3, 13)
            for _ in range(7):
                px[x, y] = (200, 84, 30, 255)
                x = max(1, min(14, x + rnd.choice((-1, 1))))
                y = max(1, min(14, y + rnd.choice((-1, 0, 1))))
        return with_specks(img, [(255, 170, 60), (70, 56, 52), (40, 30, 28)], 10)
    if style == "flesh":
        return with_specks(tint(atlas.crop((0, 0, T, T)), (0.7, 0.55, 0.55)), [(150, 30, 40), (200, 70, 80), (110, 20, 30)], 16)
    return atlas.crop((5 * T, 0, 6 * T, T))


def build_terrain(raw, tiles_dir, find):
    temple = Image.open(find(raw, "Walls_floor.png")).convert("RGBA")
    manor = Image.open(os.path.join(raw, "main-characters-home-free-top-down-pixel-art-asset", "PNG", "walls_floor.png")).convert("RGBA")
    rock = Image.open(find(raw, "Ground_rocks.png")).convert("RGBA")
    grass = Image.open(find(raw, "Ground_grass.png")).convert("RGBA")
    noise = [[0.0] * T for _ in range(T)]
    rn = random.Random(3)
    for y in range(T):
        for x in range(T):
            noise[y][x] = rn.uniform(-0.22, 0.22)
    for style in ["dungeon", "temple", "manor", "forest", "swamp", "desert", "rock", "snow", "ash", "flesh"]:
        path = os.path.join(tiles_dir, "dungeon_atlas.png" if style == "dungeon" else f"atlas_{style}.png")
        atlas = Image.open(path).convert("RGBA")
        prim = atlas.crop((0, 0, T, T))
        out = Image.new("RGBA", (16 * T, 3 * T), (0, 0, 0, 0))
        for var in range(3):   # three variants so big patches do not tile visibly
          sec = _second_ground(style, atlas, grass, rock, temple, manor, random.Random(len(style) * 7 + var))
          if var:
              sec = sec.transpose(Image.FLIP_LEFT_RIGHT if var == 1 else Image.FLIP_TOP_BOTTOM)
          rim = mix(sec.getpixel((8, 8))[:3], (0, 0, 0), 0.4)
          for m in range(16):
            t = Image.new("RGBA", (T, T), (0, 0, 0, 0))
            tl, tr, bl, br = m & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1
            sp, op = sec.load(), t.load()
            for y in range(T):
                for x in range(T):
                    u, v = (x + 0.5) / T, (y + 0.5) / T
                    w = tl * (1 - u) * (1 - v) + tr * u * (1 - v) + bl * (1 - u) * v + br * u * v
                    # wobble the edge, but not on the tile border so tiles meet cleanly
                    edge = min(x, y, T - 1 - x, T - 1 - y)
                    wv = w + noise[y][x] * min(1.0, edge / 3.0)
                    if wv > 0.5:
                        op[x, y] = sp[x, y]
                    elif wv > 0.42:
                        op[x, y] = rim + (150,)
            out.paste(t, (m * T, var * T))
        out.save(os.path.join(tiles_dir, f"terrain_{style}.png"))
