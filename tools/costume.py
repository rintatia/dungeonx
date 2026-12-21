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
    "male": [(255, 242, 230), (255, 230, 212), (245, 204, 184), (222, 170, 152), (176, 120, 112)],
    "female": [(255, 244, 236), (255, 232, 218), (246, 208, 194), (226, 174, 164), (180, 124, 120)],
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
    "c_orin": {"male": {"tunic": (80, 50, 130), "belt": (210, 180, 90), "legs": (50, 40, 70), "boots": (40, 30, 50), "hair": (226, 228, 238), "skirt": False, "scarf": (60, 170, 180), "weapon": "staff"}},
    "c_bram": {"male": {"tunic": (70, 110, 60), "belt": (110, 80, 44), "legs": (90, 70, 50), "boots": (60, 44, 30), "hair": (190, 70, 40), "skirt": False, "scarf": (130, 96, 50), "weapon": "spear"}},
    "c_sol": {"male": {"tunic": (220, 214, 190), "belt": (200, 160, 60), "legs": (120, 110, 90), "boots": (80, 60, 40), "hair": (240, 206, 110), "skirt": False, "hair_style": "short", "circlet": (240, 200, 80), "weapon": "hammer"}},
    "c_lyra": {"female": {"tunic": (130, 46, 70), "belt": (210, 170, 70), "legs": (60, 52, 72), "boots": (78, 48, 36), "hair": (196, 110, 60), "skirt": True, "scarf": (60, 150, 170), "weapon": "spear"}},
    "c_nyx": {"female": {"tunic": (60, 40, 80), "belt": (150, 40, 60), "legs": (40, 34, 50), "boots": (30, 26, 34), "hair": (34, 28, 44), "skirt": False, "scarf": (170, 40, 60), "weapon": "dagger"}},
    "c_mirae": {"female": {"tunic": (230, 228, 240), "belt": (90, 130, 210), "legs": (80, 100, 170), "boots": (60, 60, 90), "hair": (240, 150, 190), "skirt": True, "circlet": (240, 200, 80), "weapon": "holy"}},
    "c_vex": {"female": {"tunic": (50, 50, 58), "belt": (150, 60, 50), "legs": (70, 50, 40), "boots": (40, 30, 26), "hair": (200, 206, 222), "skirt": False, "hair_style": "short", "scarf": (190, 50, 50), "weapon": "dagger"}},
    "c_sera": {"female": {"tunic": (80, 130, 70), "belt": (190, 160, 80), "legs": (100, 80, 50), "boots": (70, 50, 30), "hair": (240, 210, 120), "skirt": True, "circlet": (120, 200, 110), "weapon": "staff"}},
    "c_pippa": {"female": {"tunic": (90, 50, 130), "belt": (220, 180, 70), "legs": (60, 40, 90), "boots": (50, 30, 50), "hair": (150, 220, 190), "skirt": True, "hair_style": "twin", "hat": (70, 40, 110), "eyes": (240, 190, 60), "weapon": "hexstaff"}},
    "c_rosa": {"female": {"tunic": (110, 112, 128), "belt": (180, 30, 50), "legs": (70, 70, 84), "boots": (40, 36, 44), "hair": (214, 216, 228), "skirt": True, "hair_style": "verylong", "bow": (190, 30, 50), "eyes": (220, 50, 70), "weapon": "spear"}},
    "c_kiki": {"female": {"tunic": (40, 90, 70), "belt": (200, 160, 60), "legs": (50, 44, 40), "boots": (40, 30, 26), "hair": (44, 40, 54), "skirt": False, "hair_style": "bob", "ears": (44, 40, 54), "ahoge": True, "eyes": (250, 210, 60), "weapon": "paw"}},
    "c_aurelia": {"female": {"tunic": (236, 234, 244), "belt": (110, 150, 230), "legs": (90, 120, 200), "boots": (80, 80, 120), "hair": (246, 214, 120), "skirt": True, "hair_style": "verylong", "clip": (250, 250, 255), "eyes": (80, 160, 240), "weapon": "holy"}},
    "c_mochi": {"female": {"tunic": (40, 140, 150), "belt": (240, 220, 180), "legs": (40, 70, 90), "boots": (50, 50, 60), "hair": (244, 140, 60), "skirt": True, "hair_style": "side", "ahoge": True, "eyes": (60, 200, 210), "scarf": (240, 220, 180), "weapon": "hammer"}},
    "c_velvet": {"female": {"tunic": (44, 32, 44), "belt": (200, 40, 60), "legs": (60, 20, 30), "boots": (30, 20, 24), "hair": (160, 34, 56), "skirt": True, "hair_style": "bob", "horns": (50, 40, 54), "eyes": (250, 170, 40), "weapon": "bone"}},
    "c_yuki": {"female": {"tunic": (220, 236, 250), "belt": (90, 150, 220), "legs": (110, 160, 220), "boots": (70, 90, 130), "hair": (170, 220, 250), "skirt": True, "hair_style": "twin", "clip": (255, 255, 255), "eyes": (90, 180, 250), "weapon": "ice"}},
    "c_sable": {"female": {"tunic": (50, 40, 70), "belt": (140, 110, 200), "legs": (30, 26, 40), "boots": (24, 20, 30), "hair": (76, 64, 160), "skirt": False, "hair_style": "verylong", "ahoge": True, "eyes": (200, 120, 255), "scarf": (36, 32, 48), "weapon": "dagger"}},
    "c_juniper": {"female": {"tunic": (120, 84, 56), "belt": (70, 60, 50), "legs": (70, 70, 80), "boots": (50, 40, 34), "hair": (230, 214, 190), "skirt": False, "hair_style": "bob", "goggles": (120, 200, 230), "eyes": (110, 190, 120), "scarf": (200, 120, 50), "weapon": "hammer"}},
    "c_lulu": {"female": {"tunic": (230, 150, 180), "belt": (250, 240, 230), "legs": (150, 90, 130), "boots": (90, 60, 80), "hair": (246, 208, 150), "skirt": True, "hair_style": "bob", "bunny": (250, 244, 236), "eyes": (120, 90, 200), "weapon": "carrot"}},
    "c_marigold": {"female": {"tunic": (50, 70, 150), "belt": (230, 190, 70), "legs": (40, 50, 110), "boots": (40, 34, 60), "hair": (210, 110, 70), "skirt": True, "hair_style": "verylong", "crown": (240, 200, 80), "eyes": (60, 170, 120), "weapon": "golden"}},
    "c_wren": {"female": {"tunic": (70, 60, 50), "belt": (160, 40, 40), "legs": (50, 44, 40), "boots": (40, 30, 26), "hair": (36, 30, 34), "skirt": False, "hair_style": "side", "beret": (170, 40, 46), "feather": (240, 236, 220), "eyes": (200, 150, 60), "weapon": "spear"}},
    "c_tobias": {"male": {"tunic": (110, 80, 50), "belt": (60, 50, 44), "legs": (70, 64, 60), "boots": (50, 40, 34), "hair": (200, 100, 50), "skirt": False, "goggles": (240, 190, 60), "eyes": (90, 160, 220), "scarf": (60, 110, 160), "weapon": "pan"}},
    "c_ashe": {"male": {"tunic": (60, 40, 44), "belt": (200, 160, 80), "legs": (40, 30, 34), "boots": (30, 24, 26), "hair": (40, 34, 40), "skirt": False, "horns": (230, 220, 200), "eyes": (240, 80, 60), "scarf": (120, 30, 40), "weapon": "bone"}},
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
    add_hair(img, top, head_end, cx, dirn, style, ramps["hair"], spec.get("ahoge", False))
    add_headwear(img, top, head_end, cx, dirn, spec)
    if spec.get("eyes"):
        recolor_eyes(img, hero, spec["eyes"])
    if spec.get("weapon"):
        reskin_weapon(img, spec["weapon"])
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
            if k <= 1.0:
                step = 1 if k < 0.25 else (2 if k < 0.6 else 3)
                if (x + y) % 5 == 0 and step > 1:
                    step -= 1
            else:                       # hair below the head: vertical strands
                step = 2 if x % 3 else 3
                if x % 4 == 1 and (y // 3) % 2 == 0:
                    step = 1
            px[x, y] = hr[step] + (255,)
            placed.add((x, y))
    for (x, y) in placed:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if 0 <= q[0] < FRAME and 0 <= q[1] < FRAME and q not in placed and px[q][3] == 0:
                px[q] = OUTLINE + (255,)


def add_hair(img, top, head_end, cx, dirn, style, hr, ahoge=False):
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
    elif style == "verylong":         # down to the knees, tapering to soft points
        L = head_end + 12 - (ht + 2)
        def wid(i):
            f = i / max(1, L)
            return 4 if f < 0.55 else (3 if f < 0.8 else (2 if f < 0.93 else 1))
        if dirn == "down":
            for i in range(L):
                y = ht + 2 + i
                sw = 1 if 0.3 < i / L < 0.7 else 0          # a gentle wave out and back
                for k in range(wid(i)):
                    pts += [(l0 - 1 - sw + k, y), (r0 + 1 + sw - k, y)]
        elif dirn == "up":
            for i in range(L + 2):
                y = ht + i
                f = i / (L + 2)
                cut = 0 if f < 0.7 else int((f - 0.7) * 14)
                for x in range(l0 - 1 + cut, r0 + 2 - cut):
                    pts.append((x, y))
        else:
            bx = r0 if back > 0 else l0
            for i in range(L + 1):
                y = ht + 1 + i
                for k in range(wid(i) + 1):
                    pts.append((bx + back * (k - 1 + (1 if 0.35 < i / L < 0.75 else 0)), y))
    elif style == "bob":              # chin length, full and round
        if dirn == "down":
            for y in range(ht, head_end + 2):
                for k in range(3):
                    pts += [(l0 - 1 + k, y), (r0 + 1 - k, y)]
        elif dirn == "up":
            for y in range(ht, head_end + 2):
                for x in range(l0 - 1, r0 + 2):
                    pts.append((x, y))
        else:
            bx = r0 if back > 0 else l0
            for y in range(ht, head_end + 2):
                for k in range(4):
                    pts.append((bx + back * (k - 1), y))
            fx = l0 if back > 0 else r0
            for y in range(ht + 1, head_end):
                pts.append((fx - back, y))
    elif style == "twin":             # two tails flying out to the sides
        def tail(x0, y0, side, length=12):
            out = []
            for i in range(length):
                y = y0 + i
                off = 1 + min(i, 6) // 2
                for k in range(3 if i < length - 3 else 2):
                    out.append((x0 + side * (off + k), y))
            return out
        if dirn in ("down", "up"):
            pts += tail(l0, ht + 1, -1) + tail(r0, ht + 1, 1)
            if dirn == "up":
                for y in range(ht, head_end + 1):
                    for x in range(l0, r0 + 1):
                        pts.append((x, y))
        else:
            bx = r0 if back > 0 else l0
            pts += tail(bx, ht + 1, back, 13)
            fx = l0 if back > 0 else r0
            pts += [(fx - back, ht + 2 + i) for i in range(5)]
    elif style == "side":             # one ponytail to the side
        if dirn == "down":
            pts += [(r0 + 1 + min(i, 5) // 2 + k, ht + 2 + i) for i in range(11) for k in range(3)]
        elif dirn == "up":
            pts += [(l0 - 1 - min(i, 5) // 2 - k, ht + 2 + i) for i in range(11) for k in range(3)]
            for y in range(ht, head_end + 1):
                for x in range(l0, r0 + 1):
                    pts.append((x, y))
        else:
            bx = r0 if back > 0 else l0
            pts += [(bx + back * (1 + k + i // 4), ht + 2 + i) for i in range(10) for k in range(3)]
    if ahoge:
        pts += [(c, ht - 2), (c + 1, ht - 3), (c + 2, ht - 4), (c + 3, ht - 4)]
    _paint(img, pts, hr, ht - 3, H + 4)


def _paint_acc(img, cols):
    """Paints {(x, y): colour} over anything and outlines it."""
    px = img.load()
    placed = set()
    for (x, y), col in cols.items():
        if 0 <= x < FRAME and 0 <= y < FRAME:
            px[x, y] = tuple(col) + (255,)
            placed.add((x, y))
    for (x, y) in placed:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if 0 <= q[0] < FRAME and 0 <= q[1] < FRAME and q not in placed and px[q][3] == 0:
                px[q] = OUTLINE + (255,)


def add_headwear(img, top, head_end, cx, dirn, spec):
    """Bows, witch hats, cat ears, little horns and hair clips."""
    px = img.load()
    ht = top - 1
    l0, r0 = _head_span(px, top + 3, cx)
    if l0 is None:
        return
    c = int(round(cx))
    back = 1 if dirn == "left" else (-1 if dirn == "right" else 0)
    cols = {}
    if spec.get("ears"):
        er = ramp(spec["ears"])
        for ex in ((l0 + 1, -1), (r0 - 1, 1)) if dirn in ("down", "up") else ((c - 2 * back - 1, -1), (c + back, 1)):
            x, sd = ex
            for k, w in enumerate((3, 3, 2, 1)):
                for j in range(w):
                    cols[(x - 1 + j + (sd if k >= 2 else 0) * (1 if w < 3 else 0), ht - 1 - k)] = er[1 if j == 0 else 2]
            if dirn == "down":
                cols[(x, ht - 2)] = (240, 160, 170)
    if spec.get("horns"):
        hc = spec["horns"]
        pairs = ((l0 + 1, -1), (r0 - 1, 1)) if dirn in ("down", "up") else ((c + back * 2, back),)
        hr2 = ramp(hc)
        for x, sd in pairs:
            for dx, dy, col in ((0, 0, 2), (-sd, 0, 2), (0, -1, 1), (-sd, -1, 2), (sd, -2, 1), (0, -2, 1), (sd, -3, 0), (2 * sd, -3, 0)):
                cols[(x + dx, ht - 1 + dy)] = hr2[col]
    if spec.get("bow"):
        br = ramp(spec["bow"])
        if dirn == "down":
            bx, by = r0 - 1, ht
        elif dirn == "up":
            bx, by = c, ht + 3
        else:
            bx, by = (r0 if back > 0 else l0), ht + 1
        for dx in range(-4, 5):
            hgt = abs(dx) // 2 + (1 if dx else 0)
            for dy in range(-hgt, hgt + 1):
                cols[(bx + dx, by + dy)] = br[1] if dx == 0 or abs(dy) < hgt else br[2]
        cols[(bx, by)] = br[0]
        cols[(bx - 1, by + 2)] = br[2]
        cols[(bx + 1, by + 2)] = br[2]
    if spec.get("hat"):
        hcol = ramp(spec["hat"])
        bl, brr = l0 - 4, r0 + 4
        for x in range(bl, brr + 1):
            cols[(x, ht + 1)] = hcol[2]
            if bl < x < brr:
                cols[(x, ht)] = hcol[1]
        tilt = -back if back else 1
        for i in range(9):
            w = max(1, (r0 - l0) // 2 - i // 2)
            mx = c + (i * tilt) // 3
            for x in range(mx - w, mx + w + 1):
                cols[(x, ht - 1 - i)] = hcol[1] if x < mx else hcol[2]
        for x in range(l0, r0 + 1):
            cols[(x, ht - 1)] = spec.get("hat_band", (220, 180, 70))
    if spec.get("bunny"):
        br = ramp(spec["bunny"])
        pairs = ((l0 + 2, -1), (r0 - 2, 1)) if dirn in ("down", "up") else ((c - back, 0), (c + back * 2, 0))
        for i, (x, sd) in enumerate(pairs):
            lean = sd if i == 1 or sd else 0
            for k in range(8):
                xx = x + (lean if k > 4 else 0)
                cols[(xx, ht - 1 - k)] = br[1]
                cols[(xx + 1, ht - 1 - k)] = br[2]
                if dirn == "down" and 1 < k < 6:
                    cols[(xx, ht - 1 - k)] = (240, 170, 180)
    if spec.get("goggles"):
        gr = spec["goggles"]
        y = ht + 1
        for x in range(l0 - 1, r0 + 2):
            cols[(x, y)] = (60, 44, 36)
        if dirn == "down":
            for gx in (c - 3, c + 2):
                for dx in (0, 1):
                    cols[(gx + dx, y - 1)] = gr
                    cols[(gx + dx, y)] = gr
                cols[(gx, y - 1)] = (240, 250, 255)
        elif dirn != "up":
            gx = (l0 + 1) if back > 0 else (r0 - 2)
            for dx in (0, 1):
                cols[(gx + dx, y - 1)] = gr
                cols[(gx + dx, y)] = gr
    if spec.get("crown"):
        cr = ramp(spec["crown"])
        y = ht - 1
        for x in range(l0 + 1, r0):
            cols[(x, y)] = cr[2]
            cols[(x, y - 1)] = cr[1]
        for x in ((l0 + 1, c, r0 - 1) if dirn in ("down", "up") else (l0 + 2, r0 - 2)):
            cols[(x, y - 2)] = cr[1]
            cols[(x, y - 3)] = cr[0]
        if dirn == "down":
            cols[(c, y - 1)] = (220, 60, 80)
    if spec.get("beret"):
        brr = ramp(spec["beret"])
        tilt = -back if back else 1
        for i in range(4):
            w = (r0 - l0) // 2 - abs(i - 1)
            mx = c + tilt * (1 + i // 2)
            for x in range(mx - w, mx + w + 1):
                cols[(x, ht - 2 + i)] = brr[1] if i < 2 else brr[2]
        cols[(c + tilt * 2, ht - 3)] = brr[2]
        if spec.get("feather"):
            fx = c - tilt * 5
            for k in range(4):
                cols[(fx - tilt * (k // 2), ht - 2 - k)] = spec["feather"]
    if spec.get("clip"):
        cc = spec["clip"]
        if dirn != "up":
            x = r0 - 1 if dirn == "down" else (l0 + 1 if back > 0 else r0 - 1)
            y = ht + 3
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                cols[(x + dx, y + dy)] = cc
            cols[(x, y)] = (255, 240, 150)
    if cols:
        _paint_acc(img, cols)


BLADE = [(171, 225, 242), (143, 173, 194), (132, 164, 186), (116, 133, 151), (113, 120, 143), (97, 99, 121)]
GUARD = [(233, 199, 97), (182, 147, 78)]
GRIP = [(65, 49, 38), (85, 45, 36), (130, 99, 68)]
WEAPONS = {
    # shaft ramp (light..dark), grip, head kind, head colour
    "spear": ((150, 110, 70), (110, 76, 46), "spear", (200, 210, 225)),
    "bone": ((240, 234, 214), (60, 50, 50), "bone", (240, 234, 214)),
    "staff": ((150, 104, 62), (90, 60, 40), "orb", (150, 220, 255)),
    "holy": ((240, 214, 120), (200, 160, 80), "orb", (255, 246, 190)),
    "ice": ((200, 230, 250), (90, 150, 220), "orb", (170, 230, 255)),
    "hexstaff": ((120, 80, 150), (70, 40, 90), "orb", (190, 120, 255)),
    "hammer": ((150, 104, 62), (90, 60, 40), "hammer", (170, 176, 196)),
    "pan": ((70, 66, 80), (110, 76, 46), "pan", (80, 76, 92)),
    "carrot": ((250, 150, 50), (90, 170, 70), "carrot", (90, 170, 70)),
    "paw": ((240, 170, 190), (250, 240, 230), "paw", (250, 236, 240)),
    "dagger": ((120, 110, 150), (60, 40, 50), "none", (0, 0, 0)),
    "golden": ((250, 220, 120), (150, 40, 50), "none", (0, 0, 0)),
}


def reskin_weapon(img, kind):
    """The base heroes hold a sword. This repaints it as another weapon:
    the blade becomes a shaft, and a head is drawn where the tip is."""
    if kind not in WEAPONS:
        return
    shaft, grip, head, hcol = WEAPONS[kind]
    sr = ramp(shaft)
    px = img.load()
    blade, guard = [], []
    for y in range(FRAME):
        for x in range(FRAME):
            p = px[x, y]
            if not p[3]:
                continue
            if p[:3] in BLADE:
                blade.append((x, y))
                k = BLADE.index(p[:3])
                px[x, y] = sr[0 if k == 0 else (1 if k < 3 else (2 if k < 5 else 3))] + (255,)
            elif p[:3] in GUARD:
                guard.append((x, y))
                px[x, y] = tuple(grip) + (255,)
    if not blade or not guard or head == "none":
        return
    gx = sum(p[0] for p in guard) / len(guard)
    gy = sum(p[1] for p in guard) / len(guard)
    tip = max(blade, key=lambda p: (p[0] - gx) ** 2 + (p[1] - gy) ** 2)
    dx, dy = tip[0] - gx, tip[1] - gy
    n = max(1e-6, (dx * dx + dy * dy) ** 0.5)
    if n < 4:
        return
    dx, dy = dx / n, dy / n
    qx, qy = -dy, dx
    tx, ty = tip
    hr = ramp(hcol)
    cols = {}
    def put(fx, fy, c):
        cols[(int(round(fx)), int(round(fy)))] = c
    if head == "spear":
        for i in range(5):
            w = 1.6 - i * 0.35
            for j in range(-2, 3):
                if abs(j) <= w:
                    put(tx + dx * i + qx * j * 0.6, ty + dy * i + qy * j * 0.6, hr[0] if j <= 0 else hr[2])
        put(tx - dx, ty - dy, (200, 50, 50))
        put(tx - dx + qx, ty - dy + qy, (200, 50, 50))
    elif head == "bone":
        for s2 in (-1.4, 1.4):
            for a2 in (0, 1):
                for b2 in (0, 1):
                    put(tx + qx * s2 + dx * a2 + qx * b2 * 0.5, ty + qy * s2 + dy * a2 + qy * b2 * 0.5, hr[1] if a2 == 0 else hr[2])
    elif head == "orb":
        cx2, cy2 = tx + dx * 2, ty + dy * 2
        for oy in range(-2, 3):
            for ox in range(-2, 3):
                if ox * ox + oy * oy <= 4:
                    put(cx2 + ox, cy2 + oy, hr[1] if ox + oy > 0 else hr[0])
        put(cx2 - 1, cy2 - 1, (255, 255, 255))
    elif head == "hammer":
        for a2 in range(0, 4):
            for j in range(-3, 4):
                put(tx + dx * a2 + qx * j, ty + dy * a2 + qy * j, hr[1] if a2 < 2 else hr[2])
    elif head == "pan":
        cx2, cy2 = tx + dx * 3, ty + dy * 3
        for oy in range(-3, 4):
            for ox in range(-3, 4):
                d2 = ox * ox + oy * oy
                if d2 <= 10:
                    put(cx2 + ox, cy2 + oy, hr[2] if d2 > 5 else hr[1])
        put(cx2 - 1, cy2 - 1, (150, 150, 170))
    elif head == "carrot":
        gx2, gy2 = gx - dx * 2, gy - dy * 2
        for j in (-1, 0, 1):
            put(gx2 + qx * j - dx * abs(j), gy2 + qy * j - dy * abs(j), hr[1])
            put(gx2 + qx * j - dx * (abs(j) + 1), gy2 + qy * j - dy * (abs(j) + 1), hr[2])
    elif head == "paw":
        cx2, cy2 = tx + dx * 2, ty + dy * 2
        for oy in range(-2, 3):
            for ox in range(-2, 3):
                if ox * ox + oy * oy <= 5:
                    put(cx2 + ox, cy2 + oy, hr[1])
        put(cx2, cy2, (240, 140, 170))
        for j in (-2, 0, 2):
            put(cx2 + dx * 3 + qx * j, cy2 + dy * 3 + qy * j, (240, 140, 170))
    _paint_acc(img, cols)


def recolor_eyes(img, hero, col):
    px = img.load()
    src = {"female": [(37, 170, 83), (34, 125, 86)], "male": [(63, 106, 212), (55, 74, 143)]}[hero]
    dark = tuple(int(v * 0.62) for v in col)
    for y in range(FRAME):
        for x in range(FRAME):
            p = px[x, y]
            if p[3] and p[:3] == src[0]:
                px[x, y] = tuple(col) + (255,)
            elif p[3] and p[:3] == src[1]:
                px[x, y] = dark + (255,)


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
