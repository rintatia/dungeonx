# DungeonX

Game dungeon crawler pixel top-down, floor tanpa batas. Dibuat dengan **Godot 4.5** (renderer GL Compatibility).

## Isi saat ini (Floor 1 dan seterusnya)

- Dungeon procedural: ruangan + koridor, dibuat dari seed, makin besar tiap floor
- Pilih hero (pria/wanita), gerak 8 arah, lari, serang pedang
- Slime 3 jenis (hijau, tulang, lava), makin kuat di floor dalam
- Peti harta, peti kayu/tong/guci yang bisa dihancurkan, koin emas, hati (heal)
- Jebakan duri berirama, obor dan anglo dengan cahaya, tangga turun ke floor berikutnya
- HUD pixel (hati, emas, floor), layar mati, kembali ke judul

## Kontrol

| Aksi | Keyboard | Gamepad |
|---|---|---|
| Gerak | WASD / panah | Stik kiri / D-pad |
| Serang | J / Spasi | X |
| Buka peti | E / K | A |
| Lari | Shift | RB |
| Mulai | Enter | Start |

## Menjalankan

1. Asset CraftPix tidak ikut di repo (lisensinya melarang file mentah disebar di repo publik).
   Unzip keempat pack CraftPix ke satu folder, lalu:
   ```
   pip install pillow
   python3 tools/build_assets.py /path/ke/folder-pack
   ```
   Pack yang dipakai: Free 2D Top-Down Pixel Dungeon Asset Pack, Free Slime Mobs Pixel Art Top-Down Sprite Pack,
   Free Base 4 Direction Male Character Pixel Art, Free Base 4 Direction Female Character Pixel Art.
2. Buka folder ini di Godot 4.5+, tekan F5.

## Struktur

```
scenes/       title.tscn, main.tscn (node dibangun lewat kode)
scripts/
  game.gd         autoload: state run, seed, input map
  dungeon_gen.gd  generator layout floor
  level.gd        bangun tile, prop, musuh, cahaya; hook gameplay
  player.gd       hero
  slime.gd        musuh slime
  chest.gd, breakable.gd, pickup.gd, spike_trap.gd
  hud.gd, pixel_font.gd, sprite_lib.gd, title.gd
tools/
  build_assets.py  susun asset + atlas tile dari pack CraftPix
  selftest.gd      tes otomatis: godot --headless -- --floor=1 --selftest
```

Aturan visual: viewport 480x270, scale integer, filter nearest, grid 16 px, satu palet dari pack dungeon.

## Alat dev

- `godot -- --floor=3 --seed=42` langsung masuk floor 3
- `godot -- --floor=1 --overview --shot=peta.png` screenshot seluruh peta
- `godot --headless -- --floor=1 --selftest` tes serang, peti, emas, jebakan, tangga, mati

## Build APK release (Android)

Versi ada di dua tempat dan harus diubah bersamaan setiap rilis:
`project.godot` → `config/version`, dan `export_presets.cfg` → `version/name` + `version/code` (naikkan +1 tiap build).
Nama file: `build/DungeonX-v<versi>-build<code>-release.apk`.

Keystore release tidak disimpan di repo. Isi lewat environment variable lalu ekspor:
```
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/dungeonx-release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=dungeonx
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...
godot --headless --export-release "Android" build/DungeonX-v0.1.0-build1-release.apk
```
Pakai keystore yang sama untuk setiap update, kalau tidak HP akan menolak update.

| Versi | Build | Isi |
|---|---|---|
| 0.1.0 | 1 | Floor 1+, kontrol sentuh, rilis uji pertama |
