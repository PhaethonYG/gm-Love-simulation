extends Node
## 存档系统（Autoload: SaveManager）：多槽位、自动存档、版本迁移、删除。
## 存档为 JSON，位于 user://saves/slot_<槽位>.json

signal saved(slot: String)
signal loaded(slot: String)

const SAVE_VERSION := 1
const DIR := "user://saves"
const MANUAL_SLOTS := 12


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func slot_path(slot: String) -> String:
	return "%s/slot_%s.json" % [DIR, slot]


func slots() -> Array:
	var arr: Array = ["auto"]
	for i in range(1, MANUAL_SLOTS + 1):
		arr.append(str(i))
	return arr


func can_save() -> bool:
	return GameState.in_game and not DialogueManager.active


func summary() -> Dictionary:
	var lovers: Array = []
	for id in Characters.ids():
		if Characters.stage_of(id) == "lover":
			lovers.append(Characters.display_name(id))
	return {
		"player_name": GameState.player_name,
		"date_text": TimeManager.date_text(true),
		"time_text": "%s %s" % [TimeManager.slot_name(), TimeManager.time_text()],
		"location": DataDB.location_name(GameState.location),
		"money": GameState.money,
		"day_index": TimeManager.day_index,
		"playtime": int(GameState.playtime),
		"lovers": lovers,
	}


func save(slot: String) -> bool:
	var payload := {
		"version": SAVE_VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.1.0")),
		"saved_at": int(Time.get_unix_time_from_system()),
		"saved_at_text": Time.get_datetime_string_from_system(false, true),
		"summary": summary(),
		"data": {
			"player": GameState.to_dict(),
			"time": TimeManager.to_dict(),
			"characters": Characters.to_dict(),
			"events": Events.to_dict(),
			"phone": PhoneManager.to_dict(),
			"activities": Activities.to_dict(),
		},
	}
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("无法写入存档: %s" % tmp)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("存档重命名失败: %s" % err)
		return false
	saved.emit(slot)
	return true


func autosave() -> void:
	if GameState.in_game:
		save("auto")


func exists(slot: String) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func _read(slot: String) -> Dictionary:
	var d = DataDB.read_json(slot_path(slot))
	return d if d is Dictionary else {}


## 读取存档元信息（不含 data），用于存档列表显示
func read_meta(slot: String) -> Dictionary:
	var p := _read(slot)
	if p.is_empty():
		return {}
	p.erase("data")
	return p


func load_slot(slot: String) -> bool:
	var payload := _read(slot)
	if payload.is_empty() or not payload.has("data"):
		return false
	var v := int(payload.get("version", 0))
	if v > SAVE_VERSION:
		push_warning("存档版本 %d 高于当前游戏支持的版本 %d，尝试兼容读取" % [v, SAVE_VERSION])
	payload = migrate(payload)
	var d: Dictionary = payload["data"]
	DialogueManager.abort()
	GameState.from_dict(d.get("player", {}))
	TimeManager.from_dict(d.get("time", {}))
	Characters.from_dict(d.get("characters", {}))
	Events.from_dict(d.get("events", {}))
	PhoneManager.from_dict(d.get("phone", {}))
	Activities.from_dict(d.get("activities", {}))
	GameState.in_game = true
	loaded.emit(slot)
	return true


## 存档版本迁移：逐级升级旧格式。新增版本时在此添加 _migrate_N_to_N+1。
func migrate(p: Dictionary) -> Dictionary:
	var v := int(p.get("version", 0))
	while v < SAVE_VERSION:
		match v:
			0:
				p = _migrate_0_to_1(p)
		v += 1
		p["version"] = v
	return p


func _migrate_0_to_1(p: Dictionary) -> Dictionary:
	# v0（原型）没有 activities 与 phone 字段
	var d: Dictionary = p.get("data", {})
	if not d.has("activities"):
		d["activities"] = {}
	if not d.has("phone"):
		d["phone"] = {}
	p["data"] = d
	return p


func delete(slot: String) -> void:
	if exists(slot):
		DirAccess.remove_absolute(slot_path(slot))


func latest_slot() -> String:
	var best := ""
	var best_t := -1
	for s in slots():
		var m := read_meta(s)
		if m.is_empty():
			continue
		var t := int(m.get("saved_at", 0))
		if t > best_t:
			best_t = t
			best = s
	return best


func has_any() -> bool:
	return latest_slot() != ""
