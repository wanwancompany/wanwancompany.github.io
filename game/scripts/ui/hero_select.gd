extends Node2D
## Choose which of the four heroes you control first (the other three become AI support).

var sel := 0
var cards: Array[Portrait] = []
var desc: Label

func _ready() -> void:
	sel = GameState.active_hero
	var ui := UI.layer(self)
	var bg := ColorRect.new()
	bg.color = Color("1a0c0e")
	bg.size = Vector2(1280, 720)
	ui.add_child(bg)
	var t := UI.label("CHOOSE YOUR LEADER", 40, UI.GOLD)
	t.position = Vector2(420, 40)
	ui.add_child(t)
	for i in GameData.heroes.size():
		var p := Portrait.new(GameData.heroes[i], Vector2(260, 340))
		p.pose = "idle"
		p.full_body = true
		p.position = Vector2(60 + i * 295, 110)
		p.tag = i
		p.clicked.connect(func(pp: Portrait):
			if sel == int(pp.tag):
				_go()
			sel = int(pp.tag)
			_refresh())
		ui.add_child(p)
		cards.append(p)
		var n := UI.label(GameData.heroes[i].name, 22, UI.GOLD)
		n.position = Vector2(70 + i * 295, 456)
		ui.add_child(n)
	desc = UI.label("", 18)
	desc.position = Vector2(60, 500)
	ui.add_child(desc)
	var b := UI.button("Begin the Hunt", _go)
	b.position = Vector2(530, 630)
	ui.add_child(b)
	_refresh()

func _refresh() -> void:
	for i in cards.size():
		cards[i].selected = i == sel
		cards[i].queue_redraw()
	var h: Dictionary = GameData.heroes[sel]
	desc.text = "%s - %s\n%s\nSpecial: %s (%d mana)   Ultimate: %s (%d mana)\nHP %d   Mana %d   Power %d   Speed %d" % [h.name, h.title, h.desc, h.special.name, h.special.cost, h.ultimate.name, h.ultimate.cost, h.hp, h.mana, h.power, h.speed]

func _process(_d: float) -> void:
	for c in cards:
		c.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("move_left"):
		sel = (sel + 3) % 4
		_refresh()
	elif e.is_action_pressed("move_right"):
		sel = (sel + 1) % 4
		_refresh()
	elif e.is_action_pressed("interact"):
		_go()

func _go() -> void:
	GameState.active_hero = sel
	GameState.goto("WorldMap")
