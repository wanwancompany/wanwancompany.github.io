extends Node2D
## 18+ age confirmation. Shown before anything else.

func _ready() -> void:
	var ui := UI.layer(self)
	var bg := ColorRect.new()
	bg.color = Color("140a0a")
	bg.size = Vector2(1280, 720)
	ui.add_child(bg)
	ui.add_child(UI.panel(Vector2(290, 140), Vector2(700, 440)))
	var t := UI.label("RAGE & FURY", 54, UI.GOLD)
	t.position = Vector2(440, 170)
	ui.add_child(t)
	var w := UI.label("ADULTS ONLY (18+)", 30, Color("e04040"))
	w.position = Vector2(500, 250)
	ui.add_child(w)
	var txt := UI.label("This game contains graphic violence, blood, gore,\nmature themes and adult relationship content.\nAll characters are adults (18+). By entering you confirm\nyou are at least 18 years old and that viewing such\ncontent is legal where you live.", 18)
	txt.position = Vector2(330, 300)
	ui.add_child(txt)
	var enter := UI.button("I am 18 or older - Enter", func():
		GameState.age_confirmed = true
		GameState.goto("Preload"))
	enter.position = Vector2(370, 480)
	enter.custom_minimum_size = Vector2(300, 48)
	ui.add_child(enter)
	var leave := UI.button("Leave", _leave)
	leave.position = Vector2(700, 480)
	ui.add_child(leave)

func _leave() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href='about:blank'")
	else:
		get_tree().quit()
