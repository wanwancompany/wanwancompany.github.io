class_name PauseMenu
extends CanvasLayer
## Esc / P pause menu: Party, Companions, Relationships, Activities, Save/Load.

var root: Control
var content: VBoxContainer
var host: Node
var status_label: Label

func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dimmer := ColorRect.new()
	dimmer.color = Color(0, 0, 0, 0.6)
	dimmer.size = Vector2(1280, 720)
	root.add_child(dimmer)
	root.add_child(UI.panel(Vector2(40, 40), Vector2(1200, 640)))
	var title := UI.label("PAUSED - RAGE & FURY", 30, UI.GOLD)
	title.position = Vector2(70, 56)
	root.add_child(title)
	var tabs := UI.vbox(Vector2(70, 110), 8)
	root.add_child(tabs)
	for t in [["Resume", close], ["Party", show_party], ["Companions", show_companions], ["Relationships", show_relationships],
			["Activities", show_activities], ["Save Game", do_save], ["Load Game", do_load], ["World Map", func(): GameState.goto("WorldMap")], ["Title Screen", func(): GameState.goto("Title")]]:
		tabs.add_child(UI.button(t[0], t[1], 20))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(320, 110)
	scroll.size = Vector2(890, 520)
	root.add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(870, 0)
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	status_label = UI.label("", 18, UI.GOLD)
	status_label.position = Vector2(320, 640)
	root.add_child(status_label)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()

func open() -> void:
	if host and host.get("frozen"):
		return
	visible = true
	get_tree().paused = true
	show_party()

func close() -> void:
	visible = false
	get_tree().paused = false

func _clear() -> void:
	for c in content.get_children():
		c.queue_free()
	status_label.text = ""

func _row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	content.add_child(h)
	return h

func show_party() -> void:
	_clear()
	content.add_child(UI.label("Party - one fights, three support. Tab or click a portrait to switch in battle.", 18))
	for i in GameState.party.size():
		var d: Dictionary = GameData.hero(GameState.party[i])
		var h := _row()
		var p := Portrait.new(d)
		p.selected = i == GameState.active_hero
		h.add_child(p)
		var v := VBoxContainer.new()
		v.add_child(UI.label("%s - %s%s" % [d.name, d.title, "  (LEADER)" if i == GameState.active_hero else ""], 20, UI.GOLD))
		v.add_child(UI.label(d.desc, 15))
		v.add_child(UI.label("HP %d  Mana %d  Power %d   Special: %s (%d)   Ultimate: %s (%d)" % [d.hp, d.mana, d.power, d.special.name, d.special.cost, d.ultimate.name, d.ultimate.cost], 15))
		var idx := i
		v.add_child(UI.button("Set as leader", func():
			GameState.active_hero = idx
			if host and host.has_method("switch_to"):
				host.switch_to(idx)
			show_party(), 16))
		h.add_child(v)

func show_companions() -> void:
	_clear()
	content.add_child(UI.label("Companions - defeated soldiers and bosses who chose to join you. They fight as AI helpers (max 2 deployed).", 18))
	if GameState.companions.is_empty():
		content.add_child(UI.label("No companions yet. Defeated foes sometimes yield - press E next to them to recruit.", 16))
	for c in GameState.companions.duplicate():
		var d: Dictionary = GameData.enemies.get(c.base, GameData.bosses.get(c.base, {}))
		var h := _row()
		h.add_child(Portrait.new(d))
		h.add_child(UI.label("%s  [%s]" % [c.name, "former boss" if c.source == "boss" else "recruited soldier"], 18))
		var cc: Dictionary = c
		h.add_child(UI.button("Dismiss", func():
			GameState.companions.erase(cc)
			show_companions(), 16))

func show_relationships() -> void:
	_clear()
	content.add_child(UI.label("Relationships - affection rises by talking, gifts, flirting and dates. Partners may say no.", 18))
	for id in GameData.npcs.keys():
		var n: Dictionary = GameData.npcs[id]
		var r: Dictionary = GameState.rel(id)
		var h := _row()
		h.add_child(Portrait.new(n, Vector2(72, 72)))
		var v := VBoxContainer.new()
		v.add_child(UI.label("%s - %s (%s)" % [n.name, n.role, GameData.world_node(n.village).get("name", n.village)], 18, UI.GOLD))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = r.affection
		bar.custom_minimum_size = Vector2(300, 16)
		bar.show_percentage = false
		v.add_child(bar)
		v.add_child(UI.label("Affection %d (%s)   Status: %s%s" % [r.affection, GameState.affection_label(id), String(r.status).capitalize(), "   - has agreed to private time" if r.has_consented else ""], 15))
		h.add_child(v)
		if r.status in [GameState.STATUS_DATING, GameState.STATUS_MARRIED]:
			var nid: String = id
			h.add_child(UI.button("Break up" if r.status == GameState.STATUS_DATING else "Divorce", func():
				var rr := GameState.rel(nid)
				rr.status = GameState.STATUS_EX
				rr.has_consented = false
				rr.affection = max(0, int(rr.affection) - 40)
				show_relationships(), 16))

func show_activities() -> void:
	_clear()
	content.add_child(UI.label("Activities - private time with a partner who has agreed. Pick a location, then a silhouette.", 18))
	content.add_child(UI.label("Only dating/married partners who said yes appear. Captives, hostages and recruited prisoners never do.", 14, Color("c8b090")))
	var partners := GameState.consenting_partners()
	for loc in GameData.activities.get("locations", []):
		content.add_child(UI.label(loc.name, 20, UI.GOLD))
		var h := _row()
		if partners.is_empty():
			var ghost := Portrait.new({"id": "", "colors": {}}, Vector2(72, 72))
			ghost.silhouette = true
			h.add_child(ghost)
			h.add_child(UI.label("No one yet - date someone in a village and ask if she'd like private time.", 15))
			continue
		for pid in partners:
			var p := Portrait.new(GameData.npcs[pid], Vector2(72, 72))
			p.silhouette = true
			p.tooltip_text = GameData.npcs[pid].name
			p.tag = {"location": loc.id, "partner": pid}
			p.clicked.connect(func(pp: Portrait):
				GameState.scene_request = pp.tag
				GameState.scene_return = get_tree().current_scene.scene_file_path.get_file().get_basename()
				GameState.goto("ScenePlayer"))
			h.add_child(p)

func do_save() -> void:
	status_label.text = "Game saved." if GameState.save_game() else "Save failed!"

func do_load() -> void:
	if GameState.load_game():
		GameState.goto("WorldMap")
	else:
		status_label.text = "No save found."
