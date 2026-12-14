extends Control
## 虚拟智能手机：主屏（时钟/天气/应用磁贴）、消息、联系人、日历、待办、钱包、约会邀请。

signal closed
signal settings_requested

const FRAME_SIZE := Vector2(500, 1030)
const BEZEL := 11.0            ## 机身边框宽度
const SCREEN_RADIUS := 58.0    ## 屏幕圆角（像素）
const ICON_DIR := "res://assets/ui/phone/"
## 主屏磁贴：页面、标题、英文副标题、图标、颜色
const TILES := [
	["messages", "消息", "Message", "ic_message", Color("5aa894")],
	["contacts", "联系人", "Contact", "ic_contact", Color("8396d4")],
	["calendar", "日历", "Calendar", "ic_calendar", Color("e09a70")],
	["todo", "待办", "Task", "ic_task", Color("dc7aa2")],
]
const WALLET_TILE := ["wallet", "钱包", "Wallet", "ic_wallet", Color("8c82c8")]
const WEATHER_ICONS := {"sunny": "ic_sunny", "cloudy": "ic_cloudy", "rain": "ic_rain", "snow": "ic_snow"}
## 月平均气温（℃），按天气与时段微调
const MONTH_TEMP := [5, 7, 11, 17, 22, 25, 29, 30, 26, 20, 14, 8]

var frame: PanelContainer
var screen: VBoxContainer
var shade: ColorRect
var header_title: Label
var header_line: Control
var back_btn: Button
var body: VBoxContainer
var status_label: Label
var _stack: Array = []
var _chat_char := ""
var _cal_month := Vector2i.ZERO
var _cal_selected := ""
var _invite_char := ""
var _open := false
static var _clock_font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	# 机身：深色边框 + 金属描边
	frame = PanelContainer.new()
	var bz := UITheme.box(Color("15161b"), int(SCREEN_RADIUS + BEZEL), Color("9a9ca6"), 2, 0, int(BEZEL))
	bz.shadow_color = Color(0, 0, 0, 0.45)
	bz.shadow_size = 26
	frame.add_theme_stylebox_override("panel", bz)
	frame.size = FRAME_SIZE
	frame.custom_minimum_size = FRAME_SIZE
	add_child(frame)
	var scr := Control.new()
	scr.clip_contents = false
	frame.add_child(scr)
	# 壁纸 + 子页面遮罩（都裁成圆角）
	var wall := TextureRect.new()
	wall.texture = load(ICON_DIR + "wallpaper.jpg")
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scr.add_child(wall)
	TitleStyle.round_corners(wall, SCREEN_RADIUS / TitleStyle.S)
	shade = ColorRect.new()
	shade.color = Color(0.06, 0.07, 0.12, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scr.add_child(shade)
	TitleStyle.round_corners(shade, SCREEN_RADIUS / TitleStyle.S)
	screen = UIKit.vbox(0)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scr.add_child(screen)
	_build_status_bar()
	_build_header()
	body = UIKit.vbox(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_child(UIKit.vexpand(UIKit.margin(body, 22, 6, 22, 8)))
	_build_home_bar()
	PhoneManager.threads_changed.connect(_on_data_changed)
	PhoneManager.todos_changed.connect(_on_data_changed)
	PhoneManager.calendar_changed.connect(_on_data_changed)


func _build_status_bar() -> void:
	var sb := UIKit.hbox(8)
	sb.custom_minimum_size = Vector2(0, 40)
	status_label = UIKit.label("", 21, Color.WHITE)
	status_label.add_theme_font_override("font", UITheme.font(true))
	sb.add_child(status_label)
	sb.add_child(UIKit.spacer(0, 0, true))
	sb.add_child(_icon("sb_signal", Vector2(24, 16)))
	sb.add_child(_icon("sb_wifi", Vector2(22, 16)))
	var bat := PanelContainer.new()
	bat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bat.add_theme_stylebox_override("panel", UITheme.box(Color.WHITE, 8, Color(0, 0, 0, 0), 0, 0, 0))
	var bl := UIKit.label("100", 14, Color("15161b"))
	bl.add_theme_font_override("font", UITheme.font(true))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.custom_minimum_size = Vector2(38, 20)
	bat.add_child(bl)
	sb.add_child(bat)
	screen.add_child(UIKit.margin(sb, 40, 16, 34, 4))


func _build_header() -> void:
	var hb := UIKit.hbox(6)
	hb.custom_minimum_size = Vector2(0, 58)
	back_btn = _icon_button("ic_back", Vector2(40, 40), _back)
	hb.add_child(back_btn)
	var tv := UIKit.vbox(6)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	header_title = UIKit.title("", 28, Color.WHITE)
	tv.add_child(header_title)
	# 标题下的分页指示条（主屏显示）
	header_line = Control.new()
	header_line.custom_minimum_size = Vector2(0, 4)
	header_line.draw.connect(func():
		header_line.draw_rect(Rect2(0, 0, 76, 3), Color(1, 1, 1, 0.25))
		header_line.draw_rect(Rect2(0, 0, 40, 3), Color.WHITE))
	tv.add_child(header_line)
	hb.add_child(tv)
	hb.add_child(UIKit.spacer(0, 0, true))
	var gear := _icon_button("ic_gear", Vector2(36, 36), func():
		settings_requested.emit())
	gear.tooltip_text = "设置"
	hb.add_child(gear)
	screen.add_child(UIKit.margin(hb, 30, 8, 30, 6))


## 底部横条：子页面时回到主屏，主屏时收起手机
func _build_home_bar() -> void:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 34)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "返回主屏 / 收起手机"
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(func():
		var w := 150.0
		b.draw_rect(Rect2((b.size.x - w) / 2.0, b.size.y - 18, w, 5), Color(1, 1, 1, 0.9 if b.is_hovered() else 0.75)))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		if _stack.size() > 1:
			_stack = [_stack[0]]
			_render("home", "")
		else:
			close())
	screen.add_child(b)


func _icon(id: String, sz: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ICON_DIR + id + ".svg")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = sz
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _icon_button(id: String, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.icon = load(ICON_DIR + id + ".svg")
	b.expand_icon = true
	b.add_theme_color_override("icon_hover_color", Color(1, 1, 1, 0.8))
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(cb)
	b.pressed.connect(UIKit._click_sfx)
	return b


func open(page: String = "home", arg: String = "") -> void:
	_open = true
	visible = true
	_stack = []
	var x_open := 1920.0 - FRAME_SIZE.x - 70
	frame.position = Vector2(1920, (1080.0 - FRAME_SIZE.y) / 2.0)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "position:x", x_open, 0.35)
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	AudioManager.play_sfx("phone")
	_go("home")
	if page != "home":
		_go(page, arg)


func close() -> void:
	if not _open:
		return
	_open = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(frame, "position:x", 1920.0, 0.25)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _on_data_changed() -> void:
	if visible and _stack.size() > 0:
		var top: Array = _stack[-1]
		if top[0] in ["messages", "chat", "todo", "calendar", "home", "wallet"]:
			_render(top[0], top[1])


func _go(page: String, arg: String = "") -> void:
	_stack.append([page, arg])
	_render(page, arg)


func _back() -> void:
	if _stack.size() > 1:
		_stack.pop_back()
		var top: Array = _stack[-1]
		_render(top[0], top[1])


func _render(page: String, arg: String) -> void:
	status_label.text = TimeManager.time_text()
	back_btn.visible = page != "home"
	header_line.visible = page == "home"
	# 子页面压暗壁纸，保证文字可读
	shade.color.a = 0.0 if page == "home" else 0.55
	UIKit.clear(body)
	match page:
		"home":
			_page_home()
		"messages":
			_page_messages()
		"chat":
			_page_chat(arg)
		"contacts":
			_page_contacts()
		"calendar":
			_page_calendar()
		"todo":
			_page_todo()
		"wallet":
			_page_wallet()
		"invite":
			_page_invite(arg)


# ---------------------------------------------------------------- 主屏

static func clock_font() -> Font:
	if _clock_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Helvetica Neue", "PingFang SC", "Segoe UI", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
		f.font_weight = 300
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_clock_font = f
	return _clock_font


func temperature() -> int:
	var t := int(MONTH_TEMP[clampi(TimeManager.month - 1, 0, 11)])
	match TimeManager.weather:
		"rain":
			t -= 3
		"cloudy":
			t -= 1
		"snow":
			t -= 5
	var h := TimeManager.hour()
	if h < 8 or h >= 20:
		t -= 4
	elif h >= 12 and h < 16:
		t += 2
	return t


func _page_home() -> void:
	header_title.text = "主屏幕"
	var info := UIKit.vbox(4)
	var clock := UIKit.label(TimeManager.time_text(), 118, Color.WHITE)
	clock.add_theme_font_override("font", clock_font())
	clock.add_theme_constant_override("line_spacing", -12)
	info.add_child(clock)
	var dr := UIKit.hbox(10)
	dr.add_child(UIKit.label("%s · %s" % [TimeManager.date_text(true), TimeManager.weather_name()], 23, Color.WHITE))
	dr.add_child(_icon(str(WEATHER_ICONS.get(TimeManager.weather, "ic_sunny")), Vector2(30, 30)))
	info.add_child(dr)
	var lr := UIKit.hbox(8)
	lr.add_child(_icon("ic_pin", Vector2(22, 22)))
	lr.add_child(UIKit.label("%s  %d°C" % [DataDB.location_name(GameState.location), temperature()], 22, Color(1, 1, 1, 0.9)))
	info.add_child(lr)
	body.add_child(UIKit.margin(info, 10, 14, 0, 26))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	body.add_child(grid)
	var unread := PhoneManager.unread_total()
	for t in TILES:
		grid.add_child(_tile(t, Vector2(209, 150), unread if t[0] == "messages" else 0))
	var w := _tile(WALLET_TILE, Vector2(280, 116), 0, true)
	body.add_child(UIKit.margin(w, 0, 8, 0, 0))
	body.add_child(UIKit.spacer(0, 0, true))
	var up := PhoneManager.upcoming()
	if up.size() > 0:
		var e: Dictionary = up[0]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.box(Color(0.1, 0.1, 0.18, 0.55), 22, Color(1, 1, 1, 0.18), 1, 0, 16))
		var h := UIKit.hbox(12)
		h.add_child(_icon("ic_heart", Vector2(30, 30)))
		h.add_child(UIKit.label("%d月%d日 %02d:00\n与%s在%s约会" % [e["month"], e["day"], e["hour"], Characters.display_name(e["char"]), DataDB.location_name(e["location"])], 20, Color.WHITE, true))
		card.add_child(h)
		body.add_child(card)


## 应用磁贴：半透明彩色玻璃卡片，左上图标，中文标题 + 英文副标题，右侧箭头
func _tile(t: Array, sz: Vector2, badge: int, wide := false) -> Button:
	var page: String = t[0]
	var col: Color = t[4]
	var b := Button.new()
	b.custom_minimum_size = sz
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var styles := {
		"normal": UITheme.box(Color(col, 0.78), 28, Color(1, 1, 1, 0.22), 1, 0, 0),
		"hover": UITheme.box(Color(col.lightened(0.12), 0.88), 28, Color(1, 1, 1, 0.45), 1, 0, 0),
		"pressed": UITheme.box(Color(col.darkened(0.1), 0.9), 28, Color(1, 1, 1, 0.3), 1, 0, 0),
	}
	for k in styles:
		b.add_theme_stylebox_override(k, styles[k])
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func(): _go(page, ""))
	b.pressed.connect(UIKit._click_sfx)
	b.mouse_entered.connect(func():
		var tw := b.create_tween()
		b.pivot_offset = b.size / 2.0
		tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.1))
	b.mouse_exited.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 26)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 18)
	b.add_child(m)
	var text := UIKit.vbox(0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UIKit.label(str(t[1]), 24, Color.WHITE)
	tl.add_theme_font_override("font", UITheme.font(true))
	text.add_child(tl)
	text.add_child(UIKit.label(str(t[2]), 15, Color(1, 1, 1, 0.6)))
	var row := UIKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wide:
		# 宽磁贴：图标与文字同一行
		row.add_child(_icon(str(t[3]), Vector2(48, 48)))
		row.add_child(UIKit.spacer(0, 6))
		row.add_child(text)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(UIKit.spacer(0, 0, true))
		row.add_child(_icon("ic_chevron", Vector2(24, 24)))
		m.add_child(row)
	else:
		var v := UIKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(_icon(str(t[3]), Vector2(46, 46)))
		(v.get_child(0) as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(UIKit.spacer(0, 0, true))
		row.add_child(text)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ch := _icon("ic_chevron", Vector2(24, 24))
		ch.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(ch)
		v.add_child(row)
		m.add_child(v)
	if badge > 0:
		var bd := PanelContainer.new()
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bd.add_theme_stylebox_override("panel", UITheme.box(Color("ff4d6a"), 14, Color.WHITE, 2, 0, 0))
		var bl := UIKit.label(str(badge) if badge < 100 else "99+", 16, Color.WHITE)
		bl.add_theme_font_override("font", UITheme.font(true))
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.custom_minimum_size = Vector2(28, 28)
		bd.add_child(bl)
		bd.position = Vector2(sz.x - 34, 10)
		b.add_child(bd)
	return b


# ---------------------------------------------------------------- 钱包

func _page_wallet() -> void:
	header_title.text = "钱包"
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.box(Color(WALLET_TILE[4], 0.75), 26, Color(1, 1, 1, 0.25), 1, 0, 22))
	var v := UIKit.vbox(4)
	v.add_child(UIKit.label("余额", 20, Color(1, 1, 1, 0.75)))
	var ml := UIKit.label(UIKit.fmt_money(GameState.money), 52, Color.WHITE)
	ml.add_theme_font_override("font", clock_font())
	v.add_child(ml)
	card.add_child(v)
	body.add_child(card)
	body.add_child(UIKit.spacer(6))
	body.add_child(UIKit.label("最近收支", 22, UITheme.TEXT_DIM))
	var list := UIKit.vbox(8)
	body.add_child(UIKit.scroll(list))
	if GameState.ledger.is_empty():
		list.add_child(UIKit.label("还没有收支记录。", 20, UITheme.TEXT_DIM))
		return
	for i in range(GameState.ledger.size() - 1, -1, -1):
		var e: Dictionary = GameState.ledger[i]
		var delta := int(e.get("delta", 0))
		var row := UIKit.hbox(10)
		var lv := UIKit.vbox(0)
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_child(UIKit.label(DataDB.location_name(str(e.get("loc", ""))), 21, Color.WHITE))
		lv.add_child(UIKit.label("第 %d 天  %s" % [int(e.get("day", 0)), str(e.get("time", ""))], 16, UITheme.TEXT_DIM))
		row.add_child(lv)
		row.add_child(UIKit.label(("+" if delta > 0 else "-") + UIKit.fmt_money(absi(delta)), 23, UITheme.GOOD if delta > 0 else UITheme.BAD))
		var c := UIKit.card(12)
		c.add_child(row)
		list.add_child(c)


# ---------------------------------------------------------------- 消息

func _page_messages() -> void:
	header_title.text = "消息"
	var list := UIKit.vbox(10)
	body.add_child(UIKit.scroll(list))
	if PhoneManager.threads.is_empty():
		list.add_child(UIKit.label("还没有任何聊天。\n和别人交换联系方式后，就能在这里聊天了。", 22, UITheme.TEXT_DIM, true))
	for id in Characters.ids():
		if not PhoneManager.threads.has(id):
			continue
		var t: Array = PhoneManager.threads[id]
		var last := str(t[-1]["text"]) if t.size() > 0 else "（暂无消息）"
		if last.length() > 18:
			last = last.substr(0, 18) + "…"
		var unread := PhoneManager.unread_count(id)
		var cid := str(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 96)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _go("chat", cid))
		var h := UIKit.hbox(14)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 16
		h.offset_right = -16
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.add_child(_avatar(cid, 60))
		var v := UIKit.vbox(2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(UIKit.title(Characters.display_name(cid), 24))
		v.add_child(UIKit.label(last, 20, UITheme.TEXT_DIM))
		h.add_child(v)
		if unread > 0:
			h.add_child(UIKit.chip(str(unread), UITheme.ACCENT, 20))
		list.add_child(b)


func _avatar(id: String, s: int) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(s, s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UITheme.box(Characters.color(id), int(s / 2.0), Color(1, 1, 1, 0.5), 2, 0, 0))
	var l := UIKit.title(Characters.display_name(id).substr(Characters.display_name(id).length() - 1, 1), int(s * 0.45), Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _page_chat(id: String) -> void:
	_chat_char = id
	header_title.text = Characters.display_name(id)
	PhoneManager.mark_read.call_deferred(id)
	var list := UIKit.vbox(10)
	var sc := UIKit.scroll(list)
	body.add_child(sc)
	var t: Array = PhoneManager.threads.get(id, [])
	var last_day := -1
	for i in t.size():
		var m: Dictionary = t[i]
		if int(m.get("day", 0)) != last_day:
			last_day = int(m.get("day", 0))
			var dl := UIKit.label("—— 第 %d 天 ——" % last_day, 18, UITheme.TEXT_DIM)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(dl)
		list.add_child(_bubble(m, id, i))
	# 输入区：选择话题
	var reason := PhoneManager.can_message(id)
	body.add_child(HSeparator.new())
	if reason != "":
		body.add_child(UIKit.label(reason, 20, UITheme.TEXT_DIM, true))
	else:
		body.add_child(UIKit.label("发一条消息：", 20, UITheme.TEXT_DIM))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		var topics: Dictionary = DataDB.config.get("topics", {})
		for tp in topics:
			var topic := str(tp)
			flow.add_child(UIKit.button(str(topics[tp]), func(): PhoneManager.send_topic(id, topic), 20, Vector2(0, 44)))
		body.add_child(flow)
	if Characters.stage_index(Characters.stage_of(id)) >= 2:
		body.add_child(UIKit.accent_button("约会邀请", func(): _go("invite", id), 22, Vector2(0, 52)))
	_scroll_bottom.call_deferred(sc)


func _scroll_bottom(sc: ScrollContainer) -> void:
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


func _bubble(m: Dictionary, id: String, index: int) -> Control:
	var mine := str(m.get("from", "")) == "me"
	var row := UIKit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	var p := PanelContainer.new()
	var col := Color(UITheme.ACCENT, 0.85) if mine else Color(1, 1, 1, 0.1)
	var sb := UITheme.box(col, 18, Color(0, 0, 0, 0), 0, 0, 12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	p.add_theme_stylebox_override("panel", sb)
	var v := UIKit.vbox(6)
	p.add_child(v)
	var l := UIKit.label(str(m.get("text", "")), 22, Color.WHITE, true)
	l.custom_minimum_size = Vector2(0, 0)
	var est := mini(360, 24 + str(m.get("text", "")).length() * 22)
	p.custom_minimum_size = Vector2(est, 0)
	v.add_child(l)
	v.add_child(UIKit.label(str(m.get("time", "")), 16, Color(1, 1, 1, 0.5)))
	if m.has("invite"):
		var state := str(m.get("invite_state", ""))
		if state == "open":
			var h := UIKit.hbox(8)
			h.add_child(UIKit.accent_button("接受", func(): PhoneManager.respond_invite(id, index, true), 20, Vector2(90, 42)))
			h.add_child(UIKit.button("婉拒", func(): PhoneManager.respond_invite(id, index, false), 20, Vector2(90, 42)))
			v.add_child(h)
			p.custom_minimum_size.x = 360
		else:
			v.add_child(UIKit.label("已接受" if state == "accepted" else "已婉拒", 18, UITheme.GOLD))
	if not mine:
		row.add_child(_avatar(id, 44))
	row.add_child(p)
	return row


# ---------------------------------------------------------------- 联系人

func _page_contacts() -> void:
	header_title.text = "联系人"
	var list := UIKit.vbox(10)
	body.add_child(UIKit.scroll(list))
	var ids := Characters.contact_ids()
	if ids.is_empty():
		list.add_child(UIKit.label("通讯录是空的。\n和别人熟悉之后，也许能交换联系方式。", 22, UITheme.TEXT_DIM, true))
	for id in ids:
		var cid := str(id)
		var card := UIKit.card(14)
		var h := UIKit.hbox(12)
		card.add_child(h)
		h.add_child(_avatar(cid, 64))
		var v := UIKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.title(Characters.display_name(cid), 24))
		v.add_child(UIKit.label("%s · %s" % [Characters.data(cid).get("job", ""), DataDB.stage_name(Characters.stage_of(cid))], 20, UITheme.TEXT_DIM))
		h.add_child(v)
		h.add_child(UIKit.button("聊天", func(): _go("chat", cid), 20, Vector2(84, 46)))
		list.add_child(card)


# ---------------------------------------------------------------- 日历

func _page_calendar() -> void:
	header_title.text = "日历"
	if _cal_month == Vector2i.ZERO:
		_cal_month = Vector2i(TimeManager.year, TimeManager.month)
	var y := _cal_month.x
	var m := _cal_month.y
	var nav := UIKit.hbox(8)
	nav.add_child(UIKit.button("‹", func(): _shift_month(-1), 24, Vector2(50, 44)))
	var ml := UIKit.title("%d年%d月" % [y, m], 26)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(ml)
	nav.add_child(UIKit.button("›", func(): _shift_month(1), 24, Vector2(50, 44)))
	body.add_child(nav)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	for wn in ["一", "二", "三", "四", "五", "六", "日"]:
		var l := UIKit.label(wn, 18, UITheme.TEXT_DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(68, 26)
		grid.add_child(l)
	var first_wd := TimeManager.weekday_of(y, m, 1)
	for i in first_wd - 1:
		grid.add_child(UIKit.spacer(0, 68))
	var today := TimeManager.date_key()
	for d in range(1, TimeManager.days_in_month(y, m) + 1):
		var key := TimeManager.make_key(y, m, d)
		var entries := PhoneManager.entries_on(y, m, d)
		var b := Button.new()
		b.custom_minimum_size = Vector2(68, 60)
		b.focus_mode = Control.FOCUS_NONE
		b.text = str(d) + ("\n♥" if entries.size() > 0 else "")
		b.add_theme_font_size_override("font_size", 18)
		if key == today:
			b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.ACCENT_2, 0.45), 10, UITheme.ACCENT_2, 2, 0, 2))
		elif key == _cal_selected:
			b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.ACCENT, 0.35), 10, UITheme.ACCENT, 2, 0, 2))
		if key < today:
			b.modulate = Color(1, 1, 1, 0.5)
		b.pressed.connect(func():
			_cal_selected = key
			_render("calendar", ""))
		grid.add_child(b)
	body.add_child(HSeparator.new())
	var list := UIKit.vbox(8)
	body.add_child(UIKit.scroll(list))
	var shown: Array = []
	if _cal_selected != "":
		var parts := _cal_selected.split("-")
		shown = PhoneManager.entries_on(int(parts[0]), int(parts[1]), int(parts[2]))
		list.add_child(UIKit.label("%s 的安排：" % _cal_selected, 20, UITheme.TEXT_DIM))
	else:
		shown = PhoneManager.upcoming()
		list.add_child(UIKit.label("即将到来的安排：", 20, UITheme.TEXT_DIM))
	if shown.is_empty():
		list.add_child(UIKit.label("没有安排", 22, UITheme.TEXT_DIM))
	var status_names := {"pending": "待赴约", "done": "已完成", "missed": "已爽约"}
	for e in shown:
		list.add_child(UIKit.label("%d月%d日 %02d:00  与%s · %s【%s】" % [e["month"], e["day"], e["hour"], Characters.display_name(e["char"]), DataDB.location_name(e["location"]), status_names.get(e["status"], "")], 21, UITheme.GOLD if e["status"] == "pending" else UITheme.TEXT, true))


func _shift_month(delta: int) -> void:
	var y := _cal_month.x
	var m := _cal_month.y + delta
	if m < 1:
		m = 12
		y -= 1
	elif m > 12:
		m = 1
		y += 1
	_cal_month = Vector2i(y, m)
	_render("calendar", "")


# ---------------------------------------------------------------- 待办

func _page_todo() -> void:
	header_title.text = "待办事项"
	var list := UIKit.vbox(8)
	body.add_child(UIKit.scroll(list))
	for t in PhoneManager.todos:
		var tid := int(t["id"])
		var h := UIKit.hbox(8)
		var cb := CheckBox.new()
		cb.button_pressed = bool(t["done"])
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(func(_on): PhoneManager.toggle_todo(tid))
		h.add_child(cb)
		var l := UIKit.label(str(t["text"]), 21, UITheme.TEXT_DIM if t["done"] else UITheme.TEXT, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UIKit.button("×", func(): PhoneManager.remove_todo(tid), 20, Vector2(44, 40)))
		list.add_child(h)
	if PhoneManager.todos.is_empty():
		list.add_child(UIKit.label("没有待办事项。", 22, UITheme.TEXT_DIM))
	var add := UIKit.hbox(8)
	var le := LineEdit.new()
	le.placeholder_text = "添加新的待办…"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.add_theme_font_size_override("font_size", 20)
	add.add_child(le)
	var do_add := func():
		if le.text.strip_edges() != "":
			PhoneManager.add_todo(le.text.strip_edges())
	le.text_submitted.connect(func(_t): do_add.call())
	add.add_child(UIKit.button("添加", do_add, 20, Vector2(80, 44)))
	body.add_child(add)


# ---------------------------------------------------------------- 约会邀请

func _page_invite(id: String) -> void:
	header_title.text = "约会邀请"
	var candidates: Array = Characters.contact_ids().filter(func(c): return Characters.stage_index(Characters.stage_of(c)) >= 2)
	if candidates.is_empty():
		body.add_child(UIKit.label("还没有可以邀约的对象。\n关系达到「朋友」并拥有联系方式后才能发出约会邀请。", 22, UITheme.TEXT_DIM, true))
		return
	if id == "" or not candidates.has(id):
		id = str(candidates[0])
	_invite_char = id
	var who := OptionButton.new()
	for c in candidates:
		who.add_item(Characters.display_name(c))
	who.selected = candidates.find(id)
	who.item_selected.connect(func(i): _invite_char = str(candidates[i]))
	_field("邀请对象", who)
	var spots: Array = []
	for loc_id in DataDB.location_order:
		if DataDB.locations[loc_id].get("date_spot", false) and Activities.location_unlocked(loc_id):
			spots.append(loc_id)
	var where := OptionButton.new()
	for s in spots:
		where.add_item("%s（约 %s）" % [DataDB.location_name(s), UIKit.fmt_money(int(DataDB.config.get("date_cost", {}).get(s, 0)))])
	_field("地点", where)
	var when := OptionButton.new()
	var dates: Array = []
	for i in range(0, 7):
		var d := TimeManager.date_after(i)
		dates.append(d)
		var wd := TimeManager.weekday_of(int(d["year"]), int(d["month"]), int(d["day"]))
		when.add_item(("今天 " if i == 0 else ("明天 " if i == 1 else "")) + "%d月%d日 %s" % [d["month"], d["day"], TimeManager.WEEKDAY_NAMES[wd]])
	when.selected = 1
	_field("日期", when)
	var hours: Array = DataDB.config.get("invite_hours", [10, 14, 19])
	var hour_opt := OptionButton.new()
	for h in hours:
		hour_opt.add_item("%02d:00" % int(h))
	hour_opt.selected = mini(1, hours.size() - 1)
	_field("时间", hour_opt)
	body.add_child(UIKit.label("提示：约会当天在约定时间前后到达约定地点即可开始约会。爽约会大幅降低关系。", 18, UITheme.TEXT_DIM, true))
	body.add_child(UIKit.spacer(0, 0, true))
	body.add_child(UIKit.accent_button("发送邀请", func():
		var date: Dictionary = dates[when.selected]
		var hour := int(hours[hour_opt.selected])
		if when.selected == 0 and hour * 60 <= TimeManager.minutes:
			Bus.notify("这个时间已经过去了", "warn")
			return
		PhoneManager.invite(_invite_char, str(spots[where.selected]), date, hour)
		_stack.pop_back()
		_go("chat", _invite_char), 24, Vector2(0, 60)))


func _field(label: String, ctrl: Control) -> void:
	var h := UIKit.hbox(12)
	var l := UIKit.label(label, 22, UITheme.TEXT_DIM)
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl.custom_minimum_size = Vector2(0, 50)
	ctrl.add_theme_font_size_override("font_size", 21)
	ctrl.focus_mode = Control.FOCUS_NONE
	h.add_child(ctrl)
	body.add_child(h)
