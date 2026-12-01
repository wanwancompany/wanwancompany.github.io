class_name Backdrop
extends Node2D
## Procedural parallax layer art (gothic, semi-Asian: Thai/Myanmar/Chinese silhouettes).
## Owner art: res://assets/backgrounds/<stage_id>_<layer>.(png|jpg) (per stage) or <theme>_<layer>.png,
## 720 px tall, tiles horizontally (the parallax layer mirrors at the texture width). It replaces the
## procedural layer automatically. A stage with its own "sky" painting hides the procedural "far" layer.

var layer_name := "far"
var pal: Dictionary = {}
var theme := "thai"
var tile_w := 1600.0
var seed_ := 1
var stage_id := ""
var tex_w := 0.0

static func find_tex(sid: String, th: String, layer: String) -> String:
	for base in [sid, th]:
		if base == "":
			continue
		for ext in ["png", "jpg"]:
			var p := "res://assets/backgrounds/%s_%s.%s" % [base, layer, ext]
			if ResourceLoader.exists(p):
				return p
	return ""

func col(k: String) -> Color:
	return Color.from_string(pal.get(k, "#333333"), Color.MAGENTA)

func _ready() -> void:
	if layer_name == "far" and stage_id != "" and find_tex(stage_id, "", "sky") != "":
		visible = false  # the stage's sky painting already contains its distant scenery
		return
	var p := find_tex(stage_id, theme, layer_name)
	if p != "":
		var s := Sprite2D.new()
		s.texture = load(p)
		s.centered = false
		add_child(s)
		tex_w = s.texture.get_width()
		set_meta("textured", true)

func _draw() -> void:
	if has_meta("textured"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ink := UI.INK
	match layer_name:
		"sky":
			var top := col("sky_top")
			var bot := col("sky_bottom")
			for i in 24:
				var y := i * 20.0
				draw_rect(Rect2(0, y, tile_w, 21), top.lerp(bot, float(i) / 23.0))
			draw_circle(Vector2(1100, 140), 80, Color(col("moon"), 0.25))
			draw_circle(Vector2(1100, 140), 60, col("moon"))
			draw_circle(Vector2(1125, 125), 52, Color(col("sky_top"), 0.35))
			for i in 40:
				draw_circle(Vector2(rng.randf() * tile_w, rng.randf() * 240), rng.randf() * 1.6, Color(1, 0.9, 0.8, 0.6))
		"far":
			var c := col("far")
			var pts := PackedVector2Array([Vector2(0, 460)])
			var x := 0.0
			while x <= tile_w:
				pts.append(Vector2(x, 300 + sin(x * 0.006) * 40 + rng.randf() * 30))
				x += 80
			pts.append(Vector2(tile_w, 460))
			draw_colored_polygon(pts, c)
			for i in 4:
				_pagoda(Vector2(200 + i * 400 + rng.randf() * 100, 360), 0.8 + rng.randf() * 0.5, c.darkened(0.2))
		"mid":
			var c2 := col("mid")
			draw_rect(Rect2(0, 400, tile_w, 80), c2)
			for i in 9:
				var bx := i * 180.0 + rng.randf() * 60
				if theme == "chinese":
					_gate(Vector2(bx, 420), c2)
				else:
					_palm(Vector2(bx, 420), c2, rng)
			for i in 5:
				var lx := 120 + i * 320.0
				draw_line(Vector2(lx, 420), Vector2(lx, 300), ink, 3)
				draw_circle(Vector2(lx, 300), 10, Color("d06a2a"))
				draw_circle(Vector2(lx, 300), 18, Color(1, 0.5, 0.2, 0.18))
		"fore":
			var c3 := col("fore")
			for i in 6:
				var fx := i * 280.0 + rng.randf() * 80
				# tall grass tufts and broken posts that slide past faster than the play lane
				for g in 7:
					var gx := fx + g * 9.0
					draw_line(Vector2(gx, 720), Vector2(gx + rng.randf_range(-14, 14), 640 - rng.randf() * 50), c3, 5)
				if i % 2 == 0:
					draw_rect(Rect2(fx + 90, 560, 26, 180), c3)
					draw_rect(Rect2(fx + 84, 556, 38, 10), ink)

func _pagoda(base: Vector2, s: float, c: Color) -> void:
	for t in 5:
		var w := (60.0 - t * 10.0) * s
		var y := base.y - t * 26.0 * s
		draw_colored_polygon(PackedVector2Array([Vector2(base.x - w, y), Vector2(base.x + w, y), Vector2(base.x + w * 0.6, y - 20 * s), Vector2(base.x - w * 0.6, y - 20 * s)]), c)
	draw_line(Vector2(base.x, base.y - 130 * s), Vector2(base.x, base.y - 190 * s), c, 4)

func _palm(base: Vector2, c: Color, rng: RandomNumberGenerator) -> void:
	var h := 120.0 + rng.randf() * 60
	draw_line(base, base + Vector2(10, -h), c, 8)
	for a in 6:
		var ang := -PI * 0.5 + (a - 2.5) * 0.45
		draw_line(base + Vector2(10, -h), base + Vector2(10, -h) + Vector2(cos(ang), sin(ang) + 0.6) * 60, c, 5)

func _gate(base: Vector2, c: Color) -> void:
	draw_rect(Rect2(base.x, base.y - 140, 12, 140), c)
	draw_rect(Rect2(base.x + 90, base.y - 140, 12, 140), c)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 30, base.y - 140), Vector2(base.x + 132, base.y - 140), Vector2(base.x + 116, base.y - 160), Vector2(base.x - 14, base.y - 160)]), c)
