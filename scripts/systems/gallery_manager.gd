extends Node
## 鉴赏系统（Autoload: Gallery）：跨存档保存的解锁记录（CG、剧情回顾、动态CG、结局、人物图鉴）。

signal changed

var path := "user://persistent.json"  ## 测试时可替换

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func _empty() -> Dictionary:
	return {"cg": [], "events": [], "met": [], "endings": [], "videos": []}


func load_data() -> void:
	data = _empty()
	var d = DataDB.read_json(path)
	if d is Dictionary:
		for k in data:
			if d.get(k) is Array:
				data[k] = d[k]


func save_data() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func _add(key: String, id: String) -> bool:
	if id == "" or data[key].has(id):
		return false
	data[key].append(id)
	save_data()
	changed.emit()
	return true


func unlock_cg(id: String) -> void:
	if _add("cg", id):
		Bus.notify("解锁 CG：%s" % DataDB.cg_info(id).get("title", id), "hint")


func unlock_video(id: String) -> void:
	_add("videos", id)


func unlock_ending(id: String) -> void:
	if _add("endings", id):
		Bus.notify("达成结局：%s" % str(DataDB.config.get("endings", {}).get(id, id)), "hint")


func record_event(id: String) -> void:
	_add("events", id)


func mark_met(id: String) -> void:
	_add("met", id)


func has(key: String, id: String) -> bool:
	return data.get(key, []).has(id)


func replayable_events() -> Array:
	var out: Array = []
	for id in DataDB.event_order:
		var ev: Dictionary = DataDB.events[id]
		if ev.get("replay", str(ev.get("type", "once")) == "once"):
			out.append(ev)
	return out


func progress() -> Dictionary:
	var ev_total := replayable_events().size()
	var ev_seen := 0
	for ev in replayable_events():
		if has("events", str(ev["id"])):
			ev_seen += 1
	return {
		"cg": [data["cg"].filter(func(x): return not DataDB.cg_info(x).is_empty()).size(), DataDB.gallery["cg"].size()],
		"events": [ev_seen, ev_total],
		"chars": [data["met"].size(), DataDB.characters.size()],
		"endings": [data["endings"].size(), DataDB.config.get("endings", {}).size()],
		"videos": [data["videos"].size(), DataDB.gallery["videos"].size()],
	}


func reset_all() -> void:
	data = _empty()
	save_data()
	changed.emit()
