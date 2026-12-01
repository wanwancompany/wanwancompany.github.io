class_name Portrait
extends Control
## Framed character portrait. Uses res://assets/portraits/<id>.png when present.
## silhouette = true draws a dark "shadow icon" (used by the Activities list).

signal clicked(p: Portrait)

var def: Dictionary = {}
var silhouette := false
var selected := false
var dim := false
var tex: Texture2D = null
var tag: Variant = null
var pose := "idle"
var full_body := false

func _init(d: Dictionary = {}, sz := Vector2(96, 96)) -> void:
	def = d
	custom_minimum_size = sz
	size = sz
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var p := "res://assets/portraits/%s.png" % d.get("id", "")
	if ResourceLoader.exists(p):
		tex = load(p)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("1e1010") if not silhouette else Color("2a1c1c"))
	var tint := Color.WHITE
	if silhouette:
		tint = Color(0.12, 0.07, 0.06)
	elif dim:
		tint = Color(0.45, 0.4, 0.4)
	if tex and not silhouette:
		draw_texture_rect(tex, r, false, tint)
	else:
		var sc := size.x / 96.0 * 0.95
		var origin := Vector2(size.x * 0.45, size.y * 1.75)
		if full_body:
			sc = size.y / 200.0
			origin = Vector2(size.x * 0.5, size.y * 0.93)
		draw_set_transform(origin, 0, Vector2.ONE)
		CharPainter.paint(self, def, pose, int(Time.get_ticks_msec() / 90) % 8 if full_body else 0, 1, sc, tint)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_rect(r, UI.GOLD if selected else UI.INK, false, 3.0 if selected else 2.0)
