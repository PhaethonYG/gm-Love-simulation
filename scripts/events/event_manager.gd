extends Node
## 剧情事件系统（Autoload: Events）
##
## 触发方式 trigger：
##   enter   进入地点时        talk   点击角色交谈时
##   morning 每天早晨醒来时    action 完成某项活动后（可指定 action）
##   date    约会开始时（可指定 date_location）
## 类型 type：once 一次性 / repeat 可重复（cooldown_days、max_times）/ random（用 chance 条件）
## 连续剧情：next 字段指定紧接着尝试的下一个事件。

signal event_started(event_id: String)
signal event_finished(event_id: String)

var done: Dictionary = {}     ## 事件 id -> 最后一次完成的 day_index
var counts: Dictionary = {}   ## 事件 id -> 完成次数
var current_event := ""


func _ready() -> void:
	DialogueManager.finished.connect(_on_dialogue_finished)


func new_game() -> void:
	done.clear()
	counts.clear()
	current_event = ""


func is_done(id: String) -> bool:
	return done.has(id)


func get_event(id: String) -> Dictionary:
	return DataDB.events.get(id, {})


func is_available(ev: Dictionary, trigger: String, ctx: Dictionary = {}) -> bool:
	var id := str(ev.get("id", ""))
	if str(ev.get("trigger", "enter")) != trigger:
		return false
	if trigger == "talk" or trigger == "date":
		if str(ev.get("char", "")) != str(ctx.get("char", "")):
			return false
	if trigger == "date" and ev.has("date_location") and str(ev["date_location"]) != str(ctx.get("location", "")):
		return false
	if trigger == "action" and ev.has("action") and str(ev["action"]) != str(ctx.get("action", "")):
		return false
	var type := str(ev.get("type", "once"))
	if type == "once" and done.has(id):
		return false
	if done.has(id) and ev.has("cooldown_days") and TimeManager.day_index - int(done[id]) < int(ev["cooldown_days"]):
		return false
	if ev.has("max_times") and int(counts.get(id, 0)) >= int(ev["max_times"]):
		return false
	# 坏结局会设置 route_closed_<角色>，之后该角色的路线事件不再触发
	var ch := str(ev.get("char", ""))
	if ch != "" and GameState.get_flag("route_closed_" + ch, false):
		return false
	return Cond.check(ev.get("conditions", {}))


func candidates(trigger: String, ctx: Dictionary = {}) -> Array:
	var out: Array = []
	for id in DataDB.event_order:
		var ev: Dictionary = DataDB.events[id]
		if is_available(ev, trigger, ctx):
			out.append(ev)
	out.sort_custom(func(a, b): return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	return out


func find(trigger: String, ctx: Dictionary = {}) -> Dictionary:
	var c := candidates(trigger, ctx)
	return c[0] if c.size() > 0 else {}


func try_trigger(trigger: String, ctx: Dictionary = {}) -> bool:
	if DialogueManager.active:
		return false
	var ev := find(trigger, ctx)
	if ev.is_empty():
		return false
	return run(ev)


## 按 id 尝试运行（用于连续剧情 next），仍会检查条件。
func try_run_id(id: String) -> bool:
	var ev := get_event(id)
	if ev.is_empty() or DialogueManager.active:
		return false
	var type := str(ev.get("type", "once"))
	if type == "once" and done.has(id):
		return false
	if not Cond.check(ev.get("conditions", {})):
		return false
	return run(ev)


func run(ev: Dictionary, extra: Dictionary = {}) -> bool:
	var id := str(ev.get("id", ""))
	# 早上收到的消息不算互动：只有主角亲身参与的事件才刷新「冷落」计时
	if str(ev.get("char", "")) != "" and str(ev.get("trigger", "")) != "morning":
		Characters.touch(str(ev["char"]))
	var did := str(ev.get("dialogue", id))
	current_event = id
	event_started.emit(id)
	var ctx := {"event_id": id, "minutes": int(ev.get("minutes", 30))}
	if ev.has("bg"):
		ctx["bg"] = ev["bg"]
	ctx.merge(extra, true)
	var ok := DialogueManager.start(did, ctx)
	if not ok:
		push_warning("事件 %s 的对话 %s 无法播放" % [id, did])
		_complete(id)
	return ok


func _on_dialogue_finished(_did: String, ctx: Dictionary) -> void:
	if ctx.get("replay", false):
		return
	var eid := str(ctx.get("event_id", ""))
	if eid != "":
		_complete(eid)


func _complete(eid: String) -> void:
	done[eid] = TimeManager.day_index
	counts[eid] = int(counts.get(eid, 0)) + 1
	current_event = ""
	var ev := get_event(eid)
	if ev.has("effects_after"):
		Fx.apply(ev["effects_after"])
	if ev.get("replay", str(ev.get("type", "once")) == "once"):
		Gallery.record_event(eid)
	event_finished.emit(eid)


## 鉴赏模式回放：不产生任何效果
func replay(eid: String) -> bool:
	var ev := get_event(eid)
	if ev.is_empty():
		return false
	var ctx := {"replay": true, "event_id": eid}
	if ev.has("bg"):
		ctx["bg"] = ev["bg"]
	elif ev.get("conditions", {}).has("location"):
		var l = ev["conditions"]["location"]
		ctx["bg"] = str(l[0] if l is Array else l)
	return DialogueManager.start(str(ev.get("dialogue", eid)), ctx)


func to_dict() -> Dictionary:
	return {"done": done.duplicate(), "counts": counts.duplicate()}


func from_dict(d: Dictionary) -> void:
	done = d.get("done", {}).duplicate()
	counts = d.get("counts", {}).duplicate()
	current_event = ""
