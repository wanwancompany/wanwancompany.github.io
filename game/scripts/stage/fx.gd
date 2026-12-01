class_name Fx
extends Node2D
## Lightweight one-shot effects: rings, flashes, projectiles, beams, gibs, damage numbers.

var kind := "ring"
var life := 0.5
var t := 0.0
var color := Color.WHITE
var radius := 100.0
var vel := Vector2.ZERO
var vz := 0.0
var z := 0.0
var spin := 0.0
var text := ""
var size := 10.0
var on_tick: Callable

func _process(delta: float) -> void:
	t += delta
	match kind:
		"gib":
			position.x += vel.x * delta
			position.y += vel.y * delta * 0.3
			vz -= 1400.0 * delta
			z = max(0.0, z + vz * delta)
			if z == 0.0:
				vel *= 0.85
				vz = abs(vz) * 0.3 if abs(vz) > 80.0 else 0.0
			rotation += spin * delta * (1.0 if z > 0.0 else 0.1)
		"projectile":
			position += vel * delta
			if on_tick.is_valid():
				on_tick.call(self)
		"text":
			position.y -= 50.0 * delta
	if t >= life:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := t / life
	match kind:
		"ring":
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.35))
			draw_arc(Vector2.ZERO, radius * (0.3 + k), 0, TAU, 48, Color(color, 1.0 - k), 10.0 * (1.0 - k) + 2.0)
		"flash":
			draw_rect(Rect2(-2000, -2000, 4000, 4000), Color(color, 0.5 * (1.0 - k)))
		"projectile":
			draw_circle(Vector2(0, -90), 18.0, Color(color, 0.4))
			draw_circle(Vector2(0, -90), 11.0, color)
			draw_circle(Vector2(0, -90), 5.0, Color.WHITE)
		"beam":
			var w := 26.0 * (1.0 - k)
			draw_rect(Rect2(-w * 0.5, -720, w, 720), Color(color, 0.8 * (1.0 - k)))
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.35))
			draw_circle(Vector2.ZERO, 40.0 * (1.0 - k) + 10.0, Color(color, 0.5))
		"gib":
			draw_set_transform(Vector2(0, -z), rotation, Vector2.ONE)
			var a := 1.0 if k < 0.7 else (1.0 - k) / 0.3
			var pts := PackedVector2Array([Vector2(-size, -size * 0.6), Vector2(size, -size * 0.8), Vector2(size * 0.7, size * 0.7), Vector2(-size * 0.8, size * 0.5)])
			draw_colored_polygon(pts, Color(color, a))
			pts.append(pts[0])
			draw_polyline(pts, Color(UI.INK, a), 2.0)
			draw_circle(Vector2(size * 0.6, 0), size * 0.35, Color(0.55, 0.05, 0.05, a))
		"text":
			draw_string(ThemeDB.fallback_font, Vector2(-40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 80, int(size), Color(color, 1.0 - k * k))
