extends Control
## 游戏主界面：场景背景 + 在场角色 + 顶部状态栏 + 活动列表 + 底部功能栏。
## 负责把玩家操作分派给各系统，并在对话结束后推进时间、检查连续剧情。

const DialogueScene := preload("res://scenes/dialogue/dialogue_box.tscn")
const PhoneScene := preload("res://scenes/phone/phone.tscn")

var bg: BackgroundView
var npc_layer: HBoxContainer
var loc_en: Label
var loc_title: Label
var loc_desc: Label
var lbl_date: Label
var lbl_time: Label
var lbl_money: Label
var stat_labels: Dictionary = {}
var bar_stamina: Panel
var lbl_stamina: Label
var bar_mood: Panel
var lbl_mood: Label
var action_list: VBoxContainer
var action_hint: Label
var dock_buttons: Dictionary = {}
var phone_badge: Label
var overlay: Control
var toast_box: VBoxContainer
var phone: Control
var dialogue_box: Control

var _panel: Control = null
var _busy := false
var _exhausted_pending := false
var _people_sig := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	GameState.stats_changed.connect(_refresh_hud)
	GameState.location_changed.connect(_on_location_changed)
	TimeManager.time_changed.connect(_refresh_hud)
	TimeManager.slot_changed.connect(_on_slot_changed)
	TimeManager.exhausted.connect(_on_exhausted)
	Bus.toast.connect(_show_toast)
	DialogueManager.finished.connect(_on_dialogue_finished)
	PhoneManager.threads_changed.connect(_refresh_badge)
	Characters.relation_changed.connect(func(_id): _refresh_people())
	Characters.relation_delta.connect(_on_relation_delta)
	Characters.stage_changed.connect(_on_stage_changed)
	Events.event_started.connect(_on_event_started)
	_show_location(GameState.location)
	_refresh_all()
	if GameState.pending_morning:
		GameState.pending_morning = false
		_morning_checks.call_deferred()


# ---------------------------------------------------------------- 构建界面
## 布局按 Figma 设计稿「都市物语 · 我的公寓」（800×478）放大 TitleStyle.S 倍实现。

const S := TitleStyle.S
const BAR_W := 72.0
## 活动 id → 图标（未列出的使用星芒图标；也可在活动数据里写 "icon" 字段）
const ACT_ICONS := {
	"sleep": "act_sleep", "nap": "act_nap", "study": "act_study", "read": "act_study",
	"training": "act_study", "work": "act_study", "overtime": "act_study",
	"workout_home": "act_workout", "strength": "act_workout", "cardio": "act_workout",
	"pt": "act_workout", "jog": "act_workout", "games": "act_game", "arcade": "act_game",
}
## 图标在各自图标框中的中心点（设计稿坐标）
const ICON_CENTER := {
	"ic_date": Vector2(8, 8.25), "act_sleep": Vector2(8, 8.5), "act_nap": Vector2(7.7, 8.1),
	"act_study": Vector2(8, 8.36), "act_game": Vector2(8, 8.67), "ic_chevron": Vector2(6.5, 6.5),
	"ic_lock": Vector2(6.5, 6.3), "ic_info": Vector2(6, 6), "ic_loc_star": Vector2(6, 6),
	"ic_title_star": Vector2(7.5, 7.5), "dock_map": Vector2(7, 7.18), "dock_phone": Vector2(7, 7),
	"dock_chars": Vector2(7, 6.9), "dock_bag": Vector2(7, 7.44), "dock_save": Vector2(7, 7),
	"dock_system": Vector2(7, 7),
}
const ICON_BOX := {
	"ic_chevron": 13.0, "ic_lock": 13.0, "ic_info": 12.0, "ic_loc_star": 12.0, "ic_title_star": 15.0,
	"dock_map": 14.0, "dock_phone": 14.0, "dock_chars": 14.0, "dock_bag": 14.0, "dock_save": 14.0, "dock_system": 14.0,
}

const C_TEXT := Color("#fff4fc")
const C_DIM := Color("#d6bedb")


func _ic(id: String) -> Control:
	return TitleStyle.icon(id, ICON_CENTER.get(id, Vector2(8, 8) * ICON_BOX.get(id, 16.0) / 16.0), ICON_BOX.get(id, 16.0))


func _t(text: String, font: Font, px: float, color: Color) -> Label:
	return TitleStyle.text(text, font, px, color)


func _chip(bg_color: Color, radius: float, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := TitleStyle.flat(bg_color, radius)
	sb.content_margin_left = pad.x * S
	sb.content_margin_right = pad.x * S
	sb.content_margin_top = pad.y * S
	sb.content_margin_bottom = pad.y * S
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _hbox(sep: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", TitleStyle.px(sep))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _vbox(sep: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", TitleStyle.px(sep))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _build() -> void:
	bg = BackgroundView.new()
	add_child(bg)

	# 场景上下渐暗层
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.66, 1.0])
	g.colors = PackedColorArray([Color8(33, 20, 42, 171), Color8(33, 20, 42, 0), Color8(33, 20, 42, 0), Color8(33, 20, 42, 166)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	npc_layer = UIKit.hbox(10)
	npc_layer.anchor_top = 1
	npc_layer.anchor_bottom = 1
	npc_layer.anchor_right = 1
	npc_layer.offset_left = 40
	npc_layer.offset_right = -560
	npc_layer.offset_top = -930
	npc_layer.offset_bottom = 30
	npc_layer.alignment = BoxContainer.ALIGNMENT_CENTER
	npc_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(npc_layer)

	_build_location_intro()
	_build_top_bar()
	_build_action_panel()
	_build_dock()

	toast_box = UIKit.vbox(10)
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -420
	toast_box.offset_right = 420
	toast_box.offset_top = 170
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN

	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	phone = PhoneScene.instantiate()
	add_child(phone)
	phone.closed.connect(_refresh_all)
	phone.settings_requested.connect(func():
		phone.close()
		_dock("system"))
	dialogue_box = DialogueScene.instantiate()
	add_child(dialogue_box)
	add_child(toast_box)


## 左上：英文地点签 + 宋体地点名 + 描述底衬
func _build_location_intro() -> void:
	var col := _vbox(3)
	col.position = Vector2(24, 90) * S
	add_child(col)
	var tag := _chip(Color("#3c2549f0"), 11, Vector2(8, 3))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var th := _hbox(6)
	th.add_child(_ic("ic_loc_star"))
	loc_en = _t("", TitleStyle.mono(1.3), 9, Color("#ffe1ef"))
	th.add_child(loc_en)
	tag.add_child(th)
	col.add_child(tag)
	loc_title = _t("", TitleStyle.serif(0.5), 32, C_TEXT)
	# 设计稿为 1px 2px 5px 模糊阴影；Godot 文字阴影不支持模糊，用半透明近似
	loc_title.add_theme_color_override("font_shadow_color", Color("#35203370"))
	loc_title.add_theme_constant_override("shadow_offset_x", TitleStyle.px(1))
	loc_title.add_theme_constant_override("shadow_offset_y", TitleStyle.px(2))
	col.add_child(loc_title)
	var desc := _chip(Color("#34223fe8"), 4, Vector2(8, 4))
	desc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	loc_desc = _t("", TitleStyle.regular(0.25), 11, C_TEXT)
	desc.add_child(loc_desc)
	col.add_child(desc)


## 顶部：日期与天气 | 金钱、体力心情、三项属性
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = TitleStyle.gradient_box(Vector2i(TitleStyle.px(770), TitleStyle.px(55)),
		[Color("#322044fa"), Color("#24182ffa")], [0.0, 1.0], TitleStyle.px(9), Color("#ddadcfa3"), 2)
	sb.texture_margin_left = 9 * S
	sb.texture_margin_right = 9 * S
	sb.texture_margin_top = 9 * S
	sb.texture_margin_bottom = 9 * S
	sb.content_margin_left = 13 * S
	sb.content_margin_right = 13 * S
	bar.add_theme_stylebox_override("panel", sb)
	bar.anchor_right = 1
	bar.offset_left = 15 * S
	bar.offset_right = -15 * S
	bar.offset_top = 13 * S
	bar.offset_bottom = (13 + 55) * S
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_drop_shadow(bar, Color("#2d182f57"), 6.5, Vector2(0, 4), 9)
	add_child(bar)
	var h := _hbox(0)
	bar.add_child(h)
	# 日期与天气
	var left := _hbox(9)
	var date_box := _chip(Color("#5b375d"), 7, Vector2.ZERO)
	date_box.custom_minimum_size = Vector2(32, 32) * S
	date_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dc := CenterContainer.new()
	dc.add_child(_ic("ic_date"))
	date_box.add_child(dc)
	left.add_child(date_box)
	var dv := _vbox(2)
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	lbl_date = _t("", TitleStyle.medium(0.35), 15, C_TEXT)
	lbl_time = _t("", TitleStyle.regular(0.2), 10, C_DIM)
	dv.add_child(lbl_date)
	dv.add_child(lbl_time)
	left.add_child(dv)
	h.add_child(left)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gap)
	# 金钱与数值
	var right := _hbox(16)
	var mv := _vbox(1)
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_child(_t("持有金钱", TitleStyle.regular(0.3), 9, C_DIM))
	lbl_money = _t("", TitleStyle.mono(0), 17, Color("#ffdfa8"))
	mv.add_child(lbl_money)
	right.add_child(mv)
	var bars := _vbox(3)
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	var r1 := _bar_row("体力", Color("#a9e7c2"))
	bar_stamina = r1[0]
	lbl_stamina = r1[1]
	bars.add_child(r1[2])
	var r2 := _bar_row("心情", Color("#fdaed1"))
	bar_mood = r2[0]
	lbl_mood = r2[1]
	bars.add_child(r2[2])
	right.add_child(bars)
	var stats := _hbox(7)
	for st in [["charm", "魅力"], ["intellect", "智力"], ["fitness", "体质"]]:
		var c := _chip(Color("#4c3356"), 5, Vector2(8, 4))
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cv := _vbox(1)
		var l1 := _t(st[1], TitleStyle.regular(0), 9, C_DIM)
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(l1)
		var l2 := _t("", TitleStyle.mono(0), 12, C_TEXT)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(l2)
		c.add_child(cv)
		stat_labels[st[0]] = l2
		stats.add_child(c)
	right.add_child(stats)
	h.add_child(right)


## 一行「标签 + 72px 进度条 + 数值」，返回 [填充条, 数值标签, 行]
func _bar_row(label: String, fill_color: Color) -> Array:
	var row := _hbox(6)
	row.add_child(_t(label, TitleStyle.regular(0), 10, C_TEXT))
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#675070"), 3))
	track.custom_minimum_size = Vector2(BAR_W, 5) * S
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", TitleStyle.flat(fill_color, 3))
	fill.size = Vector2(BAR_W, 5) * S
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	row.add_child(track)
	var val := _t("", TitleStyle.mono(0), 9, C_DIM)
	row.add_child(val)
	return [fill, val, row]


func _set_bar(fill: Panel, ratio: float) -> void:
	fill.size = Vector2(BAR_W * S * clampf(ratio, 0.0, 1.0), 5 * S)
	fill.visible = ratio > 0.0


## 在控件后方加一个同形状的投影层
func _add_drop_shadow(target: Control, color: Color, blur: float, offset: Vector2, radius: float) -> void:
	var sh := Panel.new()
	var sb := TitleStyle.flat(Color(color, 0.0), radius)
	sb.shadow_color = color
	sb.shadow_size = TitleStyle.px(blur)
	sb.shadow_offset = offset * S
	sh.add_theme_stylebox_override("panel", sb)
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.show_behind_parent = true
	target.add_child(sh)


## 右侧：「在这里可以……」行动面板
func _build_action_panel() -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = TitleStyle.gradient_box(Vector2i(TitleStyle.px(220), TitleStyle.px(320)),
		[Color("#352345fc"), Color("#24182ffa")], [0.0, 1.0], TitleStyle.px(10), Color("#c394bbbd"), 2, true)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 10 * S)
		sb.set_content_margin(side, 10 * S)
	p.add_theme_stylebox_override("panel", sb)
	p.anchor_left = 1
	p.anchor_right = 1
	p.offset_left = -(15 + 220) * S
	p.offset_right = -15 * S
	p.offset_top = 81 * S
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_add_drop_shadow(p, Color("#2817276e"), 10, Vector2(0, 6), 10)
	add_child(p)
	var v := _vbox(7)
	p.add_child(v)
	var head := _hbox(7)
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", TitleStyle.px(2))
	hm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_ic("ic_title_star"))
	head.add_child(_t("在这里可以……", TitleStyle.serif(0.3), 16, C_TEXT))
	hm.add_child(head)
	v.add_child(hm)
	action_list = _vbox(4)
	v.add_child(action_list)
	var hint := _hbox(5)
	var hintm := MarginContainer.new()
	hintm.add_theme_constant_override("margin_left", TitleStyle.px(2))
	hintm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_child(_ic("ic_info"))
	action_hint = _t("", TitleStyle.regular(0.1), 9, C_DIM)
	# 营业时间较长的地点（如「仅工作日」）文字会换行，不撑宽面板
	action_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_child(action_hint)
	hintm.add_child(hint)
	v.add_child(hintm)


## 底部快捷导航
func _build_dock() -> void:
	var dock := PanelContainer.new()
	var sb := TitleStyle.flat(Color("#24182ffa"), 10, Color("#d6a8cbad"), 1)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_content_margin(side, 5 * S)
	sb.shadow_color = Color("#1e102680")
	sb.shadow_size = TitleStyle.px(5)
	sb.shadow_offset = Vector2(0, 3) * S
	dock.add_theme_stylebox_override("panel", sb)
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_bottom = -17 * S
	add_child(dock)
	var h := _hbox(4)
	dock.add_child(h)
	var items := [
		["map", "地图", "M", "dock_map"], ["phone", "手机", "P", "dock_phone"], ["chars", "人物", "C", "dock_chars"],
		["bag", "背包", "I", "dock_bag"], ["save", "存档", "S", "dock_save"], ["system", "系统", "Esc", "dock_system"],
	]
	for it in items:
		var key: String = it[0]
		var b := TitleStyle.bare_button(Vector2(77, 35), func(): _dock(key))
		b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#493252"), 5, Color("#9c769d8a"), 1))
		b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#5c4168"), 5, Color("#d6a8cb"), 1))
		b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#3a2843"), 5, Color("#d6a8cb"), 1))
		var row := TitleStyle.button_row(b, 4)
		row.add_child(_ic(it[3]))
		row.add_child(_t(it[1], TitleStyle.medium(0), 11, C_TEXT))
		var cap := _chip(Color("#362142"), 3, Vector2.ZERO)
		var csb := cap.get_theme_stylebox("panel") as StyleBoxFlat
		csb.border_color = Color("#ba8cbab3")
		csb.set_border_width_all(TitleStyle.px(1))
		cap.custom_minimum_size = Vector2(23 if it[2] == "Esc" else 15, 15) * S
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cl := _t(it[2], TitleStyle.mono(0), 9, C_DIM)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_child(cl)
		row.add_child(cap)
		h.add_child(b)
		dock_buttons[key] = b
		if key == "phone":
			# 未读消息角标
			phone_badge = _t("", TitleStyle.mono(0), 8, Color.WHITE)
			var badge := _chip(Color("#e0568f"), 7, Vector2(4, 0))
			badge.position = Vector2(64, -5) * S
			badge.add_child(phone_badge)
			badge.visible = false
			b.add_child(badge)


# ---------------------------------------------------------------- 刷新

func _refresh_all() -> void:
	_refresh_hud()
	_refresh_actions()
	_refresh_people()
	_refresh_badge()


func _refresh_hud() -> void:
	for id in Activities.check_new_unlocks():
		Bus.notify("新地点解锁：%s" % DataDB.location_name(id), "info")
	if lbl_date == null:
		return
	lbl_date.text = TimeManager.date_text()
	lbl_time.text = "%s %s · %s · 第 %d 天" % [TimeManager.slot_name(), TimeManager.time_text(), TimeManager.weather_name(), TimeManager.day_index]
	lbl_money.text = UIKit.fmt_money(GameState.money)
	var st := GameState.get_stat("stamina")
	var mx := GameState.max_stamina()
	_set_bar(bar_stamina, float(st) / maxf(1.0, mx))
	lbl_stamina.text = "%d/%d" % [st, mx]
	var mood := GameState.get_stat("mood")
	_set_bar(bar_mood, mood / 100.0)
	lbl_mood.text = "%d/100" % mood
	for k in stat_labels:
		stat_labels[k].text = str(GameState.get_stat(k))


func _refresh_badge() -> void:
	if phone_badge == null:
		return
	var n := PhoneManager.unread_total()
	phone_badge.text = str(n) if n < 100 else "99+"
	phone_badge.get_parent().visible = n > 0


func _show_location(loc: String) -> void:
	var data := Activities.location(loc)
	loc_en.text = str(data.get("name_en", loc.to_upper()))
	loc_title.text = str(data.get("name", loc))
	loc_desc.text = str(data.get("subtitle", ""))
	loc_desc.get_parent().visible = loc_desc.text != ""
	bg.set_background(loc)
	bg.set_time_of_day(TimeManager.get_slot(), TimeManager.weather)
	_location_audio(loc)


## 地点音乐与环境音：地点数据 bgm / bgm_morning / bgm_night、ambience / ambience_night；
## 室外地点（outdoor）下雨时环境音换成雨声
func _location_audio(loc: String) -> void:
	var data := Activities.location(loc)
	var slot := TimeManager.get_slot()
	var period := "night" if slot in ["evening", "late_night"] else ("morning" if slot == "morning" else "day")
	AudioManager.play_bgm(str(data.get("bgm_" + period, data.get("bgm", "daily"))))
	var amb := str(data.get("ambience_" + period, data.get("ambience", "")))
	if TimeManager.weather == "rain" and bool(data.get("outdoor", false)):
		amb = "rain"
	AudioManager.play_ambience(amb)


func _on_event_started(eid: String) -> void:
	var ev := Events.get_event(eid)
	if str(ev.get("title", "")) != "":
		AudioManager.play_sfx("event")
	# 事件背景音乐：事件的 bgm 字段，否则用角色主题曲（对话里的 bgm 指令会再覆盖）
	var bgm := str(ev.get("bgm", Characters.data(str(ev.get("char", ""))).get("theme_bgm", "")))
	if bgm != "":
		AudioManager.play_bgm(bgm)


func _on_relation_delta(_id: String, total: int) -> void:
	AudioManager.play_sfx("rel_up" if total > 0 else "rel_down")


func _on_stage_changed(_id: String, stage: String) -> void:
	if stage in ["ambiguous", "lover"]:
		AudioManager.play_sfx("heartbeat")


func _refresh_actions() -> void:
	UIKit.clear(action_list)
	var loc := GameState.location
	for act in Activities.activities_at(loc):
		var reason := Activities.check(loc, act)
		if reason != "" and act.get("hide_when_locked", false):
			continue
		action_list.add_child(_action_row(act, reason))
	var open_t := Activities.open_text(loc)
	# 营业时间带说明（如「仅工作日」）时较长，提示另起一行
	action_hint.text = "%s%s%s" % [open_t, "\n" if open_t.contains("（") else " · ", "时间所剩不多，记得回家睡觉" if TimeManager.minutes >= 23 * 60 else "点击人物可以搭话"]


func _action_row(act: Dictionary, reason: String) -> Button:
	var locked := reason != ""
	var aid := str(act.get("id", ""))
	var b := TitleStyle.bare_button(Vector2(0, 37), func(): _do_activity(aid))
	b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#493252"), 6, Color("#936f98b3"), 1))
	b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#5a3e64"), 6, Color("#d6a8cb"), 1))
	b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#3d2945"), 6, Color("#d6a8cb"), 1))
	b.add_theme_stylebox_override("disabled", TitleStyle.flat(Color("#33283d"), 6, Color("#655570b3"), 1))
	b.disabled = locked
	b.tooltip_text = str(act.get("desc", ""))
	if locked:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var row := TitleStyle.button_row(b, 8, 9, 7, false)
	var icon_id := str(act.get("icon", ACT_ICONS.get(aid, "act_sparkle")))
	if locked:
		icon_id = "act_nap" if aid == "nap" else icon_id
	var ic := _ic(icon_id)
	if locked:
		ic.modulate = Color(1, 1, 1, 0.6)
	row.add_child(ic)
	var tv := _vbox(1)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_child(_t(str(act.get("name", "")), TitleStyle.medium(0), 12, Color("#cabad0") if locked else C_TEXT))
	var meta := reason.replace(" - ", " – ") if locked else _action_meta(act)
	if meta != "":
		tv.add_child(_t(meta, TitleStyle.regular(0), 9, Color("#bcabc4") if locked else Color("#e0c8e1")))
	row.add_child(tv)
	row.add_child(_ic("ic_lock" if locked else "ic_chevron"))
	return b


func _action_meta(act: Dictionary) -> String:
	var meta: Array = []
	var mins := int(act.get("minutes", 0))
	if mins > 0:
		meta.append(_fmt_minutes(mins))
	if int(act.get("money", 0)) > 0:
		meta.append("¥%d" % int(act["money"]))
	var st := int(act.get("stamina", 0))
	if st > 0:
		meta.append("体力−%d" % st)
	elif st < 0:
		meta.append("体力+%d" % -st)
	if act.has("hint"):
		meta.append(str(act["hint"]))
	return " · ".join(PackedStringArray(meta))


func _fmt_minutes(mins: int) -> String:
	if mins < 60:
		return "%d分钟" % mins
	if mins % 60 == 0:
		return "%d小时" % (mins / 60)
	return "%d小时%d分" % [mins / 60, mins % 60]


func _refresh_people() -> void:
	if npc_layer == null:
		return
	# 还没认识的人物不在场景里露面：初遇剧情的登场演出才是她的第一次出场
	var present := Characters.present_at(GameState.location).filter(func(i): return Characters.is_met(str(i)))
	# 在场人物、表情（心情）、服装都没变时不重建，避免关闭面板等刷新时立绘闪烁
	var sig := [GameState.location]
	for id in present:
		var sid := str(id)
		sig.append([sid, int(Characters.state(sid).get("mood", 50)), str(Characters.state(sid).get("outfit", ""))])
	var sig_str := var_to_str(sig)
	if sig_str == _people_sig and npc_layer.get_child_count() > 0:
		return
	_people_sig = sig_str
	UIKit.clear(npc_layer)
	# 半身立绘 3:4；人多时缩小以放进 1320px 宽的人物区
	var pw := minf(540.0, (1320.0 - 10.0 * (present.size() - 1)) / maxf(1.0, present.size()))
	for id in present:
		var cid := str(id)
		var v := UIKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_END
		var pv := PortraitView.new()
		pv.custom_minimum_size = Vector2(pw, pw / 0.75)
		var mood := int(Characters.state(cid).get("mood", 50))
		pv.setup(cid, "smile" if mood >= 70 else ("sad" if mood < 30 else "normal"))
		pv.set_interactive(true)
		pv.clicked.connect(_on_npc_clicked)
		v.add_child(pv)
		npc_layer.add_child(v)
		UIKit.pop_in(v)


# ---------------------------------------------------------------- 交互

func _ui_locked() -> bool:
	return _busy or DialogueManager.active or Router.busy


func _do_activity(act_id: String) -> void:
	if _ui_locked():
		return
	var loc := GameState.location
	var res := Activities.perform(loc, act_id)
	if not res["ok"]:
		Bus.notify(str(res["text"]), "warn")
		return
	match str(res.get("special", "")):
		"shop":
			_open_panel(ShopPanel.new().setup(str(res["shop"])))
			return
		"sleep":
			_do_sleep(false)
			return
	Bus.notify(str(res["text"]), "gain")
	_refresh_all()
	if _check_exhausted():
		return
	if not Events.try_trigger("action", {"action": act_id}):
		_check_arrival_like()


## 活动结束后：检查到期约会与进入类事件（例如人物刚好出现）
func _check_arrival_like() -> void:
	var due := PhoneManager.due_date(GameState.location)
	if not due.is_empty():
		_start_date(due)


func _on_npc_clicked(id: String) -> void:
	if _ui_locked():
		return
	if Events.try_trigger("talk", {"char": id}):
		return
	if not Characters.is_met(id):
		Bus.notify("对方似乎正忙，现在不是搭话的好时机……", "hint")
		return
	var p := InteractPanel.new().setup(id)
	p.talk_requested.connect(_talk)
	p.gift_requested.connect(_gift)
	p.invite_requested.connect(func(cid): _open_phone("invite", cid))
	_open_panel(p)


func _talk(id: String, topic: String) -> void:
	if not TimeManager.can_spend(20):
		Bus.notify("太晚了，改天再聊吧", "warn")
		return
	DialogueManager.start_script(Characters.talk_script(id, topic), "talk", {"minutes": 20})


func _gift(id: String, item_id: String) -> void:
	DialogueManager.start_script(Characters.gift_script(id, item_id), "gift", {"minutes": 10})


func _start_date(entry: Dictionary) -> void:
	var cid := str(entry["char"])
	var loc := str(entry["location"])
	var extra := {"date_entry": int(entry["id"]), "minutes": 150}
	var ev := Events.find("date", {"char": cid, "location": loc})
	if not ev.is_empty():
		Events.run(ev, extra)
		return
	extra["bg"] = loc
	DialogueManager.start_script(Characters.date_script(cid, loc), "date", extra)


func _on_dialogue_finished(_id: String, ctx: Dictionary) -> void:
	if ctx.get("replay", false):
		return
	_after_dialogue.call_deferred(ctx)


func _after_dialogue(ctx: Dictionary) -> void:
	if ctx.has("date_entry"):
		PhoneManager.finish_date(int(ctx["date_entry"]))
	var mins := int(ctx.get("minutes", 0))
	if mins > 0:
		TimeManager.advance(mins)
	_refresh_all()
	if DialogueManager.active:
		return
	if GameState.get_flag("game_over", false):
		GameState.set_flag("game_over", false)
		Router.goto_main_menu()
		return
	if _check_exhausted():
		return
	var eid := str(ctx.get("event_id", ""))
	if eid != "":
		var ev := Events.get_event(eid)
		if ev.has("next") and Events.try_run_id(str(ev["next"])):
			return
	# 剧情改变了位置时，刷新场景
	_show_location(GameState.location)


func _check_exhausted() -> bool:
	if _exhausted_pending and not DialogueManager.active:
		_exhausted_pending = false
		_do_sleep(true)
		return true
	return false


func _on_exhausted() -> void:
	_exhausted_pending = true
	if not DialogueManager.active and not _busy:
		_check_exhausted.call_deferred()


func _on_slot_changed(slot: String) -> void:
	bg.set_time_of_day(slot, TimeManager.weather)
	if not DialogueManager.active:
		_location_audio(GameState.location)
	_refresh_actions()
	_refresh_people()


func _on_location_changed(_loc: String) -> void:
	_show_location(GameState.location)
	_refresh_all()


# ---------------------------------------------------------------- 移动 / 睡眠

func _travel(loc: String) -> void:
	if _ui_locked() or loc == GameState.location:
		return
	if not Activities.location_unlocked(loc):
		Bus.notify("%s尚未解锁：%s" % [DataDB.location_name(loc), Activities.unlock_hint(loc)], "warn")
		return
	var mins := Activities.travel_minutes(GameState.location, loc)
	if not TimeManager.can_spend(mins):
		Bus.notify("太晚了，出不了门了", "warn")
		return
	_busy = true
	if GameState.location == "apartment":
		AudioManager.play_sfx("door_open")
	elif loc == "apartment":
		AudioManager.play_sfx("door_close")
	else:
		AudioManager.play_sfx("footsteps")
	await Router.fade_out(0.25)
	TimeManager.advance(mins)
	GameState.set_location(loc)
	PhoneManager.complete_todo_by_key("tutorial_map")
	await Router.fade_in(0.3)
	_busy = false
	if _check_exhausted():
		return
	var due := PhoneManager.due_date(loc)
	if not due.is_empty():
		_start_date(due)
		return
	Events.try_trigger("enter", {"location": loc})


func _do_sleep(forced: bool) -> void:
	if _busy:
		return
	_busy = true
	_close_panel()
	if phone.visible:
		phone.close()
	await Router.fade_out(0.6)
	var msg := Activities.sleep_now()
	if forced:
		msg = "你实在撑不住，倒头就睡了过去……\n" + msg
	_show_location(GameState.location)
	_refresh_all()
	SaveManager.autosave()
	await Router.show_caption("%s · %s\n第 %d 天" % [TimeManager.date_text(), TimeManager.weather_name(), TimeManager.day_index], 0.9)
	await Router.fade_in(0.6)
	Bus.notify(msg, "info")
	_busy = false
	GameState.pending_morning = false
	_morning_checks()


func _morning_checks() -> void:
	if Events.try_trigger("morning"):
		return
	Events.try_trigger("enter", {"location": GameState.location})


# ---------------------------------------------------------------- 面板

func _dock(key: String) -> void:
	if _ui_locked():
		return
	match key:
		"map":
			var m := MapPanel.new()
			m.location_selected.connect(_travel)
			_open_panel(m)
		"phone":
			_open_phone()
		"chars":
			_open_panel(CharacterPanel.new())
		"bag":
			_open_panel(InventoryPanel.new())
		"save":
			var sp := SavePanel.new().setup("save")
			sp.load_requested.connect(_load_slot)
			_open_panel(sp)
		"system":
			var st := SettingsPanel.new()
			st.title_requested.connect(func(): Router.goto_main_menu())
			_open_panel(st)


func _open_phone(page: String = "home", arg: String = "") -> void:
	_close_panel()
	phone.open(page, arg)


func _open_panel(p: Control) -> void:
	_close_panel()
	AudioManager.play_sfx("menu")
	overlay.add_child(p)
	_panel = p
	if p.has_signal("closed"):
		p.closed.connect(func():
			if _panel == p:
				_panel = null
			_refresh_all())


func _close_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null


func _load_slot(slot: String) -> void:
	if SaveManager.load_slot(slot):
		Router.goto_game()
	else:
		Bus.notify("读取失败：存档损坏或不存在", "warn")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if DialogueManager.active or _panel != null or phone.visible:
		return
	match event.keycode:
		KEY_M:
			_dock("map")
		KEY_P:
			_dock("phone")
		KEY_C:
			_dock("chars")
		KEY_I:
			_dock("bag")
		KEY_S:
			_dock("save")
		KEY_ESCAPE:
			_dock("system")
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 提示

func _show_toast(text: String, kind: String) -> void:
	if text == "":
		return
	var col := UITheme.ACCENT_2
	match kind:
		"gain":
			col = UITheme.GOOD
		"hint":
			col = UITheme.ACCENT
		"warn":
			col = UITheme.BAD
		"phone":
			col = UITheme.GOLD
	var p := PanelContainer.new()
	var sb := UITheme.box(Color(0.06, 0.07, 0.12, 0.92), 16, Color(col, 0.8), 2, 10, 14)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text, 24, UITheme.TEXT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toast_box.add_child(p)
	while toast_box.get_child_count() > 4:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
