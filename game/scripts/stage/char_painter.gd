class_name CharPainter
extends RefCounted
## Character drawing: sprite sheets when present, else procedural anime-style placeholders with DARK-BROWN outlines (not black).
## Real art: drop an 8-frame sprite sheet at res://assets/sprites/<id>.png (see README) and
## Fighter will use it instead of this painter automatically.

const OUTLINE := Color("2b160c")
const OW := 3.0  # outline width added around every limb

static func c(def: Dictionary, key: String, fallback := "#888888") -> Color:
	return Color.from_string(def.get("colors", {}).get(key, fallback), Color.MAGENTA)

static func limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	ci.draw_line(a, b, OUTLINE, w + OW * 2)
	ci.draw_circle(a, (w + OW * 2) * 0.5, OUTLINE)
	ci.draw_circle(b, (w + OW * 2) * 0.5, OUTLINE)
	ci.draw_line(a, b, col, w)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)

static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(pts, col)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, OUTLINE, OW, true)

static func circle(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(p, r + OW, OUTLINE)
	ci.draw_circle(p, r, col)

const SHEET_ROWS := {"idle": 0, "walk": 1, "punch": 2, "punch2": 2, "kick": 3, "jump": 4, "special": 5, "cast": 5, "hurt": 6, "down": 7, "sit": 0}
static var _sheets := {}

## Returns the 8x8 sprite sheet for a character (res://assets/sprites/<id>.png) or null.
static func sheet_for(def: Dictionary) -> Texture2D:
	var id: String = def.get("id", "")
	if not _sheets.has(id):
		var p := "res://assets/sprites/%s.png" % id
		_sheets[id] = load(p) if id != "" and ResourceLoader.exists(p) else null
	return _sheets[id]

## Draws one cell of a sheet with the feet at the current origin. facing < 0 mirrors it.
static func draw_sheet(ci: CanvasItem, tex: Texture2D, pose: String, frame: int, facing: int, sc := 1.0, tint := Color.WHITE) -> void:
	var fw := tex.get_width() / 8.0
	var fh := tex.get_height() / 8.0
	var src := Rect2((posmod(frame, 8)) * fw, int(SHEET_ROWS.get(pose, 0)) * fh, fw, fh)
	var dst := Rect2(-fw * 0.5 * sc, -fh * sc, fw * sc, fh * sc)
	if facing < 0:
		dst = Rect2(fw * 0.5 * sc, -fh * sc, -fw * sc, fh * sc)
	ci.draw_texture_rect_region(tex, dst, src, tint)

## pose: idle, walk, punch, punch2, kick, jump, special, cast, hurt, down, sit
## Uses the character's sprite sheet when one exists, otherwise the procedural placeholder.
static func paint(ci: CanvasItem, def: Dictionary, pose: String, frame: int, facing: int, sc := 1.0, tint := Color.WHITE) -> void:
	var tex := sheet_for(def)
	if tex:
		draw_sheet(ci, tex, pose, frame, facing, sc, tint)
		return
	var f := float(facing)
	var skin := c(def, "skin") * tint
	var hair := c(def, "hair") * tint
	var outfit := c(def, "outfit") * tint
	var accent := c(def, "accent") * tint
	var build: String = def.get("build", "normal")
	var female: bool = def.get("gender", "m") == "f"
	var shirtless: bool = def.get("shirtless", false)
	var tw := 18.0
	match build:
		"heavy": tw = 26.0
		"lean": tw = 19.0
		"slim": tw = 15.0
	var limb_w := tw * 0.55
	var ph := float(frame) / 8.0 * TAU
	var bob := 0.0
	var hip := Vector2(0, -72)
	var lean := 0.0
	# legs (foot targets relative to origin at feet)
	var fl := Vector2(10, 0)   # front foot
	var bl := Vector2(-10, 0)  # back foot
	var fk := Vector2(8, -36)
	var bk := Vector2(-6, -36)
	# arms (hand targets relative to shoulder)
	var fh := Vector2(16, 26)
	var bh := Vector2(-6, 30)
	var fe := Vector2(14, 6)
	var be := Vector2(-8, 10)
	match pose:
		"idle":
			bob = sin(ph) * 2.0
			fh = Vector2(22, -6); fe = Vector2(18, 12)   # guard up
			bh = Vector2(14, -2); be = Vector2(4, 14)
		"walk":
			bob = abs(sin(ph)) * -3.0
			fl = Vector2(sin(ph) * 20, min(0.0, cos(ph) * 6))
			bl = Vector2(-sin(ph) * 20, min(0.0, -cos(ph) * 6))
			fk = Vector2(fl.x * 0.5 + 6, -36); bk = Vector2(bl.x * 0.5 + 6, -36)
			fh = Vector2(20, -4); fe = Vector2(14, 12); bh = Vector2(10, 2); be = Vector2(0, 14)
		"punch", "punch2":
			var ext := 1.0 if frame >= 2 and frame <= 5 else 0.4
			lean = 6.0 * ext
			fh = Vector2(20 + 40 * ext, -6); fe = Vector2(12 + 22 * ext, -2)
			bh = Vector2(10, -4); be = Vector2(2, 12)
			fl = Vector2(18, 0); bl = Vector2(-16, 0); fk = Vector2(16, -34); bk = Vector2(-10, -36)
			if pose == "punch2":
				fh = Vector2(30 + 30 * ext, -24 * ext); fe = Vector2(20, 2)
		"kick":
			var e2 := 1.0 if frame >= 2 and frame <= 5 else 0.3
			lean = -8.0
			fl = Vector2(20 + 46 * e2, -30 - 26 * e2); fk = Vector2(20 + 16 * e2, -48)
			bl = Vector2(-8, 0); bk = Vector2(-4, -36)
			fh = Vector2(6, -10); fe = Vector2(8, 12); bh = Vector2(-20, 6); be = Vector2(-14, 10)
		"jump":
			fl = Vector2(16, -14); fk = Vector2(20, -40); bl = Vector2(-12, -10); bk = Vector2(-2, -38)
			fh = Vector2(24, -30); fe = Vector2(16, -10); bh = Vector2(-18, -24); be = Vector2(-12, -6)
		"special", "cast":
			lean = 4.0
			fh = Vector2(44, -30 - sin(ph) * 6); fe = Vector2(26, -14)
			bh = Vector2(30, -40); be = Vector2(14, -18)
			fl = Vector2(22, 0); bl = Vector2(-20, 0); fk = Vector2(16, -34); bk = Vector2(-14, -34)
		"hurt":
			lean = -10.0
			fh = Vector2(-4, 24); bh = Vector2(-18, 18)
		"down":
			# lying on the ground
			var o := Vector2(0, 0)
			circle(ci, (o + Vector2(-52 * f, -10)) * sc, 13 * sc, skin)
			poly(ci, PackedVector2Array([Vector2(-40 * f, -20) * sc, Vector2(10 * f, -22) * sc, Vector2(10 * f, -4) * sc, Vector2(-40 * f, -2) * sc]), skin if shirtless else outfit)
			limb(ci, Vector2(10 * f, -12) * sc, Vector2(56 * f, -8) * sc, limb_w * sc, outfit.darkened(0.2))
			ci.draw_circle(Vector2(-56 * f, -18) * sc, 12 * sc, hair)
			return
		"sit":
			fl = Vector2(30, 0); fk = Vector2(26, -30); bl = Vector2(22, 0); bk = Vector2(20, -28)
			hip = Vector2(0, -40)
			fh = Vector2(24, 20); bh = Vector2(16, 22)
	hip.y += bob
	var sh := hip + Vector2(lean, -46)       # shoulders centre
	var neck := sh + Vector2(lean * 0.3, -4)
	var head := neck + Vector2(2 * 1.0, -16)
	var S := func(v: Vector2) -> Vector2: return Vector2(v.x * f, v.y) * sc
	var lw := limb_w * sc
	var pants := outfit.darkened(0.25)
	var dark := Color(0.78, 0.74, 0.74)
	# --- back limbs
	limb(ci, S.call(hip + Vector2(-4, 0)), S.call(bk + Vector2(0, hip.y + 72)), lw, pants * dark)
	limb(ci, S.call(bk + Vector2(0, hip.y + 72)), S.call(bl), lw * 0.9, pants * dark)
	var bsh := sh + Vector2(-tw * 0.5, 2)
	limb(ci, S.call(bsh), S.call(sh + be), lw * 0.85, (skin if shirtless or not female else outfit) * dark)
	limb(ci, S.call(sh + be), S.call(sh + bh), lw * 0.8, skin * dark)
	circle(ci, S.call(sh + bh), lw * 0.55, skin * dark)
	# --- torso
	var waist := tw * (0.7 if female else 0.85)
	var hipw := tw * (0.85 if female else 0.8)
	var torso := PackedVector2Array([S.call(sh + Vector2(-tw, 0)), S.call(sh + Vector2(tw, 0)),
		S.call(hip + Vector2(waist, -14)), S.call(hip + Vector2(hipw, 4)), S.call(hip + Vector2(-hipw, 4)), S.call(hip + Vector2(-waist, -14))])
	poly(ci, torso, skin if shirtless else outfit)
	if shirtless:
		# abs / pecs lines in outline colour for an anime look
		ci.draw_line(S.call(sh + Vector2(-tw * 0.6, 14)), S.call(sh + Vector2(0, 18)), OUTLINE, 1.5)
		ci.draw_line(S.call(sh + Vector2(tw * 0.6, 14)), S.call(sh + Vector2(0, 18)), OUTLINE, 1.5)
		ci.draw_line(S.call(sh + Vector2(0, 20)), S.call(hip + Vector2(0, -8)), OUTLINE, 1.2)
		# minimal armour: shoulder guard + belt
		poly(ci, PackedVector2Array([S.call(sh + Vector2(-tw - 4, -4)), S.call(sh + Vector2(-tw * 0.2, -6)), S.call(sh + Vector2(-tw * 0.4, 10)), S.call(sh + Vector2(-tw - 6, 12))]), accent)
	else:
		poly(ci, PackedVector2Array([S.call(sh + Vector2(-tw - 6, -4)), S.call(sh + Vector2(-tw * 0.3, -6)), S.call(sh + Vector2(-tw * 0.5, 12)), S.call(sh + Vector2(-tw - 8, 12))]), accent)
		poly(ci, PackedVector2Array([S.call(sh + Vector2(tw * 0.3, -6)), S.call(sh + Vector2(tw + 6, -4)), S.call(sh + Vector2(tw + 8, 12)), S.call(sh + Vector2(tw * 0.5, 12))]), accent)
	poly(ci, PackedVector2Array([S.call(hip + Vector2(-hipw - 1, -8)), S.call(hip + Vector2(hipw + 1, -8)), S.call(hip + Vector2(hipw + 1, 0)), S.call(hip + Vector2(-hipw - 1, 0))]), accent)
	if def.get("beads", false):
		for i in 9:
			var t := float(i) / 8.0
			var p: Vector2 = (sh + Vector2(-tw * 0.7, 2)).lerp(hip + Vector2(tw * 0.6, -14), t)
			circle(ci, S.call(p), 2.6 * sc, Color("6b3a1a"))
	# --- front legs (shorts / pants)
	limb(ci, S.call(hip + Vector2(4, 0)), S.call(fk + Vector2(0, hip.y + 72)), lw, pants)
	limb(ci, S.call(fk + Vector2(0, hip.y + 72)), S.call(fl), lw * 0.9, skin if def.get("shirtless", false) else pants)
	if pose != "kick":
		poly(ci, PackedVector2Array([S.call(fl + Vector2(-6, -4)), S.call(fl + Vector2(12, -4)), S.call(fl + Vector2(12, 2)), S.call(fl + Vector2(-6, 2))]), outfit.darkened(0.5))
	# --- head
	limb(ci, S.call(sh + Vector2(0, 2)), S.call(neck), lw * 0.9, skin)
	circle(ci, S.call(head), 14 * sc, skin)
	# anime eye (angled), brow
	var eye := head + Vector2(6, -1)
	ci.draw_line(S.call(eye + Vector2(-3, -1)), S.call(eye + Vector2(4, 1)), OUTLINE, 2.2 * sc)
	ci.draw_line(S.call(eye + Vector2(-4, -5)), S.call(eye + Vector2(5, -4)), hair.darkened(0.3), 2.0 * sc)
	if def.get("mustache", false):
		ci.draw_line(S.call(head + Vector2(4, 7)), S.call(head + Vector2(14, 9)), hair, 3.0 * sc)
		ci.draw_line(S.call(head + Vector2(4, 7)), S.call(head + Vector2(-2, 11)), hair, 3.0 * sc)
	_hair(ci, def.get("hair_style", "short"), head, hair, S, sc, ph)
	# --- front arm
	var fsh := sh + Vector2(tw * 0.5, 2)
	limb(ci, S.call(fsh), S.call(sh + fe), lw * 0.85, skin if shirtless or not female else outfit)
	limb(ci, S.call(sh + fe), S.call(sh + fh), lw * 0.8, skin)
	circle(ci, S.call(sh + fh), lw * 0.6, accent if def.get("shirtless", false) else skin) # hand wraps
	if def.get("chains", false):
		for cpos in [sh + fe.lerp(fh, 0.7), sh + be.lerp(bh, 0.7)]:
			ci.draw_arc(S.call(cpos), 6 * sc, 0, TAU, 10, Color("9a9a9a"), 2.5 * sc)
			ci.draw_line(S.call(cpos), S.call(cpos + Vector2(-4, 14 + sin(ph) * 3)), Color("8a8a8a"), 2.0 * sc)
	var weapon: String = def.get("weapon", "")
	var hand: Vector2 = S.call(sh + fh)
	match weapon:
		"spear", "glaive", "halberd":
			ci.draw_line(hand + Vector2(-30 * f, 20) * sc, hand + Vector2(50 * f, -40) * sc, OUTLINE, 6 * sc)
			ci.draw_line(hand + Vector2(-30 * f, 20) * sc, hand + Vector2(50 * f, -40) * sc, Color("6a4a2a"), 3 * sc)
			ci.draw_colored_polygon(PackedVector2Array([hand + Vector2(46 * f, -36) * sc, hand + Vector2(62 * f, -54) * sc, hand + Vector2(54 * f, -32) * sc]), Color("c8c8d0"))
		"sword":
			ci.draw_line(hand, hand + Vector2(44 * f, -30) * sc, OUTLINE, 6 * sc)
			ci.draw_line(hand, hand + Vector2(44 * f, -30) * sc, Color("d0d0d8"), 3 * sc)
		"knife", "fan":
			ci.draw_line(hand, hand + Vector2(18 * f, -10) * sc, Color("d0d0d8"), 3 * sc)
		"whip":
			ci.draw_line(hand, hand + Vector2(40 * f, 10) * sc, Color("3a2a1a"), 2 * sc)

static func _hair(ci: CanvasItem, style: String, head: Vector2, col: Color, S: Callable, sc: float, ph: float) -> void:
	match style:
		"helmet":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-16, 2)), S.call(head + Vector2(-14, -12)), S.call(head + Vector2(0, -20)), S.call(head + Vector2(14, -12)), S.call(head + Vector2(16, 0)), S.call(head + Vector2(10, -4)), S.call(head + Vector2(-10, -2))]), Color("6d6f73"))
		"shaved":
			ci.draw_arc(S.call(head), 14 * sc, PI * 1.05, PI * 1.95, 12, col, 3 * sc)
		"short":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-16, 4)), S.call(head + Vector2(-14, -12)), S.call(head + Vector2(-4, -20)), S.call(head + Vector2(10, -18)), S.call(head + Vector2(18, -8)), S.call(head + Vector2(8, -10)), S.call(head + Vector2(2, -6)), S.call(head + Vector2(-8, -4))]), col)
		"undercut":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-10, -10)), S.call(head + Vector2(0, -20)), S.call(head + Vector2(14, -16)), S.call(head + Vector2(12, -8)), S.call(head + Vector2(-6, -6))]), col)
			circle(ci, S.call(head + Vector2(-16, -12)), 5 * sc, col)  # tied bun
		"topknot":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-15, 2)), S.call(head + Vector2(-12, -12)), S.call(head + Vector2(2, -18)), S.call(head + Vector2(15, -10)), S.call(head + Vector2(6, -8)), S.call(head + Vector2(-6, -4))]), col)
			circle(ci, S.call(head + Vector2(-2, -22)), 6 * sc, col)
		"bun":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-16, 6)), S.call(head + Vector2(-14, -12)), S.call(head + Vector2(2, -18)), S.call(head + Vector2(16, -8)), S.call(head + Vector2(6, -8)), S.call(head + Vector2(-8, -2))]), col)
			circle(ci, S.call(head + Vector2(-14, -14)), 8 * sc, col)
		"bob":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-18, 12)), S.call(head + Vector2(-16, -12)), S.call(head + Vector2(0, -20)), S.call(head + Vector2(16, -10)), S.call(head + Vector2(16, 4)), S.call(head + Vector2(8, -8)), S.call(head + Vector2(-6, -6)), S.call(head + Vector2(-8, 12))]), col)
		"ponytail":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-16, 4)), S.call(head + Vector2(-14, -12)), S.call(head + Vector2(2, -19)), S.call(head + Vector2(16, -8)), S.call(head + Vector2(6, -8)), S.call(head + Vector2(-8, -2))]), col)
			poly(ci, PackedVector2Array([S.call(head + Vector2(-14, -10)), S.call(head + Vector2(-34, 6 + sin(ph) * 3)), S.call(head + Vector2(-38, 26 + sin(ph) * 4)), S.call(head + Vector2(-20, 4))]), col)
		"braids":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-16, 4)), S.call(head + Vector2(-14, -12)), S.call(head + Vector2(2, -19)), S.call(head + Vector2(16, -8)), S.call(head + Vector2(6, -8)), S.call(head + Vector2(-8, -2))]), col)
			for i in 4:
				circle(ci, S.call(head + Vector2(-14, 8 + i * 8)), 4 * sc, col)
				circle(ci, S.call(head + Vector2(8, 10 + i * 8)), 3.5 * sc, col)
		"long":
			poly(ci, PackedVector2Array([S.call(head + Vector2(-17, 6)), S.call(head + Vector2(-15, -12)), S.call(head + Vector2(2, -20)), S.call(head + Vector2(17, -8)), S.call(head + Vector2(8, -8)), S.call(head + Vector2(-4, -4)), S.call(head + Vector2(-10, 8)), S.call(head + Vector2(-14, 44 + sin(ph) * 3)), S.call(head + Vector2(-26, 46 + sin(ph) * 4)), S.call(head + Vector2(-24, 10))]), col)
		_:
			circle(ci, S.call(head + Vector2(0, -8)), 10 * sc, col)
