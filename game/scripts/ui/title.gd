extends Node2D
## Title / main menu.

func _ready() -> void:
	var ui := UI.layer(self)
	var t := UI.label("RAGE & FURY", 80, UI.GOLD)
	t.position = Vector2(80, 120)
	ui.add_child(t)
	var st := UI.label("Four warriors. One rebellion. No mercy.", 22, Color("e0a090"))
	st.position = Vector2(90, 230)
	ui.add_child(st)
	var v := UI.vbox(Vector2(90, 300), 12)
	ui.add_child(v)
	var nb := UI.button("New Game", func():
		GameState.new_game()
		GameState.goto("HeroSelect"))
	v.add_child(nb)
	var lb := UI.button("Load Game", func():
		if GameState.load_game():
			GameState.goto("WorldMap"))
	lb.disabled = not GameState.has_save()
	v.add_child(lb)
	v.add_child(UI.button("Story", func(): GameState.goto("Story")))
	var info := UI.label(GameState.save_info(), 16, Color("b0a090"))
	v.add_child(info)
	nb.grab_focus()
	var ver := UI.label("v0.1 core prototype - placeholder art", 14, Color("806a5a"))
	ver.position = Vector2(20, 690)
	ui.add_child(ver)

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("160a0c"))
	draw_circle(Vector2(980, 200), 120, Color(1, 0.3, 0.2, 0.12))
	draw_circle(Vector2(980, 200), 90, Color("c84a32"))
	for k in 5:
		var bx := 640 + k * 130.0
		draw_colored_polygon(PackedVector2Array([Vector2(bx, 640), Vector2(bx + 50, 420 - k % 2 * 60), Vector2(bx + 100, 640)]), Color("200c10"))
	draw_rect(Rect2(600, 600, 680, 120), Color("200c10"))
	for h in GameData.heroes.size():
		draw_set_transform(Vector2(700 + h * 150, 640), 0, Vector2.ONE)
		CharPainter.paint(self, GameData.heroes[h], "idle", int(t * 10.0 + h) % 8, -1 if h % 2 else 1, 1.6)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _process(_d: float) -> void:
	queue_redraw()
