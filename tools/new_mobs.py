"""Mobs from hand-drawn sheets that are not in the CraftPix top-down layout.

* jelly1-3: the CraftPix "Free Slime Sprite Sheets" (side view, 128 px frames).
  Used at full size in 96 px frames; left is the mirror of right, and up/down
  reuse the side view (a blob looks the same from every side).
* phoenix1, fungus1: one-strip animations supplied by the player
  (packs/user-anims). Shrunk to mob size, given the dark mob outline, and the
  missing animations are made from the same frames (bob, fall and fade).

Each mob gets the usual six sheets (idle, walk, run, attack, hurt, death), rows
down / up / left / right, plus a "size" entry in mob_sheets.json.
"""
import glob
import json
import os

import numpy as np
from PIL import Image

OUTLINE = (40, 41, 63, 255)
ROWS = ["down", "up", "left", "right"]


def _strip(path, fw):
    im = Image.open(path).convert("RGBA")
    return [im.crop((i * fw, 0, (i + 1) * fw, im.height)) for i in range(im.width // fw)]


def _shrink(im, s):
    """Premultiplied Lanczos shrink with a hard alpha edge (keeps it pixel art)."""
    a = np.array(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    w, h = max(1, round(im.width * s)), max(1, round(im.height * s))
    r = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float)
    al = r[..., 3]
    m = al > 110
    out = np.zeros_like(r)
    out[m, :3] = np.clip(r[m, :3] * 255 / al[m, None], 0, 255)
    out[m, 3] = 255
    return Image.fromarray(out.astype(np.uint8))


def _outline(im):
    a = np.array(im)
    al = a[..., 3] > 0
    p = np.pad(al, 1)
    nb = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    a[nb & ~al] = OUTLINE
    return Image.fromarray(a)


def _shadow(size, cx, foot, w, h=None, alpha=70):
    h = h or max(3, w // 3)
    sh = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    a = np.zeros((size, size), np.uint8)
    yy, xx = np.ogrid[:size, :size]
    m = ((xx - cx) / (w / 2)) ** 2 + ((yy - foot) / (h / 2)) ** 2 <= 1
    a[m] = alpha
    sh.putalpha(Image.fromarray(a))
    px = np.array(sh)
    px[..., :3] = (30, 28, 40)
    return Image.fromarray(px)


def _sheet(frames_by_dir, size):
    n = len(frames_by_dir["down"])
    out = Image.new("RGBA", (n * size, 4 * size), (0, 0, 0, 0))
    for r, d in enumerate(ROWS):
        for i, f in enumerate(frames_by_dir[d]):
            out.alpha_composite(f, (i * size, r * size))
    return out


def _save(d, anims, size):
    os.makedirs(d, exist_ok=True)
    frames = {}
    for a, by_dir in anims.items():
        _sheet(by_dir, size).save(os.path.join(d, f"{a}.png"))
        frames[a] = len(by_dir["down"])
    return frames


def _fade_out(frames, n=10, sink=0):
    """Death: the last frames tip over, flatten and fade."""
    out = []
    for i in range(n):
        f = frames[min(i, len(frames) - 1)].copy()
        k = i / (n - 1)
        a = np.array(f).astype(float)
        a[..., 3] *= (1 - k) if k > 0.4 else 1.0
        f = Image.fromarray(a.astype(np.uint8))
        if sink:
            g = Image.new("RGBA", f.size, (0, 0, 0, 0))
            g.alpha_composite(f, (0, int(sink * k)))
            f = g
        out.append(f)
    return out


def _dirs(frames, faces="right"):
    """down/up/left/right lists from one facing; the other side is mirrored."""
    mir = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in frames]
    right, left = (frames, mir) if faces == "right" else (mir, frames)
    return {"down": right if faces == "right" else left, "up": right if faces == "right" else left,
            "left": left, "right": right}


# ---------------------------------------------------------------- jellies

JELLY = {"jelly1": "Green_Slime", "jelly2": "Blue_Slime", "jelly3": "Red_Slime"}
J_SIZE = 64
J_SCALE = 0.62   # about 1.5x a small slime: big, but not a wall


def _jelly_frames(folder, name):
    p = [h for h in glob.glob(os.path.join(folder, "*")) if os.path.basename(h).lower() == name.lower() + ".png"]
    fr = _strip(p[0], 128)
    out = []
    sh = _shadow(J_SIZE, J_SIZE // 2, 50, 30, 6, 60)
    for f in fr:
        # body centre sits at x 62 in the source frames: crop around it, shrink, stand it on y 50
        part = f.crop((14, 26, 110, 128))
        small = _shrink(part, J_SCALE)
        c = sh.copy()
        c.alpha_composite(small, ((J_SIZE - small.width) // 2, 50 - small.height + 1))
        out.append(c)
    return out


def build_jellies(raw, assets, info):
    root = [h for h in glob.glob(os.path.join(raw, "*slime-sprite-sheets*"))][0]
    for mid, sub in JELLY.items():
        folder = os.path.join(root, sub)
        get = lambda n: _jelly_frames(folder, n)
        idle, walk, run = get("Idle"), get("Walk"), get("Run")
        att = get("Attack_1") + get("Attack_1")[-1:] * 2
        hurt = get("Hurt")[:3]
        hurt = [hurt[0], hurt[1], hurt[2], hurt[1], hurt[0]]
        dead = get("Dead")
        death = _fade_out(dead + [dead[-1]] * 7)
        anims = {a: _dirs(fr) for a, fr in
                 (("idle", idle), ("walk", walk), ("run", run), ("attack", att), ("hurt", hurt), ("death", death))}
        frames = _save(os.path.join(assets, "mobs", mid), anims, J_SIZE)
        foot = idle[0].getbbox()[3]
        info[mid] = {"frames": frames, "foot": foot, "size": J_SIZE}


# ---------------------------------------------------------------- player-made strips

def _fit(f, size, foot, lift=0):
    c = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bb = f.getbbox()
    c.alpha_composite(f, ((size - f.width) // 2, foot - bb[3] - lift))
    return c


def build_phoenix(src, assets, info):
    size, foot = 64, 50
    raw = _strip(src, 94)
    small = [_outline(_shrink(f.crop(f.getbbox()), 0.40)) for f in raw]
    lift = 10  # it flies: the body floats above its own shadow
    sh = _shadow(size, size // 2, foot, 18, 5, 60)

    def make(fr, bob=True):
        out = []
        for i, f in enumerate(fr):
            c = sh.copy()
            dy = (1 if i % 2 else 0) if bob else 0
            c.alpha_composite(_fit(f, size, foot, lift + dy))
            out.append(c)
        return out

    fly = small[:6]
    idle = make(fly)
    walk = make(fly)
    run = make(fly[::1] + fly[:2])
    att = make([small[0], small[1], small[5], small[6], small[7], small[7], small[6], small[0]], bob=False)
    hurt = make([small[3], small[4], small[3], small[4], small[0]], bob=False)
    death = []
    for i in range(10):
        k = i / 9
        f = small[3 if i < 5 else 4]
        c = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        c.alpha_composite(_fit(f, size, foot, int(lift * (1 - k))))
        a = np.array(c).astype(float)
        if k > 0.5:
            a[..., 3] *= 1 - (k - 0.5) * 2
        c = Image.fromarray(a.astype(np.uint8))
        s2 = sh.copy()
        s2.alpha_composite(c)
        death.append(s2)
    anims = {a: _dirs(fr, "right") for a, fr in
             (("idle", idle), ("walk", walk), ("run", run), ("attack", att), ("hurt", hurt), ("death", death))}
    info["phoenix1"] = {"frames": _save(os.path.join(assets, "mobs", "phoenix1"), anims, size), "foot": foot, "size": size,
                        "flying": True}


def build_fungus(src, assets, info):
    size, foot = 64, 46
    raw = _strip(src, 118)
    # crop every frame to the same box so the body does not jump about
    box = [999, 999, 0, 0]
    for f in raw:
        b = f.getbbox()
        box = [min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3])]
    small = [_outline(_shrink(f.crop(tuple(box)), 0.36)) for f in raw]
    sh = _shadow(size, size // 2, foot, 16, 5, 70)

    def place(f, dy=0, sx=1.0, sy=1.0):
        if sx != 1.0 or sy != 1.0:
            f = f.resize((max(1, round(f.width * sx)), max(1, round(f.height * sy))), Image.NEAREST)
        c = sh.copy()
        c.alpha_composite(f, ((size - f.width) // 2, foot - f.height + 1 - dy))
        return c

    stand = small[0]
    idle = [place(stand), place(stand), place(stand, 0, 1.0, 0.96), place(stand, 0, 1.03, 0.93),
            place(stand, 0, 1.0, 0.96), place(stand)]
    hop = [0, 1, 3, 4, 3, 1, 0, 0]
    walk = [place(small[0 if h < 3 else 7], h) for h in hop]
    run = [place(small[0], h * 1) for h in (0, 2, 4, 5, 4, 2, 0, 0)]
    att = [place(f) for f in small] + [place(small[0])] * 2
    hurt = [place(small[5]), place(small[5], 0, 1.05, 0.92), place(small[5]), place(small[0]), place(small[0])]
    death = []
    for i in range(10):
        k = i / 9
        c = place(small[5], 0, 1 + 0.25 * k, max(0.2, 1 - 0.75 * k))
        a = np.array(c).astype(float)
        if k > 0.5:
            a[..., 3] *= 1 - (k - 0.5) * 2
        death.append(Image.fromarray(a.astype(np.uint8)))
    # the strip punches to the left: that is its "left" side
    anims = {a: _dirs(fr, "left") for a, fr in
             (("idle", idle), ("walk", walk), ("run", run), ("attack", att), ("hurt", hurt), ("death", death))}
    info["fungus1"] = {"frames": _save(os.path.join(assets, "mobs", "fungus1"), anims, size), "foot": foot, "size": size}


def build(raw, assets):
    path = os.path.join(assets, "data", "mob_sheets.json")
    info = json.load(open(path))
    build_jellies(raw, assets, info)
    ua = os.path.join(raw, "user-anims")
    if os.path.exists(os.path.join(ua, "phoenix_attack.png")):
        build_phoenix(os.path.join(ua, "phoenix_attack.png"), assets, info)
    if os.path.exists(os.path.join(ua, "mushroom_attack.png")):
        build_fungus(os.path.join(ua, "mushroom_attack.png"), assets, info)
    with open(path, "w") as fh:
        json.dump(info, fh, indent=1)
