class_name SavePanel
extends BasePanel
## 存档/读档：自动存档 + 12 个手动槽位，显示存档时间与进度，支持删除。
## 按 Figma 设计稿「都市物语 · 读取进度」实现（设计稿 764×438 设计像素；现与其他底栏面板统一为 BasePanel.DOCK_SIZE，内部按面板尺寸伸展）；保存模式沿用同一套样式。

signal load_requested(slot: String)

const S := TitleStyle.S

var mode := "save"   ## save / load
var grid: GridContainer
var _title_label: Label
var _en_label: Label
var _count_label: Label
var _switch_btn: Button


func _init() -> void:
	super._init()
	panel_size = DOCK_SIZE


func setup(m: String) -> SavePanel:
	mode = m
	return self


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color("#120a1cb0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	# 投影 0 9 19 #100917ba
	var shadow := Panel.new()
	var ssb := TitleStyle.flat(Color("#241830"), 12)
	ssb.shadow_color = Color("#100917ba")
	ssb.shadow_size = TitleStyle.px(19)
	ssb.shadow_offset = Vector2(0, 9) * S
	shadow.add_theme_stylebox_override("panel", ssb)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(shadow)
	add_child(shadow)

	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#241830"), 12))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_center(frame)
	frame.pivot_offset = panel_size / 2.0
	add_child(frame)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(body)
	body.add_child(_build_header())
	body.add_child(_build_grid())
	# 描边画在最上层（1px #ba8db6f5）
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 12, Color("#ba8db6f5"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(border)
	# 投影跟随弹窗缩放动画
	shadow.pivot_offset = frame.pivot_offset
	frame.item_rect_changed.connect(func(): shadow.scale = frame.scale)

	_update_titles()
	_refresh()
	_animate_in()


func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -panel_size.x / 2.0
	c.offset_right = panel_size.x / 2.0
	c.offset_top = -panel_size.y / 2.0
	c.offset_bottom = panel_size.y / 2.0


# ---------------------------------------------------------------- 构建

func _build_header() -> Control:
	var head := PanelContainer.new()
	var hsb := StyleBoxTexture.new()
	hsb.texture = TitleStyle.gradient_texture([Color("#382344"), Color("#4f2d52")], true)
	hsb.content_margin_left = 15 * S
	hsb.content_margin_right = 14 * S
	head.add_theme_stylebox_override("panel", hsb)
	head.position = Vector2.ZERO
	head.size = Vector2(panel_size.x, 52 * S)
	head.custom_minimum_size = head.size
	var row := HBoxContainer.new()
	head.add_child(row)
	var left := _hbox(10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(TitleStyle.icon("sv_title_star", Vector2(10, 10), 20))
	_title_label = TitleStyle.text("", TitleStyle.serif(0.8), 22, Color("#fff5fc"))
	left.add_child(_title_label)
	_en_label = TitleStyle.text("", TitleStyle.mono(1.5), 10, Color("#ffd0e8"))
	left.add_child(_en_label)
	row.add_child(left)
	var right := _hbox(12)
	# 游戏中可以在存档 / 读档之间切换（设计稿无此按钮，沿用标题栏按钮样式）
	_switch_btn = _header_button(Vector2(78, 28), _switch_mode)
	_switch_btn.visible = GameState.in_game
	var sl := TitleStyle.button_row(_switch_btn, 0, 10, 10)
	sl.add_child(TitleStyle.text("", TitleStyle.medium(0.3), 10, Color("#ffe7f5")))
	right.add_child(_switch_btn)
	var count := _chip(Color("#633b65"), 12, Vector2(8, 4))
	var ch := _hbox(5)
	ch.add_child(TitleStyle.icon("sv_count_star", Vector2(5.5, 5.5), 11))
	_count_label = TitleStyle.text("", TitleStyle.regular(0), 10, Color("#ffe7f5"))
	ch.add_child(_count_label)
	count.add_child(ch)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(count)
	var x := _header_button(Vector2(28, 28), close)
	TitleStyle.button_row(x, 0).add_child(TitleStyle.icon("sv_close", Vector2(7, 7), 14))
	right.add_child(x)
	row.add_child(right)
	return head


func _header_button(min_px: Vector2, cb: Callable) -> Button:
	var b := TitleStyle.bare_button(min_px, cb)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#633a63"), 6, Color("#a6779e"), 1))
	b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#7a4a7a"), 6, Color("#d6a8cb"), 1))
	b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#4f2d52"), 6, Color("#a6779e"), 1))
	return b


func _build_grid() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 滚动条：宽 5，轨道 #573b61，滑块 #d6a3cc；位于设计稿 x=748、y=64、高 348
	scroll.position = Vector2(0, 64) * S
	scroll.size = Vector2(panel_size.x - 11 * S, panel_size.y - 90 * S)
	var vbar := scroll.get_v_scroll_bar()
	var track := TitleStyle.flat(Color("#573b61"), 3)
	track.content_margin_left = 5 * S / 2.0
	track.content_margin_right = 5 * S / 2.0
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.add_theme_stylebox_override("scroll_focus", track)
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		vbar.add_theme_stylebox_override(st, TitleStyle.flat(Color("#d6a3cc") if st == "grabber" else Color("#f0c4e4"), 3))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", TitleStyle.px(14))
	m.add_theme_constant_override("margin_right", TitleStyle.px(14))
	m.add_theme_constant_override("margin_bottom", TitleStyle.px(12))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(m)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", TitleStyle.px(10))
	grid.add_theme_constant_override("v_separation", TitleStyle.px(12))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(grid)
	return scroll


func _hbox(sep: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", TitleStyle.px(sep))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _chip(color: Color, radius: float, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := TitleStyle.flat(color, radius)
	sb.content_margin_left = pad.x * S
	sb.content_margin_right = pad.x * S
	sb.content_margin_top = pad.y * S
	sb.content_margin_bottom = pad.y * S
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


# ---------------------------------------------------------------- 刷新

func _update_titles() -> void:
	panel_title = "保存进度" if mode == "save" else "读取进度"
	_title_label.text = panel_title
	_en_label.text = "SAVE GAME" if mode == "save" else "LOAD GAME"
	var sl := _switch_btn.get_child(0).get_child(0) as Label
	sl.text = "切换到读档" if mode == "save" else "切换到存档"


func _switch_mode() -> void:
	mode = "load" if mode == "save" else "save"
	_update_titles()
	_refresh()


func _refresh() -> void:
	UIKit.clear(grid)
	var n := 0
	for slot in SaveManager.slots():
		var meta := SaveManager.read_meta(str(slot))
		if not meta.is_empty():
			n += 1
		grid.add_child(_slot_card(str(slot), meta))
	_count_label.text = "%d 个已有存档" % n


func _slot_card(slot: String, meta: Dictionary) -> Control:
	var filled := not meta.is_empty()
	var card := PanelContainer.new()
	card.custom_minimum_size.y = TitleStyle.px(108)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if filled:
		var sb := StyleBoxTexture.new()
		sb.texture = TitleStyle.gradient_box(Vector2i(TitleStyle.px(233), TitleStyle.px(108)),
			[Color("#533151"), Color("#422945")], [0.0, 1.0], TitleStyle.px(7), Color("#efb2d6"), 1)
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			sb.set_texture_margin(side, 8 * S)
		_pad(sb)
		card.add_theme_stylebox_override("panel", sb)
	else:
		var esb := TitleStyle.flat(Color("#2e213c"), 7, Color("#66486ed9"), 1)
		_pad(esb)
		card.add_theme_stylebox_override("panel", esb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", TitleStyle.px(6))
	card.add_child(v)
	var name_text := "自动存档" if slot == "auto" else "存档 %02d" % int(slot)

	if not filled:
		v.add_child(TitleStyle.text(name_text, TitleStyle.medium(0.35), 13, Color("#efdcef")))
		var er := _hbox(6)
		var badge := _chip(Color("#3c2b4a"), 6, Vector2.ZERO)
		badge.custom_minimum_size = Vector2(23, 23) * S
		var bc := CenterContainer.new()
		bc.add_child(TitleStyle.icon("sv_empty", Vector2(6.5, 6.5), 13))
		badge.add_child(bc)
		er.add_child(badge)
		er.add_child(TitleStyle.text("空存档", TitleStyle.regular(0.25), 11, Color("#d9c3df")))
		v.add_child(er)
		if mode == "save" and slot != "auto":
			v.add_child(_grow())
			var br := _hbox(4)
			br.alignment = BoxContainer.ALIGNMENT_END
			var sb2 := _primary_button("保存", _ask_save.bind(slot, true))
			sb2.disabled = not SaveManager.can_save()
			br.add_child(sb2)
			v.add_child(br)
		return card

	var s: Dictionary = meta.get("summary", {})
	var top := _hbox(4)
	var tl := _hbox(4)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if slot == "auto":
		tl.add_child(TitleStyle.icon("sv_auto_star", Vector2(6, 6), 12))
	tl.add_child(TitleStyle.text(name_text, TitleStyle.medium(0.15), 12, Color("#fff5fc")))
	top.add_child(tl)
	top.add_child(TitleStyle.text(str(meta.get("saved_at_text", "")), TitleStyle.mono(0), 8.5, Color("#f0cfe8")))
	v.add_child(top)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", TitleStyle.px(1))
	info.add_child(TitleStyle.text("%s · 第 %d 天" % [s.get("date_text", ""), int(s.get("day_index", 1))], TitleStyle.medium(0), 11, Color("#fff5fc")))
	info.add_child(TitleStyle.text("%s · %s · %s" % [s.get("time_text", ""), s.get("location", ""), UIKit.fmt_money(int(s.get("money", 0)))], TitleStyle.regular(0), 10, Color("#f6e1f1")))
	v.add_child(info)
	v.add_child(_grow())
	var bottom := _hbox(4)
	var extra := "游戏时长 %s" % UIKit.fmt_playtime(int(s.get("playtime", 0)))
	var lovers: Array = s.get("lovers", [])
	if lovers.size() > 0:
		extra += " · 恋人：" + "、".join(PackedStringArray(lovers))
	if int(meta.get("version", 0)) != SaveManager.SAVE_VERSION:
		extra += " · 旧版本 v%d" % int(meta.get("version", 0))
	var el := TitleStyle.text(extra, TitleStyle.regular(0), 9, Color("#eacfe6"))
	el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	el.clip_text = true
	bottom.add_child(el)
	# 删除
	var del := TitleStyle.bare_button(Vector2(36, 24), _ask_delete.bind(slot))
	del.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#89273f"), 4, Color("#e97084"), 1))
	del.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#a3324d"), 4, Color("#ff98a8"), 1))
	del.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#6e1f33"), 4, Color("#e97084"), 1))
	del.tooltip_text = "删除存档"
	TitleStyle.button_row(del, 0).add_child(TitleStyle.icon("sv_trash", Vector2(8, 8.08), 16))
	bottom.add_child(del)
	if mode == "load":
		bottom.add_child(_primary_button("读取", _ask_load.bind(slot)))
	elif slot != "auto":
		var ow := _primary_button("覆盖", _ask_save.bind(slot, false))
		ow.disabled = not SaveManager.can_save()
		bottom.add_child(ow)
	v.add_child(bottom)
	return card


func _pad(sb: StyleBox) -> void:
	sb.content_margin_left = 12 * S
	sb.content_margin_right = 12 * S
	sb.content_margin_top = 10 * S
	sb.content_margin_bottom = 10 * S


func _grow() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 粉色主操作按钮（读取 / 保存 / 覆盖），46×24
func _primary_button(text: String, cb: Callable) -> Button:
	var b := TitleStyle.bare_button(Vector2(46, 24), cb)
	b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#f5b8db"), 4, Color("#ffd9eceb"), 1))
	b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#ffcde8"), 4, Color("#fff0f8"), 1))
	b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#e3a2c8"), 4, Color("#ffd9eceb"), 1))
	b.add_theme_stylebox_override("disabled", TitleStyle.flat(Color("#f5b8db66"), 4, Color("#ffd9ec55"), 1))
	TitleStyle.button_row(b, 0).add_child(TitleStyle.text(text, TitleStyle.medium(0), 10, Color("#4b224b")))
	return b


# ---------------------------------------------------------------- 操作

func _ask_delete(slot: String) -> void:
	_confirm("确定要删除这个存档吗？此操作无法撤销。", func():
		SaveManager.delete(slot)
		_refresh())


func _ask_save(slot: String, empty: bool) -> void:
	if empty:
		_do_save(slot)
	else:
		_confirm("覆盖这个存档？", _do_save.bind(slot))


func _ask_load(slot: String) -> void:
	if GameState.in_game:
		_confirm("读取存档？当前未保存的进度将会丢失。", func(): load_requested.emit(slot))
	else:
		load_requested.emit(slot)


func _do_save(slot: String) -> void:
	if SaveManager.save(slot):
		Bus.notify("已保存到存档 %02d" % int(slot), "info")
	else:
		Bus.notify("保存失败", "warn")
	_refresh()


func _confirm(msg: String, cb: Callable) -> void:
	var c := ConfirmPanel.new().setup(msg)
	c.confirmed.connect(cb)
	add_child(c)
