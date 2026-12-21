class_name CraftDB
extends RefCounted
## Home base crafting: the kitchen (cook), the cauldron (brew) and the anvil
## (smith). INT gives a chance of an extra dish or potion; STR makes refining
## a sword more likely to work.

const STATIONS := {
	"cook": {"name": "KITCHEN", "verb": "COOK", "stat": "int"},
	"brew": {"name": "CAULDRON", "verb": "BREW", "stat": "int"},
	"smith": {"name": "ANVIL", "verb": "FORGE", "stat": "str"},
}

## Dishes and potions. n = how many one batch makes.
const RECIPES := [
	# --- kitchen
	{"station": "cook", "out": "dish_mushroom_soup", "n": 1, "need": {"mushroom": 2, "mushroom_brown": 1}},
	{"station": "cook", "out": "dish_banana_bread", "n": 1, "need": {"banana": 2, "mushroom_brown": 1}},
	{"station": "cook", "out": "dish_veggie_stew", "n": 1, "need": {"broccoli": 2, "tomato": 1, "lemon": 1}},
	{"station": "cook", "out": "dish_grilled_fish", "n": 1, "need": {"fish_cave": 1, "lemon": 1}},
	{"station": "cook", "out": "dish_chili_skewer", "n": 1, "need": {"fish_moss": 1, "chili": 2}},
	{"station": "cook", "out": "dish_frost_sashimi", "n": 1, "need": {"fish_frost": 1, "lemon": 2}},
	{"station": "cook", "out": "dish_pumpkin_roast", "n": 1, "need": {"pumpkin": 1, "mushroom": 2}},
	{"station": "cook", "out": "dish_ember_curry", "n": 1, "need": {"fish_ember": 1, "chili": 2, "tomato": 1}},
	{"station": "cook", "out": "dish_void_broth", "n": 1, "need": {"fish_void": 1, "grape": 2, "mushroom_brown": 1}},
	{"station": "cook", "out": "dish_golden_feast", "n": 1, "need": {"fish_gold": 1, "pumpkin": 1, "grape": 2}},
	{"station": "cook", "out": "dish_honey_toast", "n": 1, "need": {"honeycomb": 1, "corn": 1}},
	{"station": "cook", "out": "dish_corn_chowder", "n": 1, "need": {"corn": 2, "potato": 1, "carrot": 1}},
	{"station": "cook", "out": "dish_hearty_sandwich", "n": 1, "need": {"potato": 1, "tomato": 1, "broccoli": 1}},
	{"station": "cook", "out": "dish_shroom_skewer", "n": 1, "need": {"morel": 1, "chanterelle": 1, "mushroom": 1}},
	{"station": "cook", "out": "dish_berry_tart", "n": 1, "need": {"berries": 3, "honeycomb": 1}},
	{"station": "cook", "out": "dish_truffle_risotto", "n": 1, "need": {"truffle": 1, "mushroom_brown": 2, "corn": 1}},
	# --- cauldron
	{"station": "brew", "out": "potion_small", "n": 2, "need": {"mushroom": 2, "lemon": 1}},
	{"station": "brew", "out": "antidote", "n": 2, "need": {"broccoli": 1, "ore_sulfur": 1}},
	{"station": "brew", "out": "jelly_tonic", "n": 2, "need": {"jelly_gel": 2, "lemon": 1}},
	{"station": "brew", "out": "phoenix_draught", "n": 1, "need": {"ember_feather": 2, "potion_big": 1}},
	{"station": "brew", "out": "potion_big", "n": 1, "need": {"potion_small": 2, "grape": 1}},
	{"station": "brew", "out": "elixir_str", "n": 1, "need": {"chili": 2, "crypt_skull": 2, "ore_sulfur": 1}},
	{"station": "brew", "out": "elixir_wind", "n": 1, "need": {"banana": 2, "frost_shard": 2, "ore_sulfur": 1}},
	{"station": "brew", "out": "elixir_life", "n": 1, "need": {"tomato": 2, "sewer_pod": 2, "ore_sulfur": 1}},
	{"station": "brew", "out": "elixir_mind", "n": 1, "need": {"grape": 2, "void_pod": 2, "ore_quartz": 1}},
	{"station": "brew", "out": "elixir_focus", "n": 1, "need": {"lemon": 2, "sewer_eye": 2, "ore_quartz": 1}},
	{"station": "brew", "out": "elixir_luck", "n": 1, "need": {"grape": 2, "ore_gold": 2, "crypt_candle": 2}},
	{"station": "brew", "out": "potion_might", "n": 1, "need": {"elixir_str": 2, "core_fire": 1, "ore_gold": 3}},
	{"station": "brew", "out": "potion_swift", "n": 1, "need": {"elixir_wind": 2, "core_wind": 1, "ore_gold": 3}},
	{"station": "brew", "out": "potion_vigor", "n": 1, "need": {"elixir_life": 2, "core_earth": 1, "ore_gold": 3}},
	{"station": "brew", "out": "potion_insight", "n": 1, "need": {"elixir_mind": 2, "core_water": 1, "ore_gold": 3}},
	{"station": "brew", "out": "potion_precision", "n": 1, "need": {"elixir_focus": 2, "core_light": 1, "ore_gold": 3}},
	{"station": "brew", "out": "potion_fortune", "n": 1, "need": {"elixir_luck": 2, "core_dark": 1, "ore_gold": 3}},
]

## Swords, one tier per stretch of floors. atk is added to ATTACK; each refine
## level adds 10% of it more. The tier's first material is the refining ore.
const WEAPONS := [
	{"name": "WOODEN SWORD", "icon": "sword_wood", "atk": 0, "floor": 1, "need": {}, "gold": 0},
	{"name": "IRON SWORD", "icon": "sword_iron", "atk": 2, "floor": 1, "need": {"ore_iron": 5, "crypt_bone": 3}, "gold": 20},
	{"name": "QUARTZ SABRE", "icon": "sword_quartz", "atk": 4, "floor": 4, "need": {"ore_quartz": 5, "ore_iron": 4, "sewer_eye": 3}, "gold": 60},
	{"name": "RIME BLADE", "icon": "sword_rime", "atk": 6, "floor": 7, "need": {"ore_frost": 5, "frost_tusk": 3, "frost_shard": 3}, "gold": 120},
	{"name": "EMBER FANG", "icon": "sword_ember", "atk": 8, "floor": 10, "need": {"ore_ember": 6, "forge_chain": 4, "forge_horn": 2}, "gold": 200},
	{"name": "AMETHYST EDGE", "icon": "sword_amethyst", "atk": 10, "floor": 13, "need": {"ore_amethyst": 6, "void_thorn": 4, "ore_blood": 2}, "gold": 300},
	{"name": "MITHRIL SWORD", "icon": "sword_mithril", "atk": 12, "floor": 16, "need": {"ore_mithril": 8, "strangle_vine": 4, "moss_clump": 4}, "gold": 420},
	{"name": "ADAMANT SWORD", "icon": "sword_adamant", "atk": 15, "floor": 22, "need": {"ore_adamant": 8, "ribcage": 4, "finger_bones": 4}, "gold": 600},
	{"name": "MOONSTEEL BLADE", "icon": "sword_moon", "atk": 18, "floor": 28, "need": {"ore_mithril": 10, "silver_spoon": 5, "moon_signet": 1}, "gold": 850},
	{"name": "BLOOD REAVER", "icon": "sword_blood", "atk": 22, "floor": 37, "need": {"ore_blood": 10, "iron_collar": 5, "barons_goblet": 1}, "gold": 1200},
	{"name": "STORMBRAND", "icon": "sword_storm", "atk": 26, "floor": 43, "need": {"ore_adamant": 10, "charged_rod": 5, "storm_banner": 1}, "gold": 1600},
	{"name": "INFERNO EDGE", "icon": "sword_inferno", "atk": 30, "floor": 55, "need": {"ore_ember": 12, "hellfire_gel": 5, "maws_fang": 1}, "gold": 2100},
	{"name": "NIGHTSTEEL", "icon": "sword_night", "atk": 34, "floor": 58, "need": {"ore_adamant": 12, "night_steel": 6, "night_scepter": 1}, "gold": 2800},
]

const MAX_PLUS := 10
## Base chance for refining to +1 .. +10 (before STR).
const REFINE_CHANCE := [1.0, 1.0, 1.0, 1.0, 0.8, 0.65, 0.5, 0.35, 0.25, 0.15]
const INFUSE_CORES := 2


static func of_station(st: String) -> Array:
	var out := []
	for r in RECIPES:
		if r.station == st:
			out.append(r)
	return out


static func recipe_for(item_id: String) -> Dictionary:
	for r in RECIPES:
		if r.out == item_id:
			return r
	return {}


static func can_make(r: Dictionary, times := 1) -> bool:
	for k in r.need:
		if int(Game.bag.get(k, 0)) < int(r.need[k]) * times:
			return false
	return true


static func max_batches(r: Dictionary) -> int:
	var m := 999
	for k in r.need:
		m = mini(m, int(Game.bag.get(k, 0)) / int(r.need[k]))
	return m


## Chance of one more dish or potion per batch: 4% + 0.8% per INT, up to 50%.
static func bonus_chance() -> float:
	return minf(0.04 + 0.008 * Game.stat("int"), 0.5)


## Cooks or brews one batch. Returns the message to show.
static func known(r: Dictionary) -> bool:
	return Game.recipes.has(r.out)


static func make(r: Dictionary) -> String:
	if not known(r):
		return "YOU DO NOT KNOW THIS RECIPE YET"
	if not can_make(r):
		return "NOT ENOUGH INGREDIENTS"
	for k in r.need:
		Game.remove_item(k, int(r.need[k]))
	var n := int(r.n)
	var extra := randf() < bonus_chance()
	if extra:
		n += 1
	Game.add_item(r.out, n)
	Game.crafted[r.out] = int(Game.crafted.get(r.out, 0)) + n
	Game.save()
	var nm: String = ItemDB.get_item(r.out).name
	return ("%s x%d. INT BONUS +1!" % [nm, n]) if extra else ("%s x%d" % [nm, n])


# ---------------------------------------------------------------- smithing

static func weapon_atk(tier: int, plus: int) -> int:
	var base: int = WEAPONS[tier].atk
	if base == 0:
		return plus
	return base + plus * maxi(1, int(round(base * 0.1)))


static func weapon_name(w: Dictionary) -> String:
	var s: String = WEAPONS[int(w.tier)].name
	if int(w.plus) > 0:
		s = "+%d %s" % [int(w.plus), s]
	return s


static func can_forge(tier: int) -> bool:
	if tier <= int(Game.weapon.tier) or tier >= WEAPONS.size():
		return false
	return Game.gold >= int(WEAPONS[tier].gold) and can_make({"need": WEAPONS[tier].need})


static func forge(tier: int) -> String:
	if tier <= int(Game.weapon.tier):
		return "YOU ALREADY HAVE A BETTER SWORD"
	if not can_forge(tier):
		return "NOT ENOUGH MATERIALS OR GOLD"
	var w: Dictionary = WEAPONS[tier]
	for k in w.need:
		Game.remove_item(k, int(w.need[k]))
	Game.gold -= int(w.gold)
	Game.weapon = {"tier": tier, "plus": 0, "element": ""}
	Game.save()
	return "FORGED THE %s" % w.name


## The refining ore and gold for the next + level.
static func refine_cost(w: Dictionary) -> Dictionary:
	var t := int(w.tier)
	var next := int(w.plus) + 1
	var ore := "ore_iron"
	if t > 0:
		ore = WEAPONS[t].need.keys()[0]
	return {"item": ore, "n": 1 + next, "gold": (10 + 15 * t) * next}


## STR adds 0.5% per point, up to +20%.
static func refine_chance(w: Dictionary) -> float:
	var p := int(w.plus)
	if p >= MAX_PLUS:
		return 0.0
	return minf(1.0, REFINE_CHANCE[p] + minf(0.005 * Game.stat("str"), 0.2))


static func refine() -> String:
	var w: Dictionary = Game.weapon
	if int(w.plus) >= MAX_PLUS:
		return "ALREADY +%d" % MAX_PLUS
	var c := refine_cost(w)
	if Game.gold < int(c.gold) or int(Game.bag.get(c.item, 0)) < int(c.n):
		return "NEED %d %s AND %d GOLD" % [c.n, ItemDB.get_item(c.item).name, c.gold]
	Game.remove_item(c.item, int(c.n))
	Game.gold -= int(c.gold)
	if randf() < refine_chance(w):
		w.plus = int(w.plus) + 1
		Game.save()
		return "SUCCESS! %s" % weapon_name(w)
	Game.save()
	return "THE METAL CRACKED. MATERIALS LOST, SWORD UNHARMED"


static func infuse(el: String) -> String:
	var core := "core_" + el
	if int(Game.bag.get(core, 0)) < INFUSE_CORES:
		return "NEED %d %s" % [INFUSE_CORES, ItemDB.get_item(core).name]
	if Game.weapon.element == el:
		return "ALREADY %s" % SkillDB.ELEMENT_NAMES[el]
	Game.remove_item(core, INFUSE_CORES)
	Game.weapon.element = el
	Game.save()
	return "YOUR SWORD NOW STRIKES WITH %s" % SkillDB.ELEMENT_NAMES[el]
