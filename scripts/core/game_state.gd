extends Node
## 玩家全局状态：属性、金钱、背包、剧情标记、当前位置。

signal stats_changed
signal inventory_changed
signal location_changed(loc_id: String)

const STAT_NAMES := {
	"money": "金钱", "stamina": "体力", "mood": "心情",
	"charm": "魅力", "intellect": "智力", "fitness": "体质",
}

var player_name := "周远"
var money := 0
## 收支记录（手机钱包）：[{day, time, loc, delta}]，最新在末尾，最多 LEDGER_MAX 条
var ledger: Array = []
const LEDGER_MAX := 40
var stats: Dictionary = {}
var inventory: Dictionary = {}
var flags: Dictionary = {}
var location := "apartment"
var playtime := 0.0
var in_game := false
## 新的一天开始（新游戏/睡醒）后，等待主界面检查早晨事件
var pending_morning := false


func _process(delta: float) -> void:
	if in_game:
		playtime += delta


func new_game(name_override: String = "") -> void:
	var start: Dictionary = DataDB.config.get("start", {})
	player_name = name_override if name_override.strip_edges() != "" else str(start.get("player_name", "周远"))
	money = int(start.get("money", 3000))
	ledger = []
	stats = {"stamina": 100, "mood": 70, "charm": 10, "intellect": 10, "fitness": 10}
	var s: Dictionary = start.get("stats", {})
	for k in s:
		stats[k] = int(s[k])
	inventory = {}
	var items: Dictionary = start.get("items", {})
	for k in items:
		inventory[k] = int(items[k])
	flags = {}
	location = str(start.get("location", "apartment"))
	playtime = 0.0
	TimeManager.new_game()
	Characters.new_game()
	Events.new_game()
	PhoneManager.new_game()
	Activities.new_game()
	in_game = true
	pending_morning = true
	stats["stamina"] = mini(int(stats["stamina"]), max_stamina())
	stats_changed.emit()
	inventory_changed.emit()


func max_stamina() -> int:
	return mini(160, 90 + int(stats.get("fitness", 10)))


func get_stat(key: String) -> int:
	if key == "money":
		return money
	if key == "max_stamina":
		return max_stamina()
	return int(stats.get(key, 0))


## 修改属性，返回实际变化量（考虑上下限）。
func change_stat(key: String, delta: int) -> int:
	if key == "money":
		return change_money(delta)
	var old := get_stat(key)
	var nv := old + delta
	match key:
		"stamina":
			nv = clampi(nv, 0, max_stamina())
		"mood":
			nv = clampi(nv, 0, 100)
		_:
			nv = clampi(nv, 0, 999)
	stats[key] = nv
	stats_changed.emit()
	return nv - old


func change_money(delta: int) -> int:
	var old := money
	money = maxi(0, money + delta)
	if money != old:
		ledger.append({"day": TimeManager.day_index, "time": TimeManager.time_text(), "loc": location, "delta": money - old})
		if ledger.size() > LEDGER_MAX:
			ledger = ledger.slice(ledger.size() - LEDGER_MAX)
	stats_changed.emit()
	return money - old


func can_afford(amount: int) -> bool:
	return money >= amount


func item_count(id: String) -> int:
	return int(inventory.get(id, 0))


func add_item(id: String, n: int = 1) -> void:
	inventory[id] = item_count(id) + n
	if inventory[id] <= 0:
		inventory.erase(id)
	inventory_changed.emit()


func remove_item(id: String, n: int = 1) -> bool:
	if item_count(id) < n:
		return false
	add_item(id, -n)
	return true


## 使用背包物品（消耗品、书籍、服装）。返回提示文本，空字符串表示不可使用。
func use_item(id: String) -> String:
	var it: Dictionary = DataDB.items.get(id, {})
	var eff = it.get("use_effects", [])
	if not (eff is Array) or eff.is_empty() or item_count(id) <= 0:
		return ""
	remove_item(id, 1)
	var notes := Fx.apply(eff, true)
	var msg := "使用了「%s」" % it.get("name", id)
	if notes.size() > 0:
		msg += "：" + "，".join(PackedStringArray(notes))
	return msg


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value


func get_flag(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)


func set_location(id: String) -> void:
	location = id
	location_changed.emit(id)


func to_dict() -> Dictionary:
	return {
		"player_name": player_name,
		"money": money,
		"stats": stats.duplicate(true),
		"inventory": inventory.duplicate(true),
		"flags": flags.duplicate(true),
		"location": location,
		"playtime": playtime,
		"ledger": ledger.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	player_name = str(d.get("player_name", "周远"))
	money = int(d.get("money", 0))
	stats = {"stamina": 100, "mood": 70, "charm": 10, "intellect": 10, "fitness": 10}
	stats.merge(d.get("stats", {}), true)
	inventory = d.get("inventory", {}).duplicate(true)
	flags = d.get("flags", {}).duplicate(true)
	location = str(d.get("location", "apartment"))
	playtime = float(d.get("playtime", 0.0))
	ledger = d.get("ledger", []).duplicate(true)
	pending_morning = false
	stats_changed.emit()
	inventory_changed.emit()
