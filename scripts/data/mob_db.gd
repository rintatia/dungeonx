class_name MobDB
extends RefCounted
## Mob types, grades and the theme table (5 themes, each 3 floors, then a new Tier).

const ELEMENT_NAMES := {"fire": "FIRE", "water": "WATER", "earth": "EARTH", "wind": "WIND", "light": "LIGHT", "dark": "DARK"}
const ELEMENT_COLORS := {
	"fire": Color("e2542e"), "water": Color("4084e0"), "earth": Color("b08a4e"),
	"wind": Color("78ce96"), "light": Color("f0d66e"), "dark": Color("9a5cd6"),
}

## hp / atk are floor-1 values; speeds in px/s. Drops live in each theme (loot).
const MOBS := {
	"slime1": {"name": "GREEN SLIME", "hp": 10, "atk": 3, "walk": 22.0, "chase": 44.0, "exp": 4, "gold": [1, 3], "element": "earth"},
	"slime2": {"name": "BONE SLIME", "hp": 15, "atk": 4, "walk": 26.0, "chase": 50.0, "exp": 6, "gold": [2, 4], "element": "dark"},
	"slime3": {"name": "LAVA SLIME", "hp": 26, "atk": 6, "walk": 20.0, "chase": 40.0, "exp": 10, "gold": [4, 8], "element": "fire", "light": Color(1.0, 0.5, 0.2)},
	"orc1": {"name": "ORC GRUNT", "hp": 18, "atk": 5, "walk": 26.0, "chase": 52.0, "exp": 8, "gold": [2, 5], "element": "earth"},
	"orc2": {"name": "ORC HUNTER", "hp": 22, "atk": 6, "walk": 30.0, "chase": 60.0, "exp": 10, "gold": [3, 6], "element": "wind"},
	"orc3": {"name": "ORC WARLORD", "hp": 30, "atk": 8, "walk": 26.0, "chase": 54.0, "exp": 14, "gold": [5, 9], "element": "earth"},
	"vamp1": {"name": "FLEDGLING VAMPIRE", "hp": 20, "atk": 6, "walk": 30.0, "chase": 62.0, "exp": 11, "gold": [3, 7], "element": "dark"},
	"vamp2": {"name": "VAMPIRE SERVANT", "hp": 24, "atk": 7, "walk": 30.0, "chase": 58.0, "exp": 12, "gold": [4, 8], "element": "dark"},
	"vamp3": {"name": "VAMPIRE LORD", "hp": 34, "atk": 9, "walk": 28.0, "chase": 56.0, "exp": 16, "gold": [6, 11], "element": "dark"},
	"plant1": {"name": "MAW FLOWER", "hp": 16, "atk": 5, "walk": 18.0, "chase": 36.0, "exp": 7, "gold": [2, 4], "element": "water"},
	"plant2": {"name": "HUNGRY ROOT", "hp": 20, "atk": 6, "walk": 18.0, "chase": 38.0, "exp": 9, "gold": [2, 5], "element": "earth"},
	"plant3": {"name": "VENOM ROSE", "hp": 26, "atk": 7, "walk": 20.0, "chase": 40.0, "exp": 12, "gold": [3, 6], "element": "water"},
}

const GRADES := {
	"normal": {"name": "", "hp": 1.0, "atk": 1.0, "exp": 1.0, "rolls": 1, "rare": 0.0, "scale": 1, "outline": Color(0, 0, 0, 0)},
	"elite": {"name": "ELITE", "hp": 1.8, "atk": 1.4, "exp": 2.0, "rolls": 2, "rare": 0.25, "scale": 1, "outline": Color("6fb6ff")},
	"champion": {"name": "CHAMPION", "hp": 3.0, "atk": 1.8, "exp": 4.0, "rolls": 3, "rare": 1.0, "scale": 1, "outline": Color("ffc84a")},
	"boss": {"name": "BOS", "hp": 6.0, "atk": 2.0, "exp": 15.0, "rolls": 5, "rare": 1.0, "scale": 2, "outline": Color("ff4a5c")},
}

const THEMES := [
	{"id": "crypt", "fish": "fish_cave", "name": "CRYPT OF ASHES", "floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1),
		"dark": Color(0.30, 0.28, 0.42), "torch": Color(1.0, 0.66, 0.38), "circle": Color("8f6cff"),
		"mobs": ["slime1", "slime2", "orc1"], "boss": "orc3", "boss_name": "TOMB WARDEN", "key": "key_crypt", "book": "book_earth",
		"nodes": ["ore_iron", "ore_sulfur"], "foods": ["mushroom", "banana"],
		"trophy": "crypt_crown", "loot": {"slime1": ["crypt_bone", 0.6], "slime2": ["crypt_skull", 0.55], "orc1": ["crypt_candle", 0.5], "orc3": ["crypt_skull", 0.6]}},
	{"id": "sewer", "fish": "fish_moss", "name": "DROWNED SEWERS", "floor_tint": Color(0.82, 1.0, 0.88), "wall_tint": Color(0.78, 0.95, 0.84),
		"dark": Color(0.22, 0.32, 0.30), "torch": Color(0.6, 1.0, 0.7), "circle": Color("4fd8a8"),
		"mobs": ["slime1", "plant1", "plant2"], "boss": "plant3", "boss_name": "BLOOM QUEEN", "key": "key_sewer", "book": "book_water",
		"nodes": ["ore_mithril", "ore_quartz"], "foods": ["mushroom_brown", "broccoli"],
		"trophy": "sewer_bloom", "loot": {"slime1": ["sewer_spawn", 0.6], "plant1": ["sewer_pod", 0.55], "plant2": ["sewer_eye", 0.5], "plant3": ["sewer_eye", 0.6]}},
	{"id": "frost", "fish": "fish_frost", "name": "FROZEN CATACOMB", "floor_tint": Color(0.86, 0.94, 1.12), "wall_tint": Color(0.84, 0.92, 1.1),
		"dark": Color(0.24, 0.30, 0.46), "torch": Color(0.62, 0.82, 1.0), "circle": Color("8fd8ff"),
		"mobs": ["vamp1", "orc2", "slime2"], "boss": "vamp3", "boss_name": "FROST KING", "key": "key_frost", "book": "book_wind",
		"nodes": ["ore_frost", "ore_adamant"], "foods": ["lemon", "tomato"],
		"trophy": "frost_heart", "loot": {"vamp1": ["frost_hand", 0.5], "orc2": ["frost_tusk", 0.5], "slime2": ["frost_shard", 0.6], "vamp3": ["frost_hand", 0.6]}},
	{"id": "forge", "fish": "fish_ember", "name": "MOLTEN FORGE", "floor_tint": Color(1.12, 0.86, 0.78), "wall_tint": Color(1.08, 0.80, 0.72),
		"dark": Color(0.40, 0.22, 0.20), "torch": Color(1.0, 0.5, 0.25), "circle": Color("ff8a3c"),
		"mobs": ["slime3", "orc2", "orc3"], "boss": "slime3", "boss_name": "MAGMA KING", "key": "key_forge", "book": "book_fire",
		"nodes": ["ore_ember", "ore_gold"], "foods": ["chili", "pumpkin"],
		"trophy": "forge_ember", "loot": {"slime3": ["forge_slag", 0.6], "orc2": ["forge_horn", 0.5], "orc3": ["forge_chain", 0.5]}},
	{"id": "void", "fish": "fish_void", "name": "VOID SANCTUM", "floor_tint": Color(0.92, 0.82, 1.1), "wall_tint": Color(0.86, 0.76, 1.08),
		"dark": Color(0.26, 0.20, 0.40), "torch": Color(0.85, 0.55, 1.0), "circle": Color("d06cff"),
		"mobs": ["vamp2", "plant3", "slime2"], "boss": "vamp3", "boss_name": "VOID PRIEST", "key": "key_void", "book": "book_dark",
		"nodes": ["ore_amethyst", "ore_blood"], "foods": ["grape"],
		"trophy": "void_eye", "loot": {"vamp2": ["void_egg", 0.5], "plant3": ["void_pod", 0.5], "slime2": ["void_thorn", 0.6], "vamp3": ["void_egg", 0.6]}},
]


static func theme_index(floor_num: int) -> int:
	return int((floor_num - 1) / 3) % THEMES.size()


static func theme(floor_num: int) -> Dictionary:
	return THEMES[theme_index(floor_num)]


static func tier(floor_num: int) -> int:
	return int((floor_num - 1) / (3 * THEMES.size())) + 1


static func is_boss_floor(floor_num: int) -> bool:
	return floor_num % 3 == 0


## Stat multiplier for depth: +12% per floor, x1.35 per Tier.
static func power(floor_num: int) -> float:
	return pow(1.12, floor_num - 1) * pow(1.35, tier(floor_num) - 1)


## Void Sanctum alternates its book: dark on odd Tiers, light on even Tiers.
static func boss_book(floor_num: int) -> String:
	var t := theme(floor_num)
	if t.id == "void" and tier(floor_num) % 2 == 0:
		return "book_light"
	return t.book


static var _sheets := {}


static func sheets() -> Dictionary:
	if _sheets.is_empty():
		var f := FileAccess.open("res://assets/data/mob_sheets.json", FileAccess.READ)
		_sheets = JSON.parse_string(f.get_as_text())
	return _sheets
