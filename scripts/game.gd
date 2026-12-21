extends Node
## Global run state (autoload "Game"): hero, level, bag, gold, floors, save file.

const HEROES := ["male", "female"]
const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"
var settings := {"music": 0.6, "sfx": 0.8, "shake": true, "vibrate": true, "damage_numbers": true}
const VERSION := "0.7.0"

var hero := "male"
var floor_num := 1
var checkpoint := 1          # floor you restart from after dying (1, 4, 7, ...)
var deepest := 1
var level := 1
var xp := 0
var hp := 30
var gold := 0
var kills := 0
var bag := {}                # item id -> count (no limit)
var shortcuts := ["", "", "", "", ""]   # 5 quick-use slots (food and potions)
var run_seed := 0
## Five base stats, raised with points (3 per level, spent in the status
## window), stat potions (for good) and elixirs (for a while):
##   STR attack, smithing               AGI attack speed, flee
##   VIT max HP, defence                INT magic attack, cooking, brewing
##   DEX final damage, crit               LUK drops and gold, crit
const STATS := ["str", "agi", "vit", "int", "dex", "luk"]
const STAT_POINTS := 4
var stats := {"str": 3, "agi": 3, "vit": 3, "int": 3, "dex": 3, "luk": 3}
var points := 4
var bonus := {"str": 0, "agi": 0, "vit": 0, "int": 0, "dex": 0, "luk": 0, "hp": 0}
## Timed elixirs: stat -> {"stacks", "amount" (per stack), "time" (seconds left),
## "item"}. A second dose doubles the bonus and adds its time; two is the cap.
var buffs := {}
const BUFF_MAX := 2
## ---- the hunt: what makes a dive tense and rewarding
var HEAL_CD := 4.0            # seconds between healing items in the dungeon
var heal_cd := 0.0
const CHAIN_TIME := 5.0       # kill again within this to keep the chain
var chain := 0
var chain_t := 0.0
var best_chain := 0
## Where you fell: your loot from that floor and part of your gold wait there.
## {floor, x, y, items {id: n}, gold}. Dying again before you get it back loses it.
var grave := {}
const GRAVE_GOLD := 0.2
var tips_seen := {}
## Offline rewards: time away is worth gold and materials (up to 12 hours).
var last_seen := 0
var away := {}
## The last dish eaten: {"item", "time" (seconds left), "fx": {stat: amount}}.
## A new dish replaces it. Cooked at the home kitchen.
var meal := {}
## The sword: tier in CraftDB.WEAPONS, refine level (+0..+10), element ("" = none).
var weapon := {"tier": 0, "plus": 0, "element": ""}
## item id -> how many were cooked or brewed (for the guide and quests).
var crafted := {}


func buff(s: String) -> int:
	var b: Dictionary = buffs.get(s, {})
	var m := 0
	if not meal.is_empty():
		m = int(meal.fx.get(s, 0))
	return int(b.get("amount", 0)) * int(b.get("stacks", 0)) + m


## Total of a base stat: spent points + potions + elixirs.
func stat(s: String) -> int:
	return int(stats.get(s, 0)) + int(bonus.get(s, 0)) + buff(s)


func spend_point(s: String) -> bool:
	if points <= 0 or not s in STATS:
		return false
	stats[s] = int(stats[s]) + 1
	points -= 1
	if s == "vit":
		hp += 3
	return true


## Called by the level every frame of play (not while paused).
func tick_buffs(delta: float) -> void:
	heal_cd = maxf(0.0, heal_cd - delta)
	if chain > 0:
		chain_t -= delta
		if chain_t <= 0.0:
			chain = 0
	if not meal.is_empty():
		meal.time -= delta
		if meal.time <= 0.0:
			meal = {}
			hp = mini(hp, max_hp)
	for k in buffs.keys():
		buffs[k].time -= delta
		if buffs[k].time <= 0.0:
			buffs.erase(k)
			hp = mini(hp, max_hp)


var max_hp: int:
	get:
		return 22 + int(4.5 * (level - 1)) + 3 * stat("vit") + int(bonus.get("hp", 0)) + buff("hp")
var attack: int:
	get:
		return int(2.0 + 0.8 * level + 0.9 * stat("str")) + CraftDB.weapon_atk(int(weapon.tier), int(weapon.plus))
## Magic attack for element skills.
var matk: int:
	get:
		return int(2.0 + 0.8 * level + 1.1 * stat("int"))
var defense: int:
	get:
		return int(0.4 * (level - 1) + 0.4 * stat("vit"))
## Attack animation speed: +1.5% per AGI, up to x2.
var aspd: float:
	get:
		return minf(1.0 + 0.015 * stat("agi"), 2.0)
## Chance to dodge a hit: 0.4% per AGI, up to 40%.
var flee: float:
	get:
		return minf(0.004 * stat("agi"), 0.4)
## Extra final damage: +0.8% per DEX.
var dmg_bonus: float:
	get:
		return 0.008 * stat("dex")
## LUK drives drop and gold bonuses.
var luck: int:
	get:
		return stat("luk")
## Critical hit (x1.6): 3% + 0.15% per DEX + 0.3% per LUK, up to 50%.
var crit: float:
	get:
		return minf(0.03 + 0.0015 * stat("dex") + 0.003 * stat("luk"), 0.5)


## Damage after defence: each point of DEF blocks a little less than the last.
func reduce_damage(amount: int) -> int:
	return maxi(1, int(round(amount * 40.0 / (40.0 + defense))))

var arrive_from := "above"   # "above" = came down (start at entry circle), "below" = came back up
var visited := {}            # floor -> true, chests stay empty on a revisit
var cleared := {}            # boss floor -> true, boss gone and seal open on a revisit

# what was picked up on the current floor; lost on death
var floor_loot := {}
var curtain: CanvasLayer
var floor_gold := 0
## Red / black dungeon: a one-off floor opened with a special key. Drops x2 / x3,
## Myth items possible. Leaving (either circle) or dying returns to special_from.
const STAT_NAMES := {"str": "STR", "agi": "AGI", "vit": "VIT", "int": "INT", "dex": "DEX", "luk": "LUK", "hp": "MAX HP"}
## Worn costume ("" = the bare base body). Painted over every animation by tools/costume.py.
const COSTUMES := {"adventurer": "ADVENTURER", "ranger": "RANGER", "noble": "NOBLE", "champion": "CHAMPION",
	"c_kael": "WANDERER", "c_rhys": "CRIMSON KNIGHT", "c_orin": "STARSEER", "c_bram": "HUNTER", "c_sol": "SUNBLADE",
	"c_lyra": "WANDERER", "c_nyx": "NIGHTBLADE", "c_mirae": "CLERIC", "c_vex": "ROGUE", "c_sera": "DRUID",
	"c_pippa": "HEXLING", "c_rosa": "THORN KNIGHT", "c_kiki": "ALLEYCAT", "c_aurelia": "SAINT", "c_mochi": "STORMCALLER",
	"c_velvet": "HELLSPAWN", "c_yuki": "FROSTBLOSSOM", "c_sable": "SHADE", "c_juniper": "TINKERER", "c_lulu": "MOONHARE",
	"c_marigold": "PRINCESS", "c_wren": "VAGABOND", "c_tobias": "ARTIFICER", "c_ashe": "OGRE-KIN"}
## Heroes to start as (title screen carousel). Each wears its own look; quest
## costumes can be worn on top later.
const CHARACTERS := [
	{"id": "kael", "name": "KAEL", "hero": "male", "costume": "c_kael", "title": "THE WANDERER", "line": "A SWORD, A SCARF, NO HOME TO GO BACK TO."},
	{"id": "lyra", "name": "LYRA", "hero": "female", "costume": "c_lyra", "title": "THE WANDERER", "line": "SHE FOLLOWS THE MAP HER MOTHER NEVER FINISHED."},
	{"id": "pippa", "name": "PIPPA", "hero": "female", "costume": "c_pippa", "title": "HEXLING", "line": "HER HAT IS OLDER THAN SHE IS. SO ARE HER CURSES."},
	{"id": "rosa", "name": "ROSA", "hero": "female", "costume": "c_rosa", "title": "THORN KNIGHT", "line": "A RED RIBBON FOR EVERY OATH SHE KEPT."},
	{"id": "kiki", "name": "KIKI", "hero": "female", "costume": "c_kiki", "title": "ALLEYCAT", "line": "NINE LIVES. SPENT SEVEN. NOT WORRIED."},
	{"id": "aurelia", "name": "AURELIA", "hero": "female", "costume": "c_aurelia", "title": "SAINT", "line": "SHE PRAYS FOR THE MONSTERS, THEN HITS THEM."},
	{"id": "mochi", "name": "MOCHI", "hero": "female", "costume": "c_mochi", "title": "STORMCALLER", "line": "LOUD, FAST, AND ALWAYS SMELLS OF RAIN."},
	{"id": "velvet", "name": "VELVET", "hero": "female", "costume": "c_velvet", "title": "HELLSPAWN", "line": "BORN BELOW. CLIMBING UP WAS BORING."},
	{"id": "yuki", "name": "YUKI", "hero": "female", "costume": "c_yuki", "title": "FROSTBLOSSOM", "line": "WHERE SHE WALKS, FROST FLOWERS BLOOM."},
	{"id": "sable", "name": "SABLE", "hero": "female", "costume": "c_sable", "title": "SHADE", "line": "NOBODY SAW HER COME IN. NOBODY EVER DOES."},
	{"id": "juniper", "name": "JUNIPER", "hero": "female", "costume": "c_juniper", "title": "TINKERER", "line": "IF IT BREAKS, SHE FIXES IT. IF IT BITES, SHE BREAKS IT."},
	{"id": "lulu", "name": "LULU", "hero": "female", "costume": "c_lulu", "title": "MOONHARE", "line": "SHE HEARS A TRAP CLICK THREE ROOMS AWAY."},
	{"id": "marigold", "name": "MARIGOLD", "hero": "female", "costume": "c_marigold", "title": "PRINCESS", "line": "RAN AWAY FROM THE PALACE. STRAIGHT INTO A DUNGEON."},
	{"id": "wren", "name": "WREN", "hero": "female", "costume": "c_wren", "title": "VAGABOND", "line": "A FEATHER IN HER CAP FOR EVERY BOSS."},
	{"id": "tobias", "name": "TOBIAS", "hero": "male", "costume": "c_tobias", "title": "ARTIFICER", "line": "HIS GOGGLES HAVE SEEN THINGS."},
	{"id": "ashe", "name": "ASHE", "hero": "male", "costume": "c_ashe", "title": "OGRE-KIN", "line": "HALF MONSTER. FULLY ON YOUR SIDE."},
	{"id": "rhys", "name": "RHYS", "hero": "male", "costume": "c_rhys", "title": "CRIMSON KNIGHT", "line": "SWORN TO A KING WHO SLEEPS BELOW."},
	{"id": "nyx", "name": "NYX", "hero": "female", "costume": "c_nyx", "title": "NIGHTBLADE", "line": "QUIET STEPS. SHARPER STEEL."},
	{"id": "orin", "name": "ORIN", "hero": "male", "costume": "c_orin", "title": "STARSEER", "line": "HE READ HIS DEATH IN THE STARS. HE DISAGREES."},
	{"id": "mirae", "name": "MIRAE", "hero": "female", "costume": "c_mirae", "title": "CLERIC", "line": "SHE CARRIES LIGHT INTO PLACES THAT FORGOT IT."},
	{"id": "bram", "name": "BRAM", "hero": "male", "costume": "c_bram", "title": "HUNTER", "line": "HE HUNTS WHAT HUNTS THE VILLAGE."},
	{"id": "vex", "name": "VEX", "hero": "female", "costume": "c_vex", "title": "ROGUE", "line": "EVERY DUNGEON HAS GOLD. EVERY LOCK HAS A WAY."},
	{"id": "sol", "name": "SOL", "hero": "male", "costume": "c_sol", "title": "SUNBLADE", "line": "BORN AT NOON. FIGHTS LIKE IT."},
	{"id": "sera", "name": "SERA", "hero": "female", "costume": "c_sera", "title": "DRUID", "line": "THE ROOTS BELOW TOWN WHISPER HER NAME."},
]
var character := "kael"
var costumes_owned: Array = ["adventurer"]
## ---- town: quests, guild, day
var story := 0                 # next Elder Maren quest
var quests: Array = []         # accepted quests (see QuestDB)
var requests_done := {}        # tavern request key -> true
var guild_points := 0
var guild_rank := 0            # highest rank whose reward was paid
var day := 1                   # a new day when you sleep: new guild jobs and trades
var guild_board: Array = []
var board_day := 0
var barter: Array = []
var barter_day := 0
var bosses := {}               # boss floor -> true once its boss fell
var recipes: Array = QuestDB.BASE_RECIPES.duplicate()
var costume := "adventurer"
## Element skills learned from books, and the three equipped slots.
var skills_known: Array = []
var skill_slots := ["", "", ""]
var poison := 0.0             # seconds of poison left: loses HP over time, never kills
var special := ""
var special_from := 0
var special_seed := 0
const SPECIAL := {
	"red": {"name": "RED DUNGEON", "drops": 2, "power": 1.4, "myth": 0.012, "elite": 0.45, "tint": Color(0.55, 0.08, 0.1)},
	"black": {"name": "BLACK DUNGEON", "drops": 3, "power": 2.0, "myth": 0.03, "elite": 0.6, "tint": Color(0.1, 0.06, 0.16)},
}


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if d is Dictionary:
		for k in settings:
			if d.has(k):
				settings[k] = d[k]


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _ready() -> void:
	load_settings()
	randomize()
	_setup_input()
	get_window().size_changed.connect(fit_screen)
	fit_screen()
	curtain = preload("res://scripts/transition.gd").new()
	add_child(curtain)
	new_run()
	_dev_args()


## Fill the screen height with whole-number pixel scaling (crisp pixels), keep
## the game view at least 270 px tall, and leave a frame on the left and right
## of phones so the camera cut-out never covers the game or its buttons.
func fit_screen() -> void:
	var win := get_window()
	var sz := DisplayServer.window_get_size()
	if sz.x <= 0 or sz.y <= 0:
		return
	var scale := maxi(1, int(sz.y / 270.0))
	var margin := 0
	if OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args():
		var safe := DisplayServer.get_display_safe_area()
		var inset := 0
		if safe.size.x > 0:
			inset = maxi(safe.position.x, sz.x - safe.end.x)
		margin = maxi(inset, int(sz.x * 0.04))
	var w := int((sz.x - 2 * margin) / scale)
	var h := int(sz.y / scale)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	win.content_scale_size = Vector2i(maxi(w, 400), maxi(h, 240))


func new_run() -> void:
	floor_num = 0
	checkpoint = 1
	deepest = 1
	level = 1
	xp = 0
	bonus = {"str": 0, "agi": 0, "vit": 0, "int": 0, "dex": 0, "luk": 0, "hp": 0}
	stats = {"str": 3, "agi": 3, "vit": 3, "int": 3, "dex": 3, "luk": 3}
	points = STAT_POINTS
	buffs = {}
	meal = {}
	weapon = {"tier": 0, "plus": 0, "element": ""}
	crafted = {}
	grave = {}
	tips_seen = {}
	chain = 0
	best_chain = 0
	heal_cd = 0.0
	costumes_owned = [costume]
	story = 0
	quests = []
	requests_done = {}
	guild_points = 0
	guild_rank = 0
	day = 1
	guild_board = []
	board_day = 0
	barter = []
	barter_day = 0
	bosses = {}
	recipes = QuestDB.BASE_RECIPES.duplicate()
	skills_known = []
	skill_slots = ["", "", ""]
	poison = 0.0
	hp = max_hp
	gold = 0
	kills = 0
	bag = {}
	shortcuts = ["", "", "", "", ""]
	visited = {}
	cleared = {}
	arrive_from = "above"
	run_seed = randi()


func exp_needed() -> int:
	return int(round(20.0 * pow(level, 1.6)))


## Returns how many levels were gained.
func add_exp(amount: int) -> int:
	xp += amount
	var ups := 0
	while xp >= exp_needed():
		xp -= exp_needed()
		level += 1
		ups += 1
		points += STAT_POINTS
	if ups > 0:
		hp = max_hp
	return ups


func add_item(id: String, n := 1) -> void:
	bag[id] = int(bag.get(id, 0)) + n
	floor_loot[id] = int(floor_loot.get(id, 0)) + n


func remove_item(id: String, n := 1) -> bool:
	var have := int(bag.get(id, 0))
	if have < n:
		return false
	if have == n:
		bag.erase(id)
	else:
		bag[id] = have - n
	return true


func add_gold(n: int) -> void:
	gold += n
	floor_gold += n


func has_item(id: String) -> bool:
	return int(bag.get(id, 0)) > 0


## Same seed + floor always builds the same floor layout.
func floor_seed() -> int:
	if special != "":
		return hash("%d:%d:%s:%d" % [run_seed, floor_num, special, special_seed])
	return hash("%d:%d" % [run_seed, floor_num])


## Uses a red or black key from the bag and opens that dungeon on this floor.
func enter_special(key_id: String) -> String:
	var kind: String = ItemDB.get_item(key_id).get("special", "")
	if kind == "" or not has_item(key_id):
		return "NOT A DUNGEON KEY"
	if special != "":
		return "YOU ARE ALREADY IN A SPECIAL DUNGEON"
	remove_item(key_id)
	save()
	special = kind
	special_from = floor_num
	special_seed = randi()
	arrive_from = "above"
	curtain.go("res://scenes/main.tscn", "ENTERING THE %s" % SPECIAL[kind].name)
	return ""


func leave_special() -> void:
	special = ""
	floor_num = special_from
	arrive_from = "above"
	curtain.go("res://scenes/main.tscn", "RETURNING TO FLOOR %d" % floor_num)


func begin_floor() -> void:
	if floor_num < 0:
		ensure_board()
	floor_loot.clear()
	floor_gold = 0
	if special != "":
		return       # a special dungeon is never saved: quitting returns you to the floor you left
	deepest = maxi(deepest, floor_num)
	save()


func goto_floor() -> void:
	var t := "ENTERING FLOOR %d" % floor_num
	if floor_num == 0:
		t = "HOME"
	elif floor_num < 0:
		t = "THE TOWN OF ASHFORD"
	curtain.go("res://scenes/main.tscn", t)


## Out of the front door, into town.
func go_town() -> void:
	floor_num = -1
	arrive_from = "home"
	ensure_board()
	goto_floor()


## From town back through your own door.
func go_home_door() -> void:
	floor_num = 0
	arrive_from = "town"
	goto_floor()


## From anywhere in the dungeon (not a special one): back to the house.
func go_home() -> void:
	if special != "":
		return
	if floor_num > 0:
		visited[floor_num] = true
	floor_num = 0
	arrive_from = "above"
	poison = 0.0
	goto_floor()


## The home magic circle: down to a chosen floor.
func go_down(f: int) -> void:
	floor_num = clampi(f, 1, maxi(1, deepest))
	arrive_from = "above"
	goto_floor()


## Picks one of CHARACTERS for a new game.
func pick_character(i: int) -> void:
	var c: Dictionary = CHARACTERS[clampi(i, 0, CHARACTERS.size() - 1)]
	character = c.id
	hero = c.hero
	costume = c.costume


func start_new_game() -> void:
	new_run()
	goto_floor()


func continue_game(as_hero := -1) -> void:
	if load_save():
		if as_hero >= 0:
			pick_character(as_hero)   # same progress, new look
			save()
		goto_floor()


## Every look the wardrobe offers: all heroes, plus quest costumes for this body.
func wardrobe() -> Array:
	var out := []
	for c in CHARACTERS:
		out.append([c.hero, c.costume])
	for k in costumes_owned:
		if not str(k).begins_with("c_"):
			out.append([hero, k])
	return out


func next_floor() -> void:
	visited[floor_num] = true
	if MobDB.is_boss_floor(floor_num):
		cleared[floor_num] = true
		checkpoint = maxi(checkpoint, floor_num + 1)
	floor_num += 1
	arrive_from = "above"
	goto_floor()


## Back up through the circle you arrived by; you come out at that floor's exit circle.
func prev_floor() -> void:
	if floor_num <= 0:
		return
	visited[floor_num] = true
	floor_num -= 1
	arrive_from = "below"
	goto_floor()


## Restart point for this floor: the first floor of its 3-floor block (1, 4, 7, ...).
static func block_start(f: int) -> int:
	return f - (f - 1) % 3


## Death: nothing is lost. You wake up one floor higher, at that floor's exit
## circle, so you can head straight back down.
func on_death(at := Vector2.ZERO) -> void:
	poison = 0.0
	chain = 0
	if special == "" and floor_num > 0:
		# this floor's loot and a fifth of your gold stay where you fell
		var items := {}
		for k in floor_loot:
			var n: int = mini(int(floor_loot[k]), int(bag.get(k, 0)))
			if n > 0:
				items[k] = n
				remove_item(k, n)
		var g := int(gold * GRAVE_GOLD)
		gold -= g
		grave = {"floor": floor_num, "x": at.x, "y": at.y, "items": items, "gold": g}
	elif special != "":
		for k in floor_loot:
			remove_item(k, mini(int(floor_loot[k]), int(bag.get(k, 0))))
	floor_loot.clear()
	floor_gold = 0
	if special != "":
		special = ""
		floor_num = special_from
		arrive_from = "above"
	elif floor_num > 1:
		floor_num -= 1
		arrive_from = "below"
	else:
		floor_num = 0          # floor 1: wake up at home
		arrive_from = "above"
	hp = max_hp
	save()


static func can_shortcut(id: String) -> bool:
	var it := ItemDB.get_item(id)
	return it.has("heal") and it.cat in ["food", "potion", "dish"]


## Uses one food or potion. Returns the message to show.
func use_item(id: String) -> String:
	if id == "" or not has_item(id):
		return "NONE LEFT"
	var it := ItemDB.get_item(id)
	if it.has("buff"):
		var cur: Dictionary = buffs.get(it.buff, {})
		if int(cur.get("stacks", 0)) >= BUFF_MAX:
			return "ALREADY AT x%d. WAIT FOR IT TO WEAR OFF" % BUFF_MAX
		remove_item(id)
		if cur.is_empty():
			cur = {"stacks": 0, "amount": int(it.amount), "time": 0.0, "item": id}
		cur.stacks += 1
		cur.time += float(it.minutes) * 60.0
		buffs[it.buff] = cur
		if it.buff == "hp":
			hp += int(it.amount)
		Audio.play("potion", 0.0)
		return "%s x%d  +%d %s FOR %d MIN" % [it.name, cur.stacks, buff(it.buff), STAT_NAMES[it.buff], ceili(cur.time / 60.0)]
	if it.cat == "book":
		return learn_from_book(id)
	if (it.has("meal") or (it.has("heal") and it.cat in ["food", "potion"])) and floor_num > 0 and heal_cd > 0.0:
		return "WAIT %.1f s" % heal_cd
	if it.has("meal"):
		if floor_num > 0:
			heal_cd = HEAL_CD
		remove_item(id)
		meal = {"item": id, "time": float(it.minutes) * 60.0, "fx": it.meal.duplicate()}
		hp = mini(max_hp, hp + int(it.heal))
		Audio.play("eat")
		return "%s  +%d HP, MEAL BONUS %d MIN" % [it.name, it.heal, int(it.minutes)]
	if it.has("stat"):
		remove_item(id)
		bonus[it.stat] = int(bonus.get(it.stat, 0)) + int(it.amount)
		if it.stat == "hp":
			hp += int(it.amount)
		Audio.play("level_up", 0.0)
		save()
		return "%s  +%d %s FOR GOOD" % [it.name, it.amount, STAT_NAMES[it.stat]]
	if not can_shortcut(id):
		return "CANNOT USE THIS"
	var cures := id == "antidote" and poison > 0.0
	if hp >= max_hp and not cures:
		return "HP IS ALREADY FULL"
	remove_item(id)
	if floor_num > 0:
		heal_cd = HEAL_CD
	if id == "antidote":
		poison = 0.0
	Audio.play("potion" if it.cat == "potion" else "eat")
	hp = mini(max_hp, hp + int(it.heal))
	if cures:
		return "POISON CURED  +%d HP" % it.heal
	return "%s  +%d HP" % [it.name, it.heal]


## Puts an item in slot i; the same item in the same slot clears it.
## Reading a book teaches the next skill of its element and uses the book up.
func learn_from_book(book_id: String) -> String:
	var el := book_id.trim_prefix("book_")
	for s in SkillDB.of_element(el):
		if not skills_known.has(s):
			remove_item(book_id)
			skills_known.append(s)
			for i in 3:
				if skill_slots[i] == "":
					skill_slots[i] = s
					break
			Audio.play("level_up", 0.0)
			save()
			return "LEARNED %s" % SkillDB.SKILLS[s].name
	return "YOU KNOW EVERY %s SKILL. SELL THIS BOOK" % SkillDB.ELEMENT_NAMES.get(el, "")


## Puts a known skill in slot i; it leaves any other slot. Same skill again clears.
func set_skill_slot(i: int, s: String) -> void:
	if skill_slots[i] == s:
		skill_slots[i] = ""
		return
	for k in 3:
		if skill_slots[k] == s:
			skill_slots[k] = ""
	skill_slots[i] = s


func set_shortcut(i: int, id: String) -> void:
	if shortcuts[i] == id:
		shortcuts[i] = ""
		return
	for k in shortcuts.size():
		if shortcuts[k] == id:
			shortcuts[k] = ""
	shortcuts[i] = id


func to_title() -> void:
	curtain.go("res://scenes/title.tscn", "RETURNING")


# ---------------------------------------------------------------- save

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save() -> void:
	var data := {
		"version": VERSION, "hero": hero, "floor": floor_num, "checkpoint": checkpoint, "deepest": deepest,
		"level": level, "exp": xp, "hp": hp, "gold": gold, "kills": kills, "bag": bag, "seed": run_seed,
		"shortcuts": shortcuts, "costume": costume, "skills": skills_known, "skill_slots": skill_slots, "bonus": bonus, "buffs": buffs, "meal": meal, "character": character, "weapon": weapon, "crafted": crafted, "grave": grave, "tips": tips_seen.keys(), "last_seen": int(Time.get_unix_time_from_system()), "best_chain": best_chain,
		"costumes": costumes_owned, "story": story, "quests": quests, "requests_done": requests_done.keys(), "guild_points": guild_points,
		"guild_rank": guild_rank, "day": day, "board": guild_board, "board_day": board_day, "barter": barter, "barter_day": barter_day,
		"bosses": bosses.keys(), "recipes": recipes, "stats": stats, "points": points,
		"visited": visited.keys(), "cleared": cleared.keys(), "arrive": arrive_from,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


## Save code: the whole save as text the player can keep anywhere (notes, chat
## to self). Survives uninstalling. Format: DX1-<crc>-<base64 json>.
func export_code() -> String:
	if not has_save():
		return ""
	var json := FileAccess.open(SAVE_PATH, FileAccess.READ).get_as_text()
	var b64 := Marshalls.utf8_to_base64(json)
	return "DX1-%08x-%s" % [hash(b64) & 0xffffffff, b64]


## Returns "" on success, otherwise the reason it was refused.
func import_code(code: String) -> String:
	code = code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	var parts := code.split("-", true, 2)
	if parts.size() != 3 or parts[0] != "DX1":
		return "NOT A DUNGEONX SAVE CODE"
	if "%08x" % (hash(parts[2]) & 0xffffffff) != parts[1]:
		return "CODE IS DAMAGED OR INCOMPLETE"
	var json := Marshalls.base64_to_utf8(parts[2])
	var d = JSON.parse_string(json)
	if typeof(d) != TYPE_DICTIONARY or not d.has("level"):
		return "CODE CONTENT NOT RECOGNISED"
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(json)
	f = null
	load_save()
	return ""


func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	hero = d.get("hero", "male")
	floor_num = int(d.get("floor", 1))
	checkpoint = int(d.get("checkpoint", 1))
	deepest = int(d.get("deepest", floor_num))
	level = int(d.get("level", 1))
	xp = int(d.get("exp", 0))
	hp = clampi(int(d.get("hp", max_hp)), 1, max_hp)
	gold = int(d.get("gold", 0))
	kills = int(d.get("kills", 0))
	run_seed = int(d.get("seed", randi()))
	visited = {}
	for v in d.get("visited", []):
		visited[int(v)] = true
	cleared = {}
	for v in d.get("cleared", []):
		cleared[int(v)] = true
	arrive_from = d.get("arrive", "above")
	skills_known = []
	for s in d.get("skills", []):
		if SkillDB.SKILLS.has(s):
			skills_known.append(s)
	skill_slots = ["", "", ""]
	var ss: Array = d.get("skill_slots", [])
	for i in mini(ss.size(), 3):
		if skills_known.has(ss[i]):
			skill_slots[i] = ss[i]
	var wd: Dictionary = d.get("weapon", {})
	weapon = {"tier": clampi(int(wd.get("tier", 0)), 0, CraftDB.WEAPONS.size() - 1), "plus": clampi(int(wd.get("plus", 0)), 0, CraftDB.MAX_PLUS), "element": str(wd.get("element", ""))}
	if weapon.element != "" and not SkillDB.ELEMENT_NAMES.has(weapon.element):
		weapon.element = ""
	meal = {}
	var md: Dictionary = d.get("meal", {})
	if md.has("item") and ItemDB.ITEMS.has(md.item):
		meal = {"item": str(md.item), "time": float(md.get("time", 0)), "fx": ItemDB.get_item(md.item).meal.duplicate()}
	crafted = {}
	var cd: Dictionary = d.get("crafted", {})
	for k in cd:
		crafted[str(k)] = int(cd[k])
	grave = d.get("grave", {})
	last_seen = int(d.get("last_seen", 0))
	_work_out_away()
	tips_seen = {}
	for t in d.get("tips", []):
		tips_seen[str(t)] = true
	best_chain = int(d.get("best_chain", 0))
	character = str(d.get("character", "kael"))
	costumes_owned = ["adventurer"] if not d.has("character") else []
	for c in d.get("costumes", []):
		if COSTUMES.has(c) and not costumes_owned.has(c):
			costumes_owned.append(c)
	story = int(d.get("story", 0))
	quests = []
	for q in d.get("quests", []):
		if q is Dictionary and q.has("type"):
			quests.append(q)
	requests_done = {}
	for k in d.get("requests_done", []):
		requests_done[str(k)] = true
	guild_points = int(d.get("guild_points", 0))
	guild_rank = int(d.get("guild_rank", 0))
	day = int(d.get("day", 1))
	guild_board = d.get("board", [])
	board_day = int(d.get("board_day", 0))
	barter = d.get("barter", [])
	barter_day = int(d.get("barter_day", 0))
	bosses = {}
	for v in d.get("bosses", []):
		bosses[int(v)] = true
	if d.has("recipes"):
		recipes = []
		for r in d.recipes:
			if not CraftDB.recipe_for(str(r)).is_empty() and not recipes.has(r):
				recipes.append(str(r))
		for r in QuestDB.BASE_RECIPES:
			if not recipes.has(r):
				recipes.append(r)
	else:
		recipes = []
		for r in CraftDB.RECIPES:     # saves from before quests knew every recipe
			recipes.append(r.out)
	costume = str(d.get("costume", "adventurer"))
	if costume != "" and not costumes_owned.has(costume) and COSTUMES.has(costume) and d.has("character"):
		costumes_owned.append(costume)
	if costume != "" and not costumes_owned.has(costume):
		costume = "adventurer"
	bonus = {"str": 0, "agi": 0, "vit": 0, "int": 0, "dex": 0, "luk": 0, "hp": 0}
	buffs = {}
	var bf: Dictionary = d.get("buffs", {})
	for k in bf:
		if bonus.has(k) and bf[k] is Dictionary:
			buffs[k] = {"stacks": int(bf[k].get("stacks", 1)), "amount": int(bf[k].get("amount", 0)), "time": float(bf[k].get("time", 0)), "item": str(bf[k].get("item", ""))}
	var bn: Dictionary = d.get("bonus", {})
	var old_keys := {"atk": "str", "def": "dex", "spd": "agi"}   # saves from before the five stats
	for k in bn:
		var nk: String = old_keys.get(k, k)
		if bonus.has(nk):
			bonus[nk] = int(bonus[nk]) + int(bn[k])
	if d.has("stats"):
		var st: Dictionary = d.stats
		for k in STATS:
			stats[k] = int(st.get(k, 3))
		if not st.has("vit"):
			points += STAT_POINTS / 2 * level   # saves made before VIT get points to put in it
		points = int(d.get("points", 0))
	else:
		stats = {"str": 3, "agi": 3, "vit": 3, "int": 3, "dex": 3, "luk": 3}
		points = STAT_POINTS * level     # every level's points, to spend now
	shortcuts = ["", "", "", "", ""]
	var sc: Array = d.get("shortcuts", [])
	for i in mini(sc.size(), 5):
		if ItemDB.ITEMS.has(sc[i]):
			shortcuts[i] = sc[i]
	bag = {}
	var b: Dictionary = d.get("bag", {})
	for k in b:
		var id: String = ItemDB.RENAMED.get(k, k)
		if ItemDB.ITEMS.has(id):
			bag[id] = bag.get(id, 0) + int(b[k])
	return true


# ---------------------------------------------------------------- dev helpers

## godot -- --floor=3 --seed=42 --shot=res://shot.png
func _dev_args() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.is_empty():
		return
	if args.has("seed"):
		run_seed = int(args["seed"])
	if args.has("hero"):
		hero = args["hero"]
	if args.has("level"):
		level = int(args["level"])
		hp = max_hp
	if args.has("floor"):
		floor_num = int(args["floor"])
		if args.has("special"):
			special = args["special"]
			special_from = floor_num
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
	if args.has("scene"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/%s.tscn" % args["scene"])
	if args.has("continue"):
		get_tree().create_timer(0.3).timeout.connect(continue_game)
	if args.has("selftest"):
		var t: Node = load("res://tools/selftest.gd").new()
		add_child(t)
		t.run(get_tree())
		return
	if args.has("shot"):
		var wait := float(args.get("wait", "1.5"))
		await get_tree().create_timer(wait).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		get_tree().quit()


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP])
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_bind("attack", [KEY_J, KEY_SPACE], [JOY_BUTTON_X])
	_bind("interact", [KEY_E, KEY_K], [JOY_BUTTON_A])
	_bind("run", [KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("dodge", [KEY_C, KEY_CTRL], [JOY_BUTTON_B])
	_bind("confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])
	_bind("bag", [KEY_I, KEY_TAB], [JOY_BUTTON_Y])
	_bind("cancel", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_BACK])
	_bind("skill1", [KEY_U, KEY_7], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("skill2", [KEY_O, KEY_8], [JOY_BUTTON_LEFT_STICK])
	_bind("skill3", [KEY_L, KEY_9], [JOY_BUTTON_RIGHT_STICK])
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _bind(action: String, keys: Array, buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- town and quests

func new_day() -> void:
	day += 1


func ensure_board() -> void:
	if board_day != day:
		guild_board = QuestDB.make_board(day)
		board_day = day
	if barter_day != day:
		barter = QuestDB.make_barter(day)
		barter_day = day


func guild_count() -> int:
	var n := 0
	for q in quests:
		if q.src == "guild":
			n += 1
	return n


## Takes a quest. Returns "" or why not.
func accept_quest(q: Dictionary) -> String:
	if quests.size() >= QuestDB.MAX_ACTIVE:
		return "YOU CARRY %d QUESTS ALREADY" % QuestDB.MAX_ACTIVE
	if q.src == "guild" and guild_count() >= QuestDB.MAX_GUILD:
		return "THE GUILD GIVES %d JOBS AT A TIME" % QuestDB.MAX_GUILD
	for o in quests:
		if o.key == q.key:
			return "ALREADY TAKEN"
	var nq: Dictionary = q.duplicate(true)
	nq.got = 0
	quests.append(nq)
	if q.src == "guild":
		for i in guild_board.size():
			if guild_board[i].key == q.key:
				guild_board.remove_at(i)
				break
	Audio.play("ui_click", 0.0)
	save()
	return ""


func abandon_quest(key: String) -> void:
	for i in quests.size():
		if quests[i].key == key:
			quests.remove_at(i)
			save()
			return


## Hands a finished quest in. Returns the message.
func turn_in(key: String) -> String:
	for i in quests.size():
		var q: Dictionary = quests[i]
		if q.key != key:
			continue
		if not QuestDB.is_done(q):
			return "NOT DONE YET"
		if q.type == "bring":
			remove_item(q.target, int(q.n))
		quests.remove_at(i)
		match str(q.src):
			"story":
				story += 1
			"req":
				requests_done[q.key] = true
		var msg := grant(q.reward)
		Audio.play("level_up", 0.0)
		save()
		return "%s DONE. %s" % [q.title, msg]
	return "NO SUCH QUEST"


## Pays a reward. Guild points can raise your rank, which pays its own reward.
func grant(r: Dictionary) -> String:
	gold += int(r.get("gold", 0))
	var items: Dictionary = r.get("items", {})
	for k in items:
		bag[k] = int(bag.get(k, 0)) + int(items[k])
	for k in r.get("recipes", []):
		if not recipes.has(k):
			recipes.append(k)
	var c := str(r.get("costume", ""))
	if c != "" and not costumes_owned.has(c):
		costumes_owned.append(c)
	var msg := QuestDB.reward_text(r)
	guild_points += int(r.get("points", 0))
	var ri := QuestDB.rank_index(guild_points)
	while guild_rank < ri:
		guild_rank += 1
		var rr: Dictionary = QuestDB.RANKS[guild_rank]
		grant(rr.reward)
		msg += ". GUILD RANK %s!" % rr.name
	return msg


func on_kill(m: Node) -> void:
	if m.grade == "boss" and special == "":
		bosses[floor_num] = true
	var th := MobDB.theme(floor_num)
	for q in quests:
		match str(q.type):
			"kill":
				if floor_num >= int(q.get("min_floor", 1)):
					q.got = int(q.got) + 1
			"cull":
				if q.target.theme == th.id and q.target.mob == m.type_id:
					q.got = int(q.got) + 1


func buy(id: String, n := 1) -> String:
	var price := QuestDB.shop_price(id) * n
	if gold < price:
		return "NOT ENOUGH GOLD"
	gold -= price
	bag[id] = int(bag.get(id, 0)) + n
	Audio.play("coin", 0.0)
	return "BOUGHT %d %s" % [n, ItemDB.get_item(id).name]


func sell(id: String, n := 1) -> int:
	n = mini(n, int(bag.get(id, 0)))
	if n <= 0:
		return 0
	remove_item(id, n)
	var g := ItemDB.sell_price(id) * n
	gold += g
	return g


func do_barter(i: int) -> String:
	if i < 0 or i >= barter.size() or barter[i].done:
		return "THAT DEAL IS GONE"
	var b: Dictionary = barter[i]
	for k in b.give:
		if int(bag.get(k, 0)) < int(b.give[k]):
			return "YOU DO NOT HAVE ENOUGH"
	for k in b.give:
		remove_item(k, int(b.give[k]))
	for k in b.get:
		bag[k] = int(bag.get(k, 0)) + int(b.get[k])
	b.done = true
	Audio.play("coin", 0.0)
	save()
	return "TRADED"


# ---------------------------------------------------------------- chain

## Kill chain: every kill within CHAIN_TIME of the last adds 5% EXP and gold,
## up to x2 at 20. Getting hit halves it.
func chain_mult() -> float:
	return 1.0 + 0.05 * mini(chain, 20)


func chain_kill() -> void:
	chain += 1
	chain_t = CHAIN_TIME
	best_chain = maxi(best_chain, chain)


func chain_hit() -> void:
	chain = chain / 2


# ---------------------------------------------------------------- offline

const AWAY_MIN := 1800        # at least half an hour away
const AWAY_CAP := 12.0        # hours


func _work_out_away() -> void:
	away = {}
	if last_seen <= 0:
		return
	var secs := int(Time.get_unix_time_from_system()) - last_seen
	if secs < AWAY_MIN:
		return
	var h := minf(secs / 3600.0, AWAY_CAP)
	var d := maxi(1, deepest)
	var rng := RandomNumberGenerator.new()
	rng.seed = last_seen
	var items := {}
	var rolls := int(ceil(h * 1.5))
	var top_theme := mini(int((d - 1) / 3), MobDB.THEMES.size() - 1)
	for i in rolls:
		var th: Dictionary = MobDB.THEMES[rng.randi_range(0, top_theme)]
		var pool: Array = th.nodes + th.foods
		for v in th.loot.values():
			pool.append(v[0])
		var id: String = pool[rng.randi() % pool.size()]
		items[id] = int(items.get(id, 0)) + rng.randi_range(1, 2)
	away = {"hours": h, "gold": int(h * (10 + 4 * d)), "items": items}


## Pays out the offline rewards once. Returns {} when there is nothing.
func claim_away() -> Dictionary:
	if away.is_empty():
		return {}
	var a := away
	away = {}
	gold += int(a.gold)
	for k in a.items:
		bag[k] = int(bag.get(k, 0)) + int(a.items[k])
	save()
	return a
