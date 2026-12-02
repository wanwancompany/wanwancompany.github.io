extends Node
## Dev-only: `godot -- --autotest=Stage --shots=/tmp/x` jumps to a scene, simulates input and saves screenshots.
## Inactive unless the --autotest user argument is passed (never on the web build).

var scene := ""
var out := "/tmp/rf"
var t := 0.0
var shots := [1.0, 3.0, 6.0, 9.0, 12.0, 18.0, 25.0, 35.0]
var shot_i := 0
var setup := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			scene = a.split("=")[1]
		elif a.begins_with("--shots="):
			out = a.split("=")[1]
		elif a.begins_with("--setup="):
			setup = a.split("=")[1]
	if scene == "":
		set_process(false)
		return
	GameState.new_game()
	if setup == "romance":
		var r := GameState.rel("npc_malai")
		r.affection = 70; r.status = "dating"; r.has_consented = true
		GameState.scene_request = {"location": "inn_room", "partner": "npc_malai"}
		GameState.companions.append({"id": "x", "base": "f_soldier_bob", "name": "Rebel Blade (Bob)", "gender": "f", "source": "captive"})
	if setup == "boss":
		GameState.current_stage = "stage1"
	if setup in ["stage1", "stage2", "stage3"]:
		GameState.current_stage = setup
	GameState.goto(scene)

func _process(delta: float) -> void:
	t += delta
	var cs := get_tree().current_scene
	if scene == "Stage" and cs and cs.has_method("player"):
		var p = cs.player()
		if p:
			if setup == "boss" and t < 0.2:
				cs.wave_i = cs.data.waves.size()
				for h in cs.heroes:
					h.position.x = 3000
				p.mana = 100
			var phase := int(t * 2.0) % 6
			Input.action_release("move_right")
			Input.action_release("punch")
			Input.action_release("kick")
			if phase < 2 and cs._alive_foes() == 0:
				Input.action_press("move_right")
			elif phase < 5:
				Input.action_press("punch" if int(t * 6) % 2 == 0 else "kick")
				p.position.y = move_toward(p.position.y, 580.0, 4.0)
			if int(t) % 4 == 3 and p.mana >= 30:
				cs.try_special(p, p.mana >= 100)
	if scene == "Story" and cs and ("i" in cs):
		var want := mini(int(t / 4.0), 3)
		if int(cs.i) != want:
			cs.i = want
			if cs.has_method("_show"):
				cs._show()
			if "chars" in cs:
				cs.chars = 9999.0
	if scene == "Village" and cs and cs.get("pause"):
		if t > 0.8 and t < 0.9 and not cs.pause.visible:
			cs.pause.open(); cs.pause.show_activities()
		if t > 2.5 and t < 2.6:
			cs.pause.show_relationships()
		if t > 5.0 and t < 5.1:
			cs.pause.close(); cs._open_dialog(GameData.npcs["npc_malai"])
	if scene == "ScenePlayer" and cs and cs.has_method("_set_pose"):
		var want := mini(int(t / 2.5), 4)
		if cs.pose_i != want:
			cs._set_pose(want)
	if shot_i < shots.size() and t >= shots[shot_i]:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%s_%d.png" % [out, scene, shot_i])
		shot_i += 1
		if shot_i >= shots.size():
			get_tree().quit()
