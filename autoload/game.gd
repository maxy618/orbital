extends Node
## Game — global, persistent game state and the procedural universe model.
## Holds player progression, the ship roster, resources, and the catalog of
## discovered worlds. Designed to be extended without rewriting callers.

signal state_changed
signal resources_changed
signal discovery_made(kind: String, data: Dictionary)

# ---- Player progression -------------------------------------------------
var player_name: String = "Explorer"
var credits: int = 0
var level: int = 1
var xp: int = 0

# ---- Resources (generic, extensible) -----------------------------------
var resources: Dictionary = {
	"ferrite": 0,
	"carbon": 0,
	"crystal": 0,
	"plasma": 0,
}

# ---- Ships --------------------------------------------------------------
# Each ship is a data class; active_ship_id points into owned_ships.
var owned_ships: Array[String] = ["kestrel"]
var active_ship_id: String = "kestrel"

# ---- Universe catalog ---------------------------------------------------
# Persisted discoveries: planets, creatures, flora, relics.
var discovered_planets: Dictionary = {}   # id -> planet data
var scanned_species: Dictionary = {}       # id -> species data
var relics_found: Array[String] = []

# ---- Story flags --------------------------------------------------------
var story_flags: Dictionary = {}

# ---- Current planet context (set when landing) --------------------------
var current_planet_id: String = ""
var current_planet_seed: int = 0
var current_planet_name: String = "Uncharted"

# ---- Upgrades (crafted) -------------------------------------------------
var upgrades: Dictionary = {}

# ---- Ship classes -------------------------------------------------------
# speed/handling/thrust are multipliers applied to the base ship controller.
const SHIP_CLASSES := {
	"kestrel": {"name": "Kestrel", "speed": 1.0, "thrust": 1.0, "handling": 1.0, "desc": "Balanced scout"},
	"dart": {"name": "Dart", "speed": 1.35, "thrust": 1.2, "handling": 1.25, "desc": "Fast, fragile interceptor"},
	"hauler": {"name": "Hauler", "speed": 0.8, "thrust": 0.9, "handling": 0.8, "desc": "Slow, sturdy, +cargo"},
}

func active_ship_stats() -> Dictionary:
	return SHIP_CLASSES.get(active_ship_id, SHIP_CLASSES["kestrel"])

func select_ship(id: String) -> bool:
	if not SHIP_CLASSES.has(id):
		return false
	active_ship_id = id
	state_changed.emit()
	return true

# ---- Story / discoveries log -------------------------------------------
var story_log: Array = []   # [{title, text}]

func add_story(title: String, text: String) -> void:
	for e in story_log:
		if e.title == title:
			return
	story_log.append({"title": title, "text": text})
	story_flags[title] = true
	discovery_made.emit("story", {"title": title})
	add_xp(40)
	state_changed.emit()

# ---- Crafting recipes ---------------------------------------------------
# cost: {resource: amount}; grants an upgrade flag + stat effect.
const RECIPES := {
	"engine_1": {"name": "Ion Thrusters", "cost": {"ferrite": 8, "crystal": 3}, "desc": "+15% ship speed"},
	"shield_1": {"name": "Deflector Shield", "cost": {"ferrite": 6, "plasma": 2}, "desc": "Survive one crash"},
	"scanner_1": {"name": "Deep Scanner", "cost": {"carbon": 6, "crystal": 4}, "desc": "+40% scan radius"},
	"tank_1": {"name": "Cargo Expansion", "cost": {"ferrite": 10, "carbon": 4}, "desc": "+25% resource yield"},
}

func can_craft(id: String) -> bool:
	if not RECIPES.has(id) or upgrades.has(id):
		return false
	var cost: Dictionary = RECIPES[id].cost
	for k in cost.keys():
		if int(resources.get(k, 0)) < int(cost[k]):
			return false
	return true

func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var cost: Dictionary = RECIPES[id].cost
	for k in cost.keys():
		resources[k] = int(resources[k]) - int(cost[k])
	upgrades[id] = true
	resources_changed.emit()
	add_xp(30)
	state_changed.emit()
	return true

func new_game() -> void:
	resources = {"ferrite": 0, "carbon": 0, "crystal": 0, "plasma": 0}
	discovered_planets = {}
	scanned_species = {}
	relics_found = []
	story_flags = {}
	state_changed.emit()

func add_resource(kind: String, amount: int) -> void:
	resources[kind] = int(resources.get(kind, 0)) + amount
	resources_changed.emit()

func spend_resource(kind: String, amount: int) -> bool:
	if int(resources.get(kind, 0)) < amount:
		return false
	resources[kind] = int(resources[kind]) - amount
	resources_changed.emit()
	return true

func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_for_next_level():
		xp -= xp_for_next_level()
		level += 1
		state_changed.emit()

func xp_for_next_level() -> int:
	return 100 + (level - 1) * 60

func discover_planet(id: String, data: Dictionary) -> void:
	if discovered_planets.has(id):
		return
	discovered_planets[id] = data
	discovery_made.emit("planet", data)
	add_xp(50)
	state_changed.emit()

func scan_species(id: String, data: Dictionary) -> void:
	if scanned_species.has(id):
		return
	scanned_species[id] = data
	discovery_made.emit("species", data)
	add_xp(15)
	state_changed.emit()

func to_dict() -> Dictionary:
	return {
		"player_name": player_name,
		"credits": credits,
		"level": level,
		"xp": xp,
		"resources": resources,
		"owned_ships": owned_ships,
		"active_ship_id": active_ship_id,
		"discovered_planets": discovered_planets,
		"scanned_species": scanned_species,
		"relics_found": relics_found,
		"story_flags": story_flags,
		"upgrades": upgrades,
		"story_log": story_log,
		"current_planet_seed": current_planet_seed,
		"current_planet_name": current_planet_name,
	}

func from_dict(d: Dictionary) -> void:
	player_name = d.get("player_name", player_name)
	credits = int(d.get("credits", 0))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	resources = d.get("resources", resources)
	owned_ships.clear()
	for s in d.get("owned_ships", ["kestrel"]):
		owned_ships.append(str(s))
	active_ship_id = d.get("active_ship_id", active_ship_id)
	discovered_planets = d.get("discovered_planets", {})
	scanned_species = d.get("scanned_species", {})
	relics_found.clear()
	for s in d.get("relics_found", []):
		relics_found.append(str(s))
	story_flags = d.get("story_flags", {})
	upgrades = d.get("upgrades", {})
	story_log = d.get("story_log", [])
	current_planet_seed = int(d.get("current_planet_seed", 0))
	current_planet_name = d.get("current_planet_name", "Uncharted")
	state_changed.emit()