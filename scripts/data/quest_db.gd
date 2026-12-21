class_name QuestDB
extends RefCounted
## Town quests. Three sources:
##   story  - Elder Maren's chain, one after another, the main thread
##   req    - requests pinned in the tavern, one-off, unlocked by depth
##   guild  - the guild board, new jobs every day, earn guild points and rank
## A quest: {key, src, title, giver, text, type, target, n, got, min_floor, reward}
## type: reach (floor), boss (boss floor), kill (any monster from min_floor),
##       cull (one monster kind), bring (items, handed over), cook (dishes cooked),
##       forge (sword tier).
## reward: {gold, items {id: n}, recipes [..], costume, points}

const MAX_ACTIVE := 6           # story + requests + guild jobs together
const MAX_GUILD := 3

const NPCS := {
	"elder": {"name": "ELDER MAREN", "hero": "female", "look": "elder"},
	"guild": {"name": "GUILDMASTER ROLF", "hero": "male", "look": "guildmaster"},
	"shop": {"name": "PIP THE GROCER", "hero": "female", "look": "grocer"},
	"tavern": {"name": "OLD TAM", "hero": "male", "look": "barkeep"},
	"mira": {"name": "MIRA THE ALCHEMIST", "hero": "female", "look": "alchemist"},
	"brann": {"name": "BRANN THE SMITH", "hero": "male", "look": "smith"},
	"lio": {"name": "LIO THE FISHER", "hero": "male", "look": "fisher"},
	"merchant": {"name": "ZAFIR THE TRADER", "hero": "male", "look": "trader"},
}

## Recipes everyone knows. The rest are quest rewards.
const BASE_RECIPES := ["dish_mushroom_soup", "dish_banana_bread", "dish_veggie_stew", "dish_grilled_fish",
	"dish_honey_toast", "dish_corn_chowder", "dish_hearty_sandwich", "dish_shroom_skewer",
	"potion_small", "antidote", "potion_big", "jelly_tonic", "phoenix_draught"]

const STORY := [
	{"title": "FIRST STEPS", "type": "reach", "target": 2, "text": "THE CRYPT BELOW TOWN WOKE UP. GO DOWN AND REACH FLOOR 2, THEN COME BACK TO ME.",
		"reward": {"gold": 50, "items": {"potion_small": 3}}},
	{"title": "THE TOMB WARDEN", "type": "boss", "target": 3, "text": "SOMETHING GUARDS THE THIRD FLOOR. DEFEAT THE TOMB WARDEN.",
		"reward": {"gold": 150, "items": {"potion_big": 2}, "points": 20}},
	{"title": "A WARM MEAL", "type": "cook", "target": "", "n": 1, "text": "A HUNTER WHO EATS WELL LIVES LONG. COOK ANY DISH IN YOUR KITCHEN.",
		"reward": {"gold": 80, "recipes": ["dish_pumpkin_roast"]}},
	{"title": "STEEL, NOT WOOD", "type": "forge", "target": 1, "text": "THAT WOODEN STICK WILL NOT LAST. FORGE AN IRON SWORD AT YOUR ANVIL.",
		"reward": {"gold": 120, "items": {"ore_iron": 6}}},
	{"title": "THE DROWNED SEWERS", "type": "boss", "target": 6, "text": "THE BLOOM QUEEN ROTS THE WATER WE DRINK. END HER.",
		"reward": {"gold": 300, "recipes": ["elixir_str", "elixir_life"], "points": 30}},
	{"title": "COLD HANDS", "type": "boss", "target": 9, "text": "THE FROST KING SITS ON FLOOR 9. TAKE THIS CLOAK WHEN HE FALLS.",
		"reward": {"gold": 450, "costume": "ranger", "points": 40}},
	{"title": "THE MOLTEN FORGE", "type": "boss", "target": 12, "text": "THE MAGMA KING FEEDS THE FIRES BELOW. PUT THEM OUT.",
		"reward": {"gold": 650, "recipes": ["potion_might", "potion_vigor"], "points": 50}},
	{"title": "THE VOID SANCTUM", "type": "boss", "target": 15, "text": "THE VOID PRIEST CALLS SOMETHING UP FROM THE DARK. STOP HIM.",
		"reward": {"gold": 1000, "costume": "noble", "recipes": ["potion_swift", "potion_insight"], "points": 60}},
	{"title": "HALFWAY DOWN", "type": "reach", "target": 30, "text": "NO ONE FROM TOWN HAS SEEN FLOOR 30 AND LIVED. BE THE FIRST.",
		"reward": {"gold": 3000, "items": {"core_light": 2, "core_dark": 2}, "points": 120}},
	{"title": "THE KING OF NIGHT", "type": "boss", "target": 60, "text": "AT THE BOTTOM SITS THE KING OF NIGHT. THIS IS WHAT YOU WERE BORN FOR.",
		"reward": {"gold": 10000, "points": 300}},
]

## Tavern requests. floor = deepest floor needed before they are pinned up.
const REQUESTS := [
	{"key": "r_bonedust", "giver": "mira", "floor": 1, "title": "BONE DUST", "type": "bring", "target": "crypt_skull", "n": 5,
		"text": "I GRIND SKULLS FOR MY STRENGTH TONIC. BRING ME FIVE.", "reward": {"gold": 60, "recipes": ["elixir_str"]}},
	{"key": "r_catch", "giver": "lio", "floor": 1, "title": "FRESH CATCH", "type": "bring", "target": "fish_cave", "n": 3,
		"text": "THE CRYPT POOLS HAVE THE BEST CAVE FISH. THREE, PLEASE.", "reward": {"gold": 50, "recipes": ["dish_frost_sashimi"]}},
	{"key": "r_gold", "giver": "mira", "floor": 3, "title": "LUCKY GOLD", "type": "bring", "target": "ore_gold", "n": 8,
		"text": "GOLD ORE MAKES A LUCK ELIXIR. I NEED EIGHT.", "reward": {"gold": 200, "recipes": ["elixir_luck"]}},
	{"key": "r_crown", "giver": "brann", "floor": 3, "title": "TROPHY WALL", "type": "bring", "target": "crypt_crown", "n": 1,
		"text": "THE WARDEN'S CROWN WOULD LOOK FINE ABOVE MY FORGE.", "reward": {"gold": 200, "items": {"core_fire": 2}}},
	{"key": "r_chili", "giver": "tavern", "floor": 4, "title": "SPICY ORDER", "type": "bring", "target": "chili", "n": 4,
		"text": "THE GUARDS WANT IT HOT TONIGHT. FOUR FIRE CHILIS.", "reward": {"gold": 80, "recipes": ["dish_chili_skewer"]}},
	{"key": "r_spores", "giver": "mira", "floor": 4, "title": "SPORES", "type": "bring", "target": "sewer_pod", "n": 5,
		"text": "SPORE PODS FROM THE SEWERS. CAREFUL, THEY BURST.", "reward": {"gold": 100, "recipes": ["elixir_life"]}},
	{"key": "r_eyes", "giver": "mira", "floor": 4, "title": "WATCHFUL EYES", "type": "bring", "target": "sewer_eye", "n": 5,
		"text": "FIVE WATCHER EYES FOR A FOCUS ELIXIR. DO NOT LOOK BACK AT THEM.", "reward": {"gold": 100, "recipes": ["elixir_focus"]}},
	{"key": "r_pumpkin", "giver": "tavern", "floor": 7, "title": "PUMPKIN SEASON", "type": "bring", "target": "pumpkin", "n": 3,
		"text": "THREE GOLDEN PUMPKINS AND I SHOW YOU MY ROAST.", "reward": {"gold": 150, "recipes": ["dish_pumpkin_roast"]}},
	{"key": "r_shards", "giver": "mira", "floor": 7, "title": "FROZEN SHARDS", "type": "bring", "target": "frost_shard", "n": 6,
		"text": "RIME SHARDS KEEP A WIND ELIXIR COLD. SIX OF THEM.", "reward": {"gold": 200, "recipes": ["elixir_wind"]}},
	{"key": "r_feast", "giver": "tavern", "floor": 7, "title": "A FEAST", "type": "bring", "target": "fish_gold", "n": 1,
		"text": "A GOLDEN FISH. JUST ONE. I WILL TEACH YOU THE KING'S FEAST.", "reward": {"gold": 600, "recipes": ["dish_golden_feast"]}},
	{"key": "r_chains", "giver": "brann", "floor": 10, "title": "OLD CHAINS", "type": "bring", "target": "forge_chain", "n": 6,
		"text": "SLAVE CHAINS FROM THE FORGE ARE GOOD IRON. SIX, AND I PAY IN MITHRIL.", "reward": {"gold": 250, "items": {"ore_mithril": 3}}},
	{"key": "r_koi", "giver": "lio", "floor": 10, "title": "EMBER KOI", "type": "bring", "target": "fish_ember", "n": 2,
		"text": "TWO EMBER KOI. THEY MAKE A CURRY THAT BURNS TWICE.", "reward": {"gold": 250, "recipes": ["dish_ember_curry"]}},
	{"key": "r_voidpods", "giver": "mira", "floor": 13, "title": "MANY EYES", "type": "bring", "target": "void_pod", "n": 5,
		"text": "MANY-EYE PODS SHARPEN THE MIND. FIVE.", "reward": {"gold": 300, "recipes": ["elixir_mind"]}},
	{"key": "r_angler", "giver": "lio", "floor": 13, "title": "THE ANGLER", "type": "bring", "target": "fish_void", "n": 2,
		"text": "VOID ANGLERS GLOW IN THE DARK POOLS. TWO OF THEM.", "reward": {"gold": 400, "recipes": ["dish_void_broth"]}},
	{"key": "r_berries", "giver": "tavern", "floor": 1, "title": "BERRY SEASON", "type": "bring", "target": "berries", "n": 6,
		"text": "SIX HANDFULS OF RED BERRIES AND I'LL SHOW YOU MY TART.", "reward": {"gold": 60, "recipes": ["dish_berry_tart"]}},
	{"key": "r_truffle", "giver": "mira", "floor": 10, "title": "BLACK GOLD", "type": "bring", "target": "truffle", "n": 2,
		"text": "TRUFFLES SHARPEN THE MIND. BRING TWO, LEARN MY RISOTTO.", "reward": {"gold": 300, "recipes": ["dish_truffle_risotto"]}},
	{"key": "r_cull_orc", "giver": "brann", "floor": 1, "title": "TOMB ROBBERS", "type": "cull", "target": {"theme": "crypt", "mob": "orc1"}, "n": 8,
		"text": "TOMB ROBBERS STOLE MY HAMMER. TEACH EIGHT OF THEM A LESSON.", "reward": {"gold": 90, "items": {"ore_iron": 5}}},
]

## Guild ranks: name, points needed, reward on reaching it.
const RANKS := [
	{"name": "E", "points": 0, "reward": {}},
	{"name": "D", "points": 60, "reward": {"gold": 200}},
	{"name": "C", "points": 200, "reward": {"gold": 500, "items": {"core_earth": 2, "core_water": 2}}},
	{"name": "B", "points": 500, "reward": {"gold": 1000, "recipes": ["potion_precision"]}},
	{"name": "A", "points": 1200, "reward": {"gold": 2000, "recipes": ["potion_fortune"]}},
	{"name": "S", "points": 3000, "reward": {"gold": 5000, "costume": "champion"}},
]

## What the grocer sells: food and potions only. Price = item price x2.
const SHOP := ["potion_small", "potion_big", "antidote", "mushroom", "mushroom_brown", "banana", "tomato",
	"broccoli", "lemon", "chili", "grape", "pumpkin"]

const RUMORS := [
	"THEY SAY THE GOLDEN FISH ONLY BITES IN THE DEEPER POOLS.",
	"A RED KEY OPENS A DUNGEON WITH TWICE THE LOOT. A BLACK ONE, THREE TIMES.",
	"FIRE BEATS WIND, WIND BEATS EARTH, EARTH BEATS WATER, WATER BEATS FIRE.",
	"LIGHT AND DARK HURT EACH OTHER. NOTHING ELSE TOUCHES THEM.",
	"EAT BEFORE YOU GO DOWN. A GOOD MEAL LASTS FIFTEEN MINUTES.",
	"STR HELPS AT THE ANVIL. INT HELPS AT THE STOVE AND THE CAULDRON.",
	"A BOSS SOMETIMES DROPS A BOOK. READ IT TWICE AND YOU LEARN TWO SKILLS.",
	"THE TRADER CHANGES HIS DEALS EVERY MORNING. SLEEP AND SEE.",
	"THE GUILD PAYS MORE TO HIGHER RANKS.",
	"POISON NEVER KILLS. BUT IT LEAVES YOU WITH ONE HP.",
]


## Who teaches a locked recipe.
static func recipe_source(out: String) -> String:
	for i in STORY.size():
		if STORY[i].reward.get("recipes", []).has(out):
			return "ELDER MAREN: \"%s\"" % STORY[i].title
	for r in REQUESTS:
		if r.reward.get("recipes", []).has(out):
			return "TAVERN REQUEST \"%s\" (FROM FLOOR %d)" % [r.title, int(r.floor)]
	for k in RANKS:
		if k.reward.get("recipes", []).has(out):
			return "GUILD RANK %s" % k.name
	return "A QUEST IN TOWN"


static func shop_price(id: String) -> int:
	return int(ItemDB.get_item(id).get("price", 1)) * 2


static func rank_index(points: int) -> int:
	var r := 0
	for i in RANKS.size():
		if points >= int(RANKS[i].points):
			r = i
	return r


# ---------------------------------------------------------------- progress

static func progress(q: Dictionary) -> Array:
	match str(q.type):
		"reach":
			return [mini(Game.deepest, int(q.target)), int(q.target)]
		"boss":
			var done: bool = Game.cleared.has(int(q.target)) or Game.bosses.has(int(q.target))
			return [1 if done else 0, 1]
		"kill", "cull":
			return [mini(int(q.got), int(q.n)), int(q.n)]
		"bring":
			return [mini(int(Game.bag.get(q.target, 0)), int(q.n)), int(q.n)]
		"cook":
			var c := 0
			for k in Game.crafted:
				if ItemDB.get_item(k).get("cat", "") == "dish":
					c += int(Game.crafted[k])
			return [mini(c, int(q.n)), int(q.n)]
		"forge":
			return [1 if int(Game.weapon.tier) >= int(q.target) else 0, 1]
	return [0, 1]


static func is_done(q: Dictionary) -> bool:
	var p := progress(q)
	return p[0] >= p[1]


static func goal_text(q: Dictionary) -> String:
	match str(q.type):
		"reach":
			return "REACH FLOOR %d" % int(q.target)
		"boss":
			return "DEFEAT THE BOSS OF FLOOR %d" % int(q.target)
		"kill":
			return "DEFEAT %d MONSTERS ON FLOOR %d OR DEEPER" % [int(q.n), int(q.get("min_floor", 1))]
		"cull":
			return "DEFEAT %d %s" % [int(q.n), mob_name(q.target)]
		"bring":
			return "BRING %d %s" % [int(q.n), ItemDB.get_item(q.target).name]
		"cook":
			return "COOK %d DISH" % int(q.n)
		"forge":
			return "FORGE THE %s" % CraftDB.WEAPONS[int(q.target)].name
	return ""


static func mob_name(t: Dictionary) -> String:
	for th in MobDB.THEMES:
		if th.id == t.theme:
			return "%s (%s)" % [th.names.get(t.mob, t.mob.to_upper()), th.name]
	return str(t.mob).to_upper()


static func reward_text(r: Dictionary) -> String:
	var parts: Array[String] = []
	if int(r.get("gold", 0)) > 0:
		parts.append("%d G" % int(r.gold))
	for k in r.get("items", {}):
		parts.append("%d %s" % [int(r.items[k]), ItemDB.get_item(k).name])
	for k in r.get("recipes", []):
		parts.append("RECIPE: %s" % ItemDB.get_item(k).name)
	if str(r.get("costume", "")) != "":
		parts.append("COSTUME: %s" % Game.COSTUMES.get(r.costume, r.costume))
	if int(r.get("points", 0)) > 0:
		parts.append("%d GUILD POINTS" % int(r.points))
	return ", ".join(parts)


# ---------------------------------------------------------------- offers

## The story quest Elder Maren offers now ({} when the chain is done or one is running).
static func story_offer() -> Dictionary:
	if Game.story >= STORY.size():
		return {}
	for q in Game.quests:
		if q.src == "story":
			return {}
	var s: Dictionary = STORY[Game.story].duplicate(true)
	s.key = "story_%d" % Game.story
	s.src = "story"
	s.giver = "elder"
	s.got = 0
	if not s.has("n"):
		s.n = 1
	return s


static func request_offers() -> Array:
	var out := []
	for r in REQUESTS:
		if Game.requests_done.has(r.key) or int(r.floor) > maxi(1, Game.deepest):
			continue
		var taken := false
		for q in Game.quests:
			if q.key == r.key:
				taken = true
		if taken:
			continue
		var q2: Dictionary = r.duplicate(true)
		q2.src = "req"
		q2.got = 0
		out.append(q2)
	return out


## Three guild jobs for the day, sized to the deepest floor reached.
static func make_board(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:guild:%d" % [Game.run_seed, day])
	var d := maxi(1, Game.deepest)
	var rk := rank_index(Game.guild_points)
	var pay := 1.0 + 0.25 * rk
	var out := []
	var kinds := ["kill", "cull", "bring", "bring", "boss", "reach"]
	var tries := 0
	while out.size() < 3 and tries < 30:
		tries += 1
		var kind: String = kinds[rng.randi() % kinds.size()]
		var q := {"src": "guild", "giver": "guild", "got": 0, "key": "g%d_%d" % [day, out.size()]}
		var top_theme := mini(int((d - 1) / 3), MobDB.THEMES.size() - 1)
		var th: Dictionary = MobDB.THEMES[rng.randi_range(maxi(0, top_theme - 2), top_theme)]
		match kind:
			"kill":
				var mf := maxi(1, d - 4)
				var n := clampi(8 + d / 2, 8, 40)
				q.merge({"title": "CLEAR THE WAY", "type": "kill", "n": n, "min_floor": mf, "text": "MONSTERS CRAWL UP FROM BELOW. THIN THEM OUT.",
					"reward": {"gold": int((40 + 14 * d) * pay), "points": 10 + d / 3}})
			"cull":
				var mobs: Array = th.mobs
				var mob: String = mobs[rng.randi() % mobs.size()]
				q.merge({"title": "BOUNTY", "type": "cull", "target": {"theme": th.id, "mob": mob}, "n": rng.randi_range(5, 10),
					"text": "A BOUNTY WAS POSTED FOR THESE. COLLECT IT.", "reward": {"gold": int((50 + 16 * d) * pay), "points": 12 + d / 3}})
			"bring":
				var loot: Array = []
				for v in th.loot.values():
					if not loot.has(v[0]):
						loot.append(v[0])
				var it: String = loot[rng.randi() % loot.size()]
				var n2 := rng.randi_range(3, 7)
				var worth := int(ItemDB.get_item(it).get("price", 5)) * n2
				q.merge({"title": "SUPPLY RUN", "type": "bring", "target": it, "n": n2, "text": "A BUYER IN THE CAPITAL WANTS THESE.",
					"reward": {"gold": int((worth * 2 + 20 + 6 * d) * pay), "points": 8 + d / 4}})
			"boss":
				var b := 3
				while Game.cleared.has(b) or Game.bosses.has(b):
					b += 3
				if b > d + 3:
					continue
				var bt: Dictionary = MobDB.theme(b)
				q.merge({"title": "HEAD HUNT", "type": "boss", "target": b, "n": 1, "text": "THE GUILD WANTS %s DEAD." % bt.boss_name,
					"reward": {"gold": int((120 + 30 * b) * pay), "points": 25 + b / 2}})
			"reach":
				var f := d + 2
				q.merge({"title": "SCOUTING", "type": "reach", "target": f, "n": 1, "text": "MAP THE WAY DOWN TO FLOOR %d." % f,
					"reward": {"gold": int((60 + 18 * f) * pay), "points": 15 + f / 3}})
		var dup := false
		for o in out:
			if o.type == q.type and str(o.get("target", "")) == str(q.get("target", "")):
				dup = true
		if not dup:
			out.append(q)
	return out


## Four trades for the day: common material from floors you reached -> something rarer.
static func make_barter(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:barter:%d" % [Game.run_seed, day])
	var d := maxi(1, Game.deepest)
	var top_theme := mini(int((d - 1) / 3), MobDB.THEMES.size() - 1)
	var gets := ["core_fire", "core_water", "core_earth", "core_wind", "ore_gold", "ore_quartz", "pumpkin", "grape", "potion_big", "elixir_str", "elixir_mind", "elixir_luck"]
	if d >= 7:
		gets += ["ore_frost", "fish_frost", "core_light", "core_dark"]
	if d >= 10:
		gets += ["ore_mithril", "ore_ember", "fish_ember"]
	if d >= 16:
		gets += ["ore_adamant", "ore_blood", "fish_void"]
	var out := []
	for i in 4:
		var th: Dictionary = MobDB.THEMES[rng.randi_range(0, top_theme)]
		var mats: Array = []
		for v in th.loot.values():
			if not mats.has(v[0]):
				mats.append(v[0])
		var give: String = mats[rng.randi() % mats.size()]
		var get_id: String = gets[rng.randi() % gets.size()]
		var gv := int(ItemDB.get_item(give).get("price", 5))
		var tv := int(ItemDB.get_item(get_id).get("price", 10))
		var gn := clampi(int(ceil(tv * 1.3 / maxf(1.0, gv))), 2, 12)
		out.append({"give": {give: gn}, "get": {get_id: 1}, "done": false})
	return out
