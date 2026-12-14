extends Node
## 手机系统（Autoload: PhoneManager）：聊天消息、主动联系、NPC 主动消息与邀约、日历、待办事项。

signal message_received(char_id: String)
signal threads_changed
signal calendar_changed
signal todos_changed

var threads: Dictionary = {}   ## 角色 id -> [{from, text, day, time, read, invite?, invite_state?}]
var calendar: Array = []       ## [{id, type, char, location, key, year, month, day, hour, status}]
var todos: Array = []          ## [{id, text, done, key}]
var sent_today: Dictionary = {}
var _uid := 0


func _ready() -> void:
	TimeManager.day_started.connect(_on_day_started)
	TimeManager.slot_changed.connect(_on_slot_changed)


func new_game() -> void:
	threads.clear()
	calendar.clear()
	todos.clear()
	sent_today.clear()
	_uid = 0
	add_todo("熟悉城市：打开地图，去各处转转", "tutorial_map")
	add_todo("去公司上班赚点生活费", "tutorial_work")


func _next_id() -> int:
	_uid += 1
	return _uid


# ---------------------------------------------------------------- 消息

func ensure_thread(id: String) -> void:
	if not threads.has(id):
		threads[id] = []
		threads_changed.emit()


func unread_count(id: String) -> int:
	var n := 0
	for m in threads.get(id, []):
		if not m.get("read", true):
			n += 1
	return n


func unread_total() -> int:
	var n := 0
	for id in threads:
		n += unread_count(id)
	return n


func mark_read(id: String) -> void:
	var changed := false
	for m in threads.get(id, []):
		if not m.get("read", true):
			m["read"] = true
			changed = true
	if changed:
		threads_changed.emit()


func receive(id: String, text: String, extra: Dictionary = {}) -> void:
	if text == "" or not DataDB.characters.has(id):
		return
	ensure_thread(id)
	var msg := {"from": "npc", "text": text.replace("{player}", GameState.player_name),
		"day": TimeManager.day_index, "time": TimeManager.time_text(), "read": false}
	msg.merge(extra, true)
	threads[id].append(msg)
	message_received.emit(id)
	threads_changed.emit()
	Bus.notify("%s 发来一条新消息" % Characters.display_name(id), "phone")
	AudioManager.play_sfx("notify")


func send_player(id: String, text: String) -> void:
	ensure_thread(id)
	threads[id].append({"from": "me", "text": text, "day": TimeManager.day_index,
		"time": TimeManager.time_text(), "read": true})
	threads_changed.emit()


func can_message(id: String) -> String:
	if not bool(Characters.state(id).get("contact", false)):
		return "还没有对方的联系方式"
	if sent_today.get(id, false):
		return "今天已经聊过了，明天再找她吧"
	return ""


## 主动发消息聊话题
func send_topic(id: String, topic: String) -> void:
	if can_message(id) != "":
		return
	sent_today[id] = true
	var my_text = DataDB.config.get("phone_topics", {}).get(topic, "在吗？想和你聊聊%s。" % DataDB.topic_name(topic))
	send_player(id, str(my_text))
	var d := Characters.data(id)
	var score := int(d.get("topics", {}).get(topic, 0))
	var bucket := Characters._bucket(score)
	var reply := str(TimeManager.pick(d.get("phone_replies", {}).get(bucket, ["嗯嗯。"])))
	var aff := 1 if score >= 1 else (0 if score == 0 else -2)
	Characters.change_rel(id, {"affection": aff, "trust": 1 if score >= 3 else 0})
	receive(id, reply)


## 发出约会邀请
func invite(id: String, loc: String, date: Dictionary, hour: int) -> Dictionary:
	var wd := TimeManager.weekday_of(int(date["year"]), int(date["month"]), int(date["day"]))
	send_player(id, "%d月%d日（%s）%02d:00，要不要一起去%s？" % [
		int(date["month"]), int(date["day"]), TimeManager.WEEKDAY_NAMES[wd], hour, DataDB.location_name(loc)])
	var res := Characters.evaluate_invite(id, loc, date, hour)
	if res["ok"]:
		add_date(id, loc, date, hour)
	receive(id, str(res["line"]))
	return res


func respond_invite(id: String, msg_index: int, accept: bool) -> void:
	var t: Array = threads.get(id, [])
	if msg_index < 0 or msg_index >= t.size():
		return
	var msg: Dictionary = t[msg_index]
	if str(msg.get("invite_state", "")) != "open":
		return
	var inv: Dictionary = msg.get("invite", {})
	if accept:
		msg["invite_state"] = "accepted"
		send_player(id, "好啊，就这么说定了！")
		add_date(id, str(inv["location"]), inv, int(inv["hour"]))
		receive(id, str(TimeManager.pick(Characters.data(id).get("invite_replies", {}).get("npc_invite_accepted", ["太好了！到时候见～"]))))
	else:
		msg["invite_state"] = "declined"
		send_player(id, "抱歉，那天我有点事……")
		Characters.change_rel(id, {"affection": -1})
		receive(id, "这样啊……那下次吧。")
	threads_changed.emit()


# ---------------------------------------------------------------- 日历 / 约会

func add_date(id: String, loc: String, date: Dictionary, hour: int) -> void:
	var y := int(date["year"])
	var m := int(date["month"])
	var d := int(date["day"])
	var e := {
		"id": _next_id(), "type": "date", "char": id, "location": loc,
		"year": y, "month": m, "day": d, "hour": hour,
		"key": TimeManager.make_key(y, m, d), "status": "pending",
	}
	calendar.append(e)
	add_todo("%d月%d日 %02d:00 与%s在%s约会" % [m, d, hour, Characters.display_name(id), DataDB.location_name(loc)], "date_%d" % int(e["id"]))
	calendar_changed.emit()


func has_pending_date(id: String) -> bool:
	for e in calendar:
		if e["char"] == id and e["status"] == "pending":
			return true
	return false


## 到达地点时检查是否有到期的约会（前后 90 分钟内）
func due_date(loc: String) -> Dictionary:
	var today := TimeManager.date_key()
	for e in calendar:
		if e["status"] != "pending" or e["key"] != today or e["location"] != loc:
			continue
		if absi(TimeManager.minutes - int(e["hour"]) * 60) <= 90:
			return e
	return {}


func finish_date(entry_id: int) -> void:
	for e in calendar:
		if int(e["id"]) == entry_id:
			e["status"] = "done"
			complete_todo_by_key("date_%d" % entry_id)
	calendar_changed.emit()


func entries_on(y: int, m: int, d: int) -> Array:
	var key := TimeManager.make_key(y, m, d)
	return calendar.filter(func(e): return e["key"] == key)


func upcoming() -> Array:
	var today := TimeManager.date_key()
	var arr := calendar.filter(func(e): return e["status"] == "pending" and e["key"] >= today)
	arr.sort_custom(func(a, b): return str(a["key"]) + "%02d" % int(a["hour"]) < str(b["key"]) + "%02d" % int(b["hour"]))
	return arr


# ---------------------------------------------------------------- 待办

func add_todo(text: String, key: String = "") -> void:
	if key != "":
		for t in todos:
			if t["key"] == key:
				return
	todos.append({"id": _next_id(), "text": text, "done": false, "key": key})
	todos_changed.emit()


func toggle_todo(id: int) -> void:
	for t in todos:
		if int(t["id"]) == id:
			t["done"] = not t["done"]
	todos_changed.emit()


func remove_todo(id: int) -> void:
	todos = todos.filter(func(t): return int(t["id"]) != id)
	todos_changed.emit()


func complete_todo_by_key(key: String) -> void:
	if key == "":
		return
	for t in todos:
		if t["key"] == key:
			t["done"] = true
	todos_changed.emit()


# ---------------------------------------------------------------- 每日 / 时段

func _on_day_started(_d: int) -> void:
	sent_today.clear()
	var today := TimeManager.date_key()
	for e in calendar:
		if e["status"] == "pending" and str(e["key"]) < today:
			e["status"] = "missed"
			var cid := str(e["char"])
			Characters.change_rel(cid, {"affection": -8, "trust": -6})
			Characters.change_mood(cid, -20)
			complete_todo_by_key("date_%d" % int(e["id"]))
			receive(cid, str(TimeManager.pick(Characters.data(cid).get("invite_replies", {}).get("missed", ["昨天……你怎么没来？"]))))
	calendar_changed.emit()
	_npc_messages("morning")
	_npc_invites()


func _on_slot_changed(slot: String) -> void:
	if slot == "evening":
		_npc_messages("evening")


func _npc_messages(when: String) -> void:
	var chance_table: Dictionary = DataDB.config.get("message_chance", {})
	for id in Characters.contact_ids():
		var stage := Characters.stage_of(id)
		var p := float(chance_table.get(stage, 0.0))
		if when == "evening":
			p *= 0.5
		if TimeManager.rng.randf() >= p:
			continue
		var pool: Dictionary = Characters.data(id).get("messages", {})
		var lines = pool.get(when + "_" + stage, pool.get(stage, []))
		if lines is Array and lines.size() > 0:
			receive(id, str(TimeManager.pick(lines)))


func _npc_invites() -> void:
	for id in Characters.contact_ids():
		if Characters.stage_index(Characters.stage_of(id)) < 3 or has_pending_date(id):
			continue
		if int(Characters.state(id).get("mood", 50)) < 45 or TimeManager.rng.randf() >= 0.2:
			continue
		var prefs: Dictionary = Characters.data(id).get("date_prefs", {})
		var best := ""
		var best_v := -99
		for loc in prefs:
			if int(prefs[loc]) > best_v:
				best_v = int(prefs[loc])
				best = str(loc)
		if best == "":
			continue
		for offset in [1, 2, 3]:
			var date := TimeManager.date_after(offset)
			for hour in [14, 19]:
				if Characters.is_busy(id, int(date["year"]), int(date["month"]), int(date["day"]), hour):
					continue
				if not Activities.location_open(best, TimeManager.weekday_of(int(date["year"]), int(date["month"]), int(date["day"])), hour):
					continue
				var inv := date.duplicate()
				inv["hour"] = hour
				inv["location"] = best
				var txt := "%d月%d日 %02d:00，一起去%s好不好？" % [int(date["month"]), int(date["day"]), hour, DataDB.location_name(best)]
				receive(id, txt, {"invite": inv, "invite_state": "open"})
				return


func to_dict() -> Dictionary:
	return {"threads": threads.duplicate(true), "calendar": calendar.duplicate(true),
		"todos": todos.duplicate(true), "sent_today": sent_today.duplicate(), "uid": _uid}


func from_dict(d: Dictionary) -> void:
	threads = d.get("threads", {}).duplicate(true)
	calendar = d.get("calendar", []).duplicate(true)
	todos = d.get("todos", []).duplicate(true)
	sent_today = d.get("sent_today", {}).duplicate()
	_uid = int(d.get("uid", 0))
	threads_changed.emit()
	calendar_changed.emit()
	todos_changed.emit()
