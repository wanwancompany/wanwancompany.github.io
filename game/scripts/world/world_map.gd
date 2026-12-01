extends Node2D
## World map: walk the token with WASD/arrows or click a location. E / Enter / click again to enter.

var token := Vector2.ZERO
var target := Vector2.ZERO
var moving := false
var near_id := ""
var info: Label
var pause: PauseMenu
var hero_def: Dictionary
var msg := ""
var msg_t := 0.0

func _ready() -> void:
	var start: Dictionary = GameData.world_node(GameState.map_position)
	token = _v(start.get("pos", [160, 520]))
	target = token
	hero_def = GameData.hero(GameState.party[GameState.active_hero])
	var ui := UI.layer(self)
	var t := UI.label("WORLD MAP - The River Kingdoms", 28, UI.GOLD)
	t.position = Vector2(20, 14)
	ui.add_child(t)
	info = UI.label("", 18)
	info.position = Vector2(20, 660)
	ui.add_child(info)
	var g := UI.label("", 16, Color("e0d0b0"))
	g.name = "gold"
	g.position = Vector2(1000, 20)
	ui.add_child(g)
	pause = PauseMenu.new()
	pause.host = self
	add_child(pause)

func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))

func _nodes() -> Array:
	return GameData.world.get("nodes", [])

func _unlocked(n: Dictionary) -> bool:
	return GameState.unlocked.has(n.id)

func _process(delta: float) -> void:
	var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if dir.length() > 0.1:
		moving = false
		token += dir.normalized() * 220.0 * delta
		token = token.clamp(Vector2(40, 90), Vector2(1240, 640))
	elif moving:
		token = token.move_toward(target, 300.0 * delta)
		if token.distance_to(target) < 1.0:
			moving = false
	near_id = ""
	for n in _nodes():
		if token.distance_to(_v(n.pos)) < 36.0:
			near_id = n.id
	if near_id != "":
		var n: Dictionary = GameData.world_node(near_id)
		var extra := ""
		if not _unlocked(n):
			extra = "  (locked)"
		elif n.type == "stage" and not GameData.stages.get(n.id, {}).get("implemented", false):
			extra = "  (coming soon - stub)"
		elif GameState.cleared.has(n.id):
			extra = "  (cleared - replay)"
		info.text = "%s%s   [E] Enter" % [n.name, extra]
	else:
		info.text = "Walk with WASD/Arrows or click a location.  Esc: menu / save."
	var gl := get_node_or_null("CanvasLayer/Control/gold")
	msg_t = max(0.0, msg_t - delta)
	for c in get_children():
		if c is CanvasLayer and c.get_child_count() > 0:
			var lbl := c.get_child(0).get_node_or_null("gold")
			if lbl:
				lbl.text = "Gold %d   Companions %d" % [GameState.gold, GameState.companions.size()]
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for n in _nodes():
			if e.position.distance_to(_v(n.pos)) < 36.0:
				if near_id == n.id:
					_enter(n)
				else:
					target = _v(n.pos)
					moving = true
				return
	elif e.is_action_pressed("interact") and near_id != "":
		_enter(GameData.world_node(near_id))

func _enter(n: Dictionary) -> void:
	if not _unlocked(n):
		_say("The road there is still held by rebels.")
		return
	GameState.map_position = n.id
	match n.type:
		"stage":
			if not GameData.stages.get(n.id, {}).get("implemented", false):
				_say("Stage under construction - data stub only (see data/stages.json).")
				return
			GameState.start_stage(n.id)
		"village":
			GameState.enter_village(n.id)
		"camp":
			GameState.goto("HeroSelect")

func _say(t: String) -> void:
	msg = t
	msg_t = 2.5

func _draw() -> void:
	# parchment map with dark-fantasy tint
	draw_rect(Rect2(0, 0, 1280, 720), Color("3a2a20"))
	draw_rect(Rect2(20, 60, 1240, 600), Color("c8b088"))
	for k in 20:
		draw_circle(Vector2(fmod(k * 263.0, 1240) + 20, fmod(k * 151.0, 600) + 60), 60 + k % 5 * 10, Color(0.55, 0.42, 0.28, 0.12))
	# river
	var river := PackedVector2Array()
	for k in 14:
		river.append(Vector2(k * 100.0, 640 - k * 30 + sin(k) * 30))
	draw_polyline(river, Color("5a7a8a"), 14)
	# mountains
	for k in 8:
		var mx := 700 + k * 70.0
		draw_colored_polygon(PackedVector2Array([Vector2(mx, 260), Vector2(mx + 40, 180 - k % 3 * 20), Vector2(mx + 80, 260)]), Color("7a6248"))
	for e in GameData.world.get("edges", []):
		var a: Dictionary = GameData.world_node(e[0])
		var b: Dictionary = GameData.world_node(e[1])
		var open := _unlocked(a) and _unlocked(b)
		draw_line(_v(a.pos), _v(b.pos), UI.INK if open else Color(0.3, 0.2, 0.15, 0.4), 4 if open else 2)
	var f := ThemeDB.fallback_font
	for n in _nodes():
		var p := _v(n.pos)
		var col := Color("8a1a1a")
		match n.type:
			"village": col = Color("3a6a3a")
			"camp": col = Color("6a5a2a")
		if not _unlocked(n):
			col = Color("5a5050")
		draw_circle(p, 22, UI.INK)
		draw_circle(p, 18, col)
		if GameState.cleared.has(n.id):
			draw_string(f, p + Vector2(-6, 6), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
		draw_string(f, p + Vector2(-90, 44), n.name, HORIZONTAL_ALIGNMENT_CENTER, 180, 16, UI.INK)
		if GameState.raid_pending.get(n.id, false):
			draw_string(f, p + Vector2(-60, -30), "UNDER RAID!", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("c01010"))
	# hero token
	draw_set_transform(token + Vector2(0, 20), 0, Vector2.ONE)
	CharPainter.paint(self, hero_def, "walk" if moving else "idle", int(Time.get_ticks_msec() / 80) % 8, 1, 0.45)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if msg_t > 0.0:
		draw_string(f, Vector2(0, 110), msg, HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, Color("8a1a1a"))
