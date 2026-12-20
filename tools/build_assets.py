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
    print("assets built in", ASSETS)


if __name__ == "__main__":
    main()
