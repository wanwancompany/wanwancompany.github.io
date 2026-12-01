extends Node
## Global run state + save/load. On the web build, user:// is persisted to IndexedDB by Godot.

const SAVE_PATH := "user://rage_and_fury_save.json"
const SAVE_VERSION := 1

var party: Array = ["khem", "sethra", "baran", "anan"]  # hero ids, index 0..3
var active_hero := 0
var gold := 50
var cleared: Array = []          # stage ids cleared
var unlocked: Array = ["camp", "stage1"]
var map_position := "camp"
var relationships: Dictionary = {}   # npc_id -> {affection, status, has_consented, dates}
var companions: Array = []           # recruited helpers: {id, base, name, gender, source}
var raid_pending: Dictionary = {}    # village_id -> true
var current_stage := "stage1"
var current_village := "village_lotus"
var age_confirmed := false
var flags: Dictionary = {}
var scene_request: Dictionary = {}
var scene_return := "WorldMap"

const STATUS_STRANGER := "stranger"
const STATUS_FRIEND := "friend"
const STATUS_DATING := "dating"
const STATUS_MARRIED := "married"
const STATUS_EX := "broken_up"

func _ready() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT]); _bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("move_up", [KEY_W, KEY_UP]); _bind("move_down", [KEY_S, KEY_DOWN])
	_bind("punch", [KEY_J, KEY_Z]); _bind("kick", [KEY_K, KEY_X]); _bind("jump", [KEY_SPACE])
	_bind("special", [KEY_L, KEY_C]); _bind("ultimate", [KEY_U, KEY_V]); _bind("switch_hero", [KEY_TAB])
	_bind("interact", [KEY_E, KEY_ENTER]); _bind("pause", [KEY_ESCAPE, KEY_P])

func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func new_game() -> void:
	party = ["khem", "sethra", "baran", "anan"]
	active_hero = 0
	gold = 50
	cleared = []
	unlocked = ["camp", "stage1"]
	map_position = "camp"
	relationships = {}
	companions = []
	raid_pending = {}
	flags = {}

# ---------------- relationships ----------------
func rel(npc_id: String) -> Dictionary:
	if not relationships.has(npc_id):
		relationships[npc_id] = {"affection": 0, "status": STATUS_STRANGER, "has_consented": false, "dates": 0}
	return relationships[npc_id]

func add_affection(npc_id: String, amount: int) -> void:
	var r := rel(npc_id)
	r.affection = clampi(int(r.affection) + amount, 0, 100)
	if r.status == STATUS_STRANGER and r.affection >= 15:
		r.status = STATUS_FRIEND

func affection_label(npc_id: String) -> String:
	var a := int(rel(npc_id).affection)
	if a >= 80: return "Devoted"
	if a >= 60: return "In Love"
	if a >= 40: return "Fond"
	if a >= 15: return "Friendly"
	return "Wary"

## Partners eligible for the private "Activities" framework: consenting adult relationships only.
func consenting_partners() -> Array:
	var out: Array = []
	for id in relationships.keys():
		var r: Dictionary = relationships[id]
		if (r.status == STATUS_DATING or r.status == STATUS_MARRIED) and r.has_consented and GameData.npcs.has(id):
			out.append(id)
	return out

# ---------------- companions ----------------
func recruit(base_id: String, display_name: String, gender: String, source: String) -> void:
	companions.append({"id": "%s_%d" % [base_id, Time.get_ticks_msec()], "base": base_id, "name": display_name, "gender": gender, "source": source})

# ---------------- progress ----------------
func clear_stage(stage_id: String) -> void:
	if not cleared.has(stage_id):
		cleared.append(stage_id)
	var s: Dictionary = GameData.stages.get(stage_id, {})
	gold += int(s.get("reward_gold", 0))
	for u in s.get("unlocks", []):
		if not unlocked.has(u):
			unlocked.append(u)
	if s.get("raid", false):
		raid_pending.erase(s.get("village", ""))
	# Village raid hook: after clearing a story stage, the last village you rested in may be raided.
	if not s.get("raid", false) and cleared.size() >= 1 and unlocked.has("village_lotus") and stage_id != "stage1":
		raid_pending["village_lotus"] = true
	if stage_id == "stage1":
		flags["raid_armed"] = true

func trigger_raid_check(village_id: String) -> bool:
	# Called when entering a village. Returns true if a raid should start.
	if raid_pending.get(village_id, false):
		return true
	if flags.get("raid_armed", false) and cleared.size() >= 1 and randf() < 0.25:
		raid_pending[village_id] = true
		return true
	return false

# ---------------- save / load ----------------
func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "party": party, "active_hero": active_hero, "gold": gold, "cleared": cleared,
		"unlocked": unlocked, "map_position": map_position, "relationships": relationships,
		"companions": companions, "raid_pending": raid_pending, "flags": flags, "saved_at": Time.get_datetime_string_from_system()}

func save_game() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_info() -> String:
	if not has_save():
		return "No save"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if d == null:
		return "Corrupt save"
	return "Saved %s - %d stages cleared" % [d.get("saved_at", "?"), d.get("cleared", []).size()]

func load_game() -> bool:
	if not has_save():
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if d == null or typeof(d) != TYPE_DICTIONARY:
		return false
	party = d.get("party", party)
	active_hero = int(d.get("active_hero", 0))
	gold = int(d.get("gold", 50))
	cleared = d.get("cleared", [])
	unlocked = d.get("unlocked", ["camp", "stage1"])
	map_position = d.get("map_position", "camp")
	relationships = d.get("relationships", {})
	companions = d.get("companions", [])
	raid_pending = d.get("raid_pending", {})
	flags = d.get("flags", {})
	return true

# ---------------- scene flow ----------------
func goto(scene_name: String) -> void:
	get_tree().paused = false
	get_tree().call_deferred("change_scene_to_file", "res://scenes/%s.tscn" % scene_name)

func start_stage(stage_id: String) -> void:
	current_stage = stage_id
	goto("Stage")

func enter_village(village_id: String) -> void:
	current_village = village_id
	goto("Village")
