# DungeonX

Game dungeon crawler pixel top-down, floor tanpa batas. Dibuat dengan **Godot 4.5** (renderer GL Compatibility).

## Isi saat ini (v0.2.0)

- Layar 15:9 (480x288), dungeon procedural tanpa batas, tema berganti tiap 3 floor (5 tema, lalu Tier berikutnya)
- Lingkaran sihir beranimasi untuk masuk dan keluar; floor kelipatan 3 tersegel sampai bos kalah
- Bos tiap 3 floor: pasti menjatuhkan kunci floor dan buku elemen
- 12 jenis mob (slime, orc, vampir, tanaman pemangsa) dengan grade Normal, Elite, Champion, Bos
- Status bar Level, HP, EXP; naik level memulihkan HP
- Drop sesuai floor: material mob, bijih, bahan masak, potion, inti elemen
- Tas tanpa batas dengan tab kategori, detail item, harga jual, dan tombol pakai untuk makanan dan potion
- Titik tambang kristal, peti, jebakan duri, dekorasi per tema
- Simpan otomatis tiap masuk floor; mati = kehilangan drop dan emas floor itu, bangkit di checkpoint

## Kontrol

| Aksi | Keyboard | Gamepad |
|---|---|---|
| Gerak | WASD / panah | Stik kiri / D-pad |
| Serang | J / Spasi | X |
| Buka peti | E / K | A |
| Lari | Shift | RB |
| Tas | I / Tab | Y |
| Mulai / lanjut | Enter | Start |

## Menjalankan

1. Asset CraftPix tidak ikut di repo (lisensinya melarang file mentah disebar di repo publik).
   Unzip keempat pack CraftPix ke satu folder, lalu:
   ```
   pip install pillow
   python3 tools/build_assets.py /path/ke/folder-pack
   ```
   Pack yang dipakai: 2D Top-Down Pixel Dungeon, Slime Mobs, Base 4 Direction Male dan Female Character,
   Top-Down Orc, Vampire 4 Direction, Predator Plant Mobs, Top-Down Crystals, Pixel Art Plants for Farm,
   Cursed Land Tileset, Undead Tileset (semua versi gratis CraftPix).
2. Buka folder ini di Godot 4.5+, tekan F5.

## Struktur

```
scenes/       title.tscn, main.tscn (node dibangun lewat kode)
scripts/
  game.gd         autoload: state run, seed, input map
  dungeon_gen.gd  generator layout floor
  level.gd        bangun tile, prop, musuh, cahaya; hook gameplay
  player.gd       hero
  mob.gd          semua musuh (stat dari data/mob_db.gd)
  data/           item_db.gd, mob_db.gd (item, mob, grade, tema)
  bag_ui.gd, magic_circle.gd, gather_node.gd, telegraph.gd
  chest.gd, breakable.gd, pickup.gd, spike_trap.gd
  hud.gd, pixel_font.gd, sprite_lib.gd, title.gd
tools/
  build_assets.py  susun asset + atlas tile dari pack CraftPix
  selftest.gd      tes otomatis: godot --headless -- --floor=1 --selftest
```

Aturan visual: viewport minimal 480x270 yang melebar mengikuti layar (game.gd fit_screen), scale integer, bingkai 4% kiri-kanan di HP, filter nearest, grid 16 px, satu palet dari pack dungeon. Font: Departure Mono untuk teks dan Jacquard 24 untuk judul (keduanya SIL Open Font License, lihat folder fonts), selalu di kelipatan ukuran aslinya.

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
| 0.2.17 | 19 | 6 stat (STR, AGI, VIT, INT, DEX, LUK), 4 poin stat per level dibagi di window Status, ATK/MATK/DEF/ASPD/FLEE/CRIT/DMG/DROP, potion dan elixir per stat, save lama dapat poin kembali |
| 0.3.0 | 20 | Tahap 3: kostum Adventurer pria/wanita (semua animasi), 10 skill elemen dengan animasi, 3 slot skill di samping ATK, buku skill (READ di tas), Book Guide (tombol BOOK / B), tabel elemen |
| 0.4.0 | 21 | Tahap 4: home base (floor 0) dengan kasur, lemari, dapur, kuali, tungku dan landasan tempa; 10 masakan (heal + bonus 15 menit), 15 resep racik, 12 tingkat pedang + refine +10 + elemen; lingkaran sihir pilih floor; GO HOME di menu pause |
| 0.5.0 | 22 | Tahap 5: kota Ashford (pintu depan rumah), guild (pekerjaan harian, jual item, rank E-S), toko Pip, tavern The Rusty Mug (request warga, trader barter harian, rumor), 8 NPC, quest cerita Elder Maren, resep terkunci dari quest, 3 kostum hadiah, pelacak quest di HUD |
| 0.5.1 | 23 | Perbaikan dari main di HP: segitiga PLAY rata tengah, lingkaran sihir di tengah ruangan, obor berdiri di ruangan tanpa dinding, gaya tebing jadi dinding batu, air seperti kolam + jembatan kayu dari pack, dekorasi bisa dilewati, tombol skill batu rune, tidur dan duduk, denah rumah baru, asap cerobong di kota |
| 0.6.0 | 24 | Rombak: 10 hero pilihan (carousel geser), rambut bervolume + syal/circlet, dodge roll, combo 3 tebasan, jurus monster (lompat, seruduk, teleport, ludah racun), kill chain sampai x2, tantangan tiap floor, makam saat mati, cooldown potion 4 dtk, hadiah offline, HUD ringkas, kota senja |
| 0.6.1 | 25 | 24 hero orisinal (14 baru): twin tail, rambut sangat panjang, bob, kuncir samping, ahoge; topi penyihir, pita, telinga kucing dan kelinci, tanduk, mahkota, baret, goggles, jepit; warna mata sendiri; senjata beragam: tombak, tongkat sihir, tulang, palu, wajan, wortel, tongkat cakar kucing |
| 0.7.0 | 26 | 14 jenis monster baru beranimasi (gaya sama dengan mob dasar) tersebar di 20 tema; 12 bahan forage baru + 9 ikon makanan digambar ulang; 6 masakan baru; CONTINUE dan lemari bisa ganti ke hero mana pun tanpa kehilangan progres |
| 0.7.1 | 27 | Lingkaran peringatan merah hilang saat mob mati; kulit karakter lebih cerah; cahaya pemain lebih terang dan netral |
| 0.7.2 | 28 | 14 monster buatan kode dikeluarkan; semua tema kembali memakai monster CraftPix saja (bahan forage tetap didapat dari lantai dungeon) |
| 0.8.0 | 29 | Mob baru: 3 Big Jelly (pack slime CraftPix), Ember Phoenix dan Shroomkin (animasi kiriman); efek ledakan CraftPix untuk jurus, hantaman bos, dan kematian monster; dekor batu, sarang laba-laba, toples spesimen, rak alkimia; ikon potion dan pedang dari pack 32px; item baru Jelly Gel, Ember Feather, Spore Cap, Jelly Tonic, Phoenix Draught |
| 0.8.1 | 30 | Ikon aplikasi baru: Shroomkin di pintu dungeon |
| 0.8.2 | 31 | Ikon aplikasi: hanya Shroomkin (frame 6) di atas warna polos |
| 0.9.0 | 32 | Tinggal 2 hero, didesain ulang di atas animasi CraftPix: Kael (rambut hitam jabrik dengan poni merah, mantel panjang navy berlist perak, syal merah, mata merah, pedang) dan Lyra (ponytail tinggi cokelat kemerahan, baju merah berlist emas, syal teal, bot tinggi, tombak); hadiah kostum quest diganti gold; syal tidak lagi naik ke wajah saat menyerang |
| 0.9.1 | 33 | Layar tidak goyang lagi saat berjalan (kamera tanpa smoothing, interpolasi fisika); batu besar, pohon, reruntuhan, kristal, anglo api, patung, guci dan tong jadi padat; dekor kecil lantai tetap bisa dilewati |
| 0.2.16 | 18 | Tombol batu rune (pilihan B) rapat di sekitar ATK dengan tempat 3 skill, terrain: petak tanah kedua (autotile sudut, 3 varian), jalan setapak masuk-keluar, detail menumpuk di kaki dinding |
| 0.2.15 | 17 | Tombol RUN/ATK/OPEN: ikon berwarna tanpa lingkaran, dengan bayangan lembut |
| 0.2.14 | 16 | Keseimbangan ulang 60 floor (tools/balance.py): skala mob linear, bos tidak lagi one-shot, level naik wajar |
| 0.2.13 | 15 | Window Status (ATK, DEF, LUK, SPD, CRIT), 5 potion stat permanen, 5 elixir berwaktu bisa ditumpuk 2x, UI simetris (margin sama, teks tepat di tengah), tombol sentuh baru, detail lantai per gaya, sarang laba-laba, cahaya cairan |
| 0.2.12 | 14 | Drop unik tema 6-20 (45 material, 15 trofi, 15 kunci), Red/Black Key dan dungeon spesial (drop 2x/3x, rarity Myth, Guardian), jebakan baru (gas racun, panah, batu menggelinding, semburan api) dan status racun, tombol pause/play, tombol serang baru |
| 0.2.11 | 13 | 60 floor: 20 tema dengan tileset, bentuk peta (ruangan, gua, aula, labirin, pulau+jembatan), cairan, dekorasi besar, mob, dan musik sendiri. Aura grade hilang saat mob mati |
| 0.2.10 | 12 | Peti hanya bisa dibuka dengan tombol OPEN, tidak dengan pedang |
| 0.2.9 | 11 | Font pixel sendiri (5x7) lebih kecil, panel LV/HP/EXP dan shortcut baru, ikon item di tas 1:1, badge grade kecil dan aura hanya di pinggiran mob, kulit karakter lebih cerah, tombol pedang/tangan/sepatu, platform harus lewat tangga, menu Settings, BGM dan efek suara |
| 0.2.8 | 10 | Drop item per tema 3 floor (3 material mob + trofi bos + 2 ore + makanan + ikan + kunci), semua ikon item digambar ulang dan unik, save lama otomatis dikonversi |
| 0.2.7 | 9 | Shortcut 5 slot, cari item di tas, ikon tas baru, label grade mob, mati tanpa kehilangan item dan bangkit satu floor di atas, floor makin kompleks, kolam dan memancing, platform bertangga |
| 0.2.6 | 8 | Semua teks dalam game berbahasa Inggris |
| 0.2.5 | 7 | Tas baru, font Departure Mono, judul blackletter Jacquard, label Pria/Wanita, splash DungeonX, layar loading |
| 0.2.4 | 6 | Layar penuh setinggi HP dengan skala pixel bulat, bingkai aman kiri-kanan untuk tompel kamera |
| 0.2.3 | 5 | Font pixel Tiny5 yang lebih mudah dibaca |
| 0.2.2 | 4 | Corak lantai, kristal dan mob tidak lagi di dinding, kembali ke floor sebelumnya lewat lingkaran kedatangan |
| 0.2.1 | 3 | Backup otomatis Android dan kode save (salin dan pakai) agar progres aman saat uninstall |
| 0.2.0 | 2 | Inti RPG: 15:9, status bar, grade mob, bos, lingkaran sihir, tema, drop, tas, save, ikon baru |
| 0.1.0 | 1 | Floor 1+, kontrol sentuh, rilis uji pertama |
