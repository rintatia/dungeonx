class_name ItemDB
extends RefCounted
## Every item in the game. icon = name in assets/data/icons.json.
## floor = [first floor it can drop, last floor] (0 = no limit).
## Only food and potion categories can ever be bought (GDD: Item dan ekonomi).

const RARITY_NAMES := ["UMUM", "TIDAK UMUM", "LANGKA", "EPIK", "LEGENDA"]
const RARITY_COLORS := [Color("c9d1e8"), Color("7fe08a"), Color("6fb6ff"), Color("c58cff"), Color("ffc84a")]
const CATEGORIES := {
	"material": "MATERIAL", "ore": "BIJIH", "food": "BAHAN MASAK", "potion": "POTION",
	"key": "KUNCI", "book": "BUKU ELEMEN", "core": "INTI ELEMEN",
}

const ITEMS := {
	# --- mob materials
	"gel_green": {"name": "LENDIR HIJAU", "cat": "material", "icon": "gel_green", "rarity": 0, "price": 3, "desc": "SISA SLIME HIJAU. BAHAN RACIK."},
	"gel_bone": {"name": "LENDIR TULANG", "cat": "material", "icon": "gel_bone", "rarity": 0, "price": 5, "desc": "LENDIR UNGU BERISI SERPIH TULANG."},
	"gel_lava": {"name": "LENDIR LAVA", "cat": "material", "icon": "gel_lava", "rarity": 1, "price": 12, "desc": "MASIH HANGAT. BAHAN TEMPA API."},
	"orc_fang": {"name": "TARING ORC", "cat": "material", "icon": "fang", "rarity": 0, "price": 6, "desc": "TARING KASAR DARI ORC."},
	"orc_cloth": {"name": "KAIN ORC", "cat": "material", "icon": "cloth_brown", "rarity": 0, "price": 4, "desc": "KAIN LUSUH, MASIH BISA DIPAKAI."},
	"vamp_fang": {"name": "TARING VAMPIR", "cat": "material", "icon": "fang_red", "rarity": 1, "price": 14, "desc": "TAJAM DAN DINGIN."},
	"vamp_cloth": {"name": "JUBAH SOBEK", "cat": "material", "icon": "cloth_red", "rarity": 1, "price": 11, "desc": "SOBEKAN JUBAH BANGSAWAN MALAM."},
	"plant_leaf": {"name": "DAUN PEMANGSA", "cat": "material", "icon": "leaf", "rarity": 0, "price": 5, "desc": "DAUN TEBAL DARI TANAMAN PEMANGSA."},
	"plant_seed": {"name": "BIJI BERACUN", "cat": "material", "icon": "seed", "rarity": 1, "price": 10, "desc": "JANGAN DIMAKAN. BAHAN RACIK."},
	"bone": {"name": "TULANG", "cat": "material", "icon": "bone", "rarity": 0, "price": 2, "desc": "TULANG DARI KEDALAMAN MAKAM."},
	# --- element cores (rare, elite+)
	"core_fire": {"name": "INTI API", "cat": "core", "icon": "core_fire", "rarity": 2, "price": 40, "desc": "INTI ELEMEN API. UNTUK TEMPA ELEMEN."},
	"core_water": {"name": "INTI AIR", "cat": "core", "icon": "core_water", "rarity": 2, "price": 40, "desc": "INTI ELEMEN AIR. UNTUK TEMPA ELEMEN."},
	"core_earth": {"name": "INTI TANAH", "cat": "core", "icon": "core_earth", "rarity": 2, "price": 40, "desc": "INTI ELEMEN TANAH. UNTUK TEMPA ELEMEN."},
	"core_wind": {"name": "INTI ANGIN", "cat": "core", "icon": "core_wind", "rarity": 2, "price": 40, "desc": "INTI ELEMEN ANGIN. UNTUK TEMPA ELEMEN."},
	"core_light": {"name": "INTI CAHAYA", "cat": "core", "icon": "core_light", "rarity": 3, "price": 70, "desc": "INTI ELEMEN CAHAYA. SANGAT LANGKA."},
	"core_dark": {"name": "INTI KEGELAPAN", "cat": "core", "icon": "core_dark", "rarity": 3, "price": 70, "desc": "INTI ELEMEN KEGELAPAN. SANGAT LANGKA."},
	# --- ores (gather nodes + drops)
	"ore_iron": {"name": "BIJIH BESI", "cat": "ore", "icon": "ore_iron", "rarity": 0, "price": 4, "floor": [1, 0], "desc": "BAHAN PEDANG BESI."},
	"ore_sulfur": {"name": "BELERANG", "cat": "ore", "icon": "ore_sulfur", "rarity": 0, "price": 3, "floor": [1, 0], "desc": "BERBAU TAJAM. BAHAN RACIK."},
	"ore_quartz": {"name": "KUARSA", "cat": "ore", "icon": "ore_quartz", "rarity": 1, "price": 9, "floor": [2, 0], "desc": "KRISTAL MERAH MUDA YANG JERNIH."},
	"ore_gold": {"name": "BIJIH EMAS", "cat": "ore", "icon": "ore_gold", "rarity": 1, "price": 15, "floor": [3, 0], "desc": "BERKILAU. HARGANYA TINGGI."},
	"ore_frost": {"name": "KRISTAL ES", "cat": "ore", "icon": "ore_frost", "rarity": 1, "price": 18, "floor": [7, 0], "desc": "TIDAK PERNAH MENCAIR."},
	"ore_mithril": {"name": "MITHRIL", "cat": "ore", "icon": "ore_mithril", "rarity": 2, "price": 30, "floor": [10, 0], "desc": "LOGAM RINGAN. BAHAN PEDANG MITHRIL."},
	"ore_ember": {"name": "BIJIH BARA", "cat": "ore", "icon": "ore_ember", "rarity": 2, "price": 28, "floor": [10, 0], "desc": "MENYALA DARI DALAM."},
	"ore_amethyst": {"name": "AMETIS", "cat": "ore", "icon": "ore_amethyst", "rarity": 2, "price": 34, "floor": [13, 0], "desc": "BATU UNGU PENYIMPAN SIHIR."},
	"ore_blood": {"name": "KRISTAL DARAH", "cat": "ore", "icon": "ore_blood", "rarity": 3, "price": 55, "floor": [13, 0], "desc": "BERDENYUT PELAN."},
	"ore_adamant": {"name": "ADAMANT", "cat": "ore", "icon": "ore_adamant", "rarity": 3, "price": 60, "floor": [16, 0], "desc": "LOGAM TERKERAS. PEDANG ADAMANT."},
	# --- cooking ingredients (drop, gather, shop later)
	"mushroom": {"name": "JAMUR PUCAT", "cat": "food", "icon": "mushroom", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "BISA DIMAKAN MENTAH. +3 HP."},
	"mushroom_brown": {"name": "JAMUR COKLAT", "cat": "food", "icon": "mushroom_brown", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "GURIH SETELAH DIMASAK. +3 HP."},
	"tomato": {"name": "TOMAT GELAP", "cat": "food", "icon": "tomato", "rarity": 0, "price": 3, "heal": 4, "floor": [1, 0], "desc": "MANIS ASAM. +4 HP."},
	"chili": {"name": "CABAI API", "cat": "food", "icon": "chili", "rarity": 1, "price": 6, "heal": 2, "floor": [4, 0], "desc": "PEDAS. BAHAN MASAKAN API."},
	"grape": {"name": "ANGGUR MALAM", "cat": "food", "icon": "grape", "rarity": 1, "price": 7, "heal": 5, "floor": [4, 0], "desc": "BAHAN RACIK. +5 HP."},
	"banana": {"name": "PISANG GUA", "cat": "food", "icon": "banana", "rarity": 0, "price": 3, "heal": 4, "floor": [1, 0], "desc": "MENGENYANGKAN. +4 HP."},
	"pumpkin": {"name": "LABU EMAS", "cat": "food", "icon": "pumpkin", "rarity": 2, "price": 15, "heal": 10, "floor": [7, 0], "desc": "BESAR DAN MANIS. +10 HP."},
	"broccoli": {"name": "SAYUR BATU", "cat": "food", "icon": "broccoli", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "KERAS TAPI SEHAT. +3 HP."},
	"lemon": {"name": "LEMON KUNING", "cat": "food", "icon": "lemon", "rarity": 0, "price": 3, "heal": 3, "floor": [1, 0], "desc": "ASAM SEGAR. +3 HP."},
	# --- potions (buyable later, chests now)
	"potion_small": {"name": "POTION KECIL", "cat": "potion", "icon": "potion_red", "rarity": 0, "price": 10, "heal": 20, "desc": "PULIHKAN 20 HP."},
	"potion_big": {"name": "POTION BESAR", "cat": "potion", "icon": "potion_big", "rarity": 1, "price": 30, "heal": 60, "desc": "PULIHKAN 60 HP."},
	"antidote": {"name": "PENANGKAL", "cat": "potion", "icon": "potion_green", "rarity": 0, "price": 8, "heal": 5, "desc": "HILANGKAN RACUN. +5 HP."},
	# --- boss keys (one per theme, opens the locked exit circle)
	"key_crypt": {"name": "KUNCI MAKAM", "cat": "key", "icon": "key", "rarity": 2, "price": 50, "desc": "MEMBUKA LINGKARAN SIHIR FLOOR BOS MAKAM."},
	"key_sewer": {"name": "KUNCI LUMUT", "cat": "key", "icon": "key", "rarity": 2, "price": 80, "desc": "MEMBUKA LINGKARAN SIHIR FLOOR BOS LUMUT."},
	"key_frost": {"name": "KUNCI BEKU", "cat": "key", "icon": "key", "rarity": 2, "price": 110, "desc": "MEMBUKA LINGKARAN SIHIR FLOOR BOS BEKU."},
	"key_forge": {"name": "KUNCI BARA", "cat": "key", "icon": "key", "rarity": 3, "price": 140, "desc": "MEMBUKA LINGKARAN SIHIR FLOOR BOS BARA."},
	"key_void": {"name": "KUNCI HAMPA", "cat": "key", "icon": "key", "rarity": 3, "price": 170, "desc": "MEMBUKA LINGKARAN SIHIR FLOOR BOS HAMPA."},
	# --- element books (bosses, always)
	"book_fire": {"name": "BUKU API", "cat": "book", "icon": "book_fire", "rarity": 3, "price": 200, "desc": "BUKU SKILL ELEMEN API. AKTIF DI V0.3."},
	"book_water": {"name": "BUKU AIR", "cat": "book", "icon": "book_water", "rarity": 3, "price": 200, "desc": "BUKU SKILL ELEMEN AIR. AKTIF DI V0.3."},
	"book_earth": {"name": "BUKU TANAH", "cat": "book", "icon": "book_earth", "rarity": 3, "price": 200, "desc": "BUKU SKILL ELEMEN TANAH. AKTIF DI V0.3."},
	"book_wind": {"name": "BUKU ANGIN", "cat": "book", "icon": "book_wind", "rarity": 3, "price": 200, "desc": "BUKU SKILL ELEMEN ANGIN. AKTIF DI V0.3."},
	"book_light": {"name": "BUKU CAHAYA", "cat": "book", "icon": "book_light", "rarity": 4, "price": 300, "desc": "BUKU SKILL ELEMEN CAHAYA. AKTIF DI V0.3."},
	"book_dark": {"name": "BUKU KEGELAPAN", "cat": "book", "icon": "book_dark", "rarity": 4, "price": 300, "desc": "BUKU SKILL ELEMEN KEGELAPAN. AKTIF DI V0.3."},
}

static var _icons := {}
static var _icon_tex: Texture2D


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func icon(id: String) -> AtlasTexture:
	if _icons.is_empty():
		var f := FileAccess.open("res://assets/data/icons.json", FileAccess.READ)
		_icons = JSON.parse_string(f.get_as_text())
		_icon_tex = load("res://assets/sprites/icons.png")
	var item := get_item(id)
	var idx := int(_icons.get(item.get("icon", ""), 0))
	var at := AtlasTexture.new()
	at.atlas = _icon_tex
	at.region = Rect2((idx % 16) * 16, (idx / 16) * 16, 16, 16)
	return at


## Sell price grows a little with depth so old items stay worth carrying.
static func sell_price(id: String) -> int:
	return int(get_item(id).get("price", 1))


## Floor loot that can drop anywhere on this floor (ores and ingredients).
static func floor_pool(floor_num: int, cats: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ITEMS:
		var it: Dictionary = ITEMS[id]
		if not cats.has(it.cat) or not it.has("floor"):
			continue
		var fr: Array = it.floor
		if floor_num >= fr[0] and (fr[1] == 0 or floor_num <= fr[1]):
			out.append(id)
	return out
