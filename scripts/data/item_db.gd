class_name ItemDB
extends RefCounted
## Every item in the game. icon = name in assets/data/icons.json.
## floor = [first floor it can drop, last floor] (0 = no limit).
## Only food and potion categories can ever be bought (GDD: Item dan ekonomi).

const RARITY_NAMES := ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MYTH"]
const RARITY_COLORS := [Color("c9d1e8"), Color("7fe08a"), Color("6fb6ff"), Color("c58cff"), Color("ffc84a"), Color("ff4a6a")]
const CATEGORIES := {
	"material": "MATERIAL", "ore": "ORE", "food": "INGREDIENT", "potion": "POTION",
	"key": "KEY", "book": "ELEMENT BOOK", "core": "ELEMENT CORE", "dish": "DISH",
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
	# --- themes 6-20: three mob materials and a boss trophy each
	"rotten_petal": {"name": "ROTTEN PETAL", "cat": "material", "icon": "rotten_petal", "rarity": 1, "price": 30, "desc": "A WILTED PETAL THAT STILL SMELLS SWEET."},
	"strangle_vine": {"name": "STRANGLE VINE", "cat": "material", "icon": "strangle_vine", "rarity": 1, "price": 34, "desc": "IT TIGHTENS WHEN YOU HOLD IT."},
	"jelly_gel": {"name": "JELLY GEL", "cat": "material", "icon": "jelly_gel", "rarity": 1, "price": 14, "shared": true, "desc": "WOBBLY CORE OF A BIG JELLY. BREWS INTO TONIC."},
	"ember_feather": {"name": "EMBER FEATHER", "cat": "material", "icon": "ember_feather", "rarity": 3, "price": 90, "shared": true, "desc": "STILL WARM. BREWS INTO A PHOENIX DRAUGHT."},
	"moss_clump": {"name": "MOSS CLUMP", "cat": "material", "icon": "moss_clump", "rarity": 2, "price": 38, "desc": "SOFT, DAMP AND GLOWING FAINTLY."},
	"heart_of_rot": {"name": "HEART OF ROT", "cat": "material", "icon": "heart_of_rot", "rarity": 4, "price": 120, "desc": "TROPHY OF THE ELDER ROT. MUSHROOMS GROW ON IT."},
	"silt_pearl": {"name": "SILT PEARL", "cat": "material", "icon": "silt_pearl", "rarity": 1, "price": 36, "desc": "FOUND INSIDE A SLIME. STILL SHINY."},
	"drowned_rosary": {"name": "DROWNED ROSARY", "cat": "material", "icon": "drowned_rosary", "rarity": 1, "price": 40, "desc": "PRAYER BEADS OF A DROWNED PRIEST."},
	"coral_fang": {"name": "CORAL FANG", "cat": "material", "icon": "coral_fang", "rarity": 2, "price": 44, "desc": "SHARP CORAL FROM A REEF MAW."},
	"hierophant_conch": {"name": "HIEROPHANT'S CONCH", "cat": "material", "icon": "hierophant_conch", "rarity": 4, "price": 144, "desc": "TROPHY OF THE SUNKEN HIEROPHANT. YOU HEAR THE SEA."},
	"marrow_jelly": {"name": "MARROW JELLY", "cat": "material", "icon": "marrow_jelly", "rarity": 1, "price": 42, "desc": "THICK JELLY FROM INSIDE OLD BONES."},
	"finger_bones": {"name": "FINGER BONES", "cat": "material", "icon": "finger_bones", "rarity": 1, "price": 46, "desc": "A BUNDLE OF SMALL BONES TIED TOGETHER."},
	"ribcage": {"name": "RIBCAGE", "cat": "material", "icon": "ribcage", "rarity": 2, "price": 50, "desc": "A WHOLE RIBCAGE. LIGHTER THAN IT LOOKS."},
	"tyrant_skull": {"name": "TYRANT SKULL", "cat": "material", "icon": "tyrant_skull", "rarity": 4, "price": 168, "desc": "TROPHY OF THE BONE TYRANT. HORNS AND ALL."},
	"flesh_petal": {"name": "FLESH PETAL", "cat": "material", "icon": "flesh_petal", "rarity": 2, "price": 50, "desc": "WARM, SOFT AND VERY WRONG."},
	"pus_sac": {"name": "PUS SAC", "cat": "material", "icon": "pus_sac", "rarity": 2, "price": 54, "desc": "DO NOT SQUEEZE. USED IN BREWING."},
	"black_vein": {"name": "BLACK VEIN", "cat": "material", "icon": "black_vein", "rarity": 3, "price": 58, "desc": "A VEIN THAT STILL PULSES."},
	"mothers_heart": {"name": "MOTHER'S HEART", "cat": "material", "icon": "mothers_heart", "rarity": 4, "price": 200, "desc": "TROPHY OF THE HIVE MOTHER. IT BEATS SLOWLY."},
	"silver_spoon": {"name": "SILVER SPOON", "cat": "material", "icon": "silver_spoon", "rarity": 2, "price": 56, "desc": "POLISHED. VAMPIRES HATE IT, BUTLERS LOVE IT."},
	"lace_ribbon": {"name": "LACE RIBBON", "cat": "material", "icon": "lace_ribbon", "rarity": 2, "price": 60, "desc": "RED LACE FROM A BLOOD MAID'S DRESS."},
	"corked_wine": {"name": "CORKED WINE", "cat": "material", "icon": "corked_wine", "rarity": 3, "price": 64, "desc": "A VERY OLD BOTTLE. DO NOT DRINK."},
	"moon_signet": {"name": "MOON SIGNET", "cat": "material", "icon": "moon_signet", "rarity": 4, "price": 224, "desc": "TROPHY OF THE COUNT OF MOONS. A RING OF NIGHT SILVER."},
	"prism_shard": {"name": "PRISM SHARD", "cat": "material", "icon": "prism_shard", "rarity": 2, "price": 62, "desc": "SPLITS LIGHT INTO EVERY COLOUR."},
	"rainbow_dust": {"name": "RAINBOW DUST", "cat": "material", "icon": "rainbow_dust", "rarity": 2, "price": 66, "desc": "A POUCH OF GLITTERING DUST."},
	"geode_half": {"name": "GEODE HALF", "cat": "material", "icon": "geode_half", "rarity": 3, "price": 70, "desc": "PLAIN OUTSIDE, BEAUTIFUL INSIDE."},
	"colossus_core": {"name": "COLOSSUS CORE", "cat": "material", "icon": "colossus_core", "rarity": 4, "price": 248, "desc": "TROPHY OF THE CRYSTAL COLOSSUS. HUMS SOFTLY."},
	"ash_totem": {"name": "ASH TOTEM", "cat": "material", "icon": "ash_totem", "rarity": 2, "price": 68, "desc": "A SMALL CARVED TOTEM, BLACK WITH SOOT."},
	"cinder_arrow": {"name": "CINDER ARROW", "cat": "material", "icon": "cinder_arrow", "rarity": 2, "price": 72, "desc": "ITS TIP STILL GLOWS."},
	"cracked_helm": {"name": "CRACKED HELM", "cat": "material", "icon": "cracked_helm", "rarity": 3, "price": 76, "desc": "A WARLORD'S HELM, SPLIT BY A GREAT BLOW."},
	"warhorn": {"name": "CHIEFTAIN'S WARHORN", "cat": "material", "icon": "warhorn", "rarity": 4, "price": 272, "desc": "TROPHY OF THE ASHEN CHIEFTAIN. ITS CALL SHAKES STONE."},
	"bat_wing": {"name": "BAT WING", "cat": "material", "icon": "bat_wing", "rarity": 3, "price": 76, "desc": "A LEATHERY WING. STILL TWITCHING."},
	"iron_collar": {"name": "IRON COLLAR", "cat": "material", "icon": "iron_collar", "rarity": 3, "price": 80, "desc": "WORN BY THE MOAT SERVANTS."},
	"blood_clot": {"name": "BLOOD CLOT", "cat": "material", "icon": "blood_clot", "rarity": 4, "price": 84, "desc": "A THICK LUMP OF OLD BLOOD."},
	"barons_goblet": {"name": "BARON'S GOBLET", "cat": "material", "icon": "barons_goblet", "rarity": 4, "price": 304, "desc": "TROPHY OF THE BLOOD BARON. NEVER QUITE EMPTY."},
	"thorn_spike": {"name": "THORN SPIKE", "cat": "material", "icon": "thorn_spike", "rarity": 3, "price": 84, "desc": "AS LONG AS A FINGER AND TWICE AS SHARP."},
	"briar_knot": {"name": "BRIAR KNOT", "cat": "material", "icon": "briar_knot", "rarity": 3, "price": 88, "desc": "A KNOT OF ROOTS THAT NEVER COMES LOOSE."},
	"black_rose": {"name": "BLACK ROSE", "cat": "material", "icon": "black_rose", "rarity": 4, "price": 92, "desc": "IT NEVER WILTS."},
	"bramble_crown": {"name": "BRAMBLE CROWN", "cat": "material", "icon": "bramble_crown", "rarity": 4, "price": 336, "desc": "TROPHY OF THE BRAMBLE KING. IT HURTS TO WEAR."},
	"storm_plate": {"name": "STORM PLATE", "cat": "material", "icon": "storm_plate", "rarity": 3, "price": 92, "desc": "ARMOUR THAT TINGLES TO THE TOUCH."},
	"charged_rod": {"name": "CHARGED ROD", "cat": "material", "icon": "charged_rod", "rarity": 3, "price": 96, "desc": "A ROD THAT SPARKS WHEN SHAKEN."},
	"spark_gel": {"name": "SPARK GEL", "cat": "material", "icon": "spark_gel", "rarity": 4, "price": 100, "desc": "GEL FULL OF TINY LIGHTNING."},
	"storm_banner": {"name": "STORM BANNER", "cat": "material", "icon": "storm_banner", "rarity": 4, "price": 368, "desc": "TROPHY OF THE STORM WARLORD. IT FLIES WITHOUT WIND."},
	"salt_crystals": {"name": "SALT CRYSTALS", "cat": "material", "icon": "salt_crystals", "rarity": 3, "price": 100, "desc": "DRIED FROM A BRINE SLIME."},
	"sea_urchin": {"name": "SEA URCHIN", "cat": "material", "icon": "sea_urchin", "rarity": 3, "price": 104, "desc": "SPIKY. HANDLE WITH CARE."},
	"rusty_anchor": {"name": "RUSTY ANCHOR", "cat": "material", "icon": "rusty_anchor", "rarity": 4, "price": 108, "desc": "A SMALL ANCHOR FROM A WRECK."},
	"tide_pearl": {"name": "TIDE PEARL", "cat": "material", "icon": "tide_pearl", "rarity": 4, "price": 400, "desc": "TROPHY OF THE TIDE MOTHER. THE SIZE OF A FIST."},
	"gold_leaf": {"name": "GOLD LEAF", "cat": "material", "icon": "gold_leaf", "rarity": 3, "price": 110, "desc": "THIN SHEETS OF REAL GOLD."},
	"scarab": {"name": "SCARAB", "cat": "material", "icon": "scarab", "rarity": 3, "price": 114, "desc": "A JEWELLED BEETLE. IT MIGHT BE ALIVE."},
	"mummy_wrap": {"name": "MUMMY WRAP", "cat": "material", "icon": "mummy_wrap", "rarity": 4, "price": 118, "desc": "ANCIENT LINEN, STILL STRONG."},
	"pharaoh_mask": {"name": "PHARAOH MASK", "cat": "material", "icon": "pharaoh_mask", "rarity": 4, "price": 440, "desc": "TROPHY OF THE PHARAOH OF RUST. SOLID GOLD."},
	"frozen_tear": {"name": "FROZEN TEAR", "cat": "material", "icon": "frozen_tear", "rarity": 3, "price": 120, "desc": "A WRAITH'S TEAR, FROZEN AS IT FELL."},
	"yeti_fur": {"name": "YETI FUR", "cat": "material", "icon": "yeti_fur", "rarity": 3, "price": 124, "desc": "THICK WHITE FUR. VERY WARM."},
	"icicle": {"name": "ICICLE", "cat": "material", "icon": "icicle", "rarity": 4, "price": 128, "desc": "IT NEVER MELTS, EVEN BY A FIRE."},
	"queens_snowflake": {"name": "QUEEN'S SNOWFLAKE", "cat": "material", "icon": "queens_snowflake", "rarity": 4, "price": 480, "desc": "TROPHY OF THE WINTER QUEEN. PERFECT AND ETERNAL."},
	"hellfire_gel": {"name": "HELLFIRE GEL", "cat": "material", "icon": "hellfire_gel", "rarity": 3, "price": 130, "desc": "BURNS THROUGH CLOTH. KEEP IT IN STONE."},
	"brimstone": {"name": "BRIMSTONE", "cat": "material", "icon": "brimstone", "rarity": 3, "price": 134, "desc": "SMELLS OF THE DEEP PLACES."},
	"ember_seed": {"name": "EMBER SEED", "cat": "material", "icon": "ember_seed", "rarity": 4, "price": 138, "desc": "A SEED THAT GROWS IN FIRE."},
	"maws_fang": {"name": "MAW'S FANG", "cat": "material", "icon": "maws_fang", "rarity": 4, "price": 520, "desc": "TROPHY OF THE INFERNO MAW. STILL HOT."},
	"night_steel": {"name": "NIGHT STEEL", "cat": "material", "icon": "night_steel", "rarity": 3, "price": 140, "desc": "METAL FORGED IN DARKNESS."},
	"shadow_cloth": {"name": "SHADOW CLOTH", "cat": "material", "icon": "shadow_cloth", "rarity": 3, "price": 144, "desc": "CLOTH THAT SWALLOWS LIGHT."},
	"doom_sigil": {"name": "DOOM SIGIL", "cat": "material", "icon": "doom_sigil", "rarity": 4, "price": 148, "desc": "A SEAL OF THE DOOM GUARD."},
	"night_scepter": {"name": "NIGHT SCEPTER", "cat": "material", "icon": "night_scepter", "rarity": 4, "price": 560, "desc": "TROPHY OF THE KING OF NIGHT. THE END OF THE FIRST CYCLE."},
	# --- myth: only in the red and black dungeons
	"dragon_heart": {"name": "DRAGON HEART", "cat": "material", "icon": "dragon_heart", "rarity": 5, "price": 900, "desc": "A HEART THAT STILL BURNS. MYTHIC FORGING MATERIAL."},
	"phoenix_plume": {"name": "PHOENIX PLUME", "cat": "material", "icon": "phoenix_plume", "rarity": 5, "price": 850, "desc": "A FEATHER THAT NEVER STOPS GLOWING."},
	"fallen_star": {"name": "FALLEN STAR", "cat": "material", "icon": "fallen_star", "rarity": 5, "price": 950, "desc": "A PIECE OF THE SKY. VERY HEAVY."},
	"crown_of_ages": {"name": "CROWN OF AGES", "cat": "material", "icon": "crown_of_ages", "rarity": 5, "price": 1100, "desc": "WORN BY A KING NO ONE REMEMBERS."},
	"eternal_soul": {"name": "ETERNAL SOUL", "cat": "material", "icon": "eternal_soul", "rarity": 5, "price": 1000, "desc": "A SOUL THAT CANNOT DIE. HANDLE GENTLY."},
	"godblade_shard": {"name": "GODBLADE SHARD", "cat": "material", "icon": "godblade_shard", "rarity": 5, "price": 1200, "desc": "A SHARD OF A BLADE THAT CUT THE WORLD."},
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
	"jelly_tonic": {"name": "JELLY TONIC", "cat": "potion", "icon": "jelly_tonic", "rarity": 1, "price": 22, "heal": 40, "desc": "RESTORES 40 HP. TASTES OF LIME."},
	"phoenix_draught": {"name": "PHOENIX DRAUGHT", "cat": "potion", "icon": "phoenix_draught", "rarity": 3, "price": 150, "heal": 160, "desc": "RESTORES 160 HP IN A RUSH OF WARMTH."},
	"potion_big": {"name": "LARGE POTION", "cat": "potion", "icon": "potion_big", "rarity": 1, "price": 30, "heal": 60, "desc": "RESTORES 60 HP."},
	"potion_might": {"name": "POTION OF MIGHT", "cat": "potion", "icon": "potion_might", "rarity": 3, "price": 150, "stat": "str", "amount": 1, "desc": "+1 STR FOR GOOD. STR RAISES ATTACK."},
	"potion_swift": {"name": "POTION OF SWIFTNESS", "cat": "potion", "icon": "potion_swift", "rarity": 3, "price": 150, "stat": "agi", "amount": 1, "desc": "+1 AGI FOR GOOD. AGI RAISES ATTACK SPEED AND FLEE."},
	"potion_insight": {"name": "POTION OF INSIGHT", "cat": "potion", "icon": "potion_insight", "rarity": 3, "price": 150, "stat": "int", "amount": 1, "desc": "+1 INT FOR GOOD. INT RAISES MAGIC ATTACK."},
	"potion_precision": {"name": "POTION OF PRECISION", "cat": "potion", "icon": "potion_precision", "rarity": 3, "price": 150, "stat": "dex", "amount": 1, "desc": "+1 DEX FOR GOOD. DEX RAISES FINAL DAMAGE AND CRIT."},
	"potion_fortune": {"name": "POTION OF FORTUNE", "cat": "potion", "icon": "potion_fortune", "rarity": 3, "price": 150, "stat": "luk", "amount": 1, "desc": "+1 LUK FOR GOOD. LUK BRINGS DROPS, GOLD AND CRITS."},
	"potion_vigor": {"name": "POTION OF VIGOR", "cat": "potion", "icon": "potion_vigor", "rarity": 3, "price": 150, "stat": "vit", "amount": 1, "desc": "+1 VIT FOR GOOD. VIT RAISES MAX HP AND DEFENCE."},
	"elixir_str": {"name": "ELIXIR OF STRENGTH", "cat": "potion", "icon": "elixir_str", "rarity": 2, "price": 60, "buff": "str", "amount": 5, "minutes": 5, "desc": "+5 STR FOR 5 MIN. A SECOND ONE MAKES IT +10 FOR 10 MIN."},
	"elixir_mind": {"name": "ELIXIR OF MIND", "cat": "potion", "icon": "elixir_mind", "rarity": 2, "price": 60, "buff": "int", "amount": 5, "minutes": 5, "desc": "+5 INT FOR 5 MIN. A SECOND ONE MAKES IT +10 FOR 10 MIN."},
	"elixir_focus": {"name": "ELIXIR OF FOCUS", "cat": "potion", "icon": "elixir_focus", "rarity": 2, "price": 60, "buff": "dex", "amount": 5, "minutes": 5, "desc": "+5 DEX FOR 5 MIN. A SECOND ONE MAKES IT +10 FOR 10 MIN."},
	"elixir_luck": {"name": "ELIXIR OF LUCK", "cat": "potion", "icon": "elixir_luck", "rarity": 2, "price": 60, "buff": "luk", "amount": 5, "minutes": 5, "desc": "+5 LUK FOR 5 MIN. A SECOND ONE MAKES IT +10 FOR 10 MIN."},
	"elixir_life": {"name": "ELIXIR OF LIFE", "cat": "potion", "icon": "elixir_life", "rarity": 2, "price": 60, "buff": "hp", "amount": 10, "minutes": 5, "desc": "+10 MAX HP FOR 5 MIN. A SECOND ONE MAKES IT +20 FOR 10 MIN."},
	"elixir_wind": {"name": "ELIXIR OF WIND", "cat": "potion", "icon": "elixir_wind", "rarity": 2, "price": 60, "buff": "agi", "amount": 5, "minutes": 5, "desc": "+5 AGI FOR 5 MIN. A SECOND ONE MAKES IT +10 FOR 10 MIN."},
	# --- cooked dishes (kitchen at home): heal, then a meal bonus. One meal at a time.
	"dish_mushroom_soup": {"name": "MUSHROOM SOUP", "cat": "dish", "icon": "dish_mushroom_soup", "rarity": 0, "price": 12, "heal": 25, "meal": {"vit": 2}, "minutes": 15, "desc": "WARM AND EARTHY. +25 HP, THEN +2 VIT FOR 15 MIN."},
	"dish_banana_bread": {"name": "BANANA BREAD", "cat": "dish", "icon": "dish_banana_bread", "rarity": 0, "price": 12, "heal": 25, "meal": {"agi": 2}, "minutes": 15, "desc": "SOFT AND SWEET. +25 HP, THEN +2 AGI FOR 15 MIN."},
	"dish_veggie_stew": {"name": "GREEN STEW", "cat": "dish", "icon": "dish_veggie_stew", "rarity": 0, "price": 16, "heal": 30, "meal": {"hp": 15}, "minutes": 15, "desc": "A THICK STEW OF CAVE GREENS. +30 HP, THEN +15 MAX HP FOR 15 MIN."},
	"dish_grilled_fish": {"name": "GRILLED CAVE FISH", "cat": "dish", "icon": "dish_grilled_fish", "rarity": 1, "price": 20, "heal": 35, "meal": {"dex": 2}, "minutes": 15, "desc": "CRISP SKIN, A SQUEEZE OF LEMON. +35 HP, THEN +2 DEX FOR 15 MIN."},
	"dish_chili_skewer": {"name": "CHILI FISH SKEWER", "cat": "dish", "icon": "dish_chili_skewer", "rarity": 1, "price": 28, "heal": 40, "meal": {"str": 3}, "minutes": 15, "desc": "HOT ENOUGH TO MAKE YOU ANGRY. +40 HP, THEN +3 STR FOR 15 MIN."},
	"dish_frost_sashimi": {"name": "FROST SASHIMI", "cat": "dish", "icon": "dish_frost_sashimi", "rarity": 1, "price": 34, "heal": 45, "meal": {"int": 3}, "minutes": 15, "desc": "COLD, CLEAN, CLEAR-HEADED. +45 HP, THEN +3 INT FOR 15 MIN."},
	"dish_pumpkin_roast": {"name": "PUMPKIN ROAST", "cat": "dish", "icon": "dish_pumpkin_roast", "rarity": 2, "price": 40, "heal": 60, "meal": {"vit": 3, "hp": 20}, "minutes": 15, "desc": "A WHOLE GOLDEN PUMPKIN, ROASTED. +60 HP, THEN +3 VIT +20 MAX HP FOR 15 MIN."},
	"dish_ember_curry": {"name": "EMBER KOI CURRY", "cat": "dish", "icon": "dish_ember_curry", "rarity": 2, "price": 60, "heal": 70, "meal": {"str": 5, "dex": 2}, "minutes": 15, "desc": "IT GLOWS IN THE BOWL. +70 HP, THEN +5 STR +2 DEX FOR 15 MIN."},
	"dish_void_broth": {"name": "VOID BROTH", "cat": "dish", "icon": "dish_void_broth", "rarity": 3, "price": 80, "heal": 80, "meal": {"int": 5, "luk": 3}, "minutes": 15, "desc": "BLACK SOUP. YOU SEE STARS IN IT. +80 HP, THEN +5 INT +3 LUK FOR 15 MIN."},
	"dish_golden_feast": {"name": "GOLDEN FEAST", "cat": "dish", "icon": "dish_golden_feast", "rarity": 4, "price": 250, "heal": 150, "meal": {"str": 3, "agi": 3, "vit": 3, "int": 3, "dex": 3, "luk": 3}, "minutes": 15, "desc": "A MEAL FOR A KING. EVERY STAT +3. +150 HP, THEN +3 ALL STATS FOR 15 MIN."},
	# --- forage (dropped by the new creatures, found in the wild)
	"spore_cap": {"name": "SPORE CAP", "cat": "food", "icon": "spore_cap", "rarity": 0, "price": 5, "heal": 6, "floor": [1, 0], "desc": "A SHROOMKIN'S HAT. CHEWY. +6 HP."},
	"morel": {"name": "MOREL", "cat": "food", "icon": "morel", "rarity": 0, "price": 4, "heal": 4, "floor": [1, 0], "desc": "A HONEYCOMB CAP. EARTHY. +4 HP."},
	"chanterelle": {"name": "CHANTERELLE", "cat": "food", "icon": "chanterelle", "rarity": 1, "price": 7, "heal": 5, "floor": [4, 0], "desc": "A GOLDEN FUNNEL MUSHROOM. +5 HP."},
	"bluecap": {"name": "BLUECAP", "cat": "food", "icon": "bluecap", "rarity": 1, "price": 9, "heal": 5, "floor": [7, 0], "desc": "GLOWS FAINTLY IN THE DARK. +5 HP."},
	"truffle": {"name": "BLACK TRUFFLE", "cat": "food", "icon": "truffle", "rarity": 2, "price": 40, "heal": 8, "floor": [10, 0], "desc": "RARE. COOKS LOVE IT. +8 HP."},
	"acorn": {"name": "ACORN", "cat": "food", "icon": "acorn", "rarity": 0, "price": 2, "heal": 2, "floor": [1, 0], "desc": "A SQUIRREL'S TREASURE. +2 HP."},
	"berries": {"name": "RED BERRIES", "cat": "food", "icon": "berries", "rarity": 0, "price": 3, "heal": 3, "floor": [1, 0], "desc": "SWEET AND SOUR. +3 HP."},
	"strawberry": {"name": "WILD STRAWBERRY", "cat": "food", "icon": "strawberry", "rarity": 1, "price": 6, "heal": 5, "floor": [4, 0], "desc": "SMALL BUT VERY SWEET. +5 HP."},
	"honeycomb": {"name": "HONEYCOMB", "cat": "food", "icon": "honeycomb", "rarity": 1, "price": 10, "heal": 6, "floor": [4, 0], "desc": "DRIPPING WITH HONEY. +6 HP."},
	"corn": {"name": "CORN", "cat": "food", "icon": "corn", "rarity": 0, "price": 3, "heal": 4, "floor": [1, 0], "desc": "A FAT EAR OF CORN. +4 HP."},
	"carrot": {"name": "CARROT", "cat": "food", "icon": "carrot", "rarity": 0, "price": 2, "heal": 3, "floor": [1, 0], "desc": "CRUNCHY. +3 HP."},
	"potato": {"name": "POTATO", "cat": "food", "icon": "potato", "rarity": 0, "price": 2, "heal": 4, "floor": [1, 0], "desc": "BETTER COOKED. +4 HP."},
	"frostbloom": {"name": "FROSTBLOOM", "cat": "food", "icon": "frostbloom", "rarity": 1, "price": 12, "heal": 4, "floor": [7, 0], "desc": "A FLOWER MADE OF ICE. +4 HP."},
	# --- more dishes
	"dish_berry_tart": {"name": "BERRY TART", "cat": "dish", "icon": "dish_berry_tart", "rarity": 1, "price": 40, "heal": 40, "meal": {"dex": 3, "agi": 2}, "minutes": 15, "desc": "FLAKY CRUST, BURSTING BERRIES. +40 HP, THEN +3 DEX +2 AGI FOR 15 MIN."},
	"dish_honey_toast": {"name": "HONEY TOAST", "cat": "dish", "icon": "dish_honey_toast", "rarity": 0, "price": 18, "heal": 30, "meal": {"hp": 20}, "minutes": 15, "desc": "WARM BREAD SOAKED IN HONEY. +30 HP, THEN +20 MAX HP FOR 15 MIN."},
	"dish_shroom_skewer": {"name": "FOREST SKEWER", "cat": "dish", "icon": "dish_shroom_skewer", "rarity": 1, "price": 26, "heal": 35, "meal": {"str": 3}, "minutes": 15, "desc": "THREE MUSHROOMS ON A STICK. +35 HP, THEN +3 STR FOR 15 MIN."},
	"dish_truffle_risotto": {"name": "TRUFFLE RISOTTO", "cat": "dish", "icon": "dish_truffle_risotto", "rarity": 3, "price": 160, "heal": 90, "meal": {"int": 6, "luk": 3}, "minutes": 15, "desc": "CREAMY RICE, SHAVED TRUFFLE. +90 HP, THEN +6 INT +3 LUK FOR 15 MIN."},
	"dish_corn_chowder": {"name": "CORN CHOWDER", "cat": "dish", "icon": "dish_corn_chowder", "rarity": 1, "price": 30, "heal": 45, "meal": {"vit": 4}, "minutes": 15, "desc": "THICK AND SWEET. +45 HP, THEN +4 VIT FOR 15 MIN."},
	"dish_hearty_sandwich": {"name": "HEARTY SANDWICH", "cat": "dish", "icon": "dish_hearty_sandwich", "rarity": 1, "price": 34, "heal": 55, "meal": {"str": 2, "vit": 2, "dex": 2}, "minutes": 15, "desc": "A DELVER'S LUNCH. +55 HP, THEN +2 STR +2 VIT +2 DEX FOR 15 MIN."},
	"antidote": {"name": "ANTIDOTE", "cat": "potion", "icon": "potion_green", "rarity": 0, "price": 8, "heal": 5, "desc": "CURES POISON. +5 HP."},
	# --- boss keys (one per theme, opens the locked exit circle)
	"key_crypt": {"name": "TOMB KEY", "cat": "key", "icon": "key_crypt", "rarity": 2, "price": 50, "desc": "BREAKS THE SEAL ON THE TOMB BOSS FLOOR."},
	"key_sewer": {"name": "MOSS KEY", "cat": "key", "icon": "key_sewer", "rarity": 2, "price": 80, "desc": "BREAKS THE SEAL ON THE SEWER BOSS FLOOR."},
	"key_frost": {"name": "FROST KEY", "cat": "key", "icon": "key_frost", "rarity": 2, "price": 110, "desc": "BREAKS THE SEAL ON THE FROST BOSS FLOOR."},
	"key_forge": {"name": "EMBER KEY", "cat": "key", "icon": "key_forge", "rarity": 3, "price": 140, "desc": "BREAKS THE SEAL ON THE FORGE BOSS FLOOR."},
	"key_void": {"name": "VOID KEY", "cat": "key", "icon": "key_void", "rarity": 3, "price": 170, "desc": "BREAKS THE SEAL ON THE VOID BOSS FLOOR."},
	"key_grove": {"name": "GROVE KEY", "cat": "key", "icon": "key_grove", "rarity": 3, "price": 160, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_sunken": {"name": "TEMPLE KEY", "cat": "key", "icon": "key_sunken", "rarity": 3, "price": 175, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_bones": {"name": "BONE KEY", "cat": "key", "icon": "key_bones", "rarity": 3, "price": 190, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_hive": {"name": "HIVE KEY", "cat": "key", "icon": "key_hive", "rarity": 3, "price": 205, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_manor": {"name": "MANOR KEY", "cat": "key", "icon": "key_manor", "rarity": 3, "price": 220, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_crystal": {"name": "CRYSTAL KEY", "cat": "key", "icon": "key_crystal", "rarity": 3, "price": 235, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_ashen": {"name": "RUIN KEY", "cat": "key", "icon": "key_ashen", "rarity": 3, "price": 250, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_moat": {"name": "MOAT KEY", "cat": "key", "icon": "key_moat", "rarity": 3, "price": 265, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_thorn": {"name": "THORN KEY", "cat": "key", "icon": "key_thorn", "rarity": 3, "price": 280, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_storm": {"name": "STORM KEY", "cat": "key", "icon": "key_storm", "rarity": 3, "price": 295, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_shore": {"name": "SHORE KEY", "cat": "key", "icon": "key_shore", "rarity": 3, "price": 310, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_gold": {"name": "ANKH KEY", "cat": "key", "icon": "key_gold", "rarity": 3, "price": 325, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_glacier": {"name": "GLACIER KEY", "cat": "key", "icon": "key_glacier", "rarity": 3, "price": 340, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_inferno": {"name": "INFERNO KEY", "cat": "key", "icon": "key_inferno", "rarity": 3, "price": 355, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_throne": {"name": "NIGHT KEY", "cat": "key", "icon": "key_throne", "rarity": 3, "price": 370, "desc": "BREAKS THE SEAL ON THIS THEME'S BOSS FLOOR."},
	"key_red": {"name": "RED KEY", "cat": "key", "icon": "key_red", "rarity": 4, "price": 400, "special": "red", "desc": "OPENS A RED DUNGEON: DOUBLE DROPS, MYTH ITEMS POSSIBLE. USE IT FROM THE BAG."},
	"key_black": {"name": "BLACK KEY", "cat": "key", "icon": "key_black", "rarity": 5, "price": 900, "special": "black", "desc": "OPENS A BLACK DUNGEON: TRIPLE DROPS, MORE MYTH ITEMS. USE IT FROM THE BAG."},
	# --- element books (bosses, always)
	"book_fire": {"name": "BOOK OF FIRE", "cat": "book", "icon": "book_fire", "rarity": 3, "price": 200, "desc": "READ IT TO LEARN A FIRE SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
	"book_water": {"name": "BOOK OF WATER", "cat": "book", "icon": "book_water", "rarity": 3, "price": 200, "desc": "READ IT TO LEARN A WATER SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
	"book_earth": {"name": "BOOK OF EARTH", "cat": "book", "icon": "book_earth", "rarity": 3, "price": 200, "desc": "READ IT TO LEARN A EARTH SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
	"book_wind": {"name": "BOOK OF WIND", "cat": "book", "icon": "book_wind", "rarity": 3, "price": 200, "desc": "READ IT TO LEARN A WIND SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
	"book_light": {"name": "BOOK OF LIGHT", "cat": "book", "icon": "book_light", "rarity": 4, "price": 300, "desc": "READ IT TO LEARN A LIGHT SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
	"book_dark": {"name": "BOOK OF DARKNESS", "cat": "book", "icon": "book_dark", "rarity": 4, "price": 300, "desc": "READ IT TO LEARN A DARK SKILL. A SECOND COPY TEACHES THE NEXT ONE."},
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


## An icon by its name in icons.json (skill icons have no item).
static func icon_named(name: String) -> AtlasTexture:
	if _icons.is_empty():
		icon("")
	var idx := int(_icons.get(name, 0))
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


const ELIXIRS := ["elixir_str", "elixir_wind", "elixir_mind", "elixir_focus", "elixir_luck", "elixir_life"]
const STAT_POTIONS := ["potion_might", "potion_swift", "potion_insight", "potion_precision", "potion_fortune", "potion_vigor"]
const MYTH := ["dragon_heart", "phoenix_plume", "fallen_star", "crown_of_ages", "eternal_soul", "godblade_shard"]


## Old saves held items that were replaced by per-theme ones.
const RENAMED := {
	"gel_green": "sewer_spawn", "gel_bone": "crypt_skull", "gel_lava": "forge_slag", "orc_fang": "frost_tusk",
	"orc_cloth": "crypt_candle", "vamp_fang": "frost_hand", "vamp_cloth": "void_thorn", "plant_leaf": "sewer_eye",
	"plant_seed": "sewer_pod", "bone": "crypt_bone", "potion_iron": "potion_precision", "elixir_stone": "elixir_focus",
}
