extends Node
## 角色系统（Autoload: Characters）
## 管理每名角色的关系属性、关系阶段、心情、日程，以及聊天/送礼/约会的反应。
##
## 关系推进规则：好感/信任/亲密在每个阶段都有上限（config.caps），
## 达到上限后必须通过剧情事件（effect: stage）才能进入下一阶段。

signal relation_changed(char_id: String)
signal stage_changed(char_id: String, stage: String)
## 关系数值的净变化（好感+信任+亲密之和，非 0 时发出），用于提示音
signal relation_delta(char_id: String, total: int)

var states: Dictionary = {}
var _cap_warned: Dictionary = {}


func _ready() -> void:
	TimeManager.day_started.connect(_on_day_started)


func new_game() -> void:
	states.clear()
	_cap_warned.clear()
	for id in DataDB.characters:
		states[id] = _default_state()
	_roll_moods()


func _default_state() -> Dictionary:
	return {
		"affection": 0, "trust": 0, "intimacy": 0,
		"stage": "stranger", "mood": 60,
		"met": false, "contact": false,
		"talks_today": 0, "topics_today": [], "gift_today": false,
		"dates_done": 0, "outfit": "default",
		"last_gift": "", "gift_streak": 0, "last_date_loc": "",
		"known_topics": [], "known_gifts": [],
		"override": {},
		"last_contact_day": 0,
	}


# ---------------------------------------------------------------- 基础查询

func ids() -> Array:
	var arr: Array = DataDB.characters.keys()
	arr.sort_custom(func(a, b): return int(DataDB.characters[a].get("order", 99)) < int(DataDB.characters[b].get("order", 99)))
	return arr


## 记录与角色的互动（聊天、送礼、约会、角色事件），用于「冷落」判定
func touch(id: String) -> void:
	var st := state(id)
	if not st.is_empty():
		st["last_contact_day"] = TimeManager.day_index


## 距上次互动过了几天；旧存档没有记录时按 0 天算
func idle_days(id: String) -> int:
	var st := state(id)
	return TimeManager.day_index - int(st.get("last_contact_day", TimeManager.day_index))


func data(id: String) -> Dictionary:
	return DataDB.characters.get(id, {})


func state(id: String) -> Dictionary:
	if not states.has(id):
		if not DataDB.characters.has(id):
			return {}
		states[id] = _default_state()
	return states[id]


func display_name(id: String) -> String:
	return str(data(id).get("name", id))


func color(id: String) -> Color:
	var c := str(data(id).get("color", "#ff7aa2"))
	return Color.html(c) if Color.html_is_valid(c) else Color.WHITE


func stages() -> Array:
	return DataDB.config.get("stages", ["stranger", "acquaintance", "friend", "ambiguous", "lover"])


func stage_index(stage: String) -> int:
	return stages().find(stage)


func stage_of(id: String) -> String:
	return str(state(id).get("stage", "stranger"))


func is_met(id: String) -> bool:
	return bool(state(id).get("met", false))


func met_ids() -> Array:
	return ids().filter(func(i): return is_met(i))


func contact_ids() -> Array:
	return ids().filter(func(i): return bool(state(i).get("contact", false)))


## 读取关系数值（affection / trust / intimacy），角色不存在时返回 0
func get_rel_safe(id: String, key: String) -> int:
	return int(state(id).get(key, 0))


func cap(id: String, key: String) -> int:
	var caps: Dictionary = DataDB.config.get("caps", {})
	return int(caps.get(stage_of(id), {}).get(key, 100))


# ---------------------------------------------------------------- 关系变化

## deltas 可包含 affection / trust / intimacy。返回实际变化量。
func change_rel(id: String, deltas: Dictionary) -> Dictionary:
	var st := state(id)
	var out: Dictionary = {}
	if st.is_empty():
		return out
	var blocked := false
	for key in ["affection", "trust", "intimacy"]:
		if not deltas.has(key):
			continue
		var d := int(deltas[key])
		if d == 0:
			continue
		var old := int(st[key])
		var c := cap(id, key)
		var nv: int
		if d > 0:
			nv = mini(old + d, maxi(c, old))
			if nv - old < d:
				blocked = true
		else:
			nv = maxi(0, old + d)
		st[key] = nv
		out[key] = nv - old
	if blocked and not _cap_warned.get(id, false) and stage_of(id) != "lover":
		_cap_warned[id] = true
		Bus.notify("与%s的关系似乎到了瓶颈……需要一个契机。" % display_name(id), "hint")
	relation_changed.emit(id)
	var total := 0
	for k in out:
		total += int(out[k])
	if total != 0:
		relation_delta.emit(id, total)
	return out


func set_stage(id: String, stage: String) -> void:
	var st := state(id)
	if st.is_empty() or stage_index(stage) < 0:
		return
	var old := str(st["stage"])
	st["stage"] = stage
	st["met"] = true
	_cap_warned.erase(id)
	Gallery.mark_met(id)
	if old != stage:
		stage_changed.emit(id, stage)
		Bus.notify("与%s的关系变为「%s」" % [display_name(id), DataDB.stage_name(stage)], "hint")
	relation_changed.emit(id)


func meet(id: String) -> void:
	var st := state(id)
	if st.is_empty():
		return
	st["met"] = true
	Gallery.mark_met(id)
	relation_changed.emit(id)


func add_contact(id: String) -> void:
	var st := state(id)
	if st.is_empty():
		return
	st["contact"] = true
	PhoneManager.ensure_thread(id)
	relation_changed.emit(id)


func change_mood(id: String, delta: int) -> void:
	var st := state(id)
	if st.is_empty():
		return
	st["mood"] = clampi(int(st["mood"]) + delta, 0, 100)
	relation_changed.emit(id)


func mood_label(id: String) -> String:
	var m := int(state(id).get("mood", 50))
	if m >= 75:
		return "愉快"
	if m >= 50:
		return "平静"
	if m >= 30:
		return "有些疲惫"
	return "心情低落"


# ---------------------------------------------------------------- 日程

func set_override(id: String, e: Dictionary) -> void:
	var st := state(id)
	if st.is_empty():
		return
	st["override"] = {
		"day": TimeManager.day_index,
		"location": str(e.get("location", "home")),
		"activity": str(e.get("activity", "")),
		"slots": e.get("slots", []),
	}


## 查询角色在指定星期/时段/天气下的日程条目。weather 为 "any" 时忽略天气限制。
func schedule_entry(id: String, wd: int = -1, slot: String = "", weather: String = "") -> Dictionary:
	var is_now := wd < 0 and slot == "" and weather == ""
	if wd < 0:
		wd = TimeManager.weekday()
	if slot == "":
		slot = TimeManager.get_slot()
	if weather == "":
		weather = TimeManager.weather
	if is_now:
		var ov: Dictionary = state(id).get("override", {})
		if not ov.is_empty() and int(ov.get("day", -1)) == TimeManager.day_index:
			var ov_slots: Array = ov.get("slots", [])
			if ov_slots.is_empty() or ov_slots.has(slot):
				return {"location": ov.get("location", "home"), "activity": ov.get("activity", "")}
	var sched: Dictionary = DataDB.schedules.get(id, {})
	for e in sched.get("entries", []):
		if e.has("weekdays") and not e["weekdays"].has(wd):
			continue
		if e.has("slots") and not e["slots"].has(slot):
			continue
		if e.has("weather") and weather != "any" and not e["weather"].has(weather):
			continue
		if e.has("conditions") and is_now and not Cond.check(e["conditions"]):
			continue
		return e
	return {"location": "home", "activity": str(sched.get("default_activity", "在家休息"))}


func location_of(id: String) -> String:
	return str(schedule_entry(id).get("location", "home"))


func activity_of(id: String) -> String:
	return str(schedule_entry(id).get("activity", ""))


func is_present(id: String, loc: String) -> bool:
	if not DataDB.characters.has(id):
		return false
	var d := data(id)
	if d.has("appear_conditions") and not Cond.check(d["appear_conditions"]):
		return false
	return location_of(id) == loc


func present_at(loc: String) -> Array:
	return ids().filter(func(i): return is_present(i, loc))


func is_busy(id: String, y: int, m: int, d: int, hour: int) -> bool:
	var wd := TimeManager.weekday_of(y, m, d)
	var e := schedule_entry(id, wd, TimeManager.slot_for_minutes(hour * 60), "any")
	return bool(e.get("busy", false))


# ---------------------------------------------------------------- 聊天 / 送礼 / 约会

func can_talk(id: String) -> String:
	var st := state(id)
	var limit := int(data(id).get("talk_limit", 3))
	if int(st.get("talks_today", 0)) >= limit:
		return "%s今天已经和你聊了很多，看起来想专心做自己的事了。" % display_name(id)
	return ""


func _bucket(score: int) -> String:
	if score >= 3:
		return "love"
	if score >= 1:
		return "like"
	if score >= 0:
		return "neutral"
	return "dislike"


const BUCKET_EXPR := {"love": "smile", "like": "smile", "neutral": "normal", "dislike": "sad"}


## 生成一段聊天对话脚本（交给 DialogueManager 播放），效果在脚本内执行。
func talk_script(id: String, topic: String) -> Array:
	var d := data(id)
	var st := state(id)
	var score := int(d.get("topics", {}).get(topic, 0))
	var bucket := _bucket(score)
	var repeat: bool = st["topics_today"].has(topic)
	st["talks_today"] = int(st["talks_today"]) + 1
	st["topics_today"].append(topic)
	touch(id)
	var openers: Dictionary = DataDB.config.get("topic_openers", {})
	var lines: Array = []
	lines.append({"who": "player", "text": str(TimeManager.pick(openers.get(topic, ["聊聊%s吧。" % DataDB.topic_name(topic)])))})
	var react: Dictionary = d.get("react", {})
	var mood := int(st["mood"])
	if repeat:
		lines.append({"who": id, "expr": "normal", "text": str(TimeManager.pick(react.get("repeat", ["这个话题刚才聊过了呢。"])))})
		return lines
	if mood < 25:
		lines.append({"who": id, "expr": "sad", "text": str(TimeManager.pick(react.get("bad_mood", ["抱歉……我今天有点累，改天再聊好吗？"])))})
		lines.append({"effects": [{"type": "rel", "char": id, "trust": 1}]})
		return lines
	var specific = d.get("topic_lines", {}).get(topic, [])
	var reply := ""
	if score >= 1 and specific is Array and specific.size() > 0:
		reply = str(TimeManager.pick(specific))
	else:
		reply = str(TimeManager.pick(react.get(bucket, ["嗯。"])))
	lines.append({"who": id, "expr": BUCKET_EXPR[bucket], "text": reply})
	var aff := score if score >= 0 else score * 2
	if score >= 1 and mood >= 60:
		aff += 1
	if mood < 40 and aff > 0:
		aff = int(aff / 2.0)
	var eff := {"type": "rel", "char": id, "affection": aff,
		"trust": 1 if score >= 2 else 0,
		"intimacy": 1 if score >= 3 and stage_index(stage_of(id)) >= 2 else 0}
	lines.append({"effects": [eff, {"type": "mood", "char": id, "delta": score * 3}]})
	if score >= 2 and not st["known_topics"].has(topic):
		st["known_topics"].append(topic)
	return lines


func gift_score(id: String, item_id: String) -> int:
	var prefs: Dictionary = data(id).get("gifts", {})
	if prefs.get("love", []).has(item_id):
		return 3
	if prefs.get("hate", []).has(item_id):
		return -2
	var tags: Array = DataDB.items.get(item_id, {}).get("tags", [])
	var s := 0
	for t in tags:
		if prefs.get("like_tags", []).has(t):
			s += 1
		if prefs.get("dislike_tags", []).has(t):
			s -= 2
	return clampi(s, -2, 2)


const GIFT_AFFECTION := {3: 6, 2: 4, 1: 3, 0: 1, -1: -2, -2: -5}
const GIFT_REPEAT_DEFAULT := ["又是{item}呀……谢谢。不过你不用每次都送一样的。"]
const DATE_REPEAT_DEFAULT := ["又来这里了呢……下次换个地方也不错吧？"]


func gift_script(id: String, item_id: String) -> Array:
	var st := state(id)
	var d := data(id)
	var react: Dictionary = d.get("gift_react", {})
	if bool(st.get("gift_today", false)):
		return [{"who": id, "expr": "shy", "text": str(TimeManager.pick(react.get("already", ["今天已经收到你的礼物了，不用再破费啦。"])))}]
	st["gift_today"] = true
	touch(id)
	var score := gift_score(id, item_id)
	var bucket := _bucket(score)
	var item := DataDB.item_name(item_id)
	if not st["known_gifts"].has(item_id):
		st["known_gifts"].append(item_id)
	# 收益递减：连续送同一件物品，正面效果逐次减弱（第 2 次 2/3，第 3 次起 1/2，至少 1）
	var streak := int(st.get("gift_streak", 0)) + 1 if str(st.get("last_gift", "")) == item_id else 0
	st["last_gift"] = item_id
	st["gift_streak"] = streak
	var aff: int = GIFT_AFFECTION[score]
	var mood := score * 4
	var reply := str(TimeManager.pick(react.get(bucket, ["谢谢。"]))).replace("{item}", item)
	var expr := "surprised" if score >= 2 else str(BUCKET_EXPR[bucket])
	if streak > 0 and score > 0:
		aff = maxi(1, int(round(aff * (2.0 / 3.0 if streak == 1 else 0.5))))
		mood = maxi(1, mood / (2 if streak == 1 else 4))
		reply = str(TimeManager.pick(react.get("repeat", GIFT_REPEAT_DEFAULT))).replace("{item}", item)
		expr = "smile"
	var eff := {"type": "rel", "char": id, "affection": aff,
		"trust": 1 if score >= 1 and streak == 0 else 0,
		"intimacy": 2 if score >= 3 and streak == 0 and stage_index(stage_of(id)) >= 2 else 0}
	return [
		{"who": "player", "text": "这个……送给你。"},
		{"effects": [{"type": "item", "id": item_id, "delta": -1}]},
		{"who": id, "expr": expr, "text": reply},
		{"effects": [eff, {"type": "mood", "char": id, "delta": mood}]},
	]


## 评估约会邀请。返回 {"ok": bool, "line": String}
func evaluate_invite(id: String, loc: String, date: Dictionary, hour: int) -> Dictionary:
	var d := data(id)
	var st := state(id)
	var rep: Dictionary = d.get("invite_replies", {})
	if stage_index(stage_of(id)) < 2:
		return {"ok": false, "line": str(TimeManager.pick(rep.get("too_early", ["我们……好像还没有熟到那个程度吧？"])))}
	if PhoneManager.has_pending_date(id):
		return {"ok": false, "line": str(TimeManager.pick(rep.get("already", ["我们不是已经约好了吗？别忘了哦。"])))}
	var y := int(date["year"])
	var m := int(date["month"])
	var dd := int(date["day"])
	if is_busy(id, y, m, dd, hour):
		return {"ok": false, "line": str(TimeManager.pick(rep.get("busy", ["那个时间我要上班，换个时间吧？"])))}
	if not Activities.location_open(loc, TimeManager.weekday_of(y, m, dd), hour):
		return {"ok": false, "line": "那个时间%s好像不营业呢。" % DataDB.location_name(loc)}
	var pref := int(d.get("date_prefs", {}).get(loc, 1))
	var p := 0.45 + (int(st["affection"]) - 25) / 100.0 + pref * 0.08 + (int(st["mood"]) - 50) / 200.0
	match stage_of(id):
		"ambiguous":
			p += 0.2
		"lover":
			p += 0.4
	if TimeManager.rng.randf() < p:
		return {"ok": true, "line": str(TimeManager.pick(rep.get("accept", ["好呀，那就说定了！"])))}
	return {"ok": false, "line": str(TimeManager.pick(rep.get("decline", ["抱歉，那天可能不太方便……"])))}


## 普通约会的对话脚本
func date_script(id: String, loc: String) -> Array:
	var d := data(id)
	var pref := int(d.get("date_prefs", {}).get(loc, 1))
	# 连续两次在同一地点约会：新鲜感下降，偏好按低一档计算
	var repeat := str(state(id).get("last_date_loc", "")) == loc
	if repeat:
		pref = maxi(-1, pref - 1)
	var cost := int(DataDB.config.get("date_cost", {}).get(loc, 0))
	var lines: Array = [{"bgm": "date"}]
	lines.append({"text": "你和%s如约在%s见面了。" % [display_name(id), DataDB.location_name(loc)]})
	# 约会服装（角色数据 date_outfit，对应 characters/<id>/<outfit>/ 立绘）
	if d.has("date_outfit"):
		lines.append({"show": id, "expr": "smile", "outfit": str(d["date_outfit"])})
	var dl = d.get("date_lines", {}).get(loc, [])
	if dl is Array and dl.size() > 0:
		for l in dl:
			lines.append(l)
	else:
		lines.append({"who": id, "expr": "smile", "text": "今天能和你一起出来，真好。"})
	var bucket := _bucket(pref)
	var dr: Dictionary = d.get("date_react", {})
	if repeat:
		lines.append({"who": id, "expr": "normal", "text": str(TimeManager.pick(dr.get("repeat", DATE_REPEAT_DEFAULT)))})
	lines.append({"who": id, "expr": BUCKET_EXPR[bucket], "text": str(TimeManager.pick(dr.get(bucket, ["今天谢谢你。"])))})
	var fx: Array = [
		{"type": "rel", "char": id, "affection": 2 + pref, "trust": 2, "intimacy": maxi(1, 2 + pref)},
		{"type": "mood", "char": id, "delta": 5 + pref * 3},
		{"type": "stat", "stat": "mood", "delta": 10},
		{"type": "date_done", "char": id, "location": loc},
	]
	if cost > 0:
		fx.append({"type": "money", "delta": -cost})
	lines.append({"effects": fx})
	lines.append({"text": "时间不知不觉过去了。"})
	return lines


# ---------------------------------------------------------------- 每日更新

func _on_day_started(_d: int) -> void:
	for id in states:
		var st: Dictionary = states[id]
		st["talks_today"] = 0
		st["topics_today"] = []
		st["gift_today"] = false
	_cap_warned.clear()
	_roll_moods()


func _roll_moods() -> void:
	for id in states:
		var d := data(id)
		var st: Dictionary = states[id]
		var m := int(d.get("mood_base", 60)) + TimeManager.rng.randi_range(-18, 18)
		m += int(d.get("weather_mood", {}).get(TimeManager.weather, 0))
		if TimeManager.weekday() >= 6:
			m += int(d.get("weekend_mood", 0))
		if stage_of(id) == "lover":
			m += 10
		st["mood"] = clampi(m, 5, 100)


func to_dict() -> Dictionary:
	return {"states": states.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	states.clear()
	_cap_warned.clear()
	var saved: Dictionary = d.get("states", {})
	for id in DataDB.characters:
		var st := _default_state()
		if saved.has(id):
			st.merge(saved[id], true)
		states[id] = st
