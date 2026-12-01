extends Node2D
## Village rest area: walk around, talk to 4 male + 4 female villagers, flirt / date / marry / break up,
## rest at the inn (saves). Entering may trigger a rebel raid (village-raid hook).

const LANE_TOP := 470.0
const LANE_BOTTOM := 680.0
const WIDTH := 2200.0

var village: Dictionary
var hero_def: Dictionary
var hero_pos := Vector2(200, 580)
var facing := 1
var walk_t := 0.0
var moving := false
var npc_list: Array = []      # [{def, pos}]
var near: Dictionary = {}
var cam: Camera2D
var ui: Control
var dlg: Panel
var dlg_text: Label
var dlg_name: Label
var dlg_opts: VBoxContainer
var dlg_portrait: Portrait
var talking: Dictionary = {}
var talked: Dictionary = {}
var pause: PauseMenu
var frozen := false
var toast := ""
var toast_t := 0.0

func _ready() -> void:
	village = GameData.world_node(GameState.current_village)
	hero_def = GameData.hero(GameState.party[GameState.active_hero])
	var i := 0
	for id in GameData.npcs.keys():
		var n: Dictionary = GameData.npcs[id]
		if n.village == village.id or village.id != "village_lotus":
			npc_list.append({"def": n, "pos": Vector2(380 + i * 190, 520 + (i % 3) * 55)})
			i += 1
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = int(WIDTH)
	cam.limit_top = 0
	cam.limit_bottom = 720
	add_child(cam)
	ui = UI.layer(self, 5)
	var t := UI.label(village.get("name", "Village"), 30, UI.GOLD)
	t.position = Vector2(20, 12)
	ui.add_child(t)
	var h := UI.label("Walk WASD/Arrows   [E] Talk / use   Click a villager to walk to them   Esc: menu (Relationships, Activities, Save)", 14, Color("e0d0b0"))
	h.position = Vector2(20, 694)
	ui.add_child(h)
	_build_dialog()
	pause = PauseMenu.new()
	pause.host = self
	add_child(pause)
	# village-raid hook
	var key: String = "visits_" + String(village.id)
	GameState.flags[key] = int(GameState.flags.get(key, 0)) + 1
	var raid := false
	if GameState.raid_pending.get(village.id, false):
		raid = true
	elif GameState.cleared.has("stage1") and GameData.stages.has("raid_" + village.id.trim_prefix("village_")):
		if int(GameState.flags[key]) == 3 or (int(GameState.flags[key]) > 3 and randf() < 0.15):
			raid = true
	if raid:
		GameState.raid_pending[village.id] = true
		_raid_alert()

func _raid_alert() -> void:
	frozen = true
	var p := UI.panel(Vector2(340, 220), Vector2(600, 260))
	ui.add_child(p)
	var l := UI.label("THE VILLAGE IS UNDER ATTACK!", 32, Color("e04040"))
	l.position = Vector2(370, 250)
	ui.add_child(l)
	var d := UI.label("Rebel raiders are torching %s.\nThe villagers you care about need you." % village.name, 18)
	d.position = Vector2(380, 310)
	ui.add_child(d)
	var b := UI.button("Defend the village!", func(): GameState.start_stage("raid_" + village.id.trim_prefix("village_")))
	b.position = Vector2(520, 400)
	ui.add_child(b)

func _build_dialog() -> void:
	dlg = UI.panel(Vector2(140, 380), Vector2(1000, 300))
	dlg.visible = false
	ui.add_child(dlg)
	dlg_portrait = Portrait.new({}, Vector2(150, 150))
	dlg_portrait.position = Vector2(20, 20)
	dlg.add_child(dlg_portrait)
	dlg_name = UI.label("", 24, UI.GOLD)
	dlg_name.position = Vector2(190, 16)
	dlg.add_child(dlg_name)
	dlg_text = UI.label("", 18)
	dlg_text.position = Vector2(190, 56)
	dlg_text.size = Vector2(500, 200)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	dlg.add_child(dlg_text)
	dlg_opts = UI.vbox(Vector2(720, 16), 6)
	dlg.add_child(dlg_opts)

# ---------------- movement ----------------
func _process(delta: float) -> void:
	toast_t = max(0.0, toast_t - delta)
	if not frozen and not dlg.visible:
		var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
		if dir.length() > 0.1:
			has_goal = false
			if dir.x != 0.0:
				facing = 1 if dir.x > 0 else -1
			hero_pos += Vector2(dir.x * 230, dir.y * 140) * delta
		elif has_goal:
			var to := goal - hero_pos
			if to.length() < 6.0:
				has_goal = false
				if not goal_npc.is_empty():
					_open_dialog(goal_npc)
			else:
				facing = 1 if to.x > 0 else -1
				hero_pos += to.normalized() * 230.0 * delta
		moving = dir.length() > 0.1 or has_goal
		hero_pos = hero_pos.clamp(Vector2(40, LANE_TOP), Vector2(WIDTH - 40, LANE_BOTTOM))
	else:
		moving = false
	walk_t += delta
	near = {}
	for n in npc_list:
		if hero_pos.distance_to(n.pos) < 90.0:
			near = n.def
	cam.position = Vector2(clampf(hero_pos.x, 640, WIDTH - 640), 360)
	queue_redraw()

var has_goal := false
var goal := Vector2.ZERO
var goal_npc: Dictionary = {}

func _unhandled_input(e: InputEvent) -> void:
	if frozen:
		return
	if dlg.visible:
		if e.is_action_pressed("pause"):
			_close_dialog()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact"):
		if not near.is_empty():
			_open_dialog(near)
		elif hero_pos.x < 140:
			GameState.goto("WorldMap")
		elif absf(hero_pos.x - 1900) < 120:
			_rest()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var wp := get_global_mouse_position()
		goal_npc = {}
		for n in npc_list:
			if wp.distance_to(n.pos + Vector2(0, -70)) < 60:
				goal_npc = n.def
				goal = n.pos + Vector2(-70, 0)
		if goal_npc.is_empty():
			goal = Vector2(wp.x, clampf(wp.y, LANE_TOP, LANE_BOTTOM))
		has_goal = true

func _rest() -> void:
	GameState.save_game()
	_toast("You rest at the Lotus Inn. The party recovers. Game saved.")

func _toast(t: String) -> void:
	toast = t
	toast_t = 3.0

# ---------------- dialogue / relationships ----------------
func _open_dialog(n: Dictionary) -> void:
	talking = n
	dlg.visible = true
	dlg_portrait.def = n
	dlg_portrait.queue_redraw()
	_say(n.lines[randi() % n.lines.size()])

func _close_dialog() -> void:
	dlg.visible = false
	talking = {}

func _say(text: String) -> void:
	var n := talking
	var r := GameState.rel(n.id)
	dlg_name.text = "%s - %s    [%s, %s, affection %d]" % [n.name, n.role, String(r.status).capitalize(), GameState.affection_label(n.id), r.affection]
	dlg_text.text = text
	for c in dlg_opts.get_children():
		c.queue_free()
	var add := func(label: String, cb: Callable):
		var b := UI.button(label, cb, 16)
		b.custom_minimum_size = Vector2(250, 32)
		dlg_opts.add_child(b)
	add.call("Talk", _talk)
	add.call("Give a gift (10 gold)", _gift)
	var fem: bool = n.get("romanceable", false)
	if fem:
		if r.status in [GameState.STATUS_STRANGER, GameState.STATUS_FRIEND, GameState.STATUS_EX]:
			add.call("Flirt", _flirt)
			add.call("Ask on a date", _ask_date)
		if r.status in [GameState.STATUS_DATING, GameState.STATUS_MARRIED]:
			add.call("Go on a date", _date)
			if not r.has_consented:
				add.call("Ask: a private evening?", _ask_private)
			if r.status == GameState.STATUS_DATING:
				add.call("Propose marriage (100 gold ring)", _propose)
			add.call("Break up" if r.status == GameState.STATUS_DATING else "Divorce", _breakup)
	else:
		add.call("Ask about the rebels", func(): _say("Word is the rebels answer to warlords in the north. Kravan is just the first."))
	add.call("Goodbye", _close_dialog)

func _talk() -> void:
	var n := talking
	if not talked.get(n.id, false):
		talked[n.id] = true
		GameState.add_affection(n.id, 4)
		_say(n.lines[randi() % n.lines.size()] + "  (+affection)")
	else:
		_say("We've already talked today. Come back after your next battle.")

func _gift() -> void:
	if GameState.gold < 10:
		_say("(You don't have enough gold.)")
		return
	GameState.gold -= 10
	GameState.add_affection(talking.id, 8)
	_say("For me? Thank you, warrior. (+affection)")

func _flirt() -> void:
	var r := GameState.rel(talking.id)
	if r.affection < 10:
		GameState.add_affection(talking.id, 1)
		_say("She raises an eyebrow. \"We've only just met.\"")
	else:
		GameState.add_affection(talking.id, 6)
		_say("She laughs and looks away, smiling. \"You're bold.\" (+affection)")

func _ask_date() -> void:
	var r := GameState.rel(talking.id)
	if r.affection >= 40:
		r.status = GameState.STATUS_DATING
		r.dates = int(r.dates) + 1
		_say("\"...Yes. I'd like that.\" You are now dating %s." % talking.name)
	else:
		_say("\"I like you, but I barely know you.\" (Needs affection 40.)")

func _date() -> void:
	var r := GameState.rel(talking.id)
	r.dates = int(r.dates) + 1
	GameState.add_affection(talking.id, 6)
	_say(["You walk the lantern market together.", "You share mango sticky rice by the river.", "You watch the monks light candles at the temple."][randi() % 3] + " (+affection)")

func _ask_private() -> void:
	# Consent is the partner's decision. She may say no, and that is respected.
	var r := GameState.rel(talking.id)
	if r.affection >= 60:
		r.has_consented = true
		_say("\"I'd like that. Find me when you rest.\" (Unlocked in Pause > Activities)")
	else:
		_say("\"Not yet. Let's take our time.\" (She decides - try again when you're closer.)")

func _propose() -> void:
	var r := GameState.rel(talking.id)
	if GameState.gold < 100:
		_say("(You need 100 gold for a ring.)")
	elif r.affection < 80 or int(r.dates) < 3:
		_say("\"I care for you... but I'm not ready for marriage.\" (Needs affection 80 and 3 dates.)")
	else:
		GameState.gold -= 100
		r.status = GameState.STATUS_MARRIED
		_say("Tears in her eyes, she says yes. You are married to %s!" % talking.name)

func _breakup() -> void:
	var r := GameState.rel(talking.id)
	r.status = GameState.STATUS_EX
	r.has_consented = false
	r.affection = max(0, int(r.affection) - 40)
	_say("She turns away. \"Then go.\" Your relationship has ended.")

# ---------------- drawing ----------------
func _draw() -> void:
	# sky + village backdrop (owner art can replace via res://assets/backgrounds/village_*.png later)
	for k in 24:
		draw_rect(Rect2(-100, k * 20, WIDTH + 200, 21), Color("2a1a2e").lerp(Color("c07a4a"), k / 23.0))
	draw_circle(Vector2(1500, 120), 60, Color("f2d7a0"))
	var wood := Color("4a2e1e")
	for k in 8:
		var hx := 60 + k * 270.0
		# stilt house with tiered Thai roof
		draw_rect(Rect2(hx, 330, 180, 110), wood)
		draw_rect(Rect2(hx + 70, 370, 40, 70), Color("1a0e08"))
		draw_colored_polygon(PackedVector2Array([Vector2(hx - 20, 335), Vector2(hx + 200, 335), Vector2(hx + 130, 250), Vector2(hx + 50, 250)]), Color("6a1e1e"))
		draw_polyline(PackedVector2Array([Vector2(hx - 20, 335), Vector2(hx + 50, 250), Vector2(hx + 130, 250), Vector2(hx + 200, 335)]), UI.INK, 3)
		draw_line(Vector2(hx + 130, 250), Vector2(hx + 150, 228), UI.GOLD, 3)
		draw_circle(Vector2(hx + 30, 360), 8, Color("e08a3a"))
	# inn sign
	draw_rect(Rect2(1840, 260, 120, 34), UI.INK)
	draw_string(ThemeDB.fallback_font, Vector2(1846, 284), "LOTUS INN", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	draw_rect(Rect2(-100, 440, WIDTH + 200, 300), Color("5a4232"))
	draw_rect(Rect2(-100, 440, WIDTH + 200, 6), Color("7a5a42"))
	draw_string(ThemeDB.fallback_font, Vector2(30, 470), "< World Map [E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GOLD)
	draw_string(ThemeDB.fallback_font, Vector2(1820, 470), "Rest & Save [E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GOLD)
	# y-sorted draw of hero + npcs
	var list: Array = []
	for n in npc_list:
		list.append({"y": n.pos.y, "n": n})
	list.append({"y": hero_pos.y, "hero": true})
	list.sort_custom(func(a, b): return a.y < b.y)
	var f := ThemeDB.fallback_font
	for it in list:
		if it.has("hero"):
			_shadow(hero_pos)
			draw_set_transform(hero_pos, 0, Vector2.ONE)
			CharPainter.paint(self, hero_def, "walk" if moving else "idle", int(walk_t * 12) % 8, facing, 1.0)
		else:
			var n: Dictionary = it.n
			_shadow(n.pos)
			draw_set_transform(n.pos, 0, Vector2.ONE)
			var face := 1 if hero_pos.x > n.pos.x else -1
			CharPainter.paint(self, n.def, "idle", int(walk_t * 6) % 8, face, 1.0)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			var r: Dictionary = GameState.rel(n.def.id)
			var heart := ""
			match r.status:
				"dating": heart = " <3"
				"married": heart = " (wed)"
			draw_string(f, n.pos + Vector2(-80, -178), n.def.name + heart, HORIZONTAL_ALIGNMENT_CENTER, 160, 15, UI.PAPER)
			if near == n.def:
				draw_string(f, n.pos + Vector2(-60, -196), "[E] Talk", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, UI.GOLD)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if toast_t > 0.0:
		draw_string(f, Vector2(cam.position.x - 640, 120), toast, HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, UI.GOLD)

func _shadow(p: Vector2) -> void:
	draw_set_transform(p, 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 28, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
