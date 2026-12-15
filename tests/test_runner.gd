extends Node
## 自动化测试：数据完整性、时间推进、条件/效果、事件触发、对话、活动、手机、存档恢复，
## 以及一个模拟玩家的「路线机器人」，验证林小雨路线可以从头玩到结局。
## 运行：godot --headless --path . res://tests/test_runner.tscn

const KNOWN_EFFECTS := ["stat", "money", "rel", "mood", "stage", "meet", "contact", "flag", "flag_add", "item", "cg", "video", "ending", "game_over", "message", "todo", "todo_done", "time", "toast", "date_done", "location", "override", "outfit"]
const KNOWN_CONDS := ["all", "any", "not", "day_min", "day_max", "date", "month", "weekday", "weekend", "slots", "hour_min", "hour_max", "location", "present", "absent", "weather", "season", "stats", "stats_max", "money_min", "rel", "events_done", "events_not_done", "events_any_done", "flags", "flags_not", "flag_min", "items", "chance", "met", "not_met", "contact", "days_since_event"]
const GOOD_LABELS := ["go", "confess", "yes", "good", "stay", "hand", "cocoa", "praise", "more", "support", "gift", "share", "hospital", "save", "help", "eager", "fit", "brave", "still", "coat", "cute"]

var passed := 0
var failed := 0
## 路线机器人在这些对话里故意选最差的选项（用于验证失误后的补救路线）
var force_worst: Array = []
var force_worst_prefix := ""
var _section := ""


func _ready() -> void:
	Gallery.path = "user://test_persistent.json"
	Gallery.reset_all()
	DialogueManager.sync_mode = true
	var tests := [
		"test_data_integrity", "test_time", "test_conditions_effects", "test_stage_caps",
		"test_event_trigger", "test_dialogue_runner", "test_activities", "test_unlocks", "test_phone",
		"test_gift_and_talk", "test_anti_grind", "test_flag_lint", "test_audio", "test_save_load",
		"test_crossover",
		"test_route_xiaoyu", "test_route_others", "test_route_xiaqing_recovery", "test_route_xiaoyu_recovery", "test_route_bad_endings", "test_route_neglect", "test_ending_nobody", "test_route_seeds",
		"test_economy",
	]
	for t in tests:
		_section = t
		GameState.new_game("测试员")
		call(t)
	print("\n========== 测试结果：通过 %d，失败 %d ==========" % [passed, failed])
	SaveManager.delete("test")
	DirAccess.remove_absolute("user://test_persistent.json")
	get_tree().quit(1 if failed > 0 else 0)


func ok(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("  ✗ [%s] %s" % [_section, msg])


# ---------------------------------------------------------------- 数据完整性

func test_data_integrity() -> void:
	ok(DataDB.load_errors.is_empty(), "JSON 无解析错误 %s" % str(DataDB.load_errors))
	ok(DataDB.characters.size() >= 3, "至少 3 名角色")
	ok(DataDB.locations.size() >= 8, "至少 8 个地点")
	ok(DataDB.events.size() >= 30, "至少 30 个剧情事件（实际 %d）" % DataDB.events.size())
	for id in DataDB.events:
		var ev: Dictionary = DataDB.events[id]
		var did := str(ev.get("dialogue", id))
		ok(DataDB.dialogues.has(did), "事件 %s 的对话 %s 存在" % [id, did])
		_check_cond(ev.get("conditions", {}), "事件 " + id)
		if ev.has("char"):
			ok(DataDB.characters.has(str(ev["char"])), "事件 %s 角色存在" % id)
	for did in DataDB.dialogues:
		_check_dialogue(str(did), DataDB.dialogues[did])
	for cid in DataDB.schedules:
		ok(DataDB.characters.has(cid), "日程角色 %s 存在" % cid)
		for e in DataDB.schedules[cid].get("entries", []):
			ok(DataDB.locations.has(str(e.get("location", ""))), "日程地点 %s 存在" % e.get("location", ""))
	for lid in DataDB.locations:
		for a in DataDB.locations[lid].get("activities", []):
			for e in a.get("effects", []):
				ok(KNOWN_EFFECTS.has(str(e.get("type", ""))), "活动效果类型 %s" % e.get("type", ""))
			if str(a.get("special", "")) == "shop":
				var n := 0
				for it in DataDB.items.values():
					if it.get("shops", []).has(a.get("shop", "")):
						n += 1
				ok(n > 0, "商店 %s 有商品" % a.get("shop", ""))
	for cid in DataDB.characters:
		var c: Dictionary = DataDB.characters[cid]
		for item in c.get("gifts", {}).get("love", []):
			ok(DataDB.items.has(item), "角色 %s 喜爱的物品 %s 存在" % [cid, item])
		for loc in c.get("date_prefs", {}):
			ok(DataDB.locations.has(loc), "约会地点 %s 存在" % loc)


func _check_cond(c: Variant, where: String) -> void:
	if c is Array:
		for x in c:
			_check_cond(x, where)
		return
	if not (c is Dictionary):
		return
	for k in c:
		ok(KNOWN_CONDS.has(str(k)), "%s 条件键 %s 合法" % [where, k])
		if k in ["all", "any"]:
			_check_cond(c[k], where)
		if k == "rel":
			for cid in c[k]:
				ok(DataDB.characters.has(str(cid)), "%s 条件角色 %s 存在" % [where, cid])
		if k in ["events_done", "events_not_done"]:
			for e in c[k]:
				ok(DataDB.events.has(str(e)), "%s 引用的事件 %s 存在" % [where, e])


func _check_dialogue(did: String, script: Variant) -> void:
	ok(script is Array, "对话 %s 是数组" % did)
	if not (script is Array):
		return
	var labels := {}
	for c in script:
		if c is Dictionary and c.has("label"):
			labels[str(c["label"])] = true
	for c in script:
		if not (c is Dictionary):
			continue
		for key in ["goto", "else"]:
			if c.has(key):
				ok(labels.has(str(c[key])), "对话 %s 标签 %s 存在" % [did, c[key]])
		if c.has("who"):
			var w := str(c["who"])
			ok(w == "player" or DataDB.characters.has(w), "对话 %s 说话者 %s 合法" % [did, w])
		if c.has("show"):
			ok(DataDB.characters.has(str(c["show"])), "对话 %s 显示角色 %s 存在" % [did, c["show"]])
		if c.has("cg") and str(c["cg"]) != "":
			ok(not DataDB.cg_info(str(c["cg"])).is_empty(), "对话 %s CG %s 已登记" % [did, c["cg"]])
		if c.has("video"):
			ok(not DataDB.video_info(str(c["video"])).is_empty(), "对话 %s 视频 %s 已登记" % [did, c["video"]])
		if c.has("bg"):
			var b := str(c["bg"])
			ok(DataDB.locations.has(b) or DataDB.config.get("backgrounds", {}).has(b), "对话 %s 背景 %s 存在" % [did, b])
		if c.has("if"):
			_check_cond(c["if"], "对话 " + did)
		for e in c.get("effects", []):
			ok(KNOWN_EFFECTS.has(str(e.get("type", ""))), "对话 %s 效果类型 %s" % [did, e.get("type", "")])
			if str(e.get("type", "")) == "item":
				ok(DataDB.items.has(str(e.get("id", ""))), "对话 %s 物品 %s 存在" % [did, e.get("id", "")])
		for o in c.get("choice", []):
			if o.has("goto"):
				ok(labels.has(str(o["goto"])), "对话 %s 选项标签 %s 存在" % [did, o["goto"]])
			for e in o.get("effects", []):
				ok(KNOWN_EFFECTS.has(str(e.get("type", ""))), "对话 %s 选项效果 %s" % [did, e.get("type", "")])


# ---------------------------------------------------------------- 时间

func test_time() -> void:
	ok(TimeManager.date_key() == "2026-04-01", "开局日期 2026-04-01")
	ok(TimeManager.weekday() == 3, "2026-04-01 是周三")
	ok(TimeManager.get_slot() == "morning", "07:00 是早晨")
	var slots: Array = []
	TimeManager.slot_changed.connect(func(s): slots.append(s))
	TimeManager.advance(150)
	ok(TimeManager.time_text() == "09:30", "推进 150 分钟到 09:30")
	ok(TimeManager.get_slot() == "forenoon", "09:30 是上午")
	ok(slots == ["forenoon"], "触发一次时段变化信号")
	TimeManager.advance(16 * 60)
	ok(TimeManager.get_slot() == "late_night", "01:30 是深夜")
	ok(TimeManager.hour() == 1, "跨过午夜显示 1 点")
	TimeManager.day = 30
	var started := [0]
	var cb := func(_d): started[0] += 1
	TimeManager.day_started.connect(cb)
	TimeManager.next_day()
	ok(TimeManager.date_key() == "2026-05-01", "4 月 30 日的下一天是 5 月 1 日")
	ok(TimeManager.minutes == TimeManager.DAY_START, "新的一天从 7:00 开始")
	ok(started[0] == 1, "触发 day_started")
	TimeManager.day_started.disconnect(cb)
	ok(TimeManager.days_in_month(2028, 2) == 29, "2028 年是闰年")
	ok(TimeManager.weekday_of(2026, 12, 14) == 1, "2026-12-14 是周一")
	var d := TimeManager.date_after(31)
	ok(d["month"] == 6 and d["day"] == 1, "5/1 之后 31 天是 6/1")
	TimeManager.year = 2026
	TimeManager.month = 12
	TimeManager.day = 31
	TimeManager.next_day()
	ok(TimeManager.year == 2027 and TimeManager.month == 1 and TimeManager.day == 1, "跨年")
	var exhausted := [false]
	TimeManager.exhausted.connect(func(): exhausted[0] = true)
	TimeManager.minutes = 26 * 60
	TimeManager.advance(90)
	ok(exhausted[0], "凌晨 3 点后触发体力不支")


# ---------------------------------------------------------------- 条件与效果

func test_conditions_effects() -> void:
	ok(Cond.check({"stats": {"charm": 10}}), "魅力 >= 10")
	ok(not Cond.check({"stats": {"charm": 11}}), "魅力 < 11")
	ok(Cond.check({"any": [{"stats": {"charm": 99}}, {"money_min": 100}]}), "any 条件")
	ok(not Cond.check({"not": {"location": "apartment"}}), "not 条件")
	Fx.apply([{"type": "stat", "stat": "charm", "delta": 5}, {"type": "money", "delta": -500}, {"type": "flag", "key": "t1", "value": 3}], true)
	ok(GameState.get_stat("charm") == 15, "魅力 +5")
	ok(GameState.money == 2500, "金钱 -500")
	ok(Cond.check({"flag_min": {"t1": 3}}), "flag_min")
	Fx.apply({"type": "stat", "stat": "mood", "delta": 999}, true)
	ok(GameState.get_stat("mood") == 100, "心情上限 100")
	Fx.apply({"type": "money", "delta": -999999}, true)
	ok(GameState.money == 0, "金钱不会为负")
	Fx.apply({"type": "item", "id": "daisy", "delta": 2}, true)
	ok(Cond.check({"items": {"daisy": 2}}), "持有物品条件")
	ok(GameState.use_item("energy_drink") != "", "可使用功能饮料")
	ok(GameState.item_count("energy_drink") == 0, "使用后消耗")
	TimeManager.weather = "rain"
	ok(Cond.check({"weather": ["rain"]}), "天气条件")
	ok(Cond.check({"weekday": [3], "slots": ["morning"]}), "星期 + 时段条件")


func test_stage_caps() -> void:
	var r := Characters.change_rel("xiaoyu", {"affection": 50, "trust": 50})
	ok(Characters.get_rel_safe("xiaoyu", "affection") == 15, "陌生人阶段好感上限 15")
	ok(int(r["affection"]) == 15, "返回实际变化")
	Characters.set_stage("xiaoyu", "acquaintance")
	Characters.change_rel("xiaoyu", {"affection": 50})
	ok(Characters.get_rel_safe("xiaoyu", "affection") == 35, "相识阶段好感上限 35")
	Characters.change_rel("xiaoyu", {"affection": -100})
	ok(Characters.get_rel_safe("xiaoyu", "affection") == 0, "好感不低于 0")
	ok(Cond.check({"rel": {"xiaoyu": {"stage_min": "acquaintance", "stage_max": "friend"}}}), "阶段范围条件")


# ---------------------------------------------------------------- 事件

func _set_time(wd_target: int, hour: int) -> void:
	while TimeManager.weekday() != wd_target:
		TimeManager.next_day()
	TimeManager.minutes = hour * 60


func test_event_trigger() -> void:
	_set_time(2, 10)
	TimeManager.weather = "sunny"
	GameState.set_location("cafe")
	ok(Characters.is_present("xiaoyu", "cafe"), "周二上午小雨在咖啡馆")
	ok(not Characters.is_present("xiaoyu", "park"), "周二上午小雨不在公园")
	var ev := Events.find("enter", {"location": "cafe"})
	ok(str(ev.get("id", "")) == "xy_01_meet", "进入咖啡馆触发初遇事件（实际 %s）" % ev.get("id", ""))
	GameState.set_location("park")
	ok(Events.find("enter", {"location": "park"}).get("id", "") != "xy_01_meet", "其他地点不触发")
	Events.done["xy_01_meet"] = TimeManager.day_index
	GameState.set_location("cafe")
	ok(Events.find("enter", {"location": "cafe"}).get("id", "") != "xy_01_meet", "一次性事件不重复触发")
	# 重复事件冷却
	TimeManager.weather = "rain"
	Events.done["gen_04_rainy_morning"] = TimeManager.day_index
	ok(not Events.is_available(DataDB.events["gen_04_rainy_morning"], "morning"), "冷却期内不触发")
	# 日程随天气变化
	_set_time(1, 18)
	TimeManager.weather = "sunny"
	ok(Characters.location_of("xiaoyu") == "park", "周一晴天傍晚小雨在公园写生")
	TimeManager.weather = "rain"
	ok(Characters.location_of("xiaoyu") == "cafe", "周一雨天傍晚小雨在咖啡馆")
	# 临时日程
	Fx.apply({"type": "override", "char": "xiaoyu", "location": "cinema", "slots": ["dusk"]}, true)
	ok(Characters.location_of("xiaoyu") == "cinema", "当天临时日程生效")
	TimeManager.next_day()
	_set_time(1, 18)
	ok(Characters.location_of("xiaoyu") != "cinema", "临时日程第二天失效")


func run_dialogue_auto(target_char: String = "") -> int:
	var guard := 0
	while DialogueManager.active and guard < 500:
		guard += 1
		if DialogueManager.has_pending_choices():
			var opts := DialogueManager.pending_choices()
			if force_worst.has(DialogueManager.dialogue_id) or (force_worst_prefix != "" and DialogueManager.dialogue_id.begins_with(force_worst_prefix)):
				DialogueManager.choose(_worst_choice(opts))
			else:
				DialogueManager.choose(_best_choice(opts, target_char))
		else:
			DialogueManager.next()
	return guard


func _best_choice(opts: Array, target: String) -> int:
	var best := 0
	var best_s := -9999.0
	for i in opts.size():
		var o: Dictionary = opts[i]
		if not Cond.check(o.get("if", {})):
			continue
		var s := 0.0
		for e in o.get("effects", []):
			if str(e.get("type", "")) == "rel" and (target == "" or str(e.get("char", "")) == target):
				s += float(e.get("affection", 0)) + float(e.get("trust", 0)) + float(e.get("intimacy", 0))
			if str(e.get("type", "")) == "stage":
				s += 50
			if str(e.get("type", "")) == "mood":
				s += float(e.get("delta", 0)) * 0.2
			if str(e.get("type", "")) == "money":
				s += float(e.get("delta", 0)) * 0.005
		if GOOD_LABELS.has(str(o.get("goto", ""))):
			s += 100
		if s > best_s:
			best_s = s
			best = i
	return best


func _worst_choice(opts: Array) -> int:
	for i in opts.size():
		if ["bad", "later", "no", "delay"].has(str(opts[i].get("goto", ""))):
			return i
	return opts.size() - 1


func test_dialogue_runner() -> void:
	_set_time(2, 10)
	GameState.set_location("cafe")
	var lines: Array = []
	var cb := func(d): lines.append(d)
	DialogueManager.line.connect(cb)
	ok(Events.try_trigger("enter", {"location": "cafe"}), "可以运行初遇事件")
	ok(DialogueManager.active, "对话进行中")
	run_dialogue_auto("xiaoyu")
	DialogueManager.line.disconnect(cb)
	ok(not DialogueManager.active, "对话结束")
	ok(Events.is_done("xy_01_meet"), "事件被标记完成")
	ok(Characters.stage_of("xiaoyu") == "acquaintance", "关系推进到相识")
	ok(Characters.is_met("xiaoyu"), "已认识")
	ok(lines.size() > 5, "输出了多行台词")
	ok(str(lines[0].get("text", "")).length() > 0, "台词有文本")
	ok(DialogueManager.history.size() > 0, "历史记录有内容")
	ok(Gallery.has("events", "xy_01_meet"), "剧情回顾已记录")
	var found_player := false
	for l in lines:
		if str(l.get("text", "")).contains("测试员"):
			found_player = true
	ok(found_player, "台词中替换了玩家名字")
	# 回放模式不改变状态
	var aff := Characters.get_rel_safe("xiaoyu", "affection")
	ok(Events.replay("xy_01_meet"), "可以回放")
	run_dialogue_auto()
	ok(Characters.get_rel_safe("xiaoyu", "affection") == aff, "回放不产生效果")
	# 缺失对话不会崩溃
	ok(not DialogueManager.start("不存在的对话"), "缺失对话返回 false")
	# 条件分支
	DialogueManager.start_script([
		{"if": {"stats": {"charm": 999}}, "goto": "a", "else": "b"},
		{"label": "a"}, {"effects": [{"type": "flag", "key": "branch", "value": "a"}]}, {"end": true},
		{"label": "b"}, {"effects": [{"type": "flag", "key": "branch", "value": "b"}]},
	], "branch_test")
	run_dialogue_auto()
	ok(GameState.get_flag("branch") == "b", "条件分支走 else")


func test_activities() -> void:
	_set_time(3, 9)
	GameState.set_location("company")
	var money := GameState.money
	var res := Activities.perform("company", "work")
	ok(res["ok"], "工作日 9 点可以上班")
	ok(GameState.money > money, "获得工资")
	ok(TimeManager.time_text() == "13:00", "上班 4 小时")
	_set_time(6, 10)
	ok(not Activities.location_open("company"), "周末公司不开门")
	ok(not Activities.perform("company", "work")["ok"], "周末不能上班")
	TimeManager.minutes = 23 * 60
	ok(not Activities.location_open("cafe"), "咖啡馆 23 点已打烊")
	GameState.set_location("apartment")
	GameState.stats["stamina"] = 0
	ok(not Activities.perform("apartment", "study")["ok"], "体力不足不能学习")
	var day := TimeManager.day_index
	TimeManager.minutes = 25 * 60 + 30
	Activities.sleep_now()
	ok(TimeManager.day_index == day + 1, "睡觉进入下一天")
	ok(GameState.get_stat("stamina") == int(GameState.max_stamina() * 0.6), "熬夜后体力恢复 60%")
	ok(Activities.travel_minutes("apartment", "restaurant") >= 10, "移动耗时合理")
	GameState.stats["stamina"] = 50
	GameState.set_location("street")
	TimeManager.minutes = 11 * 60
	GameState.money = 1000
	ok(Activities.perform("street", "salon")["ok"], "可以去美发沙龙")
	ok(not Activities.perform("street", "salon")["ok"], "每日次数限制")


func test_unlocks() -> void:
	ok(Activities.location_unlocked("cafe"), "咖啡馆默认开放")
	ok(not Activities.location_unlocked("restaurant"), "第 1 天云端餐厅未解锁")
	ok(not Activities.location_unlocked("cinema"), "第 1 天影城未解锁")
	ok(Activities.check_new_unlocks().is_empty(), "第 1 天没有新解锁")
	GameState.add_item("movie_ticket", 1)
	ok(Activities.location_unlocked("cinema"), "持有电影票可进影城")
	GameState.remove_item("movie_ticket", 1)
	TimeManager.day_index = 3
	ok(Activities.location_unlocked("restaurant"), "第 3 天云端餐厅解锁")
	var fresh := Activities.check_new_unlocks()
	ok(fresh.has("restaurant") and fresh.has("cinema"), "第 3 天提示两处新解锁")
	ok(Activities.check_new_unlocks().is_empty(), "解锁提示只出现一次")
	TimeManager.day_index = 1
	GameState.set_location("restaurant")
	ok(Activities.location_unlocked("restaurant"), "当前所在地点总视为已解锁")


func test_phone() -> void:
	Characters.set_stage("xiaoyu", "friend")
	Fx.apply({"type": "contact", "char": "xiaoyu"}, true)
	ok(PhoneManager.threads.has("xiaoyu"), "加联系人后建立聊天")
	ok(PhoneManager.can_message("xiaoyu") == "", "可以发消息")
	PhoneManager.send_topic("xiaoyu", "books")
	ok(PhoneManager.threads["xiaoyu"].size() == 2, "发出消息并收到回复")
	ok(PhoneManager.unread_total() == 1, "有 1 条未读")
	PhoneManager.mark_read("xiaoyu")
	ok(PhoneManager.unread_total() == 0, "已读")
	ok(PhoneManager.can_message("xiaoyu") != "", "每天只能主动聊一次")
	# 约会：直接写入日程，检查到期与爽约
	var tomorrow := TimeManager.date_after(1)
	PhoneManager.add_date("xiaoyu", "park", tomorrow, 19)
	ok(PhoneManager.has_pending_date("xiaoyu"), "有待赴约的约会")
	ok(PhoneManager.todos.size() >= 3, "约会写入待办")
	TimeManager.next_day()
	TimeManager.minutes = 19 * 60
	ok(not PhoneManager.due_date("park").is_empty(), "约会时间到达公园可开始约会")
	ok(PhoneManager.due_date("cafe").is_empty(), "其他地点不会开始")
	var aff := Characters.get_rel_safe("xiaoyu", "affection")
	Characters.change_rel("xiaoyu", {"affection": 30, "trust": 30})
	aff = Characters.get_rel_safe("xiaoyu", "affection")
	TimeManager.next_day()
	ok(not PhoneManager.has_pending_date("xiaoyu"), "过期约会不再待赴约")
	ok(Characters.get_rel_safe("xiaoyu", "affection") < aff, "爽约降低好感")
	# 邀约评估不会崩溃
	var r := PhoneManager.invite("xiaoyu", "park", TimeManager.date_after(1), 19)
	ok(r.has("ok") and r.has("line"), "邀约返回结果")
	var r2 := Characters.evaluate_invite("suwan", "park", TimeManager.date_after(1), 19)
	ok(not r2["ok"], "陌生人拒绝约会")


func test_gift_and_talk() -> void:
	Characters.set_stage("xiaoyu", "friend")
	ok(Characters.gift_score("xiaoyu", "daisy") == 3, "小雨最爱雏菊")
	ok(Characters.gift_score("xiaoyu", "wine") < 0, "小雨讨厌红酒")
	ok(Characters.gift_score("suwan", "wine") == 3, "苏婉最爱红酒")
	GameState.add_item("daisy", 1)
	var before := Characters.get_rel_safe("xiaoyu", "affection")
	DialogueManager.start_script(Characters.gift_script("xiaoyu", "daisy"), "gift")
	run_dialogue_auto()
	ok(Characters.get_rel_safe("xiaoyu", "affection") == before + 6, "送最爱礼物好感 +6")
	ok(GameState.item_count("daisy") == 0, "礼物被送出")
	before = Characters.get_rel_safe("xiaoyu", "affection")
	Characters.state("xiaoyu")["mood"] = 70
	DialogueManager.start_script(Characters.talk_script("xiaoyu", "animals"), "talk")
	run_dialogue_auto()
	ok(Characters.get_rel_safe("xiaoyu", "affection") > before, "聊喜欢的话题增加好感")
	ok(Characters.state("xiaoyu")["known_topics"].has("animals"), "记住了她喜欢的话题")
	before = Characters.get_rel_safe("xiaoyu", "affection")
	DialogueManager.start_script(Characters.talk_script("xiaoyu", "animals"), "talk")
	run_dialogue_auto()
	ok(Characters.get_rel_safe("xiaoyu", "affection") == before, "重复话题无收益")
	DialogueManager.start_script(Characters.talk_script("xiaoyu", "work"), "talk")
	run_dialogue_auto()
	ok(Characters.can_talk("xiaoyu") != "", "每日聊天次数限制")


# ---------------------------------------------------------------- 存档

func test_save_load() -> void:
	Fx.apply([{"type": "stat", "stat": "charm", "delta": 7}, {"type": "money", "delta": 1234}, {"type": "flag", "key": "saved_flag", "value": true}, {"type": "item", "id": "rose", "delta": 2}], true)
	Characters.set_stage("suwan", "friend")
	Characters.change_rel("suwan", {"affection": 30})
	Fx.apply({"type": "contact", "char": "suwan"}, true)
	PhoneManager.receive("suwan", "测试消息")
	Events.done["gen_06_ticket"] = 1
	TimeManager.advance(200)
	var snap := {
		"money": GameState.money, "charm": GameState.get_stat("charm"), "time": TimeManager.time_text(),
		"date": TimeManager.date_key(), "aff": Characters.get_rel_safe("suwan", "affection"),
		"rng": TimeManager.rng.state,
	}
	ok(SaveManager.save("test"), "保存成功")
	var meta := SaveManager.read_meta("test")
	ok(int(meta.get("version", 0)) == SaveManager.SAVE_VERSION, "存档版本号")
	ok(meta.get("summary", {}).has("date_text"), "存档摘要")
	GameState.new_game("另一个人")
	ok(GameState.money != snap["money"], "新游戏重置了状态")
	ok(SaveManager.load_slot("test"), "读取成功")
	ok(GameState.money == snap["money"], "金钱恢复")
	ok(GameState.get_stat("charm") == snap["charm"], "属性恢复")
	ok(GameState.player_name == "测试员", "名字恢复")
	ok(GameState.get_flag("saved_flag") == true, "标记恢复")
	ok(GameState.item_count("rose") == 2, "背包恢复")
	ok(TimeManager.time_text() == snap["time"] and TimeManager.date_key() == snap["date"], "时间恢复")
	ok(Characters.stage_of("suwan") == "friend", "关系阶段恢复")
	ok(Characters.get_rel_safe("suwan", "affection") == snap["aff"], "好感恢复")
	ok(PhoneManager.threads.get("suwan", []).size() == 1, "聊天记录恢复")
	ok(Events.is_done("gen_06_ticket"), "事件进度恢复")
	ok(TimeManager.rng.state == snap["rng"], "随机数状态恢复")
	# 版本迁移：模拟 v0 存档
	var p := {"version": 0, "data": {"player": {}}}
	p = SaveManager.migrate(p)
	ok(int(p["version"]) == SaveManager.SAVE_VERSION and p["data"].has("activities"), "旧版本存档迁移")
	ok(not SaveManager.load_slot("不存在的槽位"), "读取不存在的存档返回 false")


# ---------------------------------------------------------------- 路线机器人

## 模拟玩家：每天追着目标角色的日程走，聊天、送礼、邀约、工作、睡觉，直到达成结局。
func play_route(target: String, ending: String, max_days: int, love_gift: String, seed: int = 1, money_log: Array = []) -> int:
	GameState.new_game("测试员")
	GameState.pending_morning = false
	Gallery.reset_all()  # 结局/CG 跨存档持久，每次模拟前清空，否则会直接判定已通关
	# 固定随机种子：同一用例每次结果一致；多种子统计见 test_route_seeds
	TimeManager.rng.seed = hash("%s_%d" % [target, seed])
	var slot_hours := [7, 10, 13, 17, 19]
	for d in max_days:
		_run_trigger("morning", {})
		for h in slot_hours:
			if TimeManager.minutes < h * 60:
				TimeManager.minutes = h * 60
			_bot_slot(target, love_gift)
		money_log.append(GameState.money)
		if Gallery.has("endings", ending):
			return TimeManager.day_index
		TimeManager.minutes = 23 * 60
		Activities.sleep_now()
	return -1


func _run_trigger(trigger: String, ctx: Dictionary) -> bool:
	var ran := false
	var guard := 0
	while guard < 5 and Events.try_trigger(trigger, ctx):
		ran = true
		guard += 1
		var eid := Events.current_event
		var mins := int(DialogueManager.ctx.get("minutes", 0))
		run_dialogue_auto(str(DataDB.events.get(eid, {}).get("char", "")))
		TimeManager.advance(mins)
		var ev: Dictionary = DataDB.events.get(eid, {})
		if ev.has("next"):
			Events.try_run_id(str(ev["next"]))
			run_dialogue_auto()
	return ran


func _bot_slot(target: String, love_gift: String) -> void:
	var wd := TimeManager.weekday()
	var loc := Characters.location_of(target)
	# 工作日上午去上班（目标正忙时）
	if wd <= 5 and TimeManager.minutes < 12 * 60 and Characters.schedule_entry(target).get("busy", false) and loc != "company":
		GameState.set_location("company")
		_run_trigger("enter", {"location": "company"})
		Activities.perform("company", "work")
		return
	# 按时赴约
	for e in PhoneManager.calendar:
		if e["status"] == "pending" and e["key"] == TimeManager.date_key() and TimeManager.minutes >= int(e["hour"]) * 60 - 30 and TimeManager.minutes <= int(e["hour"]) * 60 + 60:
			TimeManager.minutes = int(e["hour"]) * 60
			GameState.set_location(e["location"])
			var ev := Events.find("date", {"char": e["char"], "location": e["location"]})
			if not ev.is_empty():
				Events.run(ev, {"date_entry": int(e["id"])})
			else:
				DialogueManager.start_script(Characters.date_script(e["char"], e["location"]), "date", {"date_entry": int(e["id"])})
			run_dialogue_auto(target)
			PhoneManager.finish_date(int(e["id"]))
			TimeManager.advance(150)
			return
	if loc == "home" or not Activities.location_open(loc):
		# 晚上有待触发的「打游戏」剧情时，回家打游戏
		if TimeManager.minutes >= 19 * 60:
			GameState.set_location("apartment")
			if str(Events.find("action", {"action": "games"}).get("char", "")) == target:
				Activities.perform("apartment", "games")
				_run_trigger("action", {"action": "games"})
				return
		# 目标不在外面：提升属性
		if GameState.get_stat("fitness") < 20:
			GameState.set_location("gym")
			Activities.perform("gym", "strength")
		elif GameState.get_stat("intellect") < 40:
			GameState.set_location("apartment")
			Activities.perform("apartment", "study")
		else:
			GameState.set_location("park")
			Activities.perform("park", "walk")
		_maybe_invite(target)
		return
	GameState.set_location(loc)
	_run_trigger("enter", {"location": loc})
	if not Characters.is_present(target, GameState.location):
		return
	if Characters.is_met(target):
		if _run_trigger("talk", {"char": target}):
			return
		# 送礼
		if not Characters.state(target)["gift_today"]:
			if GameState.item_count(love_gift) == 0 and GameState.money >= 600:
				GameState.money -= int(DataDB.items[love_gift]["price"])
				GameState.add_item(love_gift, 1)
			if GameState.item_count(love_gift) > 0:
				DialogueManager.start_script(Characters.gift_script(target, love_gift), "gift")
				run_dialogue_auto(target)
		# 聊最喜欢的话题
		var topics: Dictionary = Characters.data(target).get("topics", {})
		var sorted: Array = topics.keys()
		sorted.sort_custom(func(a, b): return int(topics[a]) > int(topics[b]))
		for t in sorted:
			if Characters.can_talk(target) != "":
				break
			if Characters.state(target)["topics_today"].has(t):
				continue
			DialogueManager.start_script(Characters.talk_script(target, t), "talk")
			run_dialogue_auto(target)
			TimeManager.advance(20)
			if _run_trigger("talk", {"char": target}):
				break
	if PhoneManager.can_message(target) == "":
		var topics2: Dictionary = Characters.data(target).get("topics", {})
		var best := ""
		for t in topics2:
			if best == "" or int(topics2[t]) > int(topics2[best]):
				best = t
		PhoneManager.send_topic(target, best)
	_maybe_invite(target)


func _maybe_invite(target: String) -> void:
	if Characters.stage_index(Characters.stage_of(target)) < 2 or PhoneManager.has_pending_date(target):
		return
	if not bool(Characters.state(target).get("contact", false)):
		return
	var prefs: Dictionary = Characters.data(target).get("date_prefs", {})
	var best := ""
	for l in prefs:
		if best == "" or int(prefs[l]) > int(prefs[best]):
			best = l
	for offset in [1, 2, 3]:
		var date := TimeManager.date_after(offset)
		for hour in [10, 14, 19]:
			var r := Characters.evaluate_invite(target, best, date, hour)
			if r["ok"]:
				PhoneManager.add_date(target, best, date, hour)
				return


func test_route_xiaoyu() -> void:
	var day := play_route("xiaoyu", "xiaoyu_true", 150, "daisy")
	print("  林小雨路线：第 %d 天达成结局（阶段 %s，好感 %d/信任 %d/亲密 %d）" % [day, Characters.stage_of("xiaoyu"), Characters.get_rel_safe("xiaoyu", "affection"), Characters.get_rel_safe("xiaoyu", "trust"), Characters.get_rel_safe("xiaoyu", "intimacy")])
	_print_done("xy_")
	ok(day > 0, "林小雨路线可以完整通关")
	ok(Characters.stage_of("xiaoyu") == "lover", "最终成为恋人")
	for e in ["xy_01_meet", "xy_03_taster", "xy_04_contact", "xy_05_bento", "xy_07_closing", "xy_08_decide", "xy_09_night", "xy_10_dayoff", "xy_11_booklet", "xy_12_confession", "xy_13_room", "xy_14_farewell", "xy_15_ending"]:
		ok(Events.is_done(e), "经历了关键剧情 %s" % e)
	ok(Gallery.has("cg", "xy_cg_confess"), "解锁告白 CG")


func test_route_others() -> void:
	var d1 := play_route("xiaqing", "xiaqing_true", 150, "sports_bottle")
	print("  夏晴路线：第 %d 天达成结局（阶段 %s）" % [d1, Characters.stage_of("xiaqing")])
	_print_done("xq_")
	ok(d1 > 0, "夏晴路线可以通关")
	for e in ["xq_03_run", "xq_05_contact", "xq_06_makeover", "xq_08_hotpot", "xq_10_fight", "xq_11_students", "xq_12_choice", "xq_13_confession", "xq_14_public", "xq_15_plan", "xq_16_ending"]:
		ok(Events.is_done(e), "经历了关键剧情 %s" % e)
	ok(Gallery.has("cg", "xq_cg_confess"), "解锁夏晴告白 CG")
	var d2 := play_route("suwan", "suwan_true", 180, "mystery_novel")
	print("  苏婉路线：第 %d 天达成结局（阶段 %s，智力 %d）" % [d2, Characters.stage_of("suwan"), GameState.get_stat("intellect")])
	_print_done("sw_")
	ok(d2 > 0, "苏婉路线可以通关")
	for e in ["sw_02_game", "sw_04_her_side", "sw_06_double", "sw_09_offline", "sw_10_roof", "sw_11_home", "sw_13_confession", "sw_14_rumor", "sw_15_meeting", "sw_16_ending"]:
		ok(Events.is_done(e), "经历了关键剧情 %s" % e)
	ok(Gallery.has("cg", "sw_cg_confess"), "解锁苏婉告白 CG")


func _print_done(prefix: String) -> void:
	var arr: Array = []
	for id in DataDB.event_order:
		if str(id).begins_with(prefix) and Events.is_done(id):
			arr.append("%s@%d" % [id, int(Events.done[id])])
	print("    已完成：", ", ".join(PackedStringArray(arr)))


# ---------------------------------------------------------------- 防刷 / 回响

func test_anti_grind() -> void:
	Characters.meet("xiaoyu")
	Characters.set_stage("xiaoyu", "friend")
	var gains: Array = []
	for i in 3:
		Characters.state("xiaoyu")["gift_today"] = false
		GameState.add_item("daisy", 1)
		var before := Characters.get_rel_safe("xiaoyu", "affection")
		DialogueManager.start_script(Characters.gift_script("xiaoyu", "daisy"), "gift")
		run_dialogue_auto("xiaoyu")
		gains.append(Characters.get_rel_safe("xiaoyu", "affection") - before)
	ok(gains[0] > gains[1] and gains[1] >= gains[2] and gains[2] >= 1, "连续送同一礼物收益递减且至少为 1：%s" % str(gains))
	# 换一件礼物后重置
	Characters.state("xiaoyu")["gift_today"] = false
	GameState.add_item("snack", 1)
	DialogueManager.start_script(Characters.gift_script("xiaoyu", "snack"), "gift")
	run_dialogue_auto("xiaoyu")
	ok(int(Characters.state("xiaoyu")["gift_streak"]) == 0, "换礼物后递减计数重置")
	# 约会地点重复
	var loc := "cafe"
	var first := Characters.date_script("xiaoyu", loc)
	DialogueManager.start_script(first, "date")
	run_dialogue_auto("xiaoyu")
	ok(str(Characters.state("xiaoyu")["last_date_loc"]) == loc, "记录上次约会地点")
	var second := Characters.date_script("xiaoyu", loc)
	ok(second.size() == first.size() + 1, "同一地点连续约会多一句反应台词")
	var aff1 := 0
	var aff2 := 0
	for c in first:
		for e in c.get("effects", []):
			if e.get("type") == "rel":
				aff1 = int(e.get("affection", 0))
	for c in second:
		for e in c.get("effects", []):
			if e.get("type") == "rel":
				aff2 = int(e.get("affection", 0))
	ok(aff2 < aff1, "同一地点连续约会收益下降（%d → %d）" % [aff1, aff2])
	# 旧存档缺少新字段时取默认值
	Characters.from_dict({"states": {"xiaoyu": {"affection": 10}}})
	ok(Characters.state("xiaoyu").has("gift_streak") and Characters.state("xiaoyu").has("last_date_loc"), "旧存档补齐新字段")


## 被条件读取的标记必须有设置来源；被设置的标记若从未被读取，打印提示（结局标记除外）
func test_flag_lint() -> void:
	var setf := {}
	var readf := {}
	var walk := func(v: Variant, f: Callable) -> void:
		if v is Dictionary:
			if str(v.get("type", "")) in ["flag", "flag_add"]:
				setf[str(v.get("key", ""))] = true
			for k in ["flags", "flags_not", "flag_min"]:
				if v.get(k) is Dictionary:
					for fk in v[k]:
						readf[fk] = true
			for x in v.values():
				f.call(x, f)
		elif v is Array:
			for x in v:
				f.call(x, f)
	for src in [DataDB.events, DataDB.dialogues, DataDB.locations, DataDB.schedules, DataDB.characters]:
		walk.call(src, walk)
	for fk in readf:
		ok(setf.has(fk) or str(fk).begins_with("loc_unlocked_"), "标记 %s 被读取，且有设置来源" % fk)
	var unread: Array = []
	for fk in setf:
		if not readf.has(fk) and not str(fk).ends_with("_ending") and not str(fk).begins_with("route_closed_"):  # route_closed_ 由事件系统读取
			unread.append(fk)
	if not unread.is_empty():
		print("  [提示] 已设置但从未读取的标记：%s" % str(unread))


## 夏晴吵架后没追上去，仍可通过湖边和解回到路线
func test_route_xiaqing_recovery() -> void:
	force_worst = ["xq_10_fight"]
	var d := play_route("xiaqing", "xiaqing_true", 150, "sports_bottle")
	force_worst = []
	print("  夏晴路线（吵架没追）：第 %d 天达成结局" % d)
	ok(Events.is_done("xq_10b_reconcile"), "触发了和解事件")
	ok(GameState.flags.get("xq_reconciled", false) == true, "和解标记已设置，告白时会被提起")
	ok(d > 0, "选错后仍可通关")


## 林小雨深夜选「店算了吧」后，仍可通过道歉回到路线
func test_route_xiaoyu_recovery() -> void:
	force_worst = ["xy_09_night"]
	var d := play_route("xiaoyu", "xiaoyu_true", 150, "daisy")
	force_worst = []
	print("  林小雨路线（深夜选错）：第 %d 天达成结局" % d)
	ok(Events.is_done("xy_09b_apology"), "触发了道歉事件")
	ok(d > 0, "选错后仍可通关")


## 每次都选最差选项：每条路线都应走到坏结局，且之后路线关闭
func test_route_bad_endings() -> void:
	for r in [["xiaoyu", "xy_", "daisy"], ["xiaqing", "xq_", "sports_bottle"], ["suwan", "sw_", "mystery_novel"]]:
		force_worst_prefix = r[1]
		var d := play_route(r[0], r[0] + "_bad", 60, r[2])
		force_worst_prefix = ""
		print("  %s 坏结局：第 %d 天（阶段 %s）" % [r[0], d, Characters.stage_of(r[0])])
		_print_done(r[1])
		ok(d > 0, "%s 一直选最差选项会走到坏结局" % r[0])
		ok(GameState.get_flag("route_closed_" + r[0], false) == true, "%s 坏结局后路线关闭" % r[0])
		ok(not Gallery.has("endings", r[0] + "_true"), "%s 坏结局后没有达成真结局" % r[0])
		var left := 0
		for id in DataDB.events:
			var ev: Dictionary = DataDB.events[id]
			if str(ev.get("char", "")) == r[0] and Events.is_available(ev, str(ev.get("trigger", "enter")), {"char": r[0], "action": str(ev.get("action", ""))}):
				left += 1
		ok(left == 0, "%s 路线关闭后没有可触发的路线事件" % r[0])


## 成为朋友后十天以上不理她：走到「冷落」坏结局
func test_route_neglect() -> void:
	for r in [["xiaoyu", "daisy"], ["xiaqing", "sports_bottle"], ["suwan", "mystery_novel"]]:
		var c: String = r[0]
		GameState.new_game("测试员")
		GameState.pending_morning = false
		Gallery.reset_all()
		TimeManager.rng.seed = hash(c + "_neglect")
		var friend_day := -1
		for d in 60:
			_run_trigger("morning", {})
			if Characters.stage_of(c) == "friend":
				friend_day = TimeManager.day_index
				break
			for h in [7, 10, 13, 17, 19]:
				if TimeManager.minutes < h * 60:
					TimeManager.minutes = h * 60
				_bot_slot(c, r[1])
			TimeManager.minutes = 23 * 60
			Activities.sleep_now()
		ok(friend_day > 0, "%s 可以先成为朋友" % c)
		var end_day := -1
		for d in 20:
			TimeManager.minutes = 23 * 60
			Activities.sleep_now()
			_run_trigger("morning", {})
			if Gallery.has("endings", c + "_neglect"):
				end_day = TimeManager.day_index
				break
		print("  %s 冷落结局：第 %d 天成为朋友，第 %d 天被冷落" % [c, friend_day, end_day])
		ok(end_day > 0, "%s 十天不理会触发冷落结局" % c)
		ok(GameState.get_flag("route_closed_" + c, false) == true, "%s 冷落结局后路线关闭" % c)


## 六十天里谁都没成为恋人：「无人在意」结局，并要求回到标题
func test_ending_nobody() -> void:
	GameState.new_game("测试员")
	GameState.pending_morning = false
	Gallery.reset_all()
	var day := -1
	for d in 70:
		_run_trigger("morning", {})
		if Gallery.has("endings", "nobody_cares"):
			day = TimeManager.day_index
			break
		TimeManager.minutes = 23 * 60
		Activities.sleep_now()
	ok(day == 60, "第 60 天触发「无人在意」结局（实际 %d）" % day)
	ok(GameState.get_flag("game_over", false) == true, "结局要求返回标题")
	GameState.set_flag("game_over", false)
	# 有恋人时不触发
	Characters.set_stage("suwan", "lover")
	Gallery.reset_all()
	Events.done.erase("gen_end_nobody")
	ok(not Events.is_available(DataDB.events["gen_end_nobody"], "morning"), "有恋人时不触发")


## 多个随机种子跑每条路线，统计通关天数；任何种子失败都要定位
func test_route_seeds() -> void:
	for r in [["xiaoyu", "xiaoyu_true", "daisy"], ["xiaqing", "xiaqing_true", "sports_bottle"], ["suwan", "suwan_true", "mystery_novel"]]:
		var days: Array = []
		for sd in range(2, 7):
			var d := play_route(r[0], r[1], 180, r[2], sd)
			days.append(d)
			ok(d > 0, "%s 路线种子 %d 可通关" % [r[0], sd])
		print("  %s 多种子通关天数：%s" % [r[0], str(days)])


## 经济统计：路线机器人每天结束时的金钱。机器人只在目标正忙、且不在公司时去上班，其余时间都用来攻略，
## 代表「不刻意赚钱」的玩家；用于观察金钱是否构成取舍（太少会卡住，太多则失去决策价值）。
## 苏婉白天就在公司，机器人整条路线几乎不领工资，相当于「零工资」下限：只靠开局资金和一次性奖金也要能通关。
func test_economy() -> void:
	for r in [["xiaoyu", "xiaoyu_true", "daisy"], ["xiaqing", "xiaqing_true", "sports_bottle"], ["suwan", "suwan_true", "mystery_novel"]]:
		var log: Array = []
		var d := play_route(r[0], r[1], 180, r[2], 1, log)
		var lo: int = log.min()
		var lo_day := log.find(lo) + 1
		print("  %s 经济：开局 ¥3000，最低 ¥%d（第 %d 天），通关时 ¥%d，第 7/14/21 天 ¥%s" % [r[0], lo, lo_day, log[-1], str([log[mini(6, log.size() - 1)], log[mini(13, log.size() - 1)], log[mini(20, log.size() - 1)]])])
		ok(d > 0, "%s 路线在机器人的花钱方式下可以通关" % r[0])
		if r[0] != "suwan":
			ok(lo > 0, "%s 路线（有上班收入）全程不会身无分文" % r[0])


## 音频清单：每条授权信息齐全、文件可加载；数据里引用的 bgm / 环境音 id 都能找到音频（或回退到占位）
func test_audio() -> void:
	var req := ["kind", "id", "file", "author", "license", "commercial_ok", "attribution_required", "modification_ok", "redistributable_raw", "usage"]
	for key in Assets.audio_manifest:
		var e: Dictionary = Assets.audio_manifest[key]
		for f in req:
			ok(e.has(f), "音频清单 %s 含字段 %s" % [key, f])
		ok(bool(e.get("commercial_ok", false)), "音频 %s 允许商用" % key)
		var st := Assets.get_audio(str(e["kind"]), key.get_slice("/", 1))
		ok(st != null, "音频 %s 可加载" % key)
	var ids := {}
	for did in DataDB.dialogues:
		for c in DataDB.dialogues[did]:
			if c is Dictionary and c.has("bgm") and str(c["bgm"]) != "":
				ids[str(c["bgm"])] = "bgm"
	for lid in DataDB.locations:
		var L: Dictionary = DataDB.locations[lid]
		for k in ["bgm", "bgm_morning", "bgm_night"]:
			if L.has(k):
				ids[str(L[k])] = "bgm"
		for k in ["ambience", "ambience_night"]:
			if L.has(k):
				ids[str(L[k])] = "sfx"
	for cid in DataDB.characters:
		if DataDB.characters[cid].has("theme_bgm"):
			ids[str(DataDB.characters[cid]["theme_bgm"])] = "bgm"
	for id in ["title", "date", "rain"]:
		ids[id] = "sfx" if id == "rain" else "bgm"
	for id in ids:
		ok(Assets.get_audio(ids[id], id) != null, "引用的音频 %s/%s 存在" % [ids[id], id])
	# 别名指向同一资源：地点之间切换不会从头重播
	ok(Assets.get_audio("bgm", "park") == Assets.get_audio("bgm", "daily"), "park 与 daily 为同一曲目")
	ok(Assets.audio_gain("bgm", "daily") < 0.0, "BGM 带响度补偿")


## 女主角之间的交集事件：按日程在对应时段可触发，普通 / 恋人两种状态都能跑完
func test_crossover() -> void:
	var cases := [
		["cx_01_regular", "cafe", 6, 10, "sunny", ["xiaoyu", "suwan"], []],
		["cx_02_cover", "cafe", 6, 10, "sunny", ["xiaoyu", "suwan"], ["cx_01_regular"]],
		["cx_03_yoga", "gym", 3, 20, "sunny", ["xiaqing", "suwan"], []],
		["cx_04_spicy", "restaurant", 5, 20, "sunny", ["xiaqing", "suwan"], ["cx_03_yoga"]],
		["cx_05_brake", "park", 7, 10, "sunny", ["xiaoyu", "xiaqing"], []],
		["cx_06_poster", "park", 7, 10, "cloudy", ["xiaoyu", "xiaqing"], ["cx_05_brake"]],
	]
	for c in cases:
		for lover_of in ["", c[5][0], c[5][1]]:
			GameState.new_game("测试员")
			GameState.pending_morning = false
			for ch in c[5]:
				Characters.meet(ch)
				Characters.set_stage(ch, "acquaintance")
			if lover_of != "":
				Characters.set_stage(lover_of, "lover")
				# 已是恋人 = 该角色主线已走完；主线事件优先级更高，未完成时会先于交集事件触发
				for eid in DataDB.events:
					if str(DataDB.events[eid].get("char", "")) == lover_of:
						Events.done[eid] = 0
			for pre in c[6]:
				Events.done[pre] = 0
			TimeManager.next_day()
			for i in 10:
				TimeManager.next_day()
			_set_time(c[2], c[3])
			TimeManager.weather = c[4]
			GameState.set_location(c[1])
			ok(Characters.is_present(c[5][0], c[1]) and Characters.is_present(c[5][1], c[1]), "%s：两人按日程同时在%s" % [c[0], c[1]])
			var ev := Events.find("enter", {"location": c[1]})
			ok(str(ev.get("id", "")) == c[0], "%s 可触发（恋人：%s，实际 %s）" % [c[0], lover_of, str(ev.get("id", ""))])
			if str(ev.get("id", "")) != c[0]:
				continue
			Events.run(ev)
			var steps := run_dialogue_auto()
			ok(not DialogueManager.active and steps < 500, "%s 对话跑完（恋人：%s）" % [c[0], lover_of])
			ok(Events.is_done(c[0]), "%s 记为完成" % c[0])
	# 未认识其中一人时不触发
	GameState.new_game("测试员")
	Characters.meet("xiaoyu")
	Characters.set_stage("xiaoyu", "acquaintance")
	_set_time(6, 10)
	GameState.set_location("cafe")
	ok(str(Events.find("enter", {"location": "cafe"}).get("id", "")) != "cx_01_regular", "未认识苏婉时不触发交集事件")
