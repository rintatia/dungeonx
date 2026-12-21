class_name MobDB
extends RefCounted
## Mob types, grades and the theme table (20 themes of 3 floors = 60 floors,
## then the cycle repeats one Tier harder).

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
	# big jellies (CraftPix slime sheets), phoenix and shroomkin (tools/new_mobs.py)
	"jelly1": {"name": "BIG JELLY", "hp": 34, "atk": 6, "walk": 16.0, "chase": 36.0, "exp": 14, "gold": [4, 9], "element": "earth", "big": true},
	"jelly2": {"name": "TIDE JELLY", "hp": 40, "atk": 7, "walk": 16.0, "chase": 36.0, "exp": 16, "gold": [5, 10], "element": "water", "big": true},
	"jelly3": {"name": "MAGMA JELLY", "hp": 48, "atk": 9, "walk": 16.0, "chase": 38.0, "exp": 20, "gold": [6, 12], "element": "fire", "big": true, "light": Color(1.0, 0.45, 0.3)},
	"phoenix1": {"name": "EMBER PHOENIX", "hp": 22, "atk": 8, "walk": 34.0, "chase": 66.0, "exp": 15, "gold": [5, 10], "element": "fire", "light": Color(1.0, 0.6, 0.25)},
	"fungus1": {"name": "SHROOMKIN", "hp": 16, "atk": 5, "walk": 20.0, "chase": 42.0, "exp": 7, "gold": [2, 5], "element": "earth"},
	# code-drawn families (no longer spawned)
	"sprout1": {"name": "SPROUTLING", "hp": 10, "atk": 3, "walk": 22.0, "chase": 44.0, "exp": 4, "gold": [1, 3], "element": "earth"},
	"shroom1": {"name": "CAPWALKER", "hp": 14, "atk": 4, "walk": 18.0, "chase": 36.0, "exp": 6, "gold": [1, 4], "element": "earth"},
	"beetle1": {"name": "HORNBACK", "hp": 20, "atk": 5, "walk": 24.0, "chase": 56.0, "exp": 8, "gold": [2, 5], "element": "earth"},
	"bee1": {"name": "STINGWING", "hp": 9, "atk": 4, "walk": 34.0, "chase": 70.0, "exp": 6, "gold": [1, 4], "element": "wind"},
	"snail1": {"name": "SHELLCREEP", "hp": 26, "atk": 4, "walk": 12.0, "chase": 26.0, "exp": 8, "gold": [2, 5], "element": "water"},
	"mole1": {"name": "BURROWER", "hp": 14, "atk": 5, "walk": 26.0, "chase": 50.0, "exp": 7, "gold": [2, 5], "element": "earth"},
	"wisp1": {"name": "WILL-O-WISP", "hp": 10, "atk": 5, "walk": 30.0, "chase": 58.0, "exp": 7, "gold": [2, 5], "element": "water", "light": Color(0.5, 0.9, 1.0)},
	"imp1": {"name": "IMP", "hp": 14, "atk": 6, "walk": 32.0, "chase": 62.0, "exp": 9, "gold": [3, 6], "element": "fire"},
	"mimic1": {"name": "MIMIC", "hp": 24, "atk": 7, "walk": 16.0, "chase": 60.0, "exp": 14, "gold": [6, 14], "element": "dark"},
	"eye1": {"name": "WATCHER", "hp": 16, "atk": 5, "walk": 22.0, "chase": 40.0, "exp": 9, "gold": [2, 6], "element": "dark"},
	"bat1": {"name": "DUSK BAT", "hp": 9, "atk": 4, "walk": 40.0, "chase": 74.0, "exp": 6, "gold": [1, 4], "element": "wind"},
	"golem1": {"name": "MOSS GOLEM", "hp": 34, "atk": 7, "walk": 14.0, "chase": 30.0, "exp": 14, "gold": [4, 9], "element": "earth"},
	"doll1": {"name": "CURSED DOLL", "hp": 16, "atk": 5, "walk": 26.0, "chase": 52.0, "exp": 9, "gold": [2, 6], "element": "dark"},
	"candle1": {"name": "WICKLING", "hp": 14, "atk": 6, "walk": 20.0, "chase": 40.0, "exp": 9, "gold": [3, 6], "element": "fire", "light": Color(0.8, 0.5, 1.0)},
}

const GRADES := {
	"normal": {"name": "", "hp": 1.0, "atk": 1.0, "exp": 1.0, "rolls": 1, "rare": 0.0, "scale": 1, "outline": Color(0, 0, 0, 0)},
	"elite": {"name": "ELITE", "hp": 1.8, "atk": 1.2, "exp": 2.0, "rolls": 2, "rare": 0.25, "scale": 1, "outline": Color("6fb6ff")},
	"champion": {"name": "CHAMPION", "hp": 3.0, "atk": 1.3, "exp": 4.0, "rolls": 3, "rare": 1.0, "scale": 1, "outline": Color("ffc84a")},
	"boss": {"name": "BOSS", "hp": 5.0, "atk": 1.0, "exp": 15.0, "rolls": 5, "rare": 1.0, "scale": 2, "outline": Color("ff4a5c")},
}

const THEMES := [
	{"id": "crypt", "name": "CRYPT OF ASHES", "style": "dungeon", "layout": "rooms", "liquid": "", "pools": false, "decor": "crypt", "big": "", "music": "crypt",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("4d4770"), "torch": Color("ffa861"), "circle": Color("8f6cff"), "fish": "fish_cave",
		"mobs": ["slime1", "slime2", "orc1", "fungus1"], "names": {"fungus1": "GRAVE SHROOM", "slime1": "GRAVE OOZE", "slime2": "BONE SLIME", "orc1": "TOMB ROBBER"}, "tints": {"slime1": Color("b8c4a0")},
		"boss": "orc3", "boss_name": "TOMB WARDEN", "boss_tint": Color("ffffff"), "key": "key_crypt", "book": "book_earth",
		"nodes": ["ore_iron", "ore_sulfur"], "foods": ["mushroom", "banana", "corn", "potato"], "trophy": "crypt_crown", "loot": {"fungus1": ["spore_cap", 0.4], "slime1": ["crypt_bone", 0.6], "slime2": ["crypt_skull", 0.55], "orc1": ["crypt_candle", 0.5], "orc3": ["crypt_skull", 0.6], "candle1": ["honeycomb", 0.3], "doll1": ["acorn", 0.3]}},
	{"id": "sewer", "name": "DROWNED SEWERS", "style": "manor", "layout": "islands", "liquid": "water", "pools": false, "decor": "sewer", "big": "", "music": "sewer",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("38524d"), "torch": Color("99ffb3"), "circle": Color("4fd8a8"), "fish": "fish_moss",
		"mobs": ["slime1", "plant1", "plant2", "jelly1", "fungus1"], "names": {"jelly1": "SEWER JELLY", "slime1": "SEWER SLIME", "plant1": "MAW FLOWER", "plant2": "HUNGRY ROOT"}, "tints": {"slime1": Color("9fe0a0")},
		"boss": "plant3", "boss_name": "BLOOM QUEEN", "boss_tint": Color("ffffff"), "key": "key_sewer", "book": "book_water",
		"nodes": ["ore_mithril", "ore_quartz"], "foods": ["mushroom_brown", "broccoli", "morel", "carrot"], "trophy": "sewer_bloom", "loot": {"fungus1": ["spore_cap", 0.4], "jelly1": ["jelly_gel", 0.4], "slime1": ["sewer_spawn", 0.6], "plant1": ["sewer_pod", 0.55], "plant2": ["sewer_eye", 0.5], "plant3": ["sewer_eye", 0.6], "snail1": ["carrot", 0.45], "eye1": ["bluecap", 0.35]}},
	{"id": "frost", "name": "FROZEN CATACOMB", "style": "snow", "layout": "caves", "liquid": "ice", "pools": true, "decor": "frost", "big": "snow", "music": "frost",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("3d4d75"), "torch": Color("9ed1ff"), "circle": Color("8fd8ff"), "fish": "fish_frost",
		"mobs": ["vamp1", "orc2", "slime2", "jelly2"], "names": {"jelly2": "FROST JELLY", "vamp1": "FROST FLEDGLING", "orc2": "ICE HUNTER", "slime2": "RIME SLIME", "golem1": "FROST GOLEM", "wisp1": "ICE WISP"}, "tints": {"jelly2": Color("c8e8ff"), "vamp1": Color("b0d8ff"), "orc2": Color("a8d0f0"), "slime2": Color("c8e8ff"), "golem1": Color("9fc8f0")},
		"boss": "vamp3", "boss_name": "FROST KING", "boss_tint": Color("b8dcff"), "key": "key_frost", "book": "book_wind",
		"nodes": ["ore_frost", "ore_adamant"], "foods": ["lemon", "tomato", "frostbloom", "bluecap"], "trophy": "frost_heart", "loot": {"jelly2": ["jelly_gel", 0.4], "vamp1": ["frost_hand", 0.5], "orc2": ["frost_tusk", 0.5], "slime2": ["frost_shard", 0.6], "vamp3": ["frost_hand", 0.6], "wisp1": ["frostbloom", 0.35], "golem1": ["bluecap", 0.35]}},
	{"id": "forge", "name": "MOLTEN FORGE", "style": "ash", "layout": "halls", "liquid": "lava", "pools": true, "decor": "forge", "big": "burned", "music": "forge",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("663833"), "torch": Color("ff8040"), "circle": Color("ff8a3c"), "fish": "fish_ember",
		"mobs": ["slime3", "orc2", "orc3", "jelly3", "phoenix1"], "names": {"slime3": "LAVA SLIME", "orc2": "FORGE HUNTER", "orc3": "SMELTER BRUTE", "golem1": "MAGMA GOLEM"}, "tints": {"orc2": Color("ffb090"), "orc3": Color("ffa080"), "golem1": Color("ff9a6a")},
		"boss": "slime3", "boss_name": "MAGMA KING", "boss_tint": Color("ffc070"), "key": "key_forge", "book": "book_fire",
		"nodes": ["ore_ember", "ore_gold"], "foods": ["chili", "pumpkin", "potato", "corn"], "trophy": "forge_ember", "loot": {"phoenix1": ["ember_feather", 0.3], "jelly3": ["jelly_gel", 0.4], "slime3": ["forge_slag", 0.6], "orc2": ["forge_horn", 0.5], "orc3": ["forge_chain", 0.5], "imp1": ["corn", 0.4], "golem1": ["bluecap", 0.35]}},
	{"id": "void", "name": "VOID SANCTUM", "style": "temple", "layout": "islands", "liquid": "void", "pools": false, "decor": "void", "big": "crystal_dark", "music": "void",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("423366"), "torch": Color("d98cff"), "circle": Color("d06cff"), "fish": "fish_void",
		"mobs": ["vamp2", "plant3", "slime2", "jelly2"], "names": {"jelly2": "VOID JELLY", "vamp2": "VOID SERVANT", "plant3": "VOID ROSE", "slime2": "NULL SLIME"}, "tints": {"jelly2": Color("c8a0ff"), "vamp2": Color("d0b0ff"), "plant3": Color("c090ff"), "slime2": Color("b090e0"), "wisp1": Color("c8a0ff")},
		"boss": "vamp3", "boss_name": "VOID PRIEST", "boss_tint": Color("c8a0ff"), "key": "key_void", "book": "book_dark",
		"nodes": ["ore_amethyst", "ore_blood"], "foods": ["grape", "bluecap", "truffle"], "trophy": "void_eye", "loot": {"jelly2": ["jelly_gel", 0.4], "vamp2": ["void_egg", 0.5], "plant3": ["void_pod", 0.5], "slime2": ["void_thorn", 0.6], "vamp3": ["void_egg", 0.6], "eye1": ["bluecap", 0.35], "wisp1": ["frostbloom", 0.35]}},
	{"id": "grove", "name": "ROTTING GROVE", "style": "forest", "layout": "caves", "liquid": "slime", "pools": true, "decor": "grove", "big": "trees", "music": "grove",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("2d4a30"), "torch": Color("c8ff90"), "circle": Color("8fe070"), "fish": "fish_moss",
		"mobs": ["plant1", "plant2", "slime1", "jelly1", "fungus1"], "names": {"jelly1": "MOSS JELLY", "plant1": "ROT BLOOM", "plant2": "STRANGLE ROOT", "slime1": "MOSS SLIME"}, "tints": {},
		"boss": "plant3", "boss_name": "ELDER ROT", "boss_tint": Color("b0d080"), "key": "key_grove", "book": "book_earth",
		"nodes": ["ore_mithril", "ore_sulfur"], "foods": ["mushroom", "broccoli", "berries", "acorn", "morel"], "trophy": "heart_of_rot", "loot": {"fungus1": ["spore_cap", 0.4], "jelly1": ["jelly_gel", 0.4], "plant1": ["rotten_petal", 0.55], "plant2": ["strangle_vine", 0.55], "slime1": ["moss_clump", 0.45], "sprout1": ["berries", 0.5], "shroom1": ["morel", 0.55]}},
	{"id": "sunken", "name": "SUNKEN TEMPLE", "style": "temple", "layout": "rooms", "liquid": "water", "pools": true, "decor": "temple", "big": "ruins_water", "music": "ruins",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("2e4a58"), "torch": Color("8fe8ff"), "circle": Color("5fd0e8"), "fish": "fish_cave",
		"mobs": ["slime2", "vamp2", "plant1", "jelly2"], "names": {"slime2": "SILT SLIME", "vamp2": "DROWNED ACOLYTE", "plant1": "REEF MAW"}, "tints": {"slime2": Color("c0d8c0"), "vamp2": Color("a0c8d0"), "plant1": Color("90d0c0")},
		"boss": "vamp3", "boss_name": "SUNKEN HIEROPHANT", "boss_tint": Color("90c0d0"), "key": "key_sunken", "book": "book_water",
		"nodes": ["ore_quartz", "ore_frost"], "foods": ["lemon", "banana", "chanterelle", "strawberry"], "trophy": "hierophant_conch", "loot": {"jelly2": ["jelly_gel", 0.4], "slime2": ["silt_pearl", 0.55], "vamp2": ["drowned_rosary", 0.55], "plant1": ["coral_fang", 0.45], "snail1": ["carrot", 0.45], "wisp1": ["frostbloom", 0.35]}},
	{"id": "bones", "name": "BONE WASTES", "style": "rock", "layout": "caves", "liquid": "", "pools": false, "decor": "bones", "big": "bones_big", "music": "abyss",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("3a3a48"), "torch": Color("e8e0c0"), "circle": Color("d8d0b0"), "fish": "fish_cave",
		"mobs": ["slime2", "orc1", "orc3", "fungus1"], "names": {"fungus1": "MARROW SHROOM", "slime2": "MARROW SLIME", "orc1": "BONE PICKER", "orc3": "OSSUARY BRUTE"}, "tints": {"fungus1": Color("f0e8d0"), "slime2": Color("f0e8d0"), "orc1": Color("d8d0c0"), "orc3": Color("e0d8c8")},
		"boss": "orc3", "boss_name": "BONE TYRANT", "boss_tint": Color("f8f0e0"), "key": "key_bones", "book": "book_earth",
		"nodes": ["ore_iron", "ore_adamant"], "foods": ["mushroom", "grape", "potato", "acorn"], "trophy": "tyrant_skull", "loot": {"fungus1": ["spore_cap", 0.4], "slime2": ["marrow_jelly", 0.55], "orc1": ["finger_bones", 0.55], "orc3": ["ribcage", 0.45], "doll1": ["acorn", 0.3], "mole1": ["potato", 0.55]}},
	{"id": "hive", "name": "FLESH HIVE", "style": "flesh", "layout": "caves", "liquid": "blood", "pools": true, "decor": "flesh", "big": "flesh_big", "music": "hive",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("4a2028"), "torch": Color("ff7080"), "circle": Color("ff5070"), "fish": "fish_ember",
		"mobs": ["plant3", "slime3", "plant2", "jelly3"], "names": {"jelly3": "FLESH JELLY", "plant3": "FLESH ROSE", "slime3": "PUS SLIME", "plant2": "VEIN CRAWLER"}, "tints": {"jelly3": Color("ffb0a0"), "slime3": Color("f0d090"), "plant2": Color("ff9090")},
		"boss": "plant3", "boss_name": "HIVE MOTHER", "boss_tint": Color("ff8080"), "key": "key_hive", "book": "book_fire",
		"nodes": ["ore_blood", "ore_ember"], "foods": ["tomato", "chili", "honeycomb", "strawberry"], "trophy": "mothers_heart", "loot": {"jelly3": ["jelly_gel", 0.4], "plant3": ["flesh_petal", 0.55], "slime3": ["pus_sac", 0.55], "plant2": ["black_vein", 0.45], "bee1": ["honeycomb", 0.45], "beetle1": ["acorn", 0.5]}},
	{"id": "manor", "name": "MOONLIT MANOR", "style": "manor", "layout": "maze", "liquid": "", "pools": false, "decor": "manor", "big": "lab", "music": "manor",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("303050"), "torch": Color("b0c0ff"), "circle": Color("a0b0ff"), "fish": "fish_void",
		"mobs": ["vamp1", "vamp2", "slime2", "jelly3", "fungus1"], "names": {"fungus1": "CELLAR SHROOM", "jelly3": "WINE JELLY", "vamp1": "MANOR BUTLER", "vamp2": "BLOOD MAID", "slime2": "WINE SLIME"}, "tints": {"jelly3": Color("e07090"), "slime2": Color("e07080")},
		"boss": "vamp3", "boss_name": "COUNT OF MOONS", "boss_tint": Color("c0c8ff"), "key": "key_manor", "book": "book_dark",
		"nodes": ["ore_amethyst", "ore_gold"], "foods": ["grape", "pumpkin", "strawberry", "truffle"], "trophy": "moon_signet", "loot": {"fungus1": ["spore_cap", 0.4], "jelly3": ["jelly_gel", 0.4], "vamp1": ["silver_spoon", 0.55], "vamp2": ["lace_ribbon", 0.55], "slime2": ["corked_wine", 0.45], "bat1": ["strawberry", 0.4], "candle1": ["honeycomb", 0.3], "mimic1": ["truffle", 0.4]}},
	{"id": "crystal", "name": "CRYSTAL DEPTHS", "style": "rock", "layout": "caves", "liquid": "water", "pools": true, "decor": "crystal", "big": "crystal_big", "music": "frost",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("283a5a"), "torch": Color("80e0ff"), "circle": Color("60d0ff"), "fish": "fish_frost",
		"mobs": ["slime1", "slime2", "slime3", "jelly2"], "names": {"jelly2": "PRISM JELLY", "slime1": "SHARD SLIME", "slime2": "PRISM SLIME", "slime3": "GEODE SLIME", "golem1": "CRYSTAL GOLEM", "sprout1": "SHARDLING"}, "tints": {"jelly2": Color("e0b0ff"), "slime1": Color("90e0ff"), "slime2": Color("e0a0ff"), "slime3": Color("a0ffd0"), "golem1": Color("c9a8ff"), "sprout1": Color("b8a0ff")},
		"boss": "slime3", "boss_name": "CRYSTAL COLOSSUS", "boss_tint": Color("b0f0ff"), "key": "key_crystal", "book": "book_light",
		"nodes": ["ore_quartz", "ore_adamant"], "foods": ["lemon", "mushroom_brown", "bluecap", "frostbloom"], "trophy": "colossus_core", "loot": {"jelly2": ["jelly_gel", 0.4], "slime1": ["prism_shard", 0.55], "slime2": ["rainbow_dust", 0.55], "slime3": ["geode_half", 0.45], "golem1": ["bluecap", 0.35], "sprout1": ["berries", 0.5]}},
	{"id": "ashen", "name": "ASHEN RUINS", "style": "desert", "layout": "halls", "liquid": "", "pools": false, "decor": "temple", "big": "ruins_brown", "music": "ruins",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("4a3a30"), "torch": Color("ffb070"), "circle": Color("e09050"), "fish": "fish_ember",
		"mobs": ["orc1", "orc2", "orc3", "phoenix1"], "names": {"phoenix1": "ASH PHOENIX", "orc1": "ASH RAIDER", "orc2": "CINDER SCOUT", "orc3": "RUIN WARLORD"}, "tints": {"phoenix1": Color("e0c0a0"), "orc1": Color("c8b0a0"), "orc2": Color("d0a890"), "orc3": Color("c0a090")},
		"boss": "orc3", "boss_name": "ASHEN CHIEFTAIN", "boss_tint": Color("d8b8a0"), "key": "key_ashen", "book": "book_fire",
		"nodes": ["ore_iron", "ore_ember"], "foods": ["chili", "banana", "corn", "carrot"], "trophy": "warhorn", "loot": {"phoenix1": ["ember_feather", 0.3], "orc1": ["ash_totem", 0.55], "orc2": ["cinder_arrow", 0.55], "orc3": ["cracked_helm", 0.45], "imp1": ["corn", 0.4], "beetle1": ["acorn", 0.5]}},
	{"id": "moat", "name": "BLOOD MOAT", "style": "dungeon", "layout": "islands", "liquid": "blood", "pools": false, "decor": "flesh", "big": "", "music": "hive",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("4a2030"), "torch": Color("ff6060"), "circle": Color("ff4050"), "fish": "fish_ember",
		"mobs": ["vamp1", "vamp2", "slime3", "jelly3"], "names": {"jelly3": "BLOOD JELLY", "vamp1": "BLOOD FLEDGLING", "vamp2": "MOAT SERVANT", "slime3": "CLOT SLIME"}, "tints": {"vamp1": Color("ffb0b0"), "vamp2": Color("ffa0a0"), "slime3": Color("ff8080")},
		"boss": "vamp3", "boss_name": "BLOOD BARON", "boss_tint": Color("ff9090"), "key": "key_moat", "book": "book_dark",
		"nodes": ["ore_blood", "ore_gold"], "foods": ["tomato", "grape", "berries", "truffle"], "trophy": "barons_goblet", "loot": {"jelly3": ["jelly_gel", 0.4], "vamp1": ["bat_wing", 0.55], "vamp2": ["iron_collar", 0.55], "slime3": ["blood_clot", 0.45], "bat1": ["strawberry", 0.4], "eye1": ["bluecap", 0.35]}},
	{"id": "thorn", "name": "THORN LABYRINTH", "style": "swamp", "layout": "maze", "liquid": "", "pools": false, "decor": "grove", "big": "", "music": "grove",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("303a24"), "torch": Color("d0e080"), "circle": Color("b0d060"), "fish": "fish_moss",
		"mobs": ["plant1", "plant2", "plant3", "jelly1", "fungus1"], "names": {"jelly1": "THORN JELLY", "plant1": "THORN MAW", "plant2": "BRIAR ROOT", "plant3": "THORN ROSE"}, "tints": {"plant1": Color("d0e0a0"), "plant3": Color("e0f0b0")},
		"boss": "plant3", "boss_name": "BRAMBLE KING", "boss_tint": Color("d0ff90"), "key": "key_thorn", "book": "book_wind",
		"nodes": ["ore_sulfur", "ore_amethyst"], "foods": ["broccoli", "pumpkin", "berries", "acorn", "chanterelle"], "trophy": "bramble_crown", "loot": {"fungus1": ["spore_cap", 0.4], "jelly1": ["jelly_gel", 0.4], "plant1": ["thorn_spike", 0.55], "plant2": ["briar_knot", 0.55], "plant3": ["black_rose", 0.45], "sprout1": ["berries", 0.5], "beetle1": ["acorn", 0.5], "shroom1": ["morel", 0.55]}},
	{"id": "storm", "name": "STORM CITADEL", "style": "manor", "layout": "halls", "liquid": "void", "pools": true, "decor": "crypt", "big": "ruins_bluegray", "music": "storm",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("2a3650"), "torch": Color("fff080"), "circle": Color("f0e060"), "fish": "fish_frost",
		"mobs": ["orc2", "vamp2", "slime2", "jelly2"], "names": {"jelly2": "SPARK JELLY", "orc2": "STORM GUARD", "vamp2": "THUNDER ACOLYTE", "slime2": "SPARK SLIME"}, "tints": {"jelly2": Color("fff0a0"), "orc2": Color("c8d0ff"), "vamp2": Color("e0e8ff"), "slime2": Color("fff0a0")},
		"boss": "orc3", "boss_name": "STORM WARLORD", "boss_tint": Color("d0d8ff"), "key": "key_storm", "book": "book_wind",
		"nodes": ["ore_frost", "ore_gold"], "foods": ["lemon", "chili", "honeycomb", "corn"], "trophy": "storm_banner", "loot": {"jelly2": ["jelly_gel", 0.4], "orc2": ["storm_plate", 0.55], "vamp2": ["charged_rod", 0.55], "slime2": ["spark_gel", 0.45], "bee1": ["honeycomb", 0.45], "wisp1": ["frostbloom", 0.35]}},
	{"id": "shore", "name": "DEAD SEA SHORE", "style": "desert", "layout": "islands", "liquid": "water", "pools": false, "decor": "bones", "big": "ruins_sand", "music": "sewer",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("304a50"), "torch": Color("a0f0e0"), "circle": Color("70d0c0"), "fish": "fish_moss",
		"mobs": ["slime1", "plant1", "orc1", "jelly2"], "names": {"jelly2": "BRINE JELLY", "slime1": "BRINE SLIME", "plant1": "SALT MAW", "orc1": "WRECK SCAVENGER"}, "tints": {"jelly2": Color("a0e0d0"), "slime1": Color("a0e0d0"), "plant1": Color("e0e0c0"), "orc1": Color("c0d0c0")},
		"boss": "plant3", "boss_name": "TIDE MOTHER", "boss_tint": Color("90e0d0"), "key": "key_shore", "book": "book_water",
		"nodes": ["ore_quartz", "ore_iron"], "foods": ["banana", "lemon", "carrot", "potato"], "trophy": "tide_pearl", "loot": {"jelly2": ["jelly_gel", 0.4], "slime1": ["salt_crystals", 0.55], "plant1": ["sea_urchin", 0.55], "orc1": ["rusty_anchor", 0.45], "snail1": ["carrot", 0.45], "mole1": ["potato", 0.55]}},
	{"id": "gold", "name": "GOLDEN TOMB", "style": "desert", "layout": "rooms", "liquid": "", "pools": true, "decor": "crypt", "big": "ruins_yellow", "music": "crypt",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("4a4020"), "torch": Color("ffe080"), "circle": Color("ffd040"), "fish": "fish_cave",
		"mobs": ["slime2", "orc2", "vamp1", "phoenix1"], "names": {"phoenix1": "SUN PHOENIX", "slime2": "GILDED SLIME", "orc2": "TOMB GUARD", "vamp1": "SAND WRAITH", "mimic1": "GOLD MIMIC"}, "tints": {"phoenix1": Color("ffe090"), "slime2": Color("ffe090"), "orc2": Color("f0d890"), "vamp1": Color("f0e0b0"), "mimic1": Color("ffd870")},
		"boss": "orc3", "boss_name": "PHARAOH OF RUST", "boss_tint": Color("ffd870"), "key": "key_gold", "book": "book_light",
		"nodes": ["ore_gold", "ore_sulfur"], "foods": ["pumpkin", "banana", "truffle", "honeycomb"], "trophy": "pharaoh_mask", "loot": {"phoenix1": ["ember_feather", 0.3], "slime2": ["gold_leaf", 0.55], "orc2": ["scarab", 0.55], "vamp1": ["mummy_wrap", 0.45], "mimic1": ["truffle", 0.4], "candle1": ["honeycomb", 0.3]}},
	{"id": "glacier", "name": "GLACIER HEART", "style": "snow", "layout": "maze", "liquid": "ice", "pools": false, "decor": "frost", "big": "snow", "music": "frost",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("303e66"), "torch": Color("c0e8ff"), "circle": Color("a0e0ff"), "fish": "fish_frost",
		"mobs": ["vamp2", "orc2", "slime1", "jelly2"], "names": {"jelly2": "SLUSH JELLY", "vamp2": "GLACIER WRAITH", "orc2": "YETI HUNTER", "slime1": "SLUSH SLIME", "golem1": "GLACIER GOLEM", "wisp1": "FROST WISP"}, "tints": {"jelly2": Color("d0f0ff"), "vamp2": Color("c0e0ff"), "orc2": Color("e0f0ff"), "slime1": Color("d0f0ff"), "golem1": Color("a8d8ff"), "wisp1": Color("d8f0ff")},
		"boss": "vamp3", "boss_name": "WINTER QUEEN", "boss_tint": Color("d8f0ff"), "key": "key_glacier", "book": "book_wind",
		"nodes": ["ore_frost", "ore_mithril"], "foods": ["lemon", "mushroom", "frostbloom", "bluecap"], "trophy": "queens_snowflake", "loot": {"jelly2": ["jelly_gel", 0.4], "vamp2": ["frozen_tear", 0.55], "orc2": ["yeti_fur", 0.55], "slime1": ["icicle", 0.45], "wisp1": ["frostbloom", 0.35], "golem1": ["bluecap", 0.35]}},
	{"id": "inferno", "name": "INFERNO GATE", "style": "ash", "layout": "islands", "liquid": "lava", "pools": false, "decor": "forge", "big": "burned", "music": "forge",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("5a2418"), "torch": Color("ff6030"), "circle": Color("ff5020"), "fish": "fish_ember",
		"mobs": ["slime3", "orc3", "plant3", "jelly3", "phoenix1"], "names": {"phoenix1": "HELL PHOENIX", "jelly3": "HELL JELLY", "slime3": "HELL SLIME", "orc3": "INFERNO BRUTE", "plant3": "FIRE ROSE", "imp1": "HELL IMP"}, "tints": {"slime3": Color("ff9060"), "orc3": Color("ff9070"), "plant3": Color("ffa060"), "imp1": Color("ff8a6a")},
		"boss": "slime3", "boss_name": "INFERNO MAW", "boss_tint": Color("ffb050"), "key": "key_inferno", "book": "book_fire",
		"nodes": ["ore_ember", "ore_adamant"], "foods": ["chili", "tomato", "chanterelle", "corn"], "trophy": "maws_fang", "loot": {"phoenix1": ["ember_feather", 0.3], "jelly3": ["jelly_gel", 0.4], "slime3": ["hellfire_gel", 0.55], "orc3": ["brimstone", 0.55], "plant3": ["ember_seed", 0.45], "imp1": ["corn", 0.4], "candle1": ["honeycomb", 0.3]}},
	{"id": "throne", "name": "THRONE OF NIGHT", "style": "dungeon", "layout": "halls", "liquid": "void", "pools": true, "decor": "void", "big": "crystal_dark", "music": "void",
		"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("241c3a"), "torch": Color("c080ff"), "circle": Color("b060ff"), "fish": "fish_void",
		"mobs": ["vamp3", "vamp2", "orc3", "jelly1", "phoenix1"], "names": {"phoenix1": "NIGHT PHOENIX", "jelly1": "NIGHT JELLY", "vamp3": "NIGHT KNIGHT", "vamp2": "SHADOW SERVANT", "orc3": "DOOM GUARD"}, "tints": {"phoenix1": Color("b0a0e0"), "jelly1": Color("a090d0"), "vamp3": Color("a090d0"), "vamp2": Color("9080c0"), "orc3": Color("a898c8"), "eye1": Color("d0a0ff")},
		"boss": "vamp3", "boss_name": "KING OF NIGHT", "boss_tint": Color("d0b0ff"), "key": "key_throne", "book": "book_dark",
		"nodes": ["ore_amethyst", "ore_adamant"], "foods": ["grape", "tomato", "truffle", "strawberry"], "trophy": "night_scepter", "loot": {"phoenix1": ["ember_feather", 0.3], "jelly1": ["jelly_gel", 0.4], "vamp3": ["night_steel", 0.55], "vamp2": ["shadow_cloth", 0.55], "orc3": ["doom_sigil", 0.45], "doll1": ["acorn", 0.3], "eye1": ["bluecap", 0.35], "mimic1": ["truffle", 0.4]}},
]


## Floor 0 is the home base: no monsters, warm light.
const HOME := {"id": "home", "name": "HOME", "style": "manor", "layout": "home", "liquid": "", "pools": false, "decor": "", "big": "", "music": "home",
	"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("8c7f8c"), "torch": Color("ffb878"), "circle": Color("8f6cff"), "fish": "",
	"mobs": [], "names": {}, "tints": {}, "boss": "", "boss_name": "", "key": "", "book": "", "nodes": [], "foods": [], "trophy": "", "loot": {}}


## Floor -1 is the town.
const TOWN := {"id": "town", "name": "ASHFORD", "style": "forest", "layout": "town", "liquid": "", "pools": false, "decor": "", "big": "", "music": "town",
	"floor_tint": Color(1, 1, 1), "wall_tint": Color(1, 1, 1), "dark": Color("6e6888"), "torch": Color("ffcf88"), "circle": Color("8f6cff"), "fish": "",
	"mobs": [], "names": {}, "tints": {}, "boss": "", "boss_name": "", "key": "", "book": "", "nodes": [], "foods": [], "trophy": "", "loot": {}}


static func theme_index(floor_num: int) -> int:
	return int((floor_num - 1) / 3) % THEMES.size()


static func theme(floor_num: int) -> Dictionary:
	if floor_num < 0:
		return TOWN
	if floor_num == 0:
		return HOME
	return THEMES[theme_index(floor_num)]


static func tier(floor_num: int) -> int:
	return int((floor_num - 1) / (3 * THEMES.size())) + 1


static func is_boss_floor(floor_num: int) -> bool:
	return floor_num > 0 and floor_num % 3 == 0


## HP and reward multiplier for depth: linear, +19% of the floor-1 value per
## floor, x1.5 per Tier. Tuned with tools/balance.py so a fair-levelled hero
## needs ~3-4 hits per monster and survives ~9-10 of theirs on every floor.
static func power(floor_num: int) -> float:
	return (1.0 + 0.19 * (floor_num - 1)) * pow(1.5, tier(floor_num) - 1)


## Monster attack: 75% of the table value on floor 1, +17% per floor.
static func power_atk(floor_num: int) -> float:
	return 0.75 * (1.0 + 0.17 * (floor_num - 1)) * pow(1.3, tier(floor_num) - 1)


## Void Sanctum alternates its book: dark on odd Tiers, light on even Tiers.
static func boss_book(floor_num: int) -> String:
	var t := theme(floor_num)
	if t.book == "book_dark" and tier(floor_num) % 2 == 0:
		return "book_light"
	return t.book


static var _sheets := {}


static func sheets() -> Dictionary:
	if _sheets.is_empty():
		var f := FileAccess.open("res://assets/data/mob_sheets.json", FileAccess.READ)
		_sheets = JSON.parse_string(f.get_as_text())
	return _sheets
