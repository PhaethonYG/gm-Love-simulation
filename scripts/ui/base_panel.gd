class_name BasePanel
extends Control
## 所有弹出面板的基类：半透明遮罩 + 居中面板 + 标题栏 + 关闭按钮 + 开关动画。
## 子类重写 build()，向 content 中添加内容。

signal closed

## 底栏面板（地图 / 人物 / 背包 / 存档 / 系统）统一尺寸：地图设计稿 780×448 设计像素
const DOCK_SIZE := Vector2(780, 448) * TitleStyle.S

var panel_title := ""
var panel_size := Vector2(1200, 800)
var close_on_dim := true
## styled = true：使用与地图 / 存档一致的设计稿外观（紫色外框、渐变标题栏、衬线标题 + 英文小字、方形关闭按钮）
var styled := false
var panel_en := ""            ## 标题旁的英文小字，如 "CHARACTERS"
var title_icon := "sv_title_star"   ## 标题栏图标（assets/ui 下的图片 id）
var frame: PanelContainer
var header: HBoxContainer
var content: VBoxContainer
var _closing := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	if styled:
		_build_styled()
		build()
		_animate_in()
		return
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, 26, UITheme.BORDER, 1, 24, 0))
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -panel_size.x / 2.0
	frame.offset_right = panel_size.x / 2.0
	frame.offset_top = -panel_size.y / 2.0
	frame.offset_bottom = panel_size.y / 2.0
	frame.pivot_offset = panel_size / 2.0
	add_child(frame)
	var root := UIKit.vbox(14)
	frame.add_child(UIKit.margin(root, 34, 26, 34, 30))
	header = UIKit.hbox(16)
	root.add_child(header)
	header.add_child(UIKit.title(panel_title, UITheme.SIZE_H1))
	header.add_child(UIKit.spacer(0, 0, true))
	_build_header_extra(header)
	header.add_child(UIKit.button("×", close, 34, Vector2(56, 52)))
	root.add_child(HSeparator.new())
	content = UIKit.vbox(14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	build()
	_animate_in()


# ---------------------------------------------------------------- 设计稿样式外框（与地图 / 存档一致）

const STYLED_FRAME := Color("#241830")
const STYLED_TEXT := Color("#fff5fc")

static var _styled_theme: Theme


func _build_styled() -> void:
	var S := TitleStyle.S
	var dim := ColorRect.new()
	dim.color = Color("#120a1cb0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	var shadow := Panel.new()
	var ssb := TitleStyle.flat(STYLED_FRAME, 12)
	ssb.shadow_color = Color("#100917ba")
	ssb.shadow_size = TitleStyle.px(19)
	ssb.shadow_offset = Vector2(0, 9) * S
	shadow.add_theme_stylebox_override("panel", ssb)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_rect(shadow)
	add_child(shadow)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", TitleStyle.flat(STYLED_FRAME, 12))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.theme = styled_theme()
	_center_rect(frame)
	frame.pivot_offset = panel_size / 2.0
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	frame.add_child(root)
	# 标题栏：52 设计像素高，横向渐变
	var head := PanelContainer.new()
	var hsb := StyleBoxTexture.new()
	hsb.texture = TitleStyle.gradient_texture([Color("#382344"), Color("#4f2d52")], true)
	hsb.content_margin_left = 15 * S
	hsb.content_margin_right = 14 * S
	head.add_theme_stylebox_override("panel", hsb)
	head.custom_minimum_size = Vector2(0, 52 * S)
	root.add_child(head)
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", TitleStyle.px(12))
	head.add_child(header)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", TitleStyle.px(10))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_title_icon())
	left.add_child(TitleStyle.text(panel_title, TitleStyle.serif(0.8), 22, STYLED_TEXT))
	if panel_en != "":
		left.add_child(TitleStyle.text(panel_en, TitleStyle.mono(1.5), 10, Color("#ffd0e8")))
	header.add_child(left)
	_build_header_extra(header)
	var x := header_button(Vector2(28, 28), close)
	TitleStyle.button_row(x, 0).add_child(TitleStyle.icon("sv_close", Vector2(7, 7), 14))
	header.add_child(x)
	# 内容区
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", TitleStyle.px(8))
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m := UIKit.margin(content, TitleStyle.px(14), TitleStyle.px(12), TitleStyle.px(14), TitleStyle.px(14))
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)
	# 描边画在最上层
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 12, Color("#ba8db6f5"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(border)
	shadow.pivot_offset = frame.pivot_offset
	frame.item_rect_changed.connect(func(): shadow.scale = frame.scale)


func _center_rect(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -panel_size.x / 2.0
	c.offset_right = panel_size.x / 2.0
	c.offset_top = -panel_size.y / 2.0
	c.offset_bottom = panel_size.y / 2.0


## 标题图标：统一放进 20 设计像素的框里，按图片比例缩放到约 16 设计像素高
func _title_icon() -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(20, 20) * TitleStyle.S
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := TitleStyle.image(title_icon)
	if img.texture != null:
		var k := TitleStyle.px(16) / maxf(img.size.y, 1.0) if not title_icon.begins_with("sv_") else 1.0
		img.size *= k
		img.position = box.custom_minimum_size / 2.0 - img.size / 2.0
	box.add_child(img)
	return box


## 标题栏里的小按钮（与存档面板一致）
static func header_button(min_px: Vector2, cb: Callable) -> Button:
	var b := TitleStyle.bare_button(min_px, cb)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#633a63"), 6, Color("#a6779e"), 1))
	b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#7a4a7a"), 6, Color("#d6a8cb"), 1))
	b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#4f2d52"), 6, Color("#a6779e"), 1))
	return b


## 左侧大立绘（人物面板、互动面板共用）：半身裁切，高度撑满所在行，宽度按立绘比例自适应，底部渐隐
static func big_portrait(id: String, e: String, est_w: float = 560.0) -> PortraitView:
	var pv := PortraitView.new()
	pv.fill_height = true
	pv.fade_bottom = 0.14
	pv.framing = "half"
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.custom_minimum_size = Vector2(est_w, 0)   # 首帧布局前的预估宽度，之后按实际高度自动修正
	pv.setup(id, e)
	return pv


## 次要按钮（中性色）：用于「告别」这类退出 / 取消性质的操作，与紫色主选项区分开
static func muted_button(b: Button) -> Button:
	var mk := func(bg: String, border: String) -> StyleBoxFlat:
		var sb := TitleStyle.flat(Color(bg), 7, Color(border), 1)
		sb.content_margin_left = TitleStyle.px(10)
		sb.content_margin_right = TitleStyle.px(10)
		sb.content_margin_top = TitleStyle.px(4)
		sb.content_margin_bottom = TitleStyle.px(4)
		return sb
	# 幽灵按钮：几乎透明的底 + 低饱和灰紫描边，跟紫色面板协调又不抢主选项
	b.add_theme_stylebox_override("normal", mk.call("#ffffff08", "#ffffff2e"))
	b.add_theme_stylebox_override("hover", mk.call("#ffffff14", "#ffffff59"))
	b.add_theme_stylebox_override("pressed", mk.call("#ffffff1f", "#ffffff73"))
	b.add_theme_stylebox_override("hover_pressed", mk.call("#ffffff1f", "#ffffff73"))
	b.add_theme_color_override("font_color", Color("#b8adbf"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b


## 内容卡片（与存档空槽位一致的深紫底 + 淡紫描边）
static func card_panel(pad_px: float = 12.0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := TitleStyle.flat(Color("#2e213c"), 7, Color("#66486ed9"), 1)
	sb.set_content_margin_all(TitleStyle.px(pad_px))
	p.add_theme_stylebox_override("panel", sb)
	return p


## 粉色主操作按钮（与存档的「读取 / 保存」一致）
static func primary_button(text: String, cb: Callable, font_size: int = 26, min_size := Vector2(0, 56)) -> Button:
	var b := UIKit.button(text, cb, font_size, min_size)
	var st := {
		"normal": TitleStyle.flat(Color("#f5b8db"), 6, Color("#ffd9eceb"), 1),
		"hover": TitleStyle.flat(Color("#ffcde8"), 6, Color("#fff0f8"), 1),
		"pressed": TitleStyle.flat(Color("#e3a2c8"), 6, Color("#ffd9eceb"), 1),
		"disabled": TitleStyle.flat(Color("#f5b8db66"), 6, Color("#ffd9ec55"), 1),
	}
	st["hover_pressed"] = st["pressed"]
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("#4b224b"))
	b.add_theme_color_override("font_disabled_color", Color("#4b224b88"))
	b.add_theme_font_override("font", TitleStyle.medium(0))
	return b


## 设计稿样式外框内的控件主题：按钮、滚动条、进度条、滑块、分隔线统一为紫粉配色
static func styled_theme() -> Theme:
	if _styled_theme != null:
		return _styled_theme
	var t := Theme.new()
	var pad := func(sb: StyleBoxFlat) -> StyleBoxFlat:
		sb.content_margin_left = TitleStyle.px(10)
		sb.content_margin_right = TitleStyle.px(10)
		sb.content_margin_top = TitleStyle.px(4)
		sb.content_margin_bottom = TitleStyle.px(4)
		return sb
	var bn: StyleBoxFlat = pad.call(TitleStyle.flat(Color("#3a2747"), 7, Color("#7d5a85"), 1))
	var bh: StyleBoxFlat = pad.call(TitleStyle.flat(Color("#553457"), 7, Color("#d6a8cb"), 1))
	var bp: StyleBoxFlat = pad.call(TitleStyle.flat(Color("#6b3f68"), 7, Color("#efb2d6"), 1))
	var bd: StyleBoxFlat = pad.call(TitleStyle.flat(Color("#2a1f35"), 7, Color("#4a3552"), 1))
	for cls in ["Button", "CheckButton"]:
		t.set_stylebox("normal", cls, bn)
		t.set_stylebox("hover", cls, bh)
		t.set_stylebox("pressed", cls, bp)
		t.set_stylebox("hover_pressed", cls, bp)
		t.set_stylebox("disabled", cls, bd)
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, STYLED_TEXT)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, Color.WHITE)
		t.set_color("font_hover_pressed_color", cls, Color.WHITE)
		t.set_color("font_disabled_color", cls, Color("#fff5fc55"))
	for sb in ["VScrollBar", "HScrollBar"]:
		var track := TitleStyle.flat(Color("#573b61"), 3)
		track.content_margin_left = TitleStyle.px(2.5)
		track.content_margin_right = TitleStyle.px(2.5)
		t.set_stylebox("scroll", sb, track)
		t.set_stylebox("scroll_focus", sb, track)
		t.set_stylebox("grabber", sb, TitleStyle.flat(Color("#d6a3cc"), 3))
		t.set_stylebox("grabber_highlight", sb, TitleStyle.flat(Color("#f0c4e4"), 3))
		t.set_stylebox("grabber_pressed", sb, TitleStyle.flat(Color("#f0c4e4"), 3))
	t.set_stylebox("background", "ProgressBar", TitleStyle.flat(Color("#3c2b4a"), 4))
	t.set_stylebox("fill", "ProgressBar", TitleStyle.flat(Color("#f5b8db"), 4))
	var sl := TitleStyle.flat(Color("#3c2b4a"), 3)
	sl.content_margin_top = 4
	sl.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", sl)
	var ga := TitleStyle.flat(Color("#e9a6cf"), 3)
	ga.content_margin_top = 4
	ga.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", ga)
	var gh := ga.duplicate() as StyleBoxFlat
	gh.bg_color = Color("#ffcde8")
	t.set_stylebox("grabber_area_highlight", "HSlider", gh)
	# 滑块手柄：常态白色圆点，悬停 / 拖动时放大并带粉色外圈
	t.set_icon("grabber", "HSlider", _dot_texture(11, Color("#fff5fc"), Color("#e9a6cf"), 0))
	t.set_icon("grabber_highlight", "HSlider", _dot_texture(14, Color.WHITE, Color("#ffcde8"), 4))
	var line := StyleBoxLine.new()
	line.color = Color("#ba8db650")
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	_styled_theme = t
	return t


## 圆形手柄贴图：r 为半径（像素），ring 为外圈宽度
static func _dot_texture(r: int, fill: Color, ring_color: Color, ring: int) -> ImageTexture:
	var d := (r + ring) * 2 + 2
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c := Vector2(d, d) / 2.0
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var col := Color(0, 0, 0, 0)
			if ring > 0:
				col = Color(ring_color, 0.45 * clampf(r + ring + 0.5 - dist, 0, 1))
			var inner := clampf(r + 0.5 - dist, 0, 1)
			if inner > 0:
				col = col.lerp(fill, inner)
				col.a = maxf(col.a, inner)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## 子类在此构建内容
func build() -> void:
	pass


func _build_header_extra(_h: HBoxContainer) -> void:
	pass


func _animate_in() -> void:
	modulate.a = 0.0
	frame.scale = Vector2(0.95, 0.95)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	tw.tween_property(frame, "scale", Vector2.ONE, 0.26)


func close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_property(frame, "scale", Vector2(0.97, 0.97), 0.16)
	await tw.finished
	closed.emit()
	queue_free()


func _on_dim_input(event: InputEvent) -> void:
	if close_on_dim and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
