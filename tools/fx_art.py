"""Effect strips from the CraftPix "11 free pixel art explosion sprites" pack.

Each effect is cropped to the box its frames share, shrunk to a square frame of
the given size and written as one horizontal strip: assets/fx/<name>.png, plus
assets/data/fx.json ({name: {frames, size}}).
"""
import glob
import json
import os
import re

import numpy as np
from PIL import Image

FX = {  # name: (pack folder, frame size, anchor "mid" | "bottom")
    "burst_fire": ("Circle_explosion", 40, "mid"),
    "ground_fire": ("Explosion", 52, "bottom"),
    "frost_ring": ("Explosion_blue_circle", 76, "mid"),
    "slam": ("Nuclear_explosion", 80, "bottom"),
    "splat": ("Explosion_gas", 44, "bottom"),
    "spores": ("Explosion_gas_circle", 40, "mid"),
}


def _shrink(im, w, h):
    a = np.array(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    r = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float)
    al = r[..., 3]
    m = al > 60
    out = np.zeros_like(r)
    out[m, :3] = np.clip(r[m, :3] * 255 / al[m, None], 0, 255)
    out[m, 3] = np.where(al[m] > 150, 255, 200)
    return Image.fromarray(out.astype(np.uint8))


def build(raw, assets):
    root = glob.glob(os.path.join(raw, "*explosion-sprites*", "PNG"))
    if not root:
        return
    os.makedirs(os.path.join(assets, "fx"), exist_ok=True)
    info = {}
    for name, (folder, size, anchor) in FX.items():
        fs = glob.glob(os.path.join(root[0], folder, "*.png"))
        fs.sort(key=lambda f: int(re.findall(r"(\d+)\.png$", f)[0]))
        ims = [Image.open(f).convert("RGBA") for f in fs]
        bbs = [i.getbbox() for i in ims if i.getbbox()]
        box = (min(b[0] for b in bbs), min(b[1] for b in bbs), max(b[2] for b in bbs), max(b[3] for b in bbs))
        bw, bh = box[2] - box[0], box[3] - box[1]
        k = size / max(bw, bh)
        w, h = max(1, round(bw * k)), max(1, round(bh * k))
        strip = Image.new("RGBA", (size * len(ims), size), (0, 0, 0, 0))
        for i, im in enumerate(ims):
            s = _shrink(im.crop(box), w, h)
            y = size - h if anchor == "bottom" else (size - h) // 2
            strip.alpha_composite(s, (i * size + (size - w) // 2, y))
        strip.save(os.path.join(assets, "fx", f"{name}.png"))
        info[name] = {"frames": len(ims), "size": size, "anchor": anchor}
    with open(os.path.join(assets, "data", "fx.json"), "w") as fh:
        json.dump(info, fh, indent=1)
