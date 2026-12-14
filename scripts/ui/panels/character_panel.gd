class_name CharacterPanel
extends BasePanel
## 角色详情：已认识的角色资料、关系状态、已知喜好；以及玩家属性。
## gallery_mode = true 时用于鉴赏模式的人物图鉴（读取跨存档解锁记录）。

var gallery_mode := false
var list_box: VBoxContainer
var detail: VBoxContainer
var _current := ""


func _init() -> void:
	super._init()
	panel_title = "人物"
	panel_size = Vector2(1640, 940)


func build() -> void:
	var h := UIKit.hbox(22)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(h)
	var lp := UIKit.panel(UITheme.CARD, 18, 14)
	lp.custom_minimum_size = Vector2(300, 0)
	h.add_child(lp)
	list_box = UIKit.vbox(10)
	lp.add_child(list_box)
	detail = UIKit.vbox(12)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(detail)
	if not gallery_mode:
		list_box.add_child(UIKit.button("我的属性", _show_player, 26, Vector2(0, 62)))
	for id in Characters.ids():
		var cid := str(id)
		var known := Gallery.has("met", cid) if gallery_mode else Characters.is_met(cid)
		var b := UIKit.button(Characters.display_name(cid) if known else "？？？", func(): _show_char(cid), 26, Vector2(0, 62))
		b.disabled = not known
		list_box.add_child(b)
	if gallery_mode:
		var first := ""
		for id in Characters.ids():
			if Gallery.has("met", str(id)):
				first = str(id)
				break
		if first != "":
			_show_char(first)
		else:
			detail.add_child(UIKit.label("还没有认识任何人。", 28, UITheme.TEXT_DIM))
	else:
		_show_player()


func _show_player() -> void:
	UIKit.clear(detail)
	var host := detail
	if Assets.get_portrait("player") != null:
		var h := UIKit.hbox(24)
		h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		detail.add_child(h)
		var pv := PortraitView.new()
		pv.custom_minimum_size = Vector2(450, 600)   # 半身 3:4
		pv.framing = "half"
		pv.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pv.setup("player")
		h.add_child(pv)
		host = UIKit.vbox(12)
		host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(host)
	_player_stats(host)


func _player_stats(box: VBoxContainer) -> void:
	box.add_child(UIKit.title(GameState.player_name, 44))
	box.add_child(UIKit.label("独自在城市打拼的上班族 · 第 %d 天" % TimeManager.day_index, 24, UITheme.TEXT_DIM))
	box.add_child(HSeparator.new())
	var rows := [
		["金钱", UIKit.fmt_money(GameState.money), -1, UITheme.GOLD],
		["体力", "%d / %d" % [GameState.get_stat("stamina"), GameState.max_stamina()], float(GameState.get_stat("stamina")) / GameState.max_stamina(), UITheme.GOOD],
		["心情", str(GameState.get_stat("mood")), GameState.get_stat("mood") / 100.0, UITheme.ACCENT],
		["魅力", str(GameState.get_stat("charm")), GameState.get_stat("charm") / 100.0, UITheme.ACCENT],
		["智力", str(GameState.get_stat("intellect")), GameState.get_stat("intellect") / 100.0, UITheme.ACCENT_2],
		["体质", str(GameState.get_stat("fitness")), GameState.get_stat("fitness") / 100.0, UITheme.GOOD],
	]
	for r in rows:
		var row := UIKit.hbox(16)
		var l := UIKit.label(r[0], 28, UITheme.TEXT_DIM)
		l.custom_minimum_size = Vector2(100, 0)
		row.add_child(l)
		if float(r[2]) >= 0:
			var b := UIKit.bar(float(r[2]) * 100.0, 100, r[3], 520, 16)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
		row.add_child(UIKit.label(r[1], 28, r[3]))
		box.add_child(row)
	box.add_child(HSeparator.new())
	box.add_child(UIKit.label("提示：魅力影响初次印象与部分剧情；智力提高工资与解锁公司剧情；体质提高体力上限。心情低于 30 时，学习和锻炼效率减半。", 22, UITheme.TEXT_DIM, true))


func _show_char(id: String) -> void:
	_current = id
	UIKit.clear(detail)
	var d := Characters.data(id)
	var st := Characters.state(id)
	var stage_i := Characters.stage_index(Characters.stage_of(id))
	var h := UIKit.hbox(24)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(h)
	var pv := PortraitView.new()
	pv.custom_minimum_size = Vector2(380, 680)
	pv.framing = "full"   # 人物档案显示全身
	pv.setup(id, "smile")
	h.add_child(pv)
	var info := UIKit.vbox(10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := UIKit.scroll(info)
	h.add_child(sc)
	var title_row := UIKit.hbox(14)
	title_row.add_child(UIKit.title(str(d.get("name", id)), 44, Characters.color(id)))
	title_row.add_child(UIKit.label(str(d.get("name_en", "")), 24, UITheme.TEXT_DIM))
	info.add_child(title_row)
	info.add_child(UIKit.label("%d 岁 · %s · %s" % [int(d.get("age", 0)), d.get("job", ""), d.get("archetype", "")], 24, UITheme.TEXT_DIM))
	if not gallery_mode:
		var chips := UIKit.hbox(10)
		chips.add_child(UIKit.chip(DataDB.stage_name(Characters.stage_of(id)), Characters.color(id)))
		chips.add_child(UIKit.chip("心情：" + Characters.mood_label(id), UITheme.ACCENT_2))
		chips.add_child(UIKit.chip("约会 %d 次" % int(st.get("dates_done", 0)), UITheme.GOLD))
		info.add_child(chips)
		for key in ["affection", "trust", "intimacy"]:
			var row := UIKit.hbox(12)
			row.add_child(UIKit.label(Fx.REL_NAMES[key], 24, UITheme.TEXT_DIM))
			var col: Color = {"affection": UITheme.ACCENT, "trust": UITheme.ACCENT_2, "intimacy": UITheme.GOLD}[key]
			var b := UIKit.bar(int(st[key]), 100, col, 420, 14)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
			row.add_child(UIKit.label("%d（上限 %d）" % [int(st[key]), Characters.cap(id, key)], 22, UITheme.TEXT))
			info.add_child(row)
		if bool(st.get("contact", false)) and stage_i >= 2:
			info.add_child(UIKit.label("她现在大概在：%s（%s）" % [_loc_text(Characters.location_of(id)), Characters.activity_of(id)], 24, UITheme.GOLD, true))
	info.add_child(HSeparator.new())
	_section(info, "性格", str(d.get("personality", "")))
	_section(info, "兴趣爱好", "、".join(PackedStringArray(d.get("hobbies", []))))
	var reveal := gallery_mode or stage_i >= 2
	_section(info, "喜欢", "、".join(PackedStringArray(d.get("likes", []))) if reveal else "？？？（成为朋友后得知）")
	_section(info, "讨厌", "、".join(PackedStringArray(d.get("dislikes", []))) if reveal else "？？？（成为朋友后得知）")
	_section(info, "人物背景", str(d.get("background", "")) if (gallery_mode or stage_i >= 1) else "？？？")
	if gallery_mode or stage_i >= 3:
		_section(info, "不为人知的一面", str(d.get("background_more", "")))
	if not gallery_mode:
		var kt: Array = st.get("known_topics", [])
		if kt.size() > 0:
			var names: Array = kt.map(func(t): return DataDB.topic_name(t))
			_section(info, "她喜欢的话题", "、".join(PackedStringArray(names)))


func _loc_text(loc: String) -> String:
	return "家中" if loc == "home" else DataDB.location_name(loc)


func _section(parent: Control, t: String, body: String) -> void:
	parent.add_child(UIKit.label(t, 22, UITheme.ACCENT))
	parent.add_child(UIKit.label(body, 25, UITheme.TEXT, true))
