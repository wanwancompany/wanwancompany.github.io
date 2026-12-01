extends Node2D
## Layered-sprite scene player for private time with a CONSENTING partner (dating/married + agreed).
## Every layer is an empty slot the owner fills with their own art:
##   res://assets/scenes/<location_id>/<pose_id>/<layer>.png   (1280x720, transparent PNG)
## Layer order comes from data/activities.json. Lookup per layer: <loc>/<pose>/<hero>+<partner>/,
##   <loc>/<pose>/, _shared/<pose>/, then the location bg (data: locations[].bg). Missing layers fall back to clothed placeholders.

var req: Dictionary
var loc: Dictionary
var partner: Dictionary
var hero_def: Dictionary
var pose_i := 0
var layers: Dictionary = {}
var info: Label
var t := 0.0

func _ready() -> void:
	req = GameState.scene_request
	var pid: String = req.get("partner", "")
	# Hard gate: only consenting relationship partners, never captives / companions.
	if not GameState.consenting_partners().has(pid):
		GameState.goto(GameState.scene_return)
		return
	partner = GameData.npcs[pid]
	hero_def = GameData.hero(GameState.party[GameState.active_hero])
	for l in GameData.activities.locations:
		if l.id == req.get("location", ""):
			loc = l
	var ui := UI.layer(self, 5)
	info = UI.label("", 16)
	info.position = Vector2(20, 14)
	ui.add_child(info)
	var h := HBoxContainer.new()
	h.position = Vector2(20, 660)
	h.add_theme_constant_override("separation", 10)
	ui.add_child(h)
	h.add_child(UI.button("< Prev", func(): _set_pose(pose_i - 1), 18))
	h.add_child(UI.button("Next >", func(): _set_pose(pose_i + 1), 18))
	h.add_child(UI.button("Leave", func(): GameState.goto(GameState.scene_return), 18))
	_set_pose(0)

func _poses() -> Array:
	return GameData.activities.get("poses", [])

func _set_pose(i: int) -> void:
	pose_i = wrapi(i, 0, _poses().size())
	layers.clear()
	var pose: Dictionary = _poses()[pose_i]
	var missing: Array = []
	for layer_name in GameData.activities.layer_order:
		var base := "res://assets/scenes/%s/%s/" % [loc.get("id", ""), pose.id]
		# Optional per-couple art: <pose>/<hero_id>+<partner_id>/<layer>.png overrides the generic layer.
		var p := base + "%s+%s/%s.png" % [hero_def.get("id", ""), partner.get("id", ""), layer_name]
		if not ResourceLoader.exists(p):
			p = base + layer_name + ".png"
		# Shared layers (same couple art in every location) and the location background.
		if not ResourceLoader.exists(p):
			p = "res://assets/scenes/_shared/%s/%s.png" % [pose.id, layer_name]
		if layer_name == "bg" and not ResourceLoader.exists(p):
			p = loc.get("bg", "")
		if ResourceLoader.exists(p):
			layers[layer_name] = load(p)
		else:
			missing.append(layer_name)
	info.text = "%s  -  %s with %s\nEmpty layer slots (owner art): res://assets/scenes/%s/%s/{%s}.png" % [loc.get("name", ""), pose.name, partner.name, loc.get("id", ""), pose.id, ",".join(missing)]
	queue_redraw()

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("move_right"):
		_set_pose(pose_i + 1)
	elif e.is_action_pressed("move_left"):
		_set_pose(pose_i - 1)
	elif e.is_action_pressed("pause"):
		GameState.goto(GameState.scene_return)

func _draw() -> void:
	var order: Array = GameData.activities.layer_order
	for layer_name in order:
		if layers.has(layer_name):
			draw_texture_rect(layers[layer_name], Rect2(0, 0, 1280, 720), false)
		elif layer_name == "bg":
			_placeholder_bg()
		elif layer_name == "hero_body" or layer_name == "partner_body":
			_placeholder_people(layer_name)

func _placeholder_bg() -> void:
	var id: String = loc.get("id", "")
	if id == "inn_room":
		draw_rect(Rect2(0, 0, 1280, 720), Color("3a2418"))
		draw_rect(Rect2(0, 520, 1280, 200), Color("5a3a22"))
		draw_rect(Rect2(480, 120, 320, 240), Color("1e1420"))
		draw_circle(Vector2(640, 200), 50, Color("f2d7a0"))
		for k in 3:
			draw_circle(Vector2(200 + k * 440, 200), 14, Color("e08a3a"))
			draw_circle(Vector2(200 + k * 440, 200), 40, Color(1, 0.6, 0.3, 0.15))
	else:
		for k in 36:
			draw_rect(Rect2(0, k * 20, 1280, 21), Color("14202a").lerp(Color("2a4a3a"), k / 35.0))
		draw_rect(Rect2(0, 540, 1280, 180), Color("1e2e22"))
		if id == "forest_spring":
			draw_set_transform(Vector2(640, 600), 0, Vector2(1, 0.25))
			draw_circle(Vector2.ZERO, 400, Color("4a7a8a"))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		for k in 40:
			draw_circle(Vector2(fmod(k * 131.0, 1280), 300 + fmod(k * 71.0, 200) + sin(t + k) * 8), 2.5, Color(1, 0.95, 0.6, 0.7))
	draw_rect(Rect2(0, 0, 1280, 720), Color(UI.INK, 0.0), false)

func _placeholder_people(layer_name: String) -> void:
	# Fully clothed, non-explicit placeholders positioned per scene. Replace with your own layered art.
	var setups := [[Vector2(520, 600), Vector2(760, 600), "idle", "idle"],
		[Vector2(600, 620), Vector2(680, 620), "idle", "idle"],
		[Vector2(560, 640), Vector2(660, 640), "sit", "sit"],
		[Vector2(540 + sin(t) * 20, 620), Vector2(740 - sin(t) * 20, 620), "walk", "walk"],
		[Vector2(580, 640), Vector2(700, 640), "sit", "idle"]]
	var s: Array = setups[pose_i % setups.size()]
	var hero_side := layer_name == "hero_body"
	var pos: Vector2 = s[0] if hero_side else s[1]
	draw_set_transform(pos, 0, Vector2.ONE)
	CharPainter.paint(self, hero_def if hero_side else partner, s[2] if hero_side else s[3], int(t * 8) % 8, 1 if hero_side else -1, 2.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
