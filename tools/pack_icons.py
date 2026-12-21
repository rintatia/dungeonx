"""Item icons taken from the CraftPix 32x32 icon packs, shrunk to our 16x16 cells.

These replace the drawn icons of the same name (potions, forged swords) and add
the drops of the newer mobs. Shrinking is premultiplied Lanczos with a hard
alpha edge, so the result stays crisp pixel art.
"""
import glob
import os
import re

import numpy as np
from PIL import Image

POTIONS = {  # icon name -> number in "free magic potions"
    "potion_red": 1, "potion_big": 4, "potion_green": 7,
    "elixir_str": 13, "elixir_wind": 37, "elixir_mind": 15, "elixir_focus": 24, "elixir_luck": 25, "elixir_life": 43,
    "potion_might": 35, "potion_swift": 36, "potion_insight": 10, "potion_precision": 28, "potion_fortune": 48,
    "potion_vigor": 46, "jelly_tonic": 3, "phoenix_draught": 20,
}
LOOT = {"ember_feather": 40, "jelly_gel": 14, "spore_cap": 29}   # "free rpg loot icons"
SWORDS = {  # forged sword tiers -> "32x32 weapons" file suffix
    "sword_wood": "2_09", "sword_iron": "01", "sword_quartz": "32", "sword_rime": "2_06", "sword_ember": "10",
    "sword_amethyst": "37", "sword_mithril": "18", "sword_adamant": "2_02", "sword_moon": "2_23",
    "sword_blood": "2_05", "sword_storm": "12", "sword_inferno": "24", "sword_night": "2_10",
}


def shrink16(im):
    im = im.convert("RGBA")
    c = im.crop(im.getbbox())
    s = max(c.size)
    sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sq.alpha_composite(c, ((s - c.width) // 2, (s - c.height) // 2))
    a = np.array(sq).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    r = np.array(Image.fromarray(a.astype(np.uint8)).resize((16, 16), Image.LANCZOS)).astype(float)
    al = r[..., 3]
    m = al > 90
    out = np.zeros_like(r)
    out[m, :3] = np.clip(r[m, :3] * 255 / al[m, None], 0, 255)
    out[m, 3] = 255
    return Image.fromarray(out.astype(np.uint8))


def _numbered(raw, pack, sub):
    found = {}
    for f in glob.glob(os.path.join(raw, f"*{pack}*", "PNG", sub, "*.png")):
        n = re.findall(r"(\d+)\.png$", f)
        if n:
            found[int(n[0])] = f
    return found


def build(raw):
    out = {}
    pots = _numbered(raw, "magic-potions", "Transperent")
    loot = _numbered(raw, "rpg-loot-icons", "Transperent")
    if pots:
        for k, n in POTIONS.items():
            out[k] = shrink16(Image.open(pots[n]))
    if loot:
        for k, n in LOOT.items():
            out[k] = shrink16(Image.open(loot[n]))
    weap = {re.sub(r".*icon_32_", "", f)[:-4]: f for f in glob.glob(os.path.join(raw, "*pixel-art-weapons*", "Icons", "*.png"))}
    if weap:
        for k, n in SWORDS.items():
            out[k] = shrink16(Image.open(weap[n]))
    return out
