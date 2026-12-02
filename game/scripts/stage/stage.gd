extends Node2D
## Side-scrolling 2.5D beat 'em up stage. Data comes from data/stages.json.

const LANE_TOP := 470.0
const LANE_BOTTOM := 690.0
const VIEW_W := 1280.0

var data: Dictionary = {}
var actors: Node2D
var fx_root: Node2D
var cam: Camera2D
var hud: Control
var pause: PauseMenu
var heroes: Array[Fighter] = []
var foes: Array[Fighter] = []
var wave_i := 0
var wave_active := false
var lock_left := -1.0
var boss_spawned := false
var boss: Fighter = null
var frozen := false
var banner := ""
var banner_t := 0.0
var length := 3600.0

func _ready() -> void:
	data = GameData.stages.get(GameState.current_stage, GameData.stages["stage1"])
	length = float(data.get("length", 3600))
	_build_parallax()
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	fx_root = Node2D.new()
	add_child(fx_root)
	_build_foreground()
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = int(length)
	cam.limit_top = 0
	cam.limit_bottom = 720
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	add_child(cam)
	# party
	for i in GameState.party.size():
		var f := _spawn(GameData.hero(GameState.party[i]), "hero", "support", Vector2(160 - i * 40, 520 + i * 45))
		f.hero_index = i
		heroes.append(f)
	# companions (max 2)
	var comps := GameState.companions.slice(max(0, GameState.companions.size() - 2))
	for c in comps:
		var d: Dictionary = GameData.enemies.get(c.base, GameData.bosses.get(c.base, {})).duplicate(true)
		d.hp = int(d.get("hp", 50)) * (1 if c.source == "boss" else 2)
		var f := _spawn(d, "hero", "companion", Vector2(80, 600))
		f.hero_index = 4
	switch_to(GameState.active_hero)
	hud = preload("res://scripts/stage/hud.gd").new()
	hud.stage = self
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	cl.add_child(hud)
	pause = PauseMenu.new()
	pause.host = self
	add_child(pause)
	show_banner(data.get("name", "Stage"), 3.0)
	queue_redraw()

func _spawn(d: Dictionary, team: String, role: String, pos: Vector2) -> Fighter:
	var f := Fighter.new()
	f.setup(d, team, role)
	f.stage = self
	f.position = pos
	f.died.connect(_on_died)
	actors.add_child(f)
	if team == "enemy":
		foes.append(f)
		f.facing = -1
	return f

# ---------------- background / foreground ----------------
func _build_parallax() -> void:
	var pb := ParallaxBackground.new()
	pb.layer = -10
	add_child(pb)
	for spec in [["sky", 0.05], ["far", 0.25], ["mid", 0.55], ["ground", 1.0]]:
		var pl := ParallaxLayer.new()
		pl.motion_scale = Vector2(spec[1], 0)
		pl.motion_mirroring = Vector2(1600, 0)
		pb.add_child(pl)
		var b := Backdrop.new()
		b.layer_name = spec[0]
		b.pal = data.palette
		b.theme = data.get("theme", "thai")
		b.seed_ = hash(spec[0] + data.id)
		b.stage_id = data.id
		pl.add_child(b)
		if b.tex_w > 0.0:
			pl.motion_mirroring = Vector2(b.tex_w, 0)

func _build_foreground() -> void:
	var fb := ParallaxBackground.new()
	fb.layer = 2
	add_child(fb)
	var pl := ParallaxLayer.new()
	pl.motion_scale = Vector2(1.35, 0)
	pl.motion_mirroring = Vector2(1600, 0)
	fb.add_child(pl)
	var b := Backdrop.new()
	b.layer_name = "fore"
	b.pal = data.palette
	b.theme = data.get("theme", "thai")
	b.modulate = Color(1, 1, 1, 0.9)
	b.stage_id = data.id
	pl.add_child(b)
	if b.tex_w > 0.0:
		pl.motion_mirroring = Vector2(b.tex_w, 0)

func _draw() -> void:
	# Painted ground is a parallax layer (motion 1). Procedural lane is the fallback.
	if Backdrop.find_tex(String(data.get("id", "")), "", "ground") != "":
		return
	var g := Color.from_string(data.palette.get("ground", "#4a3428"), Color.BROWN)
	draw_rect(Rect2(-400, 440, length + 800, 300), g)
	draw_rect(Rect2(-400, 440, length + 800, 8), g.lightened(0.15))
	for i in 6:
		var y := 460.0 + i * i * 7.0
		draw_line(Vector2(-400, y), Vector2(length + 400, y), g.darkened(0.15), 2)
	var x := -400.0
	while x < length + 400:
		draw_line(Vector2(x, 450), Vector2(x - 120, 720), g.darkened(0.12), 2)
		x += 160
	# blood-red banners on posts every 600px (procedural stages only)
	x = 300.0
	while x < length:
		draw_rect(Rect2(x, 300, 8, 150), UI.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 8, 305), Vector2(x + 50, 305), Vector2(x + 50, 380), Vector2(x + 29, 365), Vector2(x + 8, 380)]), UI.BLOOD)
		x += 600


# ---------------- main loop ----------------
func _process(delta: float) -> void:
	banner_t = max(0.0, banner_t - delta)
	var p := player()
	if p == null:
		return
	cam.position = Vector2(clampf(p.position.x + p.facing * 80.0, VIEW_W * 0.5, length - VIEW_W * 0.5), 360)
	if lock_left >= 0.0:
		cam.position.x = lock_left + VIEW_W * 0.5
	if frozen:
		return
	# waves
	var waves: Array = data.get("waves", [])
	if not wave_active and wave_i < waves.size() and p.position.x >= float(waves[wave_i].at):
		_start_wave(waves[wave_i].enemies)
		wave_i += 1
	elif not wave_active and not boss_spawned and String(data.get("boss", "")) != "" and p.position.x >= float(data.get("boss_at", 99999)):
		_spawn_boss()
	if wave_active and _alive_foes() == 0:
		wave_active = false
		lock_left = -1.0
		if boss_spawned:
			_victory()
		elif wave_i >= waves.size() and String(data.get("boss", "")) == "":
			_victory()
		else:
			show_banner("GO  >>>", 2.0)

func _start_wave(list: Array) -> void:
	wave_active = true
	lock_left = clampf(cam.get_screen_center_position().x - VIEW_W * 0.5, 0, length - VIEW_W)
	for i in list.size():
		var d: Dictionary = GameData.enemies.get(list[i], {})
		if d.is_empty():
			continue
		var side := 1.0 if i % 3 != 2 else -1.0
		var x := lock_left + (VIEW_W + 60.0 if side > 0 else -60.0) + i * 40.0 * side
		_spawn(d, "enemy", "enemy", Vector2(x, randf_range(LANE_TOP + 10, LANE_BOTTOM - 10)))
	show_banner("REBELS!", 1.2)

func _spawn_boss() -> void:
	boss_spawned = true
	wave_active = true
	lock_left = length - VIEW_W
	var d: Dictionary = GameData.bosses.get(data.boss, {})
	boss = _spawn(d, "enemy", "boss", Vector2(length - 150, 580))
	for gid in ["grey_soldier", "green_soldier"]:
		_spawn(GameData.enemies[gid], "enemy", "enemy", Vector2(length + 40, randf_range(LANE_TOP, LANE_BOTTOM)))
	show_banner("BOSS: " + String(d.get("name", "?")), 3.0)
	_shake(8)

func _alive_foes() -> int:
	var n := 0
	for f in foes:
		if is_instance_valid(f) and f.alive():
			n += 1
	return n

# ---------------- queries used by Fighter ----------------
func min_x() -> float:
	return (lock_left + 30.0) if lock_left >= 0.0 else 30.0

func max_x() -> float:
	return (lock_left + VIEW_W - 30.0) if lock_left >= 0.0 else length - 30.0

func player() -> Fighter:
	for h in heroes:
		if h.is_player:
			return h
	return null

func nearest_foe(f: Fighter) -> Fighter:
	var pool: Array = foes if f.team == "hero" else _hero_side()
	var best: Fighter = null
	var bd := INF
	for o in pool:
		if is_instance_valid(o) and o.alive():
			var d: float = f.position.distance_squared_to(o.position) * (0.6 if o.is_player else 1.0)
			if d < bd:
				bd = d
				best = o
	return best

func _hero_side() -> Array:
	var out: Array = []
	for c in actors.get_children():
		if c is Fighter and c.team == "hero":
			out.append(c)
	return out

func foes_near(f: Fighter, r: float) -> int:
	var n := 0
	for o in (foes if f.team == "hero" else _hero_side()):
		if is_instance_valid(o) and o.alive() and o.position.distance_to(f.position) < r:
			n += 1
	return n

func melee(a: Fighter, reach: float, dmg: float, knock: float, special: bool) -> int:
	var hits := 0
	for o in (foes if a.team == "hero" else _hero_side()):
		if not is_instance_valid(o) or not o.alive():
			continue
		var dx: float = (o.position.x - a.position.x) * a.facing
		if dx > -15.0 and dx < reach and absf(o.position.y - a.position.y) < 30.0 and absf(o.z - a.z) < 70.0:
			o.take_hit(dmg * randf_range(0.9, 1.1), a.facing, knock, special, a)
			hits += 1
	if hits > 0 and special:
		_shake(3)
	return hits

func area(a: Fighter, center: Vector2, radius: float, dmg: float, knock: float) -> void:
	for o in (foes if a.team == "hero" else _hero_side()):
		if is_instance_valid(o) and o.alive():
			var d: Vector2 = o.position - center
			d.y *= 2.5   # depth is squashed
			if d.length() < radius:
				o.take_hit(dmg, 1 if o.position.x >= center.x else -1, knock, true, a)

func on_land(f: Fighter) -> void:
	if f.has_meta("slam"):
		var s: Dictionary = f.get_meta("slam")
		f.remove_meta("slam")
		area(f, f.position, s.r, s.dmg, 2.0)
		ring(f.position, s.r, s.col)
		_shake(10)

# ---------------- specials ----------------
func try_special(f: Fighter, ult: bool) -> void:
	var spec: Dictionary = f.def.get("ultimate" if ult else "special", {})
	if spec.is_empty():
		return
	if f.mana < float(spec.cost):
		if f.is_player:
			damage_text(f.position + Vector2(0, -190), 0, false, "Not enough mana")
		return
	f.mana -= float(spec.cost)
	f.set_state("special")
	f.invuln = 0.5
	var dmg := float(spec.damage)
	var col := Color(f.def.colors.get("accent", "#ffffff"))
	if f.is_player:
		show_banner(String(spec.name).to_upper(), 1.0)
	match String(spec.kind):
		"dash":
			f.dash_v = 700.0 * f.facing
			_after(0.05, func(): melee(f, 90.0, dmg * 0.6, 2.0, true))
			_after(0.3, func(): melee(f, 90.0, dmg * 0.6, 2.0, true))
		"leap_aoe":
			f.vz = 900.0
			f.set_meta("slam", {"r": 220.0, "dmg": dmg, "col": Color("ffcf60")})
		"projectile":
			_projectile(f, dmg, Color("9fd0ff"))
		"screen_aoe":
			flash(Color("cfe0ff"))
			_after(0.25, func():
				for o in foes:
					if is_instance_valid(o) and o.alive() and absf(o.position.x - f.position.x) < VIEW_W:
						o.take_hit(dmg, 1 if o.position.x > f.position.x else -1, 2.0, true, f)
						beam(o.position, Color("bcd4ff"))
				_shake(12))
		"wide_arc":
			_after(0.1, func():
				melee(f, 180.0, dmg, 2.0, true)
				ring(f.position + Vector2(f.facing * 90, 0), 120, Color("c8c8c8")))
		"ground_slam":
			f.vz = 600.0
			f.set_meta("slam", {"r": 260.0, "dmg": dmg, "col": Color("d09050")})
		"heal_ring":
			for h in _hero_side():
				h.heal(25.0)
			ring(f.position, 160, Color("ffd070"))
			area(f, f.position, 160, dmg, 1.0)
		"beams":
			var targets := foes.filter(func(o): return is_instance_valid(o) and o.alive())
			for i in 6:
				if targets.is_empty():
					break
				var t: Fighter = targets[i % targets.size()]
				_after(0.1 + i * 0.12, func():
					if is_instance_valid(t) and t.alive():
						beam(t.position, Color("ffe080"))
						t.take_hit(dmg / 3.0, f.facing, 2.0, true, f))
	_shake(4)

func boss_move(b: Fighter) -> void:
	var r := randf()
	if r < 0.4:
		b.set_state("special")
		b.dash_v = 650.0 * b.facing
		show_banner("CHARGE!", 0.8)
		_after(0.15, func(): melee(b, 90.0, b.power * 1.3, 2.0, false))
	elif r < 0.8:
		b.set_state("special")
		_after(0.2, func():
			melee(b, 170.0, b.power * 1.6, 2.0, false)
			ring(b.position + Vector2(b.facing * 80, 0), 140, Color("b0302a")))
	elif _alive_foes() < 4:
		show_banner("GUARDS, TO ME!", 1.0)
		for gid in ["grey_soldier", "f_soldier_ponytail"]:
			_spawn(GameData.enemies[gid], "enemy", "enemy", Vector2(b.position.x + randf_range(-300, 300), randf_range(LANE_TOP, LANE_BOTTOM)))

func _projectile(f: Fighter, dmg: float, col: Color) -> void:
	var p := Fx.new()
	p.kind = "projectile"
	p.life = 1.4
	p.color = col
	p.position = f.position + Vector2(f.facing * 40, 0)
	p.vel = Vector2(f.facing * 650, 0)
	var hit: Array = []
	p.on_tick = func(fx: Fx):
		for o in foes:
			if is_instance_valid(o) and o.alive() and not hit.has(o) and absf(o.position.x - fx.position.x) < 40 and absf(o.position.y - fx.position.y) < 40:
				hit.append(o)
				o.take_hit(dmg, f.facing, 2.0, true, f)
	actors.add_child(p)

func _after(t: float, cb: Callable) -> void:
	get_tree().create_timer(t, false).timeout.connect(cb)

# ---------------- effects ----------------
func blood(at: Vector2, dir: int, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 0.95
	p.direction = Vector2(dir, -0.6)
	p.spread = 40
	p.initial_velocity_min = 120
	p.initial_velocity_max = 380
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = 3
	p.scale_amount_max = 6
	p.color = Color("a0141a")
	p.position = at
	p.z_index = 1
	fx_root.add_child(p)
	get_tree().create_timer(1.0, false).timeout.connect(p.queue_free)

func gib(f: Fighter) -> void:
	# body burst when an enemy is finished with a special
	blood(f.position + Vector2(0, -90), f.facing * -1, 40)
	blood(f.position + Vector2(0, -60), f.facing, 30)
	var cols := [Color(f.def.colors.skin), Color(f.def.colors.outfit), Color(f.def.colors.get("hair", "#222")), Color(f.def.colors.accent)]
	for i in 12:
		var g := Fx.new()
		g.kind = "gib"
		g.life = 2.5
		g.color = cols[i % cols.size()]
		g.size = randf_range(5, 11)
		g.position = f.position
		g.z = randf_range(40, 120)
		g.vz = randf_range(200, 650)
		g.vel = Vector2(randf_range(-420, 420), randf_range(-200, 200))
		g.spin = randf_range(-12, 12)
		actors.add_child(g)
	_shake(6)

func ring(at: Vector2, r: float, col: Color) -> void:
	var fx := Fx.new()
	fx.kind = "ring"
	fx.radius = r
	fx.color = col
	fx.position = at
	fx_root.add_child(fx)

func beam(at: Vector2, col: Color) -> void:
	var fx := Fx.new()
	fx.kind = "beam"
	fx.color = col
	fx.life = 0.4
	fx.position = at
	fx_root.add_child(fx)

func flash(col: Color) -> void:
	var fx := Fx.new()
	fx.kind = "flash"
	fx.color = col
	fx.life = 0.4
	fx.position = cam.get_screen_center_position()
	fx_root.add_child(fx)

func damage_text(at: Vector2, amount: int, crit: bool, txt := "") -> void:
	var fx := Fx.new()
	fx.kind = "text"
	fx.text = txt if txt != "" else str(amount)
	fx.color = Color("ffd040") if crit else Color("ffffff")
	fx.size = 24 if crit else 18
	fx.life = 0.8
	fx.position = at
	fx_root.add_child(fx)

func _shake(amount: float) -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)

func show_banner(t: String, dur: float) -> void:
	banner = t
	banner_t = dur

# ---------------- deaths / recruiting ----------------
func _on_died(f: Fighter, by_special: bool) -> void:
	if f.team == "enemy":
		if by_special:
			gib(f)
			f.queue_free()
		elif f.role == "boss" and f.def.get("recruitable", false):
			f.surrendered = true
			show_banner("%s yields!  [E] to recruit" % f.def.name, 3.0)
		elif randf() < 0.35:
			f.surrendered = true   # yields; can be recruited as a helper
		else:
			var tw := create_tween()
			tw.tween_property(f, "modulate:a", 0.0, 0.8)
			tw.tween_callback(f.queue_free)
		return
	# hero / companion KO
	if f.is_player:
		f.is_player = false
		for i in heroes.size():
			if heroes[i].alive():
				switch_to(i)
				break
	var any := false
	for h in heroes:
		if h.alive():
			any = true
	if not any:
		_defeat()

func _unhandled_input(e: InputEvent) -> void:
	if frozen:
		return
	if e.is_action_pressed("switch_hero"):
		var start := GameState.active_hero
		for k in range(1, 5):
			var i := (start + k) % heroes.size()
			if heroes[i].alive():
				switch_to(i)
				break
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("interact"):
		var p := player()
		if p == null:
			return
		for f in foes:
			if is_instance_valid(f) and f.surrendered and f.position.distance_to(p.position) < 110:
				var src := "boss" if f.role == "boss" else "captive"
				GameState.recruit(f.def.id, f.def.name, f.def.get("gender", "m"), src)
				damage_text(f.position + Vector2(0, -160), 0, true, "%s joins you!" % f.def.name)
				f.queue_free()
				break

func switch_to(i: int) -> void:
	if i < 0 or i >= heroes.size() or not heroes[i].alive():
		return
	for h in heroes:
		h.is_player = false
	heroes[i].is_player = true
	GameState.active_hero = i

# ---------------- end of stage ----------------
func _victory() -> void:
	if frozen:
		return
	frozen = true
	GameState.clear_stage(data.id)
	GameState.save_game()
	var ui := UI.layer(self, 20)
	ui.add_child(UI.panel(Vector2(340, 180), Vector2(600, 360)))
	var t := UI.label("STAGE CLEAR", 48, UI.GOLD)
	t.position = Vector2(490, 210)
	ui.add_child(t)
	var info := UI.label("%s\n+%d gold   Companions: %d\nProgress auto-saved." % [data.name, int(data.get("reward_gold", 0)), GameState.companions.size()], 20)
	info.position = Vector2(390, 300)
	ui.add_child(info)
	var yielded: Array = []
	for f in foes:
		if is_instance_valid(f) and f.surrendered:
			yielded.append(f)
	var rv := UI.vbox(Vector2(960, 180), 6)
	ui.add_child(rv)
	if not yielded.is_empty():
		rv.add_child(UI.label("They yielded.\nInvite to join?", 18, UI.GOLD))
	for f in yielded.slice(0, 6):
		var ff: Fighter = f
		var b2 := UI.button("Recruit " + String(ff.def.name), func(): pass, 15)
		b2.pressed.connect(func():
			GameState.recruit(ff.def.id, ff.def.name, ff.def.get("gender", "m"), "boss" if ff.role == "boss" else "captive")
			GameState.save_game()
			b2.disabled = true
			b2.text = String(ff.def.name) + " joined")
		b2.custom_minimum_size = Vector2(300, 34)
		rv.add_child(b2)
	var dest := "Village" if data.get("raid", false) else "WorldMap"
	var b := UI.button("Continue", func(): GameState.goto(dest))
	b.position = Vector2(530, 450)
	ui.add_child(b)
	b.grab_focus()

func _defeat() -> void:
	frozen = true
	var ui := UI.layer(self, 20)
	ui.add_child(UI.panel(Vector2(340, 200), Vector2(600, 320)))
	var t := UI.label("YOUR PARTY HAS FALLEN", 36, Color("e04040"))
	t.position = Vector2(400, 240)
	ui.add_child(t)
	var v := UI.vbox(Vector2(530, 330))
	ui.add_child(v)
	v.add_child(UI.button("Retry", func(): GameState.start_stage(data.id)))
	v.add_child(UI.button("World Map", func(): GameState.goto("WorldMap")))
