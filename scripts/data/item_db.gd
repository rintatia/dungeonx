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
	# --- mob materials, one set per theme (3 floors). Trophies drop from the theme boss.
	"crypt_bone": {"name": "OLD BONE", "cat": "material", "icon": "crypt_bone", "rarity": 0, "price": 3, "desc": "A BONE FROM THE CRYPT FLOOR. USED IN DARK BREWING."},
	"crypt_skull": {"name": "CRACKED SKULL", "cat": "material", "icon": "crypt_skull", "rarity": 0, "price": 5, "desc": "STILL GRINNING. GROUND INTO BONE DUST."},
	"crypt_candle": {"name": "TOMB CANDLE", "cat": "material", "icon": "crypt_candle", "rarity": 0, "price": 6, "desc": "BURNS WITH A COLD FLAME THAT NEVER GOES OUT."},
	"crypt_crown": {"name": "WARDEN'S CROWN", "cat": "material", "icon": "crypt_crown", "rarity": 3, "price": 90, "desc": "TROPHY OF THE TOMB WARDEN. SELLS WELL."},
	"sewer_spawn": {"name": "TOAD SPAWN", "cat": "material", "icon": "sewer_spawn", "rarity": 0, "price": 7, "desc": "SLIMY EGGS FROM THE DROWNED SEWERS."},
	"sewer_pod": {"name": "SPORE POD", "cat": "material", "icon": "sewer_pod", "rarity": 1, "price": 9, "desc": "BURSTS INTO SPORES WHEN SQUEEZED."},
	"sewer_eye": {"name": "WATCHER EYE", "cat": "material", "icon": "sewer_eye", "rarity": 1, "price": 11, "desc": "IT KEEPS LOOKING AT YOU."},
	"sewer_bloom": {"name": "BLOOM HEART", "cat": "material", "icon": "sewer_bloom", "rarity": 3, "price": 120, "desc": "TROPHY OF THE BLOOM QUEEN. STILL BEATING."},
	"frost_hand": {"name": "FROZEN HAND", "cat": "material", "icon": "frost_hand", "rarity": 1, "price": 14, "desc": "A HAND FROZEN SOLID. IT TWITCHES."},
	"frost_tusk": {"name": "ICE TUSK", "cat": "material", "icon": "frost_tusk", "rarity": 1, "price": 16, "desc": "AN ORC TUSK COVERED IN OLD ICE."},
	"frost_shard": {"name": "RIME SHARD", "cat": "material", "icon": "frost_shard", "rarity": 1, "price": 13, "desc": "A SHARD OF ICE THAT NEVER MELTS."},
	"frost_heart": {"name": "FROST HEART", "cat": "material", "icon": "frost_heart", "rarity": 3, "price": 150, "desc": "TROPHY OF THE FROST KING. COLD AS THE GRAVE."},
	"forge_slag": {"name": "MOLTEN SLAG", "cat": "material", "icon": "forge_slag", "rarity": 1, "price": 18, "desc": "COOLED ROCK WITH A FIRE STILL INSIDE."},
	"forge_horn": {"name": "BURNT HORN", "cat": "material", "icon": "forge_horn", "rarity": 2, "price": 22, "desc": "A HORN BLACKENED BY THE FORGE."},
	"forge_chain": {"name": "BROKEN CHAIN", "cat": "material", "icon": "forge_chain", "rarity": 2, "price": 20, "desc": "SLAVE CHAIN FROM THE MOLTEN FORGE. GOOD IRON."},
	"forge_ember": {"name": "KING'S EMBER", "cat": "material", "icon": "forge_ember", "rarity": 3, "price": 180, "desc": "TROPHY OF THE MAGMA KING. NEVER COOLS."},
	"void_egg": {"name": "VOID EGG", "cat": "material", "icon": "void_egg", "rarity": 2, "price": 28, "desc": "SOMETHING MOVES INSIDE."},
	"void_pod": {"name": "MANY-EYE POD", "cat": "material", "icon": "void_pod", "rarity": 2, "price": 26, "desc": "EVERY EYE BLINKS AT A DIFFERENT TIME."},
	"void_thorn": {"name": "BLACK THORN", "cat": "material", "icon": "void_thorn", "rarity": 2, "price": 24, "desc": "A THORN THAT DRINKS LIGHT."},
	"void_eye": {"name": "PRIEST'S EYE", "cat": "material", "icon": "void_eye", "rarity": 4, "price": 220, "desc": "TROPHY OF THE VOID PRIEST. IT STILL SEES."},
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
	"key_crypt": {"name": "TOMB KEY", "cat": "key", "icon": "key_crypt", "rarity": 2, "price": 50, "desc": "BREAKS THE SEAL ON THE TOMB BOSS FLOOR."},
	"key_sewer": {"name": "MOSS KEY", "cat": "key", "icon": "key_sewer", "rarity": 2, "price": 80, "desc": "BREAKS THE SEAL ON THE SEWER BOSS FLOOR."},
	"key_frost": {"name": "FROST KEY", "cat": "key", "icon": "key_frost", "rarity": 2, "price": 110, "desc": "BREAKS THE SEAL ON THE FROST BOSS FLOOR."},
	"key_forge": {"name": "EMBER KEY", "cat": "key", "icon": "key_forge", "rarity": 3, "price": 140, "desc": "BREAKS THE SEAL ON THE FORGE BOSS FLOOR."},
	"key_void": {"name": "VOID KEY", "cat": "key", "icon": "key_void", "rarity": 3, "price": 170, "desc": "BREAKS THE SEAL ON THE VOID BOSS FLOOR."},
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


## Floor loot of this floor's theme (its ores and its foods).
static func floor_pool(floor_num: int, cats: Array) -> Array[String]:
	var t := MobDB.theme(floor_num)
	var out: Array[String] = []
	for id in t.nodes + t.foods:
		if ITEMS.has(id) and cats.has(ITEMS[id].cat):
			out.append(id)
	return out


## Old saves held items that were replaced by per-theme ones.
const RENAMED := {
	"gel_green": "sewer_spawn", "gel_bone": "crypt_skull", "gel_lava": "forge_slag", "orc_fang": "frost_tusk",
	"orc_cloth": "crypt_candle", "vamp_fang": "frost_hand", "vamp_cloth": "void_thorn", "plant_leaf": "sewer_eye",
	"plant_seed": "sewer_pod", "bone": "crypt_bone",
}
