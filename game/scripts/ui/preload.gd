extends Node2D
## Preload / loading screen. Loads data and any owner art present in res://assets so later scenes don't hitch.

var bar: ProgressBar
var tip: Label
var queue: Array = []
var total := 1
var done := false

func _ready() -> void:
	var ui := UI.layer(self)
	var bg := ColorRect.new()
	bg.color = Color("120808")
	bg.size = Vector2(1280, 720)
	ui.add_child(bg)
	var t := UI.label("RAGE & FURY", 64, UI.GOLD)
	t.position = Vector2(420, 230)
	ui.add_child(t)
	bar = ProgressBar.new()
	bar.position = Vector2(340, 400)
	bar.size = Vector2(600, 24)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI.BLOOD
	bar.add_theme_stylebox_override("fill", fill)
	ui.add_child(bar)
	tip = UI.label("Loading...", 18)
	tip.position = Vector2(340, 440)
	ui.add_child(tip)
	GameData.load_all()
	for dir in ["res://assets/sprites", "res://assets/portraits", "res://assets/backgrounds", "res://assets/story"]:
		var d := DirAccess.open(dir)
		if d:
			for f in d.get_files():
				if f.ends_with(".png") or f.ends_with(".png.import"):
					queue.append(dir + "/" + f.trim_suffix(".import"))
	total = max(1, queue.size())

var t_acc := 0.0
func _process(delta: float) -> void:
	t_acc += delta
	if not queue.is_empty():
		var p: String = queue.pop_back()
		if ResourceLoader.exists(p):
			load(p)
	var real := 1.0 - float(queue.size()) / float(total)
	bar.value = min(real, t_acc / 1.5) * 100.0
	if bar.value >= 100.0 and not done:
		done = true
		tip.text = "Click or press any key to begin"
	elif not done:
		tip.text = ["Sharpening glaives...", "Lighting temple lanterns...", "Counting prayer beads...", "Rebels are gathering..."][int(t_acc * 2.0) % 4]

func _unhandled_input(e: InputEvent) -> void:
	if done and (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed():
		GameState.goto("Story")
