class_name SkillDB
extends RefCounted
## The ten element skills. Reading an element book teaches that element's
## skills in order (first copy -> first skill, second copy -> second skill).
## Damage = MATK x power x element rule x (1 + DEX bonus), crits allowed.

const ELEMENTS := ["fire", "water", "earth", "wind", "light", "dark"]
const ELEMENT_NAMES := {"fire": "FIRE", "water": "WATER", "earth": "EARTH", "wind": "WIND", "light": "LIGHT", "dark": "DARK"}
const ELEMENT_COLORS := {
	"fire": Color("ff7a36"), "water": Color("5aa8ff"), "earth": Color("c89a5a"),
	"wind": Color("8ee8a8"), "light": Color("ffe58a"), "dark": Color("b06cff"),
}
## Fire beats wind, wind beats earth, earth beats water, water beats fire.
const BEATS := {"fire": "wind", "wind": "earth", "earth": "water", "water": "fire"}

const SKILLS := {
	"fireball": {"name": "FIREBALL", "element": "fire", "order": 1, "cd": 3.5, "power": 1.6,
		"desc": "A ball of fire that bursts on the first monster it meets."},
	"flame_pillar": {"name": "FLAME PILLAR", "element": "fire", "order": 2, "cd": 9.0, "power": 2.6,
		"desc": "Fire erupts from the ground ahead and burns everything in the ring."},
	"frost_nova": {"name": "FROST NOVA", "element": "water", "order": 1, "cd": 8.0, "power": 1.2,
		"desc": "A ring of ice bursts around you and slows every monster it hits."},
	"healing_rain": {"name": "HEALING RAIN", "element": "water", "order": 2, "cd": 20.0, "power": 0.0,
		"desc": "Soft rain heals you over five seconds. More INT, more healing."},
	"stone_spikes": {"name": "STONE SPIKES", "element": "earth", "order": 1, "cd": 6.0, "power": 1.4,
		"desc": "A line of stone spikes bursts from the ground in front of you."},
	"earth_shield": {"name": "EARTH SHIELD", "element": "earth", "order": 2, "cd": 18.0, "power": 0.0,
		"desc": "Orbiting stones halve the damage you take for six seconds."},
	"gale_blade": {"name": "GALE BLADE", "element": "wind", "order": 1, "cd": 4.0, "power": 1.3,
		"desc": "A blade of wind that flies far and cuts through every monster."},
	"wind_dash": {"name": "WIND DASH", "element": "wind", "order": 2, "cd": 5.0, "power": 0.8,
		"desc": "Dash forward untouchable, cutting what you pass."},
	"holy_light": {"name": "HOLY LIGHT", "element": "light", "order": 1, "cd": 14.0, "power": 1.8,
		"desc": "A pillar of light strikes all around you and heals 15% HP."},
	"soul_drain": {"name": "SOUL DRAIN", "element": "dark", "order": 1, "cd": 7.0, "power": 2.0,
		"desc": "Tear the soul of the nearest monster and drink half of the damage as HP."},
}


static func of_element(el: String) -> Array:
	var out := []
	for id in SKILLS:
		if SKILLS[id].element == el:
			out.append(id)
	out.sort_custom(func(a, b): return SKILLS[a].order < SKILLS[b].order)
	return out


## Damage multiplier of an attacking element against a monster's element.
static func element_mult(attack: String, target: String) -> float:
	if (attack == "light" and target == "dark") or (attack == "dark" and target == "light"):
		return 1.5
	if BEATS.get(attack, "") == target:
		return 1.5
	if BEATS.get(target, "") == attack or attack == target:
		return 0.75
	return 1.0


## Themes whose boss drops this element's book (for the guide).
static func book_sources(el: String) -> Array:
	var out := []
	for i in MobDB.THEMES.size():
		if MobDB.THEMES[i].book == "book_" + el:
			out.append("FLOOR %d" % (i * 3 + 3))
	if el == "light":
		out.append("VOID BOSSES ON EVEN TIERS")
	return out
