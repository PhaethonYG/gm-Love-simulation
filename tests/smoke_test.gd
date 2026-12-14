extends Node
## 冒烟测试：实际加载主菜单与游戏场景，跑若干帧并模拟常用操作，捕获运行时错误。
## 运行：godot --headless --path . res://tests/smoke_test.tscn

func _ready() -> void:
	Gallery.path = "user://test_persistent.json"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var menu: Node = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(30)
	print("[smoke] 主菜单加载完成")
	menu.queue_free()
	await _frames(2)

	GameState.new_game("冒烟")
	var game: Node = load("res://scenes/world/game.tscn").instantiate()
	add_child(game)
	await _frames(60)
	print("[smoke] 游戏场景加载完成")
	# 跳过开场对话
	var guard := 0
	while DialogueManager.active and guard < 200:
		guard += 1
		if DialogueManager.has_pending_choices():
			DialogueManager.choose(0)
		else:
			DialogueManager.next()
		await _frames(1)
	print("[smoke] 开场对话结束")
	for k in ["map", "phone", "chars", "bag", "save", "system"]:
		game.call("_dock", k)
		await _frames(20)
		if k == "map":
			# 预览各时段（傍晚暖色 / 深夜夜景）并选中其他地点
			for mp in game.find_children("*", "MapPanel", true, false):
				for i in 4:
					mp.call("_preview_period", i)
					mp.call("_select", "cafe")
					mp.call("_select", "restaurant")
					await _frames(3)
				print("[smoke] 地图时段预览")
		game.call("_close_panel")
		game.phone.close()
		await _frames(5)
		print("[smoke] 打开界面 ", k)
	for page in ["messages", "contacts", "calendar", "todo", "wallet", "invite"]:
		game.call("_open_phone", page)
		await _frames(10)
	game.phone.close()
	var gp := GalleryPanel.new()
	add_child(gp)
	await _frames(20)
	gp.queue_free()
	print("[smoke] 手机页面 / 鉴赏界面正常")
	if game.has_method("_travel"):
		game.call("_travel", "cafe")
		await _frames(120)
		print("[smoke] 移动到咖啡馆，当前地点 ", GameState.location)
	if game.has_method("_do_sleep"):
		while DialogueManager.active:
			DialogueManager.next()
			await _frames(1)
		game.call("_do_sleep", false)
		await _frames(240)
		print("[smoke] 睡觉后日期 ", TimeManager.date_key())
	game.queue_free()
	await _frames(5)
	print("[smoke] 完成")
	DirAccess.remove_absolute("user://test_persistent.json")
	get_tree().quit(0)
