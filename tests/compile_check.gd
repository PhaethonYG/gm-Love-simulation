extends Node
## 加载项目中所有脚本与场景，检查编译/解析错误。
## 运行：godot --headless --path . res://tests/compile_check.tscn

var failed := 0


func _ready() -> void:
	for dir in ["res://scripts", "res://scenes"]:
		_walk(dir)
	print("[compile_check] 失败数量: %d" % failed)
	get_tree().quit(1 if failed > 0 else 0)


func _walk(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_walk(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var p := path + "/" + f
			var r = load(p)
			if r == null:
				failed += 1
				printerr("加载失败: " + p)
			elif r is GDScript and not (r as GDScript).can_instantiate():
				failed += 1
				printerr("脚本无法实例化: " + p)
