extends Control
## Battle HUD: leader HP/mana, 3 clickable support portraits (click = switch), banners.

var stage: Node
var portraits: Array[Portrait] = []
var leader_portrait: Portrait

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	leader_portrait = Portrait.new({}, Vector2(96, 96))
	leader_portrait.position = Vector2(20, 16)
	leader_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(leader_portrait)
	for i in 4:
		var p := Portrait.new(stage.heroes[i].def, Vector2(64, 64))
		p.tag = i
		p.clicked.connect(func(pp: Portrait): stage.switch_to(int(pp.tag)))
		add_child(p)
		portraits.append(p)
	var hint := UI.label("Move WASD/Arrows  Punch J  Kick K  Jump Space  Special L  Ultimate U  Switch Tab/click  Recruit E  Pause Esc", 14, Color("d8c8b0"))
	hint.position = Vector2(20, 694)
	add_child(hint)

func _process(_d: float) -> void:
	var p: Fighter = stage.player()
	if p:
		leader_portrait.def = p.def
		leader_portrait.tex = null
		var path := "res://assets/portraits/%s.png" % p.def.id
		if ResourceLoader.exists(path):
			leader_portrait.tex = load(path)
	var x := 1260.0
	for i in portraits.size():
		var pp := portraits[i]
		var h: Fighter = stage.heroes[i]
		pp.visible = not h.is_player
		pp.dim = not h.alive()
		if pp.visible:
			x -= 74.0
			pp.position = Vector2(x, 16)
		pp.queue_redraw()
	leader_portrait.queue_redraw()
	queue_redraw()

func _bar(pos: Vector2, w: float, v: float, mx: float, col: Color, h := 16.0) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(w + 4, h + 4)), UI.INK)
	draw_rect(Rect2(pos, Vector2(w, h)), Color("2a1414"))
	draw_rect(Rect2(pos, Vector2(w * clampf(v / max(mx, 1.0), 0, 1), h)), col)

func _draw() -> void:
	var f := ThemeDB.fallback_font
	var p: Fighter = stage.player()
	if p:
		draw_string(f, Vector2(128, 34), "%s - %s" % [p.def.name, p.def.title], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.GOLD)
		_bar(Vector2(128, 44), 300, p.hp, p.max_hp, Color("c0302a"))
		_bar(Vector2(128, 68), 300, p.mana, p.max_mana, Color("3a6ad0"), 12)
		draw_string(f, Vector2(436, 58), "HP %d" % int(p.hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(f, Vector2(436, 80), "MP %d" % int(p.mana), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(f, Vector2(128, 104), "[L] %s (%d)   [U] %s (%d)" % [p.def.special.name, p.def.special.cost, p.def.ultimate.name, p.def.ultimate.cost], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("e8d8b8"))
	for i in portraits.size():
		var pp := portraits[i]
		if pp.visible:
			var h: Fighter = stage.heroes[i]
			_bar(pp.position + Vector2(0, 68), 64, h.hp, h.max_hp, Color("c0302a"), 5)
			_bar(pp.position + Vector2(0, 77), 64, h.mana, h.max_mana, Color("3a6ad0"), 4)
	if stage.boss and is_instance_valid(stage.boss) and stage.boss.alive():
		var b: Fighter = stage.boss
		draw_string(f, Vector2(340, 640), b.def.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffb0a0"))
		_bar(Vector2(340, 648), 600, b.hp, b.max_hp, Color("a01818"), 14)
	if stage.banner_t > 0.0:
		var a := clampf(stage.banner_t * 2.0, 0, 1)
		draw_string(f, Vector2(0, 260), stage.banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, Color(UI.GOLD, a))
