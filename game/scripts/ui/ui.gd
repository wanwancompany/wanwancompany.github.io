class_name UI
extends RefCounted
## Small helpers to build the gothic UI in code (no external art needed).

const GOLD := Color("d4a531")
const BLOOD := Color("8a1a1a")
const INK := Color("2b160c")      # dark-brown outline colour used everywhere instead of black
const PAPER := Color("f0e2c8")
const PANEL := Color(0.10, 0.06, 0.06, 0.92)

static func layer(parent: Node, z := 10) -> Control:
	var cl := CanvasLayer.new()
	cl.layer = z
	parent.add_child(cl)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(root)
	return root

static func label(text: String, size := 20, color := PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6)
	return l

static func button(text: String, cb: Callable, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(220, 44)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a1414")
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	var hov := sb.duplicate()
	hov.bg_color = Color("6a1e1e")
	var dis := sb.duplicate()
	dis.bg_color = Color("241414")
	dis.border_color = Color("5a4a30")
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_stylebox_override("focus", hov)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_disabled_color", Color("7a6a5a"))
	b.pressed.connect(cb)
	return b

static func panel(pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", sb)
	return p

static func vbox(pos: Vector2, sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = pos
	v.add_theme_constant_override("separation", sep)
	return v
