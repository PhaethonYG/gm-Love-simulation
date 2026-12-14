extends Node
## 数据库：从 res://data 与 user://mods/data 读取所有 JSON 游戏内容。
## 内容与程序逻辑分离——新增角色、地点、剧情只需添加 JSON 文件。

const DATA_ROOT := "res://data"
const MOD_ROOT := "user://mods/data"

var config: Dictionary = {}
var characters: Dictionary = {}
var schedules: Dictionary = {}
var locations: Dictionary = {}
var location_order: Array = []
var items: Dictionary = {}
var dialogues: Dictionary = {}
var events: Dictionary = {}
var event_order: Array = []
var gallery: Dictionary = {"cg": [], "videos": []}
var load_errors: Array = []


func _ready() -> void:
	reload()


func reload() -> void:
	config = {}
	characters = {}
	schedules = {}
	locations = {}
	location_order = []
	items = {}
	dialogues = {}
	events = {}
	event_order = []
	gallery = {"cg": [], "videos": []}
	load_errors = []
	for root in [DATA_ROOT, MOD_ROOT]:
		_load_root(root)


func _load_root(root: String) -> void:
	for f in _list_json(root + "/config"):
		var d = read_json(f)
		if d is Dictionary:
			config.merge(d, true)
	for f in _list_json(root + "/characters"):
		var d = read_json(f)
		if d is Dictionary and d.has("id"):
			characters[str(d["id"])] = d
	for f in _list_json(root + "/schedules"):
		var d = read_json(f)
		if d is Dictionary and d.has("character"):
			schedules[str(d["character"])] = d
	for f in _list_json(root + "/locations"):
		var d = read_json(f)
		if d is Dictionary:
			for loc in d.get("locations", []):
				var id := str(loc.get("id", ""))
				if id == "":
					continue
				if not locations.has(id):
					location_order.append(id)
				locations[id] = loc
	for f in _list_json(root + "/items"):
		var d = read_json(f)
		if d is Dictionary:
			for it in d.get("items", []):
				items[str(it.get("id", ""))] = it
	for f in _list_json(root + "/dialogues"):
		var d = read_json(f)
		if d is Dictionary:
			for k in d:
				dialogues[str(k)] = d[k]
	for f in _list_json(root + "/events"):
		var d = read_json(f)
		if d is Dictionary:
			for ev in d.get("events", []):
				var id := str(ev.get("id", ""))
				if id == "":
					continue
				if not events.has(id):
					event_order.append(id)
				events[id] = ev
	for f in _list_json(root + "/gallery"):
		var d = read_json(f)
		if d is Dictionary:
			for key in ["cg", "videos"]:
				for e in d.get(key, []):
					gallery[key].append(e)


func _list_json(dir_path: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	var files := DirAccess.get_files_at(dir_path)
	for f in files:
		if f.ends_with(".json"):
			out.append(dir_path + "/" + f)
	out.sort()
	return out


## 读取 JSON 文件，并将整数值的浮点数转换为 int。
func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		var msg := "JSON 解析失败 %s 第 %d 行: %s" % [path, json.get_error_line(), json.get_error_message()]
		push_error(msg)
		load_errors.append(msg)
		return null
	return normalize(json.data)


static func normalize(v: Variant) -> Variant:
	if v is float:
		if is_finite(v) and v == floor(v) and absf(v) < 9.0e15:
			return int(v)
		return v
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(normalize(x))
		return a
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = normalize(v[k])
		return d
	return v


func get_dialogue(id: String) -> Array:
	var d = dialogues.get(id, [])
	return d if d is Array else []


func location_name(id: String) -> String:
	return str(locations.get(id, {}).get("name", id))


func item_name(id: String) -> String:
	return str(items.get(id, {}).get("name", id))


func char_name(id: String) -> String:
	if id == "player":
		return GameState.player_name
	return str(characters.get(id, {}).get("name", id))


func cg_info(id: String) -> Dictionary:
	for c in gallery["cg"]:
		if str(c.get("id", "")) == id:
			return c
	return {}


func video_info(id: String) -> Dictionary:
	for c in gallery["videos"]:
		if str(c.get("id", "")) == id:
			return c
	return {}


func stage_name(stage: String) -> String:
	return str(config.get("stage_names", {}).get(stage, stage))


func topic_name(topic: String) -> String:
	return str(config.get("topics", {}).get(topic, topic))
