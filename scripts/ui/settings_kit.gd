class_name SettingsKit
extends RefCounted
## 设置界面的可复用组件：导航项、线性图标、滑块行、分段开关、页面标题、说明文字等。
## 颜色与按钮 / 滑块 / 滚动条样式来自 BasePanel.styled_theme()（与地图、存档一致），这里只负责布局。

const C_TEXT := Color("#fff5fc")
const C_DIM := Color("#dcc4e0")
const C_MUTED := Color("#b9a3c2")
const C_ACCENT := Color("#f5b8db")
const C_SELECTED := Color(0.80, 0.66, 0.93, 0.20)   ## 导航选中：淡紫色背景
const C_HOVER := Color(1, 1, 1, 0.06)

## 统一尺寸（游戏像素）
const LABEL_W := 260.0     ## 设置项名称列宽
const SLIDER_W := 640.0    ## 滑块长度
const VALUE_W := 110.0     ## 数值列宽（右对齐）
const ROW_GAP := 30        ## 设置项之间的间距
const FONT_LABEL := 26
const FONT_HINT := 20


# 线性图标见 LineIcon（scripts/ui/line_icon.gd）


# ---------------------------------------------------------------- 导航

## 左侧导航项：图标 + 文字，toggle 按钮；选中时淡紫色背景
static func nav_item(icon_kind: String, text: String, group: ButtonGroup, cb: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 64)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.set_corner_radius_all(TitleStyle.px(6))
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = C_HOVER
	var sel := normal.duplicate() as StyleBoxFlat
	sel.bg_color = C_SELECTED
	var sel_hover := sel.duplicate() as StyleBoxFlat
	sel_hover.bg_color = Color(C_SELECTED, 0.28)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel_hover)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20
	row.offset_right = -12
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var ic := LineIcon.new(icon_kind, 30, C_DIM)
	row.add_child(ic)
	var l := UIKit.label(text, FONT_LABEL, C_DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	b.toggled.connect(func(on: bool):
		ic.color = C_TEXT if on else C_DIM
		l.add_theme_color_override("font_color", C_TEXT if on else C_DIM))
	b.mouse_entered.connect(func(): if not b.button_pressed: l.add_theme_color_override("font_color", C_TEXT))
	b.mouse_exited.connect(func(): if not b.button_pressed: l.add_theme_color_override("font_color", C_DIM))
	b.pressed.connect(UIKit._click_sfx)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


# ---------------------------------------------------------------- 页面结构

## 一个设置页：标题 + 可选副标题 + 内容 VBox（返回内容容器）
static func page(title: String, subtitle: String = "") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", ROW_GAP)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UIKit.title(title, 32, C_TEXT))
	if subtitle != "":
		head.add_child(UIKit.label(subtitle, FONT_HINT, C_MUTED, true))
	v.add_child(head)
	return v


## 名称列：固定宽度、垂直居中
static func row_label(text: String) -> Label:
	var l := UIKit.label(text, FONT_LABEL, C_TEXT)
	l.custom_minimum_size = Vector2(LABEL_W, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## 滑块行：名称 | 固定长度滑块 | 右对齐数值。返回 HSlider（调用方可接 value_changed / drag_ended）
static func slider_row(parent: Control, text: String, value: float, mn: float, mx: float, step: float, fmt: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.add_child(row_label(text))
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(SLIDER_W, 36)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(s)
	var val := UIKit.label(str(fmt.call(value)), FONT_LABEL, C_ACCENT)
	val.custom_minimum_size = Vector2(VALUE_W, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(val)
	s.value_changed.connect(func(x): val.text = str(fmt.call(x)))
	parent.add_child(row)
	return s


## 分段开关（如 窗口模式 / 全屏模式）；index 为当前选中项，cb(i) 在切换时调用
static func segmented(parent: Control, text: String, options: Array, index: int, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.add_child(row_label(text))
	row.add_child(seg_buttons(options, index, cb, Vector2(190, 52)))
	parent.add_child(row)


## 分段按钮组（与地图时段选项同款）：返回外框，按钮依次为其 HBox 子节点
static func seg_buttons(options: Array, index: int, cb: Callable, btn_size := Vector2(150, 50), font_size := 24) -> PanelContainer:
	var seg := PanelContainer.new()
	var ssb := TitleStyle.flat(Color("#26192fe0"), 8, Color("#bd8cb38c"), 1)
	ssb.set_content_margin_all(TitleStyle.px(3))
	seg.add_theme_stylebox_override("panel", ssb)
	seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", TitleStyle.px(3))
	seg.add_child(h)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == index
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = btn_size
		b.add_theme_font_size_override("font_size", font_size)
		b.add_theme_stylebox_override("normal", TitleStyle.flat(Color(0, 0, 0, 0), 6))
		b.add_theme_stylebox_override("hover", TitleStyle.flat(Color(1, 1, 1, 0.07), 6))
		b.add_theme_stylebox_override("pressed", TitleStyle.flat(C_ACCENT, 6))
		b.add_theme_stylebox_override("hover_pressed", TitleStyle.flat(Color("#ffcde8"), 6))
		b.add_theme_color_override("font_color", C_DIM)
		b.add_theme_color_override("font_hover_color", C_TEXT)
		b.add_theme_color_override("font_pressed_color", Color("#4b224b"))
		b.add_theme_color_override("font_hover_pressed_color", Color("#4b224b"))
		b.pressed.connect(UIKit._click_sfx)
		b.pressed.connect(cb.bind(i))
		h.add_child(b)
	return seg


## 说明文字（自动换行，次要颜色）
static func hint(text: String, size: int = FONT_HINT, color: Color = C_MUTED) -> Label:
	return UIKit.label(text, size, color, true)


## 小节标题（页内分组）
static func subheading(text: String) -> Label:
	return UIKit.label(text, 24, C_ACCENT)


## 「名称：值」信息行（关于游戏）
static func info_row(parent: Control, key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	var k := UIKit.label(key, 24, C_MUTED)
	k.custom_minimum_size = Vector2(160, 0)
	row.add_child(k)
	var v := UIKit.label(value, 24, C_TEXT, true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	parent.add_child(row)
