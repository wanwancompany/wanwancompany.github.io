extends Node2D
## Full-screen story slides. Owner art: res://assets/story/slide_<n>.png (1280x720) replaces the painted placeholder.

var i := 0
var chars := 0.0
var title_l: Label
var text_l: Label
var tex: Texture2D

func _ready() -> void:
	var ui := UI.layer(self, 5)
	var bar := ColorRect.new()
	bar.color = Color(0.05, 0.02, 0.02, 0.8)
	bar.position = Vector2(0, 540)
	bar.size = Vector2(1280, 180)
	ui.add_child(bar)
	title_l = UI.label("", 34, UI.GOLD)
	title_l.position = Vector2(60, 552)
	ui.add_child(title_l)
	text_l = UI.label("", 20)
	text_l.position = Vector2(60, 600)
	text_l.size = Vector2(1160, 100)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	ui.add_child(text_l)
	var skip := UI.label("Click / Space: next     Esc: skip", 14, Color("b0a090"))
	skip.position = Vector2(1000, 520)
	ui.add_child(skip)
	_show()

func _show() -> void:
	var s: Dictionary = GameData.story[i]
	title_l.text = s.title
	text_l.text = s.text
	text_l.visible_characters = 0
	chars = 0.0
	var p := "res://assets/story/slide_%d.png" % (i + 1)
	tex = load(p) if ResourceLoader.exists(p) else null
	queue_redraw()

func _process(delta: float) -> void:
	chars += delta * 60.0
	text_l.visible_characters = int(chars)
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		GameState.goto("Title")
	elif e.is_action_pressed("jump") or e.is_action_pressed("interact") or (e is InputEventMouseButton and e.pressed):
		if text_l.visible_characters < text_l.text.length():
			chars = 9999
		elif i < GameData.story.size() - 1:
			i += 1
			_show()
		else:
			GameState.goto("Title")

func _draw() -> void:
	if tex:
		draw_texture_rect(tex, Rect2(0, 0, 1280, 720), false)
		return
	var t := Time.get_ticks_msec() / 1000.0
	var scene: String = GameData.story[i].scene
	for k in 36:
		draw_rect(Rect2(0, k * 20, 1280, 21), Color("1a0c14").lerp(Color("8a2a1e"), k / 35.0))
	draw_circle(Vector2(980, 170), 110, Color(1, 0.3, 0.2, 0.15))
	draw_circle(Vector2(980, 170), 80, Color("e05a3a"))
	# temple skyline silhouettes
	var c := Color("1a0a0e")
	for k in 7:
		var bx := k * 200.0 + 40
		var h := 160.0 + (k * 53 % 90)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, 560), Vector2(bx + 60, 560 - h), Vector2(bx + 120, 560)]), c)
		draw_rect(Rect2(bx + 56, 560 - h - 60, 8, 60), c)
	draw_rect(Rect2(0, 540, 1280, 180), c)
	match scene:
		"fire":
			for k in 30:
				var fx := fmod(k * 97.0, 1280.0)
				var fy := 540.0 - fmod(t * 60.0 + k * 37.0, 300.0)
				draw_circle(Vector2(fx, fy), 3, Color(1, 0.6, 0.2, 0.8))
		"heroes", "oath":
			for h in GameData.heroes.size():
				draw_set_transform(Vector2(260 + h * 250, 520), 0, Vector2.ONE)
				CharPainter.paint(self, GameData.heroes[h], "idle" if scene == "heroes" else "special", int(t * 10.0) % 8, 1 if h < 2 else -1, 2.0)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"title":
			draw_string(ThemeDB.fallback_font, Vector2(0, 330), "RAGE & FURY", HORIZONTAL_ALIGNMENT_CENTER, 1280, 96, UI.GOLD)
