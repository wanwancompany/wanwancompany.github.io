extends Node
## Loads all JSON game data from res://data/. Edit the JSON files to tune the game.

var heroes: Array = []
var enemies: Dictionary = {}
var bosses: Dictionary = {}
var stages: Dictionary = {}
var world: Dictionary = {}
var npcs: Dictionary = {}
var story: Array = []
var activities: Dictionary = {}
var loaded := false

func _ready() -> void:
	load_all()

func load_all() -> void:
	if loaded:
		return
	heroes = _read("res://data/heroes.json")
	for e in _read("res://data/enemies.json"):
		enemies[e.id] = e
	for b in _read("res://data/bosses.json"):
		bosses[b.id] = b
	for s in _read("res://data/stages.json"):
		stages[s.id] = s
	world = _read("res://data/world.json")
	for n in _read("res://data/npcs.json"):
		npcs[n.id] = n
	story = _read("res://data/story.json")
	activities = _read("res://data/activities.json")
	loaded = true

func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Missing data file " + path)
		return []
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data if data != null else []

func hero(id: String) -> Dictionary:
	for h in heroes:
		if h.id == id:
			return h
	return heroes[0]

func world_node(id: String) -> Dictionary:
	for n in world.get("nodes", []):
		if n.id == id:
			return n
	return {}

static func col(hex: String) -> Color:
	return Color.from_string(hex, Color.MAGENTA)
