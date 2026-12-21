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
}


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
