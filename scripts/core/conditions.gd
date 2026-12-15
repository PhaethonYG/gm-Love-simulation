extends Node
## 条件判定（Autoload: Cond）。剧情事件、对话分支、活动均使用同一套条件格式。
## 详见 docs/内容扩展指南.md 的「条件」一节。


func check(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is Array:
		for c in cond:
			if not check(c):
				return false
		return true
	if not (cond is Dictionary):
		return true
	for key in cond:
		if not _check(str(key), cond[key]):
			return false
	return true


func _check(key: String, v: Variant) -> bool:
	match key:
		"all":
			return check(v)
		"any":
			for c in v:
				if check(c):
					return true
			return false
		"not":
			return not check(v)
		"day_min":
			return TimeManager.day_index >= int(v)
		"day_max":
			return TimeManager.day_index <= int(v)
		"date":
			if v.has("year") and int(v["year"]) != TimeManager.year:
				return false
			if v.has("month") and int(v["month"]) != TimeManager.month:
				return false
			if v.has("day") and int(v["day"]) != TimeManager.day:
				return false
			return true
		"month":
			return _has(v, TimeManager.month)
		"weekday":
			return _has(v, TimeManager.weekday())
		"weekend":
			return (TimeManager.weekday() >= 6) == bool(v)
		"slots":
			return _has(v, TimeManager.get_slot())
		"hour_min":
			return TimeManager.minutes >= int(v) * 60
		"hour_max":
			return TimeManager.minutes < int(v) * 60
		"location":
			return _has(v, GameState.location)
		"present":
			for c in _arr(v):
				if not Characters.is_present(str(c), GameState.location):
					return false
			return true
		"absent":
			for c in _arr(v):
				if Characters.is_present(str(c), GameState.location):
					return false
			return true
		"weather":
			return _has(v, TimeManager.weather)
		"season":
			return _has(v, TimeManager.season())
		"stats":
			for k in v:
				if GameState.get_stat(str(k)) < int(v[k]):
					return false
			return true
		"stats_max":
			for k in v:
				if GameState.get_stat(str(k)) > int(v[k]):
					return false
			return true
		"money_min":
			return GameState.money >= int(v)
		"rel":
			for cid in v:
				var req: Dictionary = v[cid]
				for rk in req:
					if not _rel_req(str(cid), str(rk), req[rk]):
						return false
			return true
		"events_done":
			for e in _arr(v):
				if not Events.is_done(str(e)):
					return false
			return true
		"events_not_done":
			for e in _arr(v):
				if Events.is_done(str(e)):
					return false
			return true
		"events_any_done":
			for e in _arr(v):
				if Events.is_done(str(e)):
					return true
			return false
		"flags":
			for k in v:
				if GameState.get_flag(str(k), false) != v[k]:
					return false
			return true
		"flags_not":
			for k in v:
				if GameState.get_flag(str(k), false) == v[k]:
					return false
			return true
		"flag_min":
			for k in v:
				if int(GameState.get_flag(str(k), 0)) < int(v[k]):
					return false
			return true
		"items":
			for k in v:
				if GameState.item_count(str(k)) < int(v[k]):
					return false
			return true
		"chance":
			return TimeManager.rng.randf() < float(v)
		"met":
			for c in _arr(v):
				if not bool(Characters.state(str(c)).get("met", false)):
					return false
			return true
		"not_met":
			for c in _arr(v):
				if bool(Characters.state(str(c)).get("met", false)):
					return false
			return true
		"contact":
			for c in _arr(v):
				if not bool(Characters.state(str(c)).get("contact", false)):
					return false
			return true
		"days_since_event":
			# {"事件id": 天数}：距该事件完成已过去至少 N 天
			for e in v:
				if not Events.is_done(str(e)):
					return false
				if TimeManager.day_index - int(Events.done[str(e)]) < int(v[e]):
					return false
			return true
	push_warning("未知条件键: %s" % key)
	return true


func _rel_req(cid: String, rk: String, val: Variant) -> bool:
	var st: Dictionary = Characters.state(cid)
	if st.is_empty():
		return false
	match rk:
		"affection", "trust", "intimacy":
			return int(st[rk]) >= int(val)
		"affection_max", "trust_max", "intimacy_max":
			return int(st[rk.trim_suffix("_max")]) < int(val)
		"stage":
			return _has(val, st["stage"])
		"stage_min":
			return Characters.stage_index(str(st["stage"])) >= Characters.stage_index(str(val))
		"stage_max":
			return Characters.stage_index(str(st["stage"])) <= Characters.stage_index(str(val))
		"idle_min":
			return Characters.idle_days(cid) >= int(val)
		"mood_min":
			return int(st["mood"]) >= int(val)
		"mood_max":
			return int(st["mood"]) < int(val)
		"dates_min":
			return int(st.get("dates_done", 0)) >= int(val)
		"contact":
			return bool(st.get("contact", false)) == bool(val)
	push_warning("未知关系条件: %s" % rk)
	return true


func _arr(v: Variant) -> Array:
	return v if v is Array else [v]


func _has(arr: Variant, x: Variant) -> bool:
	if arr is Array:
		for a in arr:
			if typeof(a) == typeof(x) and a == x:
				return true
		return false
	return typeof(arr) == typeof(x) and arr == x
