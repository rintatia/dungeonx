"""Costumes for the base heroes: the CraftPix base bodies come bare, so a
costume is painted onto every frame of every animation by body region.
Skin pixels in the torso become a tunic, the waist row a belt, the legs
trousers or a skirt, the feet boots, and the top of the head hair (more of
it from behind and from the side). Shading carries over: each skin step maps
to a cloth step, so the art keeps its light. The dark outline stays.
"""
import os

from PIL import Image

FRAME = 64
ROWS = ["down", "left", "right", "up"]   # sheet rows, as in SpriteLib.HERO_DIRS

SKIN = {
    "male": [(255, 232, 206), (250, 214, 180), (228, 176, 146), (200, 142, 120), (150, 98, 90)],
    "female": [(255, 234, 212), (250, 216, 190), (228, 180, 160), (200, 146, 134), (150, 100, 98)],
}


def ramp(c):
    def mix(a, b, t):
        return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
    return [mix(c, (255, 240, 210), 0.35), mix(c, (255, 240, 210), 0.15), c, mix(c, (20, 12, 30), 0.3), mix(c, (20, 12, 30), 0.55)]


COSTUMES = {
    # name: per hero: tunic, belt, legs, boots, hair, skirt (legs share the tunic colour down to the knee)
    "adventurer": {
        "male": {"tunic": (52, 96, 120), "belt": (120, 80, 40), "legs": (86, 64, 52), "boots": (70, 44, 32), "hair": (96, 60, 36), "skirt": False, "scarf": (196, 52, 48)},
        "female": {"tunic": (130, 46, 70), "belt": (210, 170, 70), "legs": (60, 52, 72), "boots": (78, 48, 36), "hair": (196, 110, 60), "skirt": True, "scarf": (60, 150, 170)},
    },
    # quest rewards
    "ranger": {
        "male": {"tunic": (62, 104, 58), "belt": (96, 70, 40), "legs": (84, 74, 56), "boots": (60, 44, 30), "hair": (96, 60, 36), "skirt": False, "scarf": (110, 90, 50)},
        "female": {"tunic": (70, 116, 64), "belt": (110, 80, 44), "legs": (84, 74, 56), "boots": (60, 44, 30), "hair": (196, 110, 60), "skirt": False},
    },
    "noble": {
        "male": {"tunic": (40, 56, 120), "belt": (220, 180, 80), "legs": (226, 220, 206), "boots": (50, 40, 60), "hair": (96, 60, 36), "skirt": False, "circlet": (240, 200, 80)},
        "female": {"tunic": (226, 222, 236), "belt": (90, 120, 210), "legs": (70, 80, 140), "boots": (50, 40, 60), "hair": (196, 110, 60), "skirt": True, "circlet": (240, 200, 80)},
    },
    "champion": {
        "male": {"tunic": (160, 30, 40), "belt": (230, 190, 70), "legs": (60, 40, 40), "boots": (40, 30, 30), "hair": (96, 60, 36), "skirt": False, "scarf": (230, 190, 70)},
        "female": {"tunic": (210, 170, 60), "belt": (160, 30, 40), "legs": (80, 30, 40), "boots": (40, 30, 30), "hair": (196, 110, 60), "skirt": True, "scarf": (160, 30, 40)},
    },
}

## The ten heroes you can start as: each is a base body with its own look.
CHARACTERS = {
    "c_kael": {"male": {"tunic": (52, 96, 120), "belt": (120, 80, 40), "legs": (86, 64, 52), "boots": (70, 44, 32), "hair": (96, 60, 36), "skirt": False, "scarf": (196, 52, 48)}},
    "c_rhys": {"male": {"tunic": (150, 40, 50), "belt": (200, 170, 80), "legs": (70, 70, 80), "boots": (40, 36, 40), "hair": (34, 28, 34), "skirt": False, "hair_style": "short"}},
    "c_orin": {"male": {"tunic": (80, 50, 130), "belt": (210, 180, 90), "legs": (50, 40, 70), "boots": (40, 30, 50), "hair": (226, 228, 238), "skirt": False, "scarf": (60, 170, 180)}},
    "c_bram": {"male": {"tunic": (70, 110, 60), "belt": (110, 80, 44), "legs": (90, 70, 50), "boots": (60, 44, 30), "hair": (190, 70, 40), "skirt": False, "scarf": (130, 96, 50)}},
    "c_sol": {"male": {"tunic": (220, 214, 190), "belt": (200, 160, 60), "legs": (120, 110, 90), "boots": (80, 60, 40), "hair": (240, 206, 110), "skirt": False, "hair_style": "short", "circlet": (240, 200, 80)}},
    "c_lyra": {"female": {"tunic": (130, 46, 70), "belt": (210, 170, 70), "legs": (60, 52, 72), "boots": (78, 48, 36), "hair": (196, 110, 60), "skirt": True, "scarf": (60, 150, 170)}},
    "c_nyx": {"female": {"tunic": (60, 40, 80), "belt": (150, 40, 60), "legs": (40, 34, 50), "boots": (30, 26, 34), "hair": (34, 28, 44), "skirt": False, "scarf": (170, 40, 60)}},
    "c_mirae": {"female": {"tunic": (230, 228, 240), "belt": (90, 130, 210), "legs": (80, 100, 170), "boots": (60, 60, 90), "hair": (240, 150, 190), "skirt": True, "circlet": (240, 200, 80)}},
    "c_vex": {"female": {"tunic": (50, 50, 58), "belt": (150, 60, 50), "legs": (70, 50, 40), "boots": (40, 30, 26), "hair": (200, 206, 222), "skirt": False, "hair_style": "short", "scarf": (190, 50, 50)}},
    "c_sera": {"female": {"tunic": (80, 130, 70), "belt": (190, 160, 80), "legs": (100, 80, 50), "boots": (70, 50, 30), "hair": (240, 210, 120), "skirt": True, "circlet": (120, 200, 110)}},
}
COSTUMES.update(CHARACTERS)


## Town people: unarmed bodies, one look each. name: (hero, spec)
NPC_LOOKS = {
    "elder": ("female", {"tunic": (70, 90, 150), "belt": (200, 190, 160), "legs": (60, 70, 120), "boots": (60, 50, 50), "hair": (226, 226, 232), "skirt": True}),
    "guildmaster": ("male", {"tunic": (120, 36, 44), "belt": (60, 40, 30), "legs": (60, 56, 64), "boots": (44, 34, 30), "hair": (150, 150, 160), "skirt": False, "hair_style": "short"}),
    "grocer": ("female", {"tunic": (90, 140, 70), "belt": (230, 220, 190), "legs": (110, 80, 60), "boots": (80, 54, 40), "hair": (120, 70, 40), "skirt": True}),
    "barkeep": ("male", {"tunic": (210, 200, 180), "belt": (110, 70, 40), "legs": (90, 64, 44), "boots": (60, 40, 30), "hair": (60, 40, 30), "skirt": False, "hair_style": "short"}),
    "alchemist": ("female", {"tunic": (100, 60, 140), "belt": (200, 160, 70), "legs": (60, 44, 80), "boots": (50, 40, 50), "hair": (40, 34, 48), "skirt": True}),
    "smith": ("male", {"tunic": (70, 70, 78), "belt": (120, 80, 40), "legs": (60, 50, 44), "boots": (40, 32, 28), "hair": (40, 32, 28), "skirt": False}),
    "fisher": ("male", {"tunic": (210, 170, 60), "belt": (70, 60, 50), "legs": (50, 80, 110), "boots": (50, 60, 60), "hair": (170, 120, 70), "skirt": False}),
    "trader": ("male", {"tunic": (130, 50, 120), "belt": (230, 190, 80), "legs": (70, 40, 70), "boots": (60, 40, 30), "hair": (30, 24, 28), "skirt": False}),
}


def build_npcs(char_dir):
    """Dresses the unarmed bodies (characters/<hero>_unarmed) as town people:
    characters/npc_<name>/idle.png and walk.png."""
    for name, (hero, spec) in NPC_LOOKS.items():
        src = os.path.join(char_dir, f"{hero}_unarmed")
        dst = os.path.join(char_dir, f"npc_{name}")
        os.makedirs(dst, exist_ok=True)
        meas = measure(None, hero)
        for f in ("idle.png", "walk.png"):
            sheet = Image.open(os.path.join(src, f)).convert("RGBA")
            for r in range(sheet.height // FRAME):
                for c in range(sheet.width // FRAME):
                    box = (c * FRAME, r * FRAME, c * FRAME + FRAME, r * FRAME + FRAME)
                    fr = sheet.crop(box)
                    dress_frame(fr, hero, r, spec, meas)
                    sheet.paste(fr, box)
            sheet.save(os.path.join(dst, f))


def _body(img, skin):
    px = img.load()
    out = [(x, y) for y in range(FRAME) for x in range(FRAME)
           if px[x, y][3] == 255 and (px[x, y][:3] in skin or px[x, y][:3] in [(85, 45, 36), (89, 49, 46)])]
    return out


def measure(idle, hero):
    """Body proportions of the CraftPix base heroes, measured from their idle
    frames (rows from the top of the figure): head 0-11, neck 11, torso to
    the waist at 17, legs below, feet on the last rows. Same for every facing."""
    rel = {"neck_rel": 11, "waist_rel": 17, "knee_rel": 19}
    return {d: rel for d in ROWS}


def dress_frame(img, hero, row, spec, meas=None):
    px = img.load()
    skin = SKIN[hero]
    body = [(x, y) for y in range(FRAME) for x in range(FRAME)
            if px[x, y][3] == 255 and px[x, y][:3] in skin or (px[x, y][3] == 255 and px[x, y][:3] in [(85, 45, 36), (89, 49, 46)])]
    if not body:
        return
    ys = [p[1] for p in body]
    xs = [p[0] for p in body]
    top, bot = min(ys), max(ys)
    cx = (min(xs) + max(xs)) / 2.0
    h = bot - top + 1
    mm = meas[ROWS[row]]
    head_end = top + mm["neck_rel"] + 1
    waist = top + mm["waist_rel"]
    feet = bot - 1
    knee = top + mm["knee_rel"]
    ramps = {k: ramp(spec[k]) for k in ("tunic", "belt", "legs", "boots", "hair")}
    dirn = ROWS[row]
    for y in range(top, bot + 1):
        for x in range(FRAME):
            p = px[x, y]
            if p[3] != 255 or p[:3] not in skin:
                continue
            i = skin.index(p[:3])
            part = None
            if y < head_end:
                hy = (y - top) / max(1, head_end - top)
                back = (dirn == "left" and x > cx) or (dirn == "right" and x < cx)
                if dirn == "up" and hy < 0.92 or hy < 0.36 or (back and hy < 0.8):
                    part = "hair"
            elif y == waist:
                part = "belt"
            elif y < waist:
                part = "tunic"
            elif y >= feet:
                part = "boots"
            else:
                part = "tunic" if spec["skirt"] and y < knee else "legs"
            if part:
                px[x, y] = ramps[part][i] + (255,)
        # a gold buckle in the middle of the belt, seen from the front
    if dirn == "down":
        bx = int(round(cx))
        if px[bx, waist][3] == 255 and px[bx, waist][:3] in ramps["belt"]:
            px[bx, waist] = (240, 200, 90, 255)
    style = spec.get("hair_style", "long" if hero == "female" else "spiky")
    add_hair(img, top, head_end, cx, dirn, style, ramps["hair"])
    if spec.get("scarf"):
        add_scarf(img, head_end + (1 if hero == "female" else 0), cx, dirn, ramp(spec["scarf"]), ramps["hair"])
    if spec.get("circlet"):
        add_circlet(img, top, cx, dirn, spec["circlet"])


OUTLINE = (40, 24, 30)


def _head_span(px, y, cx):
    """Leftmost and rightmost opaque pixel of the head on row y (near cx)."""
    l = r = None
    for x in range(int(cx) - 12, int(cx) + 13):
        if 0 <= x < FRAME and px[x, y][3] > 0:
            if l is None:
                l = x
            r = x
    return l, r


def _paint(img, pts, hr, top_y, h):
    """Fills pts with the hair ramp (lighter on top) and outlines them."""
    px = img.load()
    pts = {(x, y) for x, y in pts if 0 <= x < FRAME and 0 <= y < FRAME}
    placed = set()
    for (x, y) in pts:
        if px[x, y][3] == 0 or px[x, y][:3] in hr or px[x, y][:3] == OUTLINE:
            k = (y - top_y) / max(1, h)
            step = 1 if k < 0.25 else (2 if k < 0.6 else 3)
            if (x + y) % 5 == 0 and step > 1:
                step -= 1
            px[x, y] = hr[step] + (255,)
            placed.add((x, y))
    for (x, y) in placed:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if 0 <= q[0] < FRAME and 0 <= q[1] < FRAME and q not in placed and px[q][3] == 0:
                px[q] = OUTLINE + (255,)


def add_hair(img, top, head_end, cx, dirn, style, hr):
    """Real hair with volume: the base heads are bald, so this draws hair
    that sticks out of the skull outline, per facing and per frame."""
    px = img.load()
    ht = top - 1                      # first row of the head outline
    l0, r0 = _head_span(px, top + 3, cx)
    if l0 is None:
        return
    H = head_end - ht
    pts = []
    c = int(round(cx))
    back = 1 if dirn == "left" else (-1 if dirn == "right" else 0)
    # volume on top: one row over the skull, a little wider
    for x in range(l0 + 1, r0):
        pts.append((x, ht - 1))
    for x in range(l0, r0 + 1):
        pts.append((x, ht))
    for y in range(ht, ht + int(H * 0.45)):
        l, r = _head_span(px, y, cx)
        if l is not None:
            pts += [(l - 1, y), (r + 1, y)]
    if style == "spiky":
        tips = [l0 + 1, c - 1, c + 2, r0 - 1] if dirn in ("down", "up") else [l0 + 2, c, r0 - 1]
        for i, tx in enumerate(tips):
            hgt = 3 if i % 2 == 0 else 2
            for k in range(hgt):
                pts.append((tx + (back if back else (-1 if tx < c else 1)) * (k // 2), ht - 2 - k))
                pts.append((tx + 1, ht - 2 - k + 1))
        if back:                      # swept back over the ear
            bx = r0 + 1 if back > 0 else l0 - 1
            for y in range(ht + 1, ht + int(H * 0.7)):
                pts += [(bx, y), (bx + back, y - 1)]
    elif style == "long":             # long hair: down past the shoulders
        drop = head_end + 7
        if dirn == "down":
            for y in range(ht + 2, drop):
                for k in range(3):
                    pts += [(l0 - 1 + k, y), (r0 + 1 - k, y)]
        elif dirn == "up":
            for y in range(ht, drop + 2):
                for x in range(l0, r0 + 1):
                    pts.append((x, y))
        else:                         # ponytail behind
            bx = r0 if back > 0 else l0
            for y in range(ht + 2, drop + 3):
                sway = (y - ht) // 5
                for k in range(3):
                    pts.append((bx + back * (1 + k + sway), y))
    _paint(img, pts, hr, ht - 3, H + 4)


def add_scarf(img, head_end, cx, dirn, sr, hr=()):
    """A scarf at the neck with its end flying behind (never over the hair)."""
    px = img.load()
    y = head_end
    xs = [x for x in range(int(cx) - 8, int(cx) + 9) if px[x, y][3] > 0 and px[x, y][:3] not in hr and px[x, y][:3] != OUTLINE]
    if not xs:
        return
    l, r = min(xs), max(xs)
    pts = [(x, y) for x in range(l, r + 1)] + [(x, y + 1) for x in range(l + 1, r)]
    back = 1 if dirn == "left" else (-1 if dirn == "right" else 0)
    if back:
        bx = r if back > 0 else l
        pts += [(bx + back * k, y + 1 + k // 2) for k in range(1, 6)] + [(bx + back * k, y + 2 + k // 2) for k in range(1, 5)]
    elif dirn == "down":
        pts += [(int(cx) + 2, y + 2), (int(cx) + 2, y + 3), (int(cx) + 3, y + 3), (int(cx) + 3, y + 4)]
    else:
        pts += [(int(cx) - 1, y + 2), (int(cx) - 1, y + 3), (int(cx), y + 4)]
    placed = set()
    for (x, yy) in pts:
        if 0 <= x < FRAME and 0 <= yy < FRAME:
            px[x, yy] = sr[1 if yy == y else 2] + (255,)
            placed.add((x, yy))
    for (x, yy) in placed:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, yy + dy)
            if 0 <= q[0] < FRAME and 0 <= q[1] < FRAME and q not in placed and px[q][3] == 0:
                px[q] = OUTLINE + (255,)


def add_circlet(img, top, cx, dirn, col):
    """A thin gold band across the brow."""
    px = img.load()
    y = top + 2
    l, r = _head_span(px, y, cx)
    if l is None:
        return
    for x in range(l + 1, r):
        if px[x, y][3] > 0:
            px[x, y] = col + (255,)
    if dirn == "down":
        px[int(round(cx)), y - 1] = (120, 200, 255, 255)


def build(char_dir):
    """Writes characters/<hero>_<costume>/<anim>.png next to the base sheets."""
    for name, per_hero in COSTUMES.items():
        for hero, spec in per_hero.items():
            src = os.path.join(char_dir, hero)
            dst = os.path.join(char_dir, f"{hero}_{name}")
            os.makedirs(dst, exist_ok=True)
            meas = measure(Image.open(os.path.join(src, "idle.png")).convert("RGBA"), hero)
            for f in sorted(os.listdir(src)):
                if not f.endswith(".png"):
                    continue
                sheet = Image.open(os.path.join(src, f)).convert("RGBA")
                for r in range(sheet.height // FRAME):
                    for c in range(sheet.width // FRAME):
                        box = (c * FRAME, r * FRAME, c * FRAME + FRAME, r * FRAME + FRAME)
                        fr = sheet.crop(box)
                        dress_frame(fr, hero, r, spec, meas)
                        sheet.paste(fr, box)
                sheet.save(os.path.join(dst, f))
