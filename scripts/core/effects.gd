extends Node
## 效果执行（Autoload: Fx）。对话选项、剧情事件、活动、物品均使用同一套效果格式。
## 返回人类可读的变化说明列表，并默认弹出提示。

const REL_NAMES := {"affection": "好感", "trust": "信任", "intimacy": "亲密"}


func apply(effects: Variant, silent := false) -> Array:
	var notes: Array = []
	if effects is Dictionary:
		effects = [effects]
	if not (effects is Array):
		return notes
	for e in effects:
		if e is Dictionary:
			_apply_one(e, notes)
	if not silent and notes.size() > 0:
		Bus.notify("，".join(PackedStringArray(notes)), "gain")
	return notes


func _apply_one(e: Dictionary, notes: Array) -> void:
	var t := str(e.get("type", ""))
	match t:
		"stat":
			var s := str(e.get("stat", ""))
			var real := GameState.change_stat(s, int(e.get("delta", 0)))
			if real != 0:
				notes.append("%s %s" % [GameState.STAT_NAMES.get(s, s), _signed(real)])
		"money":
			var real := GameState.change_money(int(e.get("delta", 0)))
			if real != 0:
				notes.append("金钱 %s" % _signed(real))
		"rel":
			var cid := str(e.get("char", ""))
			var r := Characters.change_rel(cid, e)
			for k in r:
				if int(r[k]) != 0:
					notes.append("%s%s %s" % [Characters.display_name(cid), REL_NAMES.get(k, k), _signed(int(r[k]))])
		"mood":
			Characters.change_mood(str(e.get("char", "")), int(e.get("delta", 0)))
		"stage":
			Characters.set_stage(str(e.get("char", "")), str(e.get("stage", "")))
		"meet":
			Characters.meet(str(e.get("char", "")))
		"contact":
			Characters.add_contact(str(e.get("char", "")))
			notes.append("获得了%s的联系方式" % Characters.display_name(str(e.get("char", ""))))
		"flag":
			GameState.set_flag(str(e.get("key", "")), e.get("value", true))
		"flag_add":
			var k := str(e.get("key", ""))
			GameState.set_flag(k, int(GameState.get_flag(k, 0)) + int(e.get("delta", 1)))
		"item":
			var id := str(e.get("id", ""))
			var n := int(e.get("delta", 1))
			if n > 0:
				GameState.add_item(id, n)
				notes.append("获得「%s」×%d" % [DataDB.item_name(id), n])
			elif n < 0:
				GameState.remove_item(id, -n)
		"cg":
			Gallery.unlock_cg(str(e.get("id", "")))
		"video":
			Gallery.unlock_video(str(e.get("id", "")))
		"ending":
			Gallery.unlock_ending(str(e.get("id", "")))
		"game_over":
			# 对话结束后由游戏画面返回标题（见 game_screen._after_dialogue）
			GameState.set_flag("game_over", true)
		"message":
			PhoneManager.receive(str(e.get("char", "")), str(e.get("text", "")))
		"todo":
			PhoneManager.add_todo(str(e.get("text", "")), str(e.get("key", "")))
		"todo_done":
			PhoneManager.complete_todo_by_key(str(e.get("key", "")))
		"time":
			TimeManager.advance(int(e.get("minutes", 0)))
		"toast":
			Bus.notify(str(e.get("text", "")), "info")
		"date_done":
			var st := Characters.state(str(e.get("char", "")))
			if not st.is_empty():
				st["dates_done"] = int(st.get("dates_done", 0)) + 1
				Characters.touch(str(e.get("char", "")))
				if e.has("location"):
					st["last_date_loc"] = str(e["location"])
		"location":
			GameState.set_location(str(e.get("id", "")))
		"override":
			# 当天临时改变角色行程：{"type":"override","char":"x","location":"park","activity":"...","slots":["evening"]}
			Characters.set_override(str(e.get("char", "")), e)
		"outfit":
			var st2 := Characters.state(str(e.get("char", "")))
			if not st2.is_empty():
				st2["outfit"] = str(e.get("outfit", "default"))
		_:
			push_warning("未知效果类型: %s" % t)


func _signed(v: int) -> String:
	return ("+%d" % v) if v > 0 else str(v)
