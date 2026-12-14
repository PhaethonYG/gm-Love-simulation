class_name NamePanel
extends BasePanel
## 新游戏：输入主角姓名。按 Figma 设计稿「都市物语 · 新的故事」弹窗实现（宽 418 设计像素）。

signal name_confirmed(player_name: String)

var edit: LineEdit
var _input_box: PanelContainer


func _init() -> void:
	super._init()
	panel_title = "新的故事"


## 不使用 BasePanel 的通用外框，自行构建设计稿样式；开关动画与 close() 沿用基类
func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color("#140a20a0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	# 外层两层阴影：粉色光晕（0 0 16 #d980ad33）+ 深色投影（0 14 34 #11091bc2）
	var glow := _shadow_box(Color("#d980ad33"), 16, Vector2.ZERO)
	glow.set_anchors_preset(Control.PRESET_CENTER)
	glow.grow_horizontal = Control.GROW_DIRECTION_BOTH
	glow.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(glow)
	var drop := _shadow_box(Color("#11091bc2"), 34, Vector2(0, 14))
	glow.add_child(drop)

	# 弹窗本体：圆角遮罩裁剪子节点
	frame = PanelContainer.new()
	var mask := TitleStyle.flat(Color.WHITE, 12)
	frame.add_theme_stylebox_override("panel", mask)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	frame.custom_minimum_size.x = TitleStyle.px(418)
	drop.add_child(frame)
	var bg := TextureRect.new()
	bg.texture = TitleStyle.gradient_texture([Color("#fff5fc"), Color("#f0ddef")], false)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(bg)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	frame.add_child(col)
	col.add_child(_build_header())
	col.add_child(_build_body())
	col.add_child(_build_footer())
	# 描边（1px #efb6dc）画在最上层
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 12, Color("#efb6dc"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop.add_child(border)

	frame.resized.connect(func(): frame.pivot_offset = frame.size / 2.0)
	_animate_in()
	edit.grab_focus.call_deferred()
	edit.caret_column = edit.text.length()


func _shadow_box(color: Color, blur_px: float, offset_px: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := TitleStyle.flat(Color("#f6e8f4"), 12)
	sb.shadow_color = color
	sb.shadow_size = TitleStyle.px(blur_px)
	sb.shadow_offset = offset_px * TitleStyle.S
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_header() -> Control:
	var head := PanelContainer.new()
	var hsb := StyleBoxTexture.new()
	hsb.texture = TitleStyle.gradient_texture([Color("#372149"), Color("#563058")], true)
	hsb.content_margin_left = 21 * TitleStyle.S
	hsb.content_margin_right = 21 * TitleStyle.S
	hsb.content_margin_top = 4 * TitleStyle.S
	hsb.content_margin_bottom = 4 * TitleStyle.S
	head.add_theme_stylebox_override("panel", hsb)
	var row := HBoxContainer.new()
	head.add_child(row)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag := HBoxContainer.new()
	tag.add_theme_constant_override("separation", TitleStyle.px(5))
	tag.add_child(TitleStyle.icon("dlg_star"))
	tag.add_child(TitleStyle.text("NEW GAME", TitleStyle.mono(2.4), 10, Color("#ffbfdf")))
	titles.add_child(tag)
	titles.add_child(TitleStyle.text(panel_title, TitleStyle.serif(1.55), 24, Color("#fff7fc")))
	row.add_child(titles)
	# 关闭按钮 32×32
	var x := TitleStyle.bare_button(Vector2(32, 32), close)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#673c68"), 7, Color("#96638c"), 1))
	x.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#7d4a7d"), 7, Color("#c08ab5"), 1))
	x.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#56315a"), 7, Color("#96638c"), 1))
	TitleStyle.button_row(x, 0).add_child(TitleStyle.icon("dlg_close"))
	row.add_child(x)
	return head


func _build_body() -> Control:
	var m := MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, TitleStyle.px(22))
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, TitleStyle.px(14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", TitleStyle.px(13))
	m.add_child(v)
	v.add_child(TitleStyle.text("四月，你搬进了这座城市的一间小公寓。\n新的生活就要开始了——请告诉我们你的名字。",
		TitleStyle.regular(0.25), 13, Color("#513551"), 20))
	var field := VBoxContainer.new()
	field.add_theme_constant_override("separation", TitleStyle.px(6))
	v.add_child(field)
	var lab := HBoxContainer.new()
	lab.add_theme_constant_override("separation", TitleStyle.px(7))
	lab.add_child(TitleStyle.text("你的名字", TitleStyle.medium(0.6), 12, Color("#59304f")))
	lab.add_child(TitleStyle.text("PLAYER NAME", TitleStyle.mono(1.25), 9, Color("#805371")))
	field.add_child(lab)
	# 输入框：白底 + 1.5px #ab5588 描边 + 淡粉外发光
	_input_box = PanelContainer.new()
	_input_box.custom_minimum_size.y = TitleStyle.px(42)
	var isb := TitleStyle.flat(Color("#fffafe"), 7, Color("#ab5588"), 1.5)
	isb.shadow_color = Color("#cc75ac30")
	isb.shadow_size = TitleStyle.px(2.5)
	isb.content_margin_left = 12 * TitleStyle.S
	isb.content_margin_right = 12 * TitleStyle.S
	_input_box.add_theme_stylebox_override("panel", isb)
	field.add_child(_input_box)
	var irow := HBoxContainer.new()
	irow.add_theme_constant_override("separation", TitleStyle.px(9))
	_input_box.add_child(irow)
	irow.add_child(TitleStyle.icon("dlg_user"))
	edit = LineEdit.new()
	edit.text = str(DataDB.config.get("start", {}).get("player_name", "周远"))
	edit.max_length = 8
	edit.placeholder_text = "请输入名字"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.add_theme_font_override("font", TitleStyle.medium(0.5))
	edit.add_theme_font_size_override("font_size", TitleStyle.px(15))
	edit.add_theme_color_override("font_color", Color("#3f2442"))
	edit.add_theme_color_override("font_placeholder_color", Color("#3f244266"))
	edit.add_theme_color_override("caret_color", Color("#ab5588"))
	edit.add_theme_color_override("selection_color", Color("#f2b5d980"))
	for st in ["normal", "focus", "read_only"]:
		edit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	edit.text_submitted.connect(func(_t): _ok())
	irow.add_child(edit)
	return m


func _build_footer() -> Control:
	var foot := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("#f1dfef")
	fsb.border_color = Color("#dec0d9")
	fsb.border_width_top = 1
	fsb.content_margin_left = 22 * TitleStyle.S
	fsb.content_margin_right = 22 * TitleStyle.S
	fsb.content_margin_top = 13 * TitleStyle.S
	fsb.content_margin_bottom = 13 * TitleStyle.S
	foot.add_theme_stylebox_override("panel", fsb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", TitleStyle.px(9))
	foot.add_child(row)
	# 取消
	var cancel := TitleStyle.bare_button(Vector2(72, 34), close)
	cancel.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#fbf1fa"), 6, Color("#d6a7c9"), 1))
	cancel.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#fff8fd"), 6, Color("#c48ab4"), 1))
	cancel.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#f3e2f0"), 6, Color("#c48ab4"), 1))
	TitleStyle.button_row(cancel, 0).add_child(TitleStyle.text("取消", TitleStyle.medium(0.55), 13, Color("#5d3558")))
	row.add_child(cancel)
	# 开始生活：#773461 → #974578 渐变
	var start := TitleStyle.bare_button(Vector2(124, 34), _ok)
	var tex := StyleBoxTexture.new()
	tex.texture = TitleStyle.gradient_box(Vector2i(TitleStyle.px(124), TitleStyle.px(34)),
		[Color("#773461"), Color("#974578")], [0.0, 1.0], TitleStyle.px(6), Color("#954779"), 1)
	for st in ["normal", "hover", "pressed"]:
		start.add_theme_stylebox_override(st, tex)
	start.mouse_entered.connect(func(): start.self_modulate = Color(1.12, 1.12, 1.12))
	start.mouse_exited.connect(func(): start.self_modulate = Color.WHITE)
	var srow := TitleStyle.button_row(start, 7)
	srow.add_child(TitleStyle.text("开始生活", TitleStyle.medium(0.55), 13, Color.WHITE))
	srow.add_child(TitleStyle.icon("dlg_arrow"))
	row.add_child(start)
	return foot


func _ok() -> void:
	var n := edit.text.strip_edges()
	if n == "":
		n = "周远"
	name_confirmed.emit(n)
	close()
