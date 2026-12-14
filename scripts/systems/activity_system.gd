extends Node
## 地点与活动系统（Autoload: Activities）：营业时间、移动耗时、工作/消费/锻炼/学习/休息。

signal performed(loc_id: String, act_id: String)

var daily_counts: Dictionary = {}


func _ready() -> void:
	TimeManager.day_started.connect(func(_d): daily_counts.clear())


func new_game() -> void:
	daily_counts.clear()


func location(id: String) -> Dictionary:
	return DataDB.locations.get(id, {})


## wd: 1-7；hour 可以 >= 24（表示凌晨）
func location_open(loc_id: String, wd: int = -1, hour: int = -1) -> bool:
	var loc := location(loc_id)
	if loc.is_empty():
		return false
	if wd < 0:
		wd = TimeManager.weekday()
	if hour < 0:
		hour = TimeManager.minutes / 60
	if loc.has("open_days") and not loc["open_days"].has(wd):
		return false
	var h: Array = loc.get("hours", [0, 48])
	return hour >= int(h[0]) and hour < int(h[1])


## 地点是否已解锁：locations.json 的 unlock 为条件（同事件条件格式），没有则默认开放。当前所在地点总视为已解锁
func location_unlocked(loc_id: String) -> bool:
	if loc_id == GameState.location:
		return true
	var u: Dictionary = location(loc_id).get("unlock", {})
	return u.is_empty() or Cond.check(u)


func unlock_hint(loc_id: String) -> String:
	return str(location(loc_id).get("unlock_hint", "尚未解锁"))


## 返回本次新解锁的地点（每个只返回一次，记录在 flag loc_unlocked_<id>）
func check_new_unlocks() -> Array:
	var out: Array = []
	for id in DataDB.location_order:
		if not location(id).has("unlock") or GameState.get_flag("loc_unlocked_" + str(id), false):
			continue
		if location_unlocked(id):
			GameState.set_flag("loc_unlocked_" + str(id), true)
			out.append(id)
	return out


func open_text(loc_id: String) -> String:
	var loc := location(loc_id)
	var h: Array = loc.get("hours", [0, 48])
	var s := "全天开放" if int(h[0]) <= 0 and int(h[1]) >= 24 else "营业 %02d:00 - %02d:00" % [int(h[0]) % 24, int(h[1]) % 24]
	if loc.has("open_days"):
		var days: Array = loc["open_days"]
		if days.size() == 5 and not days.has(6) and not days.has(7):
			s += "（仅工作日）"
	return s


func travel_minutes(from_id: String, to_id: String) -> int:
	var a: Array = location(from_id).get("map_pos", [0, 0])
	var b: Array = location(to_id).get("map_pos", [0, 0])
	var dist := Vector2(float(a[0]), float(a[1])).distance_to(Vector2(float(b[0]), float(b[1])))
	return clampi(int(round((10.0 + dist / 45.0) / 5.0)) * 5, 10, 45)


func activities_at(loc_id: String) -> Array:
	return location(loc_id).get("activities", [])


func find_activity(loc_id: String, act_id: String) -> Dictionary:
	for a in activities_at(loc_id):
		if str(a.get("id", "")) == act_id:
			return a
	return {}


func _count_key(loc_id: String, act: Dictionary) -> String:
	return loc_id + ":" + str(act.get("id", ""))


## 返回不能执行的原因，空字符串表示可以执行。
func check(loc_id: String, act: Dictionary) -> String:
	if act.has("conditions") and not Cond.check(act["conditions"]):
		return str(act.get("locked_text", "条件未满足"))
	if not location_open(loc_id) and str(act.get("special", "")) != "sleep":
		return "现在不在营业时间"
	if act.has("hours"):
		var h: Array = act["hours"]
		var now := TimeManager.minutes / 60
		if now < int(h[0]) or now >= int(h[1]):
			return "只能在 %02d:00 - %02d:00 进行" % [int(h[0]) % 24, int(h[1]) % 24]
	if act.has("weekdays") and not act["weekdays"].has(TimeManager.weekday()):
		return "今天不能进行"
	if act.has("daily_limit") and int(daily_counts.get(_count_key(loc_id, act), 0)) >= int(act["daily_limit"]):
		return "今天已经做过了"
	var st := int(act.get("stamina", 0))
	if st > 0 and GameState.get_stat("stamina") < st:
		return "体力不足"
	var cost := int(act.get("money", 0))
	if cost > 0 and GameState.money < cost:
		return "金钱不足"
	var mins := int(act.get("minutes", 0))
	if mins > 0 and not TimeManager.can_spend(mins):
		return "时间太晚了，该回家睡觉了"
	return ""


## 执行活动。返回 {"ok": bool, "text": String, "special": String, "shop": String}
func perform(loc_id: String, act_id: String) -> Dictionary:
	var act := find_activity(loc_id, act_id)
	if act.is_empty():
		return {"ok": false, "text": "没有这个活动"}
	var reason := check(loc_id, act)
	if reason != "":
		return {"ok": false, "text": reason}
	var special := str(act.get("special", ""))
	if special == "shop":
		return {"ok": true, "special": "shop", "shop": str(act.get("shop", "")), "text": ""}
	if special == "sleep":
		return {"ok": true, "special": "sleep", "text": ""}
	var notes: Array = []
	var cost := int(act.get("money", 0))
	if cost > 0:
		GameState.change_money(-cost)
		notes.append("金钱 -%d" % cost)
	var st := int(act.get("stamina", 0))
	if st != 0:
		var real := GameState.change_stat("stamina", -st)
		if real != 0:
			notes.append("体力 %s" % (("+%d" % real) if real > 0 else str(real)))
	# 心情低落时学习/锻炼效率减半
	var mult := 0.5 if GameState.get_stat("mood") < 30 else 1.0
	var effs: Array = []
	for e in act.get("effects", []):
		var e2: Dictionary = e.duplicate()
		if str(e2.get("type", "")) == "stat" and ["charm", "intellect", "fitness"].has(str(e2.get("stat", ""))) and int(e2.get("delta", 0)) > 0:
			e2["delta"] = maxi(1, int(round(int(e2["delta"]) * mult)))
		effs.append(e2)
	notes.append_array(Fx.apply(effs, true))
	if act.has("salary"):
		var pay := int(act["salary"]) + int(act.get("salary_per_int", 0)) * GameState.get_stat("intellect")
		GameState.change_money(pay)
		notes.append("工资 +%d" % pay)
	var key := _count_key(loc_id, act)
	daily_counts[key] = int(daily_counts.get(key, 0)) + 1
	TimeManager.advance(int(act.get("minutes", 0)))
	if act.has("todo_done"):
		PhoneManager.complete_todo_by_key(str(act["todo_done"]))
	var text := str(act.get("result", "完成了「%s」" % act.get("name", act_id)))
	if mult < 1.0 and effs.size() > 0:
		text += "（心情低落，效率下降）"
	if notes.size() > 0:
		text += "\n" + "，".join(PackedStringArray(notes))
	performed.emit(loc_id, act_id)
	return {"ok": true, "text": text, "special": ""}


## 睡觉：根据入睡时间恢复体力，并进入下一天。
func sleep_now() -> String:
	var m := TimeManager.minutes
	var rec := 1.0
	var msg := "睡了个好觉，精神饱满。"
	if m > 25 * 60:
		rec = 0.6
		msg = "熬到太晚了，醒来时头昏脑涨……"
	elif m > 24 * 60:
		rec = 0.8
		msg = "睡得有点晚，还有些困。"
	var target := int(GameState.max_stamina() * rec)
	GameState.change_stat("stamina", target - GameState.get_stat("stamina"))
	GameState.change_stat("mood", 4 if rec >= 1.0 else -6)
	TimeManager.next_day()
	GameState.set_location("apartment")
	GameState.pending_morning = true
	return msg


func to_dict() -> Dictionary:
	return {"daily_counts": daily_counts.duplicate()}


func from_dict(d: Dictionary) -> void:
	daily_counts = d.get("daily_counts", {}).duplicate()
