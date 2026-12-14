extends Node
## 截图工具（需要显示器，非 headless）：godot --path . res://tests/screenshot.tscn -- <输出目录>

var out := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Gallery.path = "user://test_persistent.json"
	_run.call_deferred()


func _shot(name: String, frames: int = 40) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


func _run() -> void:
	var menu: Node = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await _shot("01_menu", 90)
	menu.call("_new_game")
	await _shot("01b_new_game", 40)
	menu.call("_load")
	await _shot("01c_load", 40)
	menu.queue_free()
	GameState.new_game("周远")
	var game: Node = load("res://scenes/world/game.tscn").instantiate()
	add_child(game)
	await _shot("02_intro_dialogue", 120)
	while DialogueManager.active:
		DialogueManager.next()
		await get_tree().process_frame
	await _shot("03_apartment")
	game.call("_dock", "map")
	await _shot("04_map")
	for mp in game.find_children("*", "MapPanel", true, false):
		mp.call("_select", "cafe")
		mp.call("_preview_period", 3)
	await _shot("04b_map_cafe_night", 10)
	game.call("_close_panel")
	TimeManager.minutes = 10 * 60
	game.call("_travel", "cafe")
	await _shot("05_cafe_event", 150)
	var n := 0
	while DialogueManager.active and n < 6:
		n += 1
		DialogueManager.next()
		await get_tree().process_frame
	await _shot("06_cafe_dialogue", 60)
	while DialogueManager.active:
		if DialogueManager.has_pending_choices():
			DialogueManager.choose(0)
		else:
			DialogueManager.next()
		await get_tree().process_frame
	await _shot("07_cafe")
	game.call("_open_phone", "home")
	await _shot("08_phone")
	game.phone.close()
	game.call("_dock", "chars")
	await _shot("09_chars")
	game.call("_dock", "save")
	await _shot("10_save")
	DirAccess.remove_absolute("user://test_persistent.json")
	get_tree().quit()
