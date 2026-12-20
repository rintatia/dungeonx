class_name ItemDB
extends RefCounted
## Every item in the game. icon = name in assets/data/icons.json.
## floor = [first floor it can drop, last floor] (0 = no limit).
## Only food and potion categories can ever be bought (GDD: Item dan ekonomi).

const RARITY_NAMES := ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY"]
const RARITY_COLORS := [Color("c9d1e8"), Color("7fe08a"), Color("6fb6ff"), Color("c58cff"), Color("ffc84a")]
const CATEGORIES := {
	"material": "MATERIAL", "ore": "ORE", "food": "INGREDIENT", "potion": "POTION",
	"key": "KEY", "book": "ELEMENT BOOK", "core": "ELEMENT CORE",
}

const ITEMS := {
	# --- mob materials
	"gel_green": {"name": "GREEN GEL", "cat": "material", "icon": "gel_green", "rarity": 0, "price": 3, "desc": "LEFT BY GREEN SLIMES. USED IN BREWING."},
	"gel_bone": {"name": "BONE GEL", "cat": "material", "icon": "gel_bone", "rarity": 0, "price": 5, "desc": "PURPLE GEL FULL OF BONE CHIPS."},
	"gel_lava": {"name": "LAVA GEL", "cat": "material", "icon": "gel_lava", "rarity": 1, "price": 12, "desc": "STILL WARM. USED FOR FIRE FORGING."},
	"orc_fang": {"name": "ORC FANG", "cat": "material", "icon": "fang", "rarity": 0, "price": 6, "desc": "A ROUGH FANG FROM AN ORC."},
	"orc_cloth": {"name": "ORC CLOTH", "cat": "material", "icon": "cloth_brown", "rarity": 0, "price": 4, "desc": "WORN CLOTH, STILL USABLE."},
	"vamp_fang": {"name": "VAMPIRE FANG", "cat": "material", "icon": "fang_red", "rarity": 1, "price": 14, "desc": "SHARP AND COLD."},
	"vamp_cloth": {"name": "TORN CLOAK", "cat": "material", "icon": "cloth_red", "rarity": 1, "price": 11, "desc": "A SCRAP OF A NIGHT NOBLE'S CLOAK."},
	"plant_leaf": {"name": "MAW LEAF", "cat": "material", "icon": "leaf", "rarity": 0, "price": 5, "desc": "A THICK LEAF FROM A PREDATOR PLANT."},
	"plant_seed": {"name": "VENOM SEED", "cat": "material", "icon": "seed", "rarity": 1, "price": 10, "desc": "DO NOT EAT. USED IN BREWING."},
	"bone": {"name": "BONE", "cat": "material", "icon": "bone", "rarity": 0, "price": 2, "desc": "A BONE FROM THE DEPTHS OF THE TOMB."},
	# --- element cores (rare, elite+)
	"core_fire": {"name": "FIRE CORE", "cat": "core", "icon": "core_fire", "rarity": 2, "price": 40, "desc": "A FIRE ELEMENT CORE FOR ELEMENT FORGING."},
	"core_water": {"name": "WATER CORE", "cat": "core", "icon": "core_water", "rarity": 2, "price": 40, "desc": "A WATER ELEMENT CORE FOR ELEMENT FORGING."},
	"core_earth": {"name": "EARTH CORE", "cat": "core", "icon": "core_earth", "rarity": 2, "price": 40, "desc": "AN EARTH ELEMENT CORE FOR ELEMENT FORGING."},
	"core_wind": {"name": "WIND CORE", "cat": "core", "icon": "core_wind", "rarity": 2, "price": 40, "desc": "A WIND ELEMENT CORE FOR ELEMENT FORGING."},
	"core_light": {"name": "LIGHT CORE", "cat": "core", "icon": "core_light", "rarity": 3, "price": 70, "desc": "A LIGHT ELEMENT CORE. VERY RARE."},
	"core_dark": {"name": "DARK CORE", "cat": "core", "icon": "core_dark", "rarity": 3, "price": 70, "desc": "A DARK ELEMENT CORE. VERY RARE."},
	# --- ores (gather nodes + drops)
	"ore_iron": {"name": "IRON ORE", "cat": "ore", "icon": "ore_iron", "rarity": 0, "price": 4, "floor": [1, 0], "desc": "FORGES AN IRON SWORD."},
	"ore_sulfur": {"name": "SULFUR", "cat": "ore", "icon": "ore_sulfur", "rarity": 0, "price": 3, "floor": [1, 0], "desc": "SHARP SMELL. USED IN BREWING."},
	"ore_quartz": {"name": "QUARTZ", "cat": "ore", "icon": "ore_quartz", "rarity": 1, "price": 9, "floor": [2, 0], "desc": "A CLEAR PINK CRYSTAL."},
	"ore_gold": {"name": "GOLD ORE", "cat": "ore", "icon": "ore_gold", "rarity": 1, "price": 15, "floor": [3, 0], "desc": "GLITTERING AND VALUABLE."},
	"ore_frost": {"name": "FROST CRYSTAL", "cat": "ore", "icon": "ore_frost", "rarity": 1, "price": 18, "floor": [7, 0], "desc": "IT NEVER MELTS."},
	"ore_mithril": {"name": "MITHRIL", "cat": "ore", "icon": "ore_mithril", "rarity": 2, "price": 30, "floor": [10, 0], "desc": "A LIGHT METAL. FORGES A MITHRIL SWORD."},
	"ore_ember": {"name": "EMBER ORE", "cat": "ore", "icon": "ore_ember", "rarity": 2, "price": 28, "floor": [10, 0], "desc": "GLOWS FROM WITHIN."},
	"ore_amethyst": {"name": "AMETHYST", "cat": "ore", "icon": "ore_amethyst", "rarity": 2, "price": 34, "floor": [13, 0], "desc": "A PURPLE STONE THAT HOLDS MAGIC."},
	"ore_blood": {"name": "BLOOD CRYSTAL", "cat": "ore", "icon": "ore_blood", "rarity": 3, "price": 55, "floor": [13, 0], "desc": "IT PULSES SLOWLY."},
	"ore_adamant": {"name": "ADAMANT", "cat": "ore", "icon": "ore_adamant", "rarity": 3, "price": 60, "floor": [16, 0], "desc": "THE HARDEST METAL. FORGES AN ADAMANT SWORD."},
	# --- cooking ingredients (drop, gather, shop later)
	"mushroom": {"name": "PALE MUSHROOM", "cat": "food", "icon": "mushroom", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "SAFE TO EAT RAW. +3 HP."},
	"mushroom_brown": {"name": "BROWN MUSHROOM", "cat": "food", "icon": "mushroom_brown", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "TASTY WHEN COOKED. +3 HP."},
	"tomato": {"name": "DARK TOMATO", "cat": "food", "icon": "tomato", "rarity": 0, "price": 3, "heal": 4, "floor": [1, 0], "desc": "SWEET AND SOUR. +4 HP."},
	"chili": {"name": "FIRE CHILI", "cat": "food", "icon": "chili", "rarity": 1, "price": 6, "heal": 2, "floor": [4, 0], "desc": "HOT. USED IN FIRE DISHES."},
	"grape": {"name": "NIGHT GRAPES", "cat": "food", "icon": "grape", "rarity": 1, "price": 7, "heal": 5, "floor": [4, 0], "desc": "USED IN BREWING. +5 HP."},
	"banana": {"name": "CAVE BANANA", "cat": "food", "icon": "banana", "rarity": 0, "price": 3, "heal": 4, "floor": [1, 0], "desc": "FILLING. +4 HP."},
	"pumpkin": {"name": "GOLDEN PUMPKIN", "cat": "food", "icon": "pumpkin", "rarity": 2, "price": 15, "heal": 10, "floor": [7, 0], "desc": "BIG AND SWEET. +10 HP."},
	"broccoli": {"name": "STONE GREENS", "cat": "food", "icon": "broccoli", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "TOUGH BUT HEALTHY. +3 HP."},
	"lemon": {"name": "YELLOW LEMON", "cat": "food", "icon": "lemon", "rarity": 0, "price": 3, "heal": 3, "floor": [1, 0], "desc": "SOUR AND FRESH. +3 HP."},
	# --- fish (caught in dungeon ponds)
	"fish_cave": {"name": "CAVE FISH", "cat": "food", "icon": "fish_cave", "rarity": 0, "price": 6, "heal": 8, "desc": "A PALE FISH FROM THE CRYPT POOLS. +8 HP."},
	"fish_moss": {"name": "MOSS CARP", "cat": "food", "icon": "fish_moss", "rarity": 1, "price": 12, "heal": 12, "desc": "TASTES OF THE SEWERS. +12 HP."},
	"fish_frost": {"name": "FROST CARP", "cat": "food", "icon": "fish_frost", "rarity": 1, "price": 18, "heal": 16, "desc": "COLD TO THE TOUCH. +16 HP."},
	"fish_ember": {"name": "EMBER KOI", "cat": "food", "icon": "fish_ember", "rarity": 2, "price": 26, "heal": 22, "desc": "SWIMS IN HOT WATER. +22 HP."},
	"fish_void": {"name": "VOID ANGLER", "cat": "food", "icon": "fish_void", "rarity": 2, "price": 34, "heal": 28, "desc": "ITS LURE GLOWS IN THE DARK. +28 HP."},
	"fish_gold": {"name": "GOLDEN FISH", "cat": "food", "icon": "fish_gold", "rarity": 3, "price": 120, "heal": 40, "desc": "A RARE CATCH. WORTH A LOT. +40 HP."},
	# --- potions (buyable later, chests now)
	"potion_small": {"name": "SMALL POTION", "cat": "potion", "icon": "potion_red", "rarity": 0, "price": 10, "heal": 20, "desc": "RESTORES 20 HP."},
	"potion_big": {"name": "LARGE POTION", "cat": "potion", "icon": "potion_big", "rarity": 1, "price": 30, "heal": 60, "desc": "RESTORES 60 HP."},
	"antidote": {"name": "ANTIDOTE", "cat": "potion", "icon": "potion_green", "rarity": 0, "price": 8, "heal": 5, "desc": "CURES POISON. +5 HP."},
	# --- boss keys (one per theme, opens the locked exit circle)
	"key_crypt": {"name": "TOMB KEY", "cat": "key", "icon": "key", "rarity": 2, "price": 50, "desc": "BREAKS THE SEAL ON THE TOMB BOSS FLOOR."},
	"key_sewer": {"name": "MOSS KEY", "cat": "key", "icon": "key", "rarity": 2, "price": 80, "desc": "BREAKS THE SEAL ON THE SEWER BOSS FLOOR."},
	"key_frost": {"name": "FROST KEY", "cat": "key", "icon": "key", "rarity": 2, "price": 110, "desc": "BREAKS THE SEAL ON THE FROST BOSS FLOOR."},
	"key_forge": {"name": "EMBER KEY", "cat": "key", "icon": "key", "rarity": 3, "price": 140, "desc": "BREAKS THE SEAL ON THE FORGE BOSS FLOOR."},
	"key_void": {"name": "VOID KEY", "cat": "key", "icon": "key", "rarity": 3, "price": 170, "desc": "BREAKS THE SEAL ON THE VOID BOSS FLOOR."},
	# --- element books (bosses, always)
	"book_fire": {"name": "BOOK OF FIRE", "cat": "book", "icon": "book_fire", "rarity": 3, "price": 200, "desc": "FIRE ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
	"book_water": {"name": "BOOK OF WATER", "cat": "book", "icon": "book_water", "rarity": 3, "price": 200, "desc": "WATER ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
	"book_earth": {"name": "BOOK OF EARTH", "cat": "book", "icon": "book_earth", "rarity": 3, "price": 200, "desc": "EARTH ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
	"book_wind": {"name": "BOOK OF WIND", "cat": "book", "icon": "book_wind", "rarity": 3, "price": 200, "desc": "WIND ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
	"book_light": {"name": "BOOK OF LIGHT", "cat": "book", "icon": "book_light", "rarity": 4, "price": 300, "desc": "LIGHT ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
	"book_dark": {"name": "BOOK OF DARKNESS", "cat": "book", "icon": "book_dark", "rarity": 4, "price": 300, "desc": "DARK ELEMENT SKILL BOOK. ACTIVE IN V0.3."},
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
