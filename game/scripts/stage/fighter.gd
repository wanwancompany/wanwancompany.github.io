class_name Fighter
extends Node2D
## One combatant (hero, support AI, companion, enemy or boss) in the 2.5D lane.
## position.x = horizontal, position.y = depth lane (ground contact, used for y-sorting), z = jump height.

signal died(f: Fighter, by_special: bool)

const GRAVITY := 1800.0
const ROWS := {"idle": 0, "walk": 1, "punch": 2, "punch2": 2, "kick": 3, "jump": 4, "special": 5, "cast": 5, "hurt": 6, "down": 7, "sit": 0}

var def: Dictionary = {}
var team := "enemy"            # "hero" or "enemy"
var role := "enemy"            # hero / support / companion / enemy / boss
var is_player := false
var stage: Node = null
var hero_index := -1

var max_hp := 50.0
var hp := 50.0
var max_mana := 100.0
var mana := 0.0
var speed := 150.0
var power := 6.0
var reach := 70.0

var z := 0.0
var vz := 0.0
var facing := 1
var state := "idle"
var state_t := 0.0
var anim_t := 0.0
var hit_done := false
var combo := 0
var combo_window := 0.0
var invuln := 0.0
var cooldown := 0.0
var ko := false
var surrendered := false
var dash_v := 0.0
var think_t := 0.0
var flash := 0.0
var sheet: Texture2D = null

func setup(d: Dictionary, t: String, r: String) -> void:
	def = d
	team = t
	role = r
	max_hp = float(d.get("hp", 50))
	hp = max_hp
	max_mana = float(d.get("mana", 100))
	mana = max_mana * 0.4 if team == "hero" else 0.0
	speed = float(d.get("speed", 150))
	power = float(d.get("power", 6))
	reach = float(d.get("range", 70 if r != "boss" else 110))
	var path := "res://assets/sprites/%s.png" % d.get("id", "")
	if ResourceLoader.exists(path):
		sheet = load(path)

func alive() -> bool:
	return not ko and hp > 0.0

func busy() -> bool:
	return state in ["punch", "punch2", "kick", "special", "cast", "hurt", "down"]

func set_state(s: String) -> void:
	state = s
	state_t = 0.0
	hit_done = false

func _process(delta: float) -> void:
	anim_t += delta
	state_t += delta
	invuln = max(0.0, invuln - delta)
	cooldown = max(0.0, cooldown - delta)
	combo_window = max(0.0, combo_window - delta)
	flash = max(0.0, flash - delta)
	if stage == null or stage.get("frozen"):
		queue_redraw()
		return
	if ko:
		queue_redraw()
		return
	if team == "hero" and alive():
		mana = min(max_mana, mana + delta * 4.0)
	# vertical (jump) physics
	if z > 0.0 or vz > 0.0:
		vz -= GRAVITY * delta
		z = max(0.0, z + vz * delta)
		if z == 0.0:
			vz = 0.0
			if state == "jump":
				set_state("idle")
			stage.on_land(self)
	_update_state(delta)
	if is_player:
		_player_input(delta)
	elif not surrendered:
		_ai(delta)
	position.y = clampf(position.y, stage.LANE_TOP, stage.LANE_BOTTOM)
	position.x = clampf(position.x, stage.min_x(), stage.max_x())
	queue_redraw()

func _update_state(delta: float) -> void:
	match state:
		"punch", "punch2", "kick":
			if not hit_done and state_t >= 0.12:
				hit_done = true
				var dmg := power * (1.4 if state == "kick" else (1.2 if state == "punch2" else 1.0))
				stage.melee(self, reach + (10.0 if state == "kick" else 0.0), dmg, 1.0 if state != "kick" else 2.0, false)
			if state_t >= (0.34 if state != "kick" else 0.42):
				set_state("idle")
				combo_window = 0.35
		"special", "cast":
			if dash_v != 0.0:
				position.x += dash_v * delta * maxf(0.0, 1.0 - state_t * 2.0)
			if state_t >= 0.5:
				dash_v = 0.0
				set_state("idle")
		"hurt":
			position.x -= facing * 90.0 * delta * (1.0 - state_t * 3.0)
			if state_t >= 0.3:
				set_state("idle")
		"down":
			if state_t >= 1.0:
				if hp <= 0.0:
					_finish_death(false)
				else:
					set_state("idle")
					invuln = 0.6

# ---------------- player control ----------------
func _player_input(delta: float) -> void:
	if state in ["hurt", "down"]:
		return
	var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	var attacking := state in ["punch", "punch2", "kick", "special", "cast"]
	if not attacking:
		if dir.x != 0.0:
			facing = 1 if dir.x > 0.0 else -1
		position += Vector2(dir.x * speed, dir.y * speed * 0.6) * delta
		if z == 0.0 and state != "jump":
			set_state_if("walk" if dir.length() > 0.1 else "idle")
	if Input.is_action_just_pressed("jump") and z == 0.0 and not attacking:
		vz = 620.0
		set_state("jump")
	if Input.is_action_just_pressed("punch") and not attacking:
		set_state("punch2" if combo_window > 0.0 and combo % 2 == 1 else "punch")
		combo += 1
	if Input.is_action_just_pressed("kick") and not attacking:
		set_state("kick")
		combo = 0
	if Input.is_action_just_pressed("special") and not attacking:
		stage.try_special(self, false)
	if Input.is_action_just_pressed("ultimate") and not attacking:
		stage.try_special(self, true)

func set_state_if(s: String) -> void:
	if state != s:
		set_state(s)

# ---------------- AI ----------------
func _ai(delta: float) -> void:
	if busy() or state == "jump":
		return
	think_t -= delta
	var target: Fighter = stage.nearest_foe(self)
	var goal := position
	if team == "hero":
		var leader: Fighter = stage.player()
		if leader and leader != self and (target == null or position.distance_to(leader.position) > 380.0):
			# follow formation behind the leader
			goal = leader.position + Vector2(-leader.facing * (70.0 + hero_index * 30.0), (hero_index - 1.5) * 40.0)
			target = null
	if target:
		var side := signf(position.x - target.position.x)
		if side == 0.0:
			side = 1.0
		goal = target.position + Vector2(side * reach * 0.8, 0)
		var dx := absf(target.position.x - position.x)
		var dy := absf(target.position.y - position.y)
		facing = 1 if target.position.x > position.x else -1
		if dx <= reach and dy < 20.0 and cooldown <= 0.0 and think_t <= 0.0:
			think_t = 0.2
			if team == "hero" and mana >= 60.0 and stage.foes_near(self, 200.0) >= 3 and randf() < 0.3:
				stage.try_special(self, false)
			elif role == "boss" and randf() < 0.3:
				stage.boss_move(self)
			else:
				set_state(["punch", "punch2", "kick"][randi() % 3])
			var base_cd: float = 0.7 if team == "hero" else (1.0 if role == "boss" else 1.3)
			cooldown = base_cd + randf() * 0.8
			return
	var to := goal - position
	if to.length() > 8.0:
		var v := to.normalized() * speed * (0.85 if team == "hero" else 0.7)
		v.y *= 0.7
		position += v * delta
		if target == null and absf(to.x) > 2.0:
			facing = 1 if to.x > 0.0 else -1
		set_state_if("walk")
	else:
		set_state_if("idle")

# ---------------- damage ----------------
func take_hit(dmg: float, from_dir: int, knock: float, special: bool, attacker: Fighter) -> void:
	if not alive() or invuln > 0.0 or surrendered:
		return
	if role == "boss":
		dmg *= 0.8
	hp -= dmg
	flash = 0.12
	facing = -from_dir
	stage.blood(global_position + Vector2(0, -90 - z), from_dir, 10 if not special else 22)
	stage.damage_text(position + Vector2(0, -150 - z), int(dmg), special)
	if attacker and attacker.team == "hero":
		attacker.mana = min(attacker.max_mana, attacker.mana + 3.0)
	if hp <= 0.0:
		hp = 0.0
		if special and role != "boss" and team == "enemy":
			_finish_death(true)
			return
		set_state("down")
		vz = 300.0
		return
	if knock >= 2.0 or (role != "boss" and dmg >= 25.0):
		set_state("down")
		vz = 260.0
	elif role != "boss" or randf() < 0.3:
		set_state("hurt")

func _finish_death(by_special: bool) -> void:
	if ko:
		return
	ko = true
	died.emit(self, by_special)

func heal(amount: float) -> void:
	if alive():
		hp = min(max_hp, hp + amount)

# ---------------- drawing ----------------
func _draw() -> void:
	# ground shadow (stays on the lane while jumping -> sells the 2.5D depth)
	var sw := 30.0 - minf(z, 120.0) * 0.1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, sw, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2(0, -z), 0.0, Vector2.ONE)
	if ko and not surrendered:
		if team == "hero":
			CharPainter.paint(self, def, "down", 7, facing, 1.2, Color(0.6, 0.5, 0.5, 0.8))
		return
	var pose := state
	if surrendered:
		pose = "sit"
	elif state == "down" and z <= 0.0:
		pose = "down"
	var frame := int(anim_t * 12.0) % 8
	if state in ["punch", "punch2", "kick", "special", "cast"]:
		frame = clampi(int(state_t / 0.05), 0, 7)
	elif pose == "down":
		frame = clampi(int(state_t * 10.0), 0, 7)
	elif pose == "hurt":
		frame = clampi(int(state_t * 25.0), 0, 7)
	var tint := Color.WHITE
	if flash > 0.0:
		tint = Color(1.8, 1.2, 1.2)
	elif invuln > 0.0 and int(anim_t * 20.0) % 2 == 0:
		tint = Color(1, 1, 1, 0.5)
	var sc := 1.5 if role == "boss" else 1.2
	if sheet:
		_draw_sheet(pose, frame, tint, sc)
	else:
		CharPainter.paint(self, def, pose, frame, facing, sc, tint)
	if surrendered:
		draw_string(ThemeDB.fallback_font, Vector2(-60, -140), "[E] Recruit", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, UI.GOLD)
	elif team == "enemy" and hp < max_hp:
		var w := 60.0 * sc
		draw_rect(Rect2(-w * 0.5, -175 * sc, w, 6), UI.INK)
		draw_rect(Rect2(-w * 0.5 + 1, -174 * sc, (w - 2) * hp / max_hp, 4), Color("c0302a"))
	if is_player:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -205 * sc), Vector2(7, -205 * sc), Vector2(0, -196 * sc)]), UI.GOLD)

func _draw_sheet(pose: String, frame: int, tint: Color, sc: float) -> void:
	# Sheet layout: 8 columns (frames) x 8 rows (animations, see ROWS). Feet at bottom-centre of each cell.
	var fw := sheet.get_width() / 8.0
	var fh := sheet.get_height() / 8.0
	var row: int = ROWS.get(pose, 0)
	var src := Rect2(frame * fw, row * fh, fw, fh)
	var dst := Rect2(-fw * 0.5 * sc, -fh * sc, fw * sc, fh * sc)
	if facing < 0:
		draw_set_transform(Vector2(0, -z), 0.0, Vector2(-1, 1))
	draw_texture_rect_region(sheet, dst, src, tint)
