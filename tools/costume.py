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
        "male": {"tunic": (52, 96, 120), "belt": (120, 80, 40), "legs": (86, 64, 52), "boots": (70, 44, 32), "hair": (96, 60, 36), "skirt": False},
        "female": {"tunic": (130, 46, 70), "belt": (210, 170, 70), "legs": (60, 52, 72), "boots": (78, 48, 36), "hair": (196, 110, 60), "skirt": True},
    },
    # quest rewards
    "ranger": {
        "male": {"tunic": (62, 104, 58), "belt": (96, 70, 40), "legs": (84, 74, 56), "boots": (60, 44, 30), "hair": (96, 60, 36), "skirt": False},
        "female": {"tunic": (70, 116, 64), "belt": (110, 80, 44), "legs": (84, 74, 56), "boots": (60, 44, 30), "hair": (196, 110, 60), "skirt": False},
    },
    "noble": {
        "male": {"tunic": (40, 56, 120), "belt": (220, 180, 80), "legs": (226, 220, 206), "boots": (50, 40, 60), "hair": (96, 60, 36), "skirt": False},
        "female": {"tunic": (226, 222, 236), "belt": (90, 120, 210), "legs": (70, 80, 140), "boots": (50, 40, 60), "hair": (196, 110, 60), "skirt": True},
    },
    "champion": {
        "male": {"tunic": (160, 30, 40), "belt": (230, 190, 70), "legs": (60, 40, 40), "boots": (40, 30, 30), "hair": (96, 60, 36), "skirt": False},
        "female": {"tunic": (210, 170, 60), "belt": (160, 30, 40), "legs": (80, 30, 40), "boots": (40, 30, 30), "hair": (196, 110, 60), "skirt": True},
    },
}

## Town people: unarmed bodies, one look each. name: (hero, spec)
NPC_LOOKS = {
    "elder": ("female", {"tunic": (70, 90, 150), "belt": (200, 190, 160), "legs": (60, 70, 120), "boots": (60, 50, 50), "hair": (226, 226, 232), "skirt": True}),
    "guildmaster": ("male", {"tunic": (120, 36, 44), "belt": (60, 40, 30), "legs": (60, 56, 64), "boots": (44, 34, 30), "hair": (150, 150, 160), "skirt": False}),
    "grocer": ("female", {"tunic": (90, 140, 70), "belt": (230, 220, 190), "legs": (110, 80, 60), "boots": (80, 54, 40), "hair": (120, 70, 40), "skirt": True}),
    "barkeep": ("male", {"tunic": (210, 200, 180), "belt": (110, 70, 40), "legs": (90, 64, 44), "boots": (60, 40, 30), "hair": (60, 40, 30), "skirt": False}),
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
