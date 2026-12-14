extends Control
## 主菜单：新游戏、继续、读档、鉴赏、设置、退出。

const DialogueScene := preload("res://scenes/dialogue/dialogue_box.tscn")

var bg: BackgroundView
var menu: VBoxContainer
var overlay: Control
var dialogue_box: Control
var toast_label: Label


## 设计稿（Figma「都市物语 · 标题页面」）为 800×478，这里统一放大 S 倍到 1920×1080。
const S := TitleStyle.S
const COL_X := 106.0            # 左栏起点（设计稿 44px，按宽度 2.4 倍）

## 图标在 16px 图标框内的中心点（设计稿坐标）
const ICON_CENTER := {
	"icon_star": Vector2(8, 8), "icon_new": Vector2(8, 8), "icon_continue": Vector2(8.5, 8),
	"icon_load": Vector2(8, 8), "icon_gallery": Vector2(8, 8), "icon_settings": Vector2(8, 8),
	"icon_exit": Vector2(8.5, 8), "icon_moon": Vector2(6.46, 9.07),
	"chevron": Vector2(8.5, 8), "chevron_dark": Vector2(8.5, 8),
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.in_game = false
	_build_background()
	_build_title()
	_build_menu()
	_build_footer()

	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	dialogue_box = DialogueScene.instantiate()
	add_child(dialogue_box)
	toast_label = UIKit.shadowed(UIKit.label("", 26, UITheme.TEXT), 6)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_left = -500
	toast_label.offset_right = 500
	toast_label.offset_top = 40
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast_label)
	Bus.toast.connect(_on_toast)
	AudioManager.play_bgm("title")


# ---------------------------------------------------------------- 构建

func _build_background() -> void:
	var base := ColorRect.new()
	base.color = Color("#141027")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	# 标题插画：assets/backgrounds/title.png（可替换）；缺失时使用程序绘制的夜景
	var art := Assets.get_background("title")
	if art != null:
		var tr := TextureRect.new()
		tr.texture = art
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
	else:
		bg = BackgroundView.new()
		add_child(bg)
		bg.set_background("title")
	# 左侧菜单渐暗层
	_add_gradient([
		[0.0, Color8(19, 13, 37, 250)], [0.34, Color8(26, 16, 45, 186)],
		[0.56, Color8(26, 16, 45, 51)], [0.78, Color8(26, 16, 45, 0)], [1.0, Color8(26, 16, 45, 0)],
	], Vector2(1, 0))
	# 底部渐暗层
	_add_gradient([
		[0.0, Color("#160e2900")], [0.66, Color("#160e2900")], [1.0, Color("#130a20b3")],
	], Vector2(0, 1))
	# 四角线饰（设计稿内缩 14px）
	var frame := _image("corner_frame")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := 14.0 * S
	frame.offset_left = inset
	frame.offset_top = inset
	frame.offset_right = -inset
	frame.offset_bottom = -inset
	add_child(frame)


func _add_gradient(stops: Array, to: Vector2) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(st): return st[0]))
	g.colors = PackedColorArray(stops.map(func(st): return st[1]))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = to
	gt.width = 256 if to.x > 0 else 4
	gt.height = 256 if to.y > 0 else 4
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)


func _build_title() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(4 * S))
	col.position = Vector2(COL_X, 37 * S)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	# 英文题签
	var tag := HBoxContainer.new()
	tag.add_theme_constant_override("separation", int(8 * S))
	tag.add_child(_icon("icon_star"))
	tag.add_child(_text("CITY STORY", _mono(3.6), 11, Color("#f7b9d8")))
	col.add_child(tag)
	# 主标题：前两字白色，后两字粉色
	var title := str(DataDB.config.get("game_title", "都市物语"))
	var cut := title.length() / 2
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for part in [[title.substr(0, cut), "#fff5fc"], [title.substr(cut), "#ffd2e8"]]:
		var l := _text(part[0], _title_font(), 61, Color(part[1]))
		l.add_theme_color_override("font_shadow_color", Color("#331b47f2"))
		l.add_theme_constant_override("shadow_offset_x", int(3 * S))
		l.add_theme_constant_override("shadow_offset_y", int(4 * S))
		row.add_child(l)
	col.add_child(row)
	col.add_child(_text("在这座城市里，遇见属于你的故事。", _spaced(UITheme.font(), 0.4), 13, Color("#f6e2f2")))
	# 标题旁的星芒与弧线
	var sparkle := _image("title_sparkle")
	sparkle.position = Vector2(COL_X + (291 - 44) * S, 53 * S)
	add_child(sparkle)


func _build_menu() -> void:
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", int(6 * S))
	menu.position = Vector2(COL_X, 181 * S)
	add_child(menu)
	var has_save := SaveManager.has_any()
	_add_btn("新的故事", "NEW GAME", "icon_new", _new_game, true)
	_add_btn("继续游戏", "CONTINUE", "icon_continue", _continue).disabled = not has_save
	_add_btn("读取进度", "LOAD", "icon_load", _load).disabled = not has_save
	_add_btn("鉴赏模式", "GALLERY", "icon_gallery", _gallery)
	_add_btn("系统设置", "SETTINGS", "icon_settings", _settings)
	_add_btn("退出游戏", "EXIT", "icon_exit", func(): get_tree().quit())
	var i := 0
	for b in menu.get_children():
		b.modulate.a = 0.0
		var target := 0.45 if b.disabled else 1.0
		var tw := b.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", target, 0.4).set_delay(0.15 + i * 0.07)
		i += 1


func _build_footer() -> void:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(7 * S))
	foot.position = Vector2(COL_X, 446 * S)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(_icon("icon_moon"))
	foot.add_child(_text("都市恋爱视觉小说", _spaced(UITheme.font(), 1.4), 10, Color("#e7c8e2")))
	add_child(foot)


## 菜单按钮：图标 + 中文 + 英文小字 + 右箭头。primary 为粉色渐变的主按钮。
func _add_btn(text: String, en: String, icon: String, cb: Callable, primary := false) -> Button:
	var w := 255.0 * S
	var h := (40.0 if primary else 32.0) * S
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	b.pressed.connect(UIKit._click_sfx)
	var r := int(5 * S)
	if primary:
		var tex := StyleBoxTexture.new()
		tex.texture = _gradient_box(Vector2i(int(w), int(h)), r, Color("#fff2fb"), 2)
		b.add_theme_stylebox_override("normal", tex)
		b.add_theme_stylebox_override("hover", tex)
		b.add_theme_stylebox_override("pressed", tex)
		b.add_theme_stylebox_override("disabled", tex)
		# 投影 + 粉色外发光
		for sh in [[Color("#e1a0d559"), int(10 * S), Vector2.ZERO], [Color("#21132fb3"), int(5 * S), Vector2(0, 3 * S)]]:
			var glow := Panel.new()
			var sb := UITheme.box(Color("#f2b5d9"), r)
			sb.shadow_color = sh[0]
			sb.shadow_size = sh[1]
			sb.shadow_offset = sh[2]
			glow.add_theme_stylebox_override("panel", sb)
			glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glow.show_behind_parent = true
			b.add_child(glow)
		b.mouse_entered.connect(func(): b.self_modulate = Color(1.08, 1.08, 1.08))
		b.mouse_exited.connect(func(): b.self_modulate = Color.WHITE)
	else:
		var normal := UITheme.box(Color("#261936e6"), r, Color("#bb90c19e"), 2, 0, 0)
		var hover := UITheme.box(Color("#3a2652ee"), r, Color("#f7b9d8"), 2, 0, 0)
		var pressed := UITheme.box(Color("#1c1229f0"), r, Color("#f7b9d8"), 2, 0, 0)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", pressed)
		b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(9 * S))
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 13 * S
	row.offset_right = -9 * S
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(_icon(icon))
	var words := HBoxContainer.new()
	words.add_theme_constant_override("separation", int(9 * S))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cn := _text(text, _medium(), 15 if primary else 13, Color("#462140") if primary else Color("#fff0f8"))
	words.add_child(cn)
	words.add_child(_text(en, _mono(0.8), 8, Color("#683253") if primary else Color("#debde1")))
	row.add_child(words)
	row.add_child(_icon("chevron_dark" if primary else "chevron"))
	b.add_child(row)
	menu.add_child(b)
	return b


# ---------------------------------------------------------------- 工具（样式实现见 TitleStyle）

func _image(id: String) -> TextureRect:
	return TitleStyle.image(id)


func _icon(id: String) -> Control:
	return TitleStyle.icon(id, ICON_CENTER.get(id, Vector2(8, 8)))


func _text(t: String, font: Font, size_px: float, color: Color) -> Label:
	return TitleStyle.text(t, font, size_px, color)


func _spaced(base: Font, tracking: float) -> FontVariation:
	return TitleStyle.spaced(base, tracking)


func _medium() -> FontVariation:
	return TitleStyle.medium(0.8)


func _mono(tracking: float) -> Font:
	return TitleStyle.mono(tracking)


func _title_font() -> Font:
	return TitleStyle.serif(1.2)


## 主按钮背景：#ffd9eb → #f2b5d9(66%) → #da9ad0 横向渐变
func _gradient_box(sz: Vector2i, radius: int, border: Color, bw: int) -> ImageTexture:
	return TitleStyle.gradient_box(sz, [Color("#ffd9eb"), Color("#f2b5d9"), Color("#da9ad0")], [0.0, 0.66, 1.0], radius, border, bw)


func _on_toast(text: String, _kind: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.5)


func _open(p: Control) -> void:
	UIKit.clear(overlay)
	overlay.add_child(p)


func _new_game() -> void:
	var p := NamePanel.new()
	p.name_confirmed.connect(func(n):
		GameState.new_game(n)
		Router.goto_game())
	_open(p)


func _continue() -> void:
	var s := SaveManager.latest_slot()
	_load_slot(s)


func _load() -> void:
	var p := SavePanel.new().setup("load")
	p.load_requested.connect(_load_slot)
	_open(p)


func _load_slot(slot: String) -> void:
	if slot != "" and SaveManager.load_slot(slot):
		Router.goto_game()
	else:
		_on_toast("读取失败：存档不存在或已损坏", "warn")


func _gallery() -> void:
	var p := GalleryPanel.new()
	p.replay_requested.connect(func(eid): Events.replay(eid))
	_open(p)


func _settings() -> void:
	_open(SettingsPanel.new())
