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
	}

func from_dict(d: Dictionary) -> void:
	player_name = d.get("player_name", player_name)
	credits = int(d.get("credits", 0))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	resources = d.get("resources", resources)
	owned_ships = d.get("owned_ships", owned_ships)
	active_ship_id = d.get("active_ship_id", active_ship_id)
	discovered_planets = d.get("discovered_planets", {})
	scanned_species = d.get("scanned_species", {})
	relics_found = d.get("relics_found", [])
	story_flags = d.get("story_flags", {})
	state_changed.emit()