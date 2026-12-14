class_name TitleStyle
extends RefCounted
## 标题页与「新的故事」弹窗共用的样式工具（对应 Figma 设计稿，800×478 → 1920×1080）。

## 设计稿到游戏分辨率的缩放倍数
const S := 2.25
const UI_DIRS := ["res://assets/ui/title/", "res://assets/ui/game/", "res://assets/ui/save/", "res://assets/ui/map/"]
## 图标按 4.5 倍（2 倍于显示尺寸）栅格化，显示时缩回
const RASTER_SCALE := 4.5

static var _mono_font: Font
static var _serif_font: Font


## 设计稿像素 → 游戏像素
static func px(v: float) -> int:
	return int(round(v * S))


static func image(id: String) -> TextureRect:
	var tr := TextureRect.new()
	var tex: Texture2D = null
	for d in UI_DIRS:
		if ResourceLoader.exists(d + id + ".png"):
			tex = load(d + id + ".png")
			break
	tr.texture = tex
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex != null:
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = tex.get_size() * (S / RASTER_SCALE)
	return tr


## 16px 图标框；center 为图标在框内的中心点（设计稿坐标）
static func icon(id: String, center := Vector2(8, 8), box_px := 16.0) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(box_px, box_px) * S
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var img := image(id)
	img.position = center * S - img.size / 2.0
	box.add_child(img)
	return box


static func text(t: String, font: Font, size_px: float, color: Color, line_height_px: float = 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px(size_px))
	l.add_theme_color_override("font_color", color)
	if line_height_px > 0.0:
		# 设计稿行高与字体自带行高之差，加到行距上
		l.add_theme_constant_override("line_spacing", maxi(0, px(line_height_px) - int(font.get_height(px(size_px)))))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func spaced(base: Font, tracking: float, embolden: float = 0.0) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	fv.spacing_glyph = px(tracking)
	fv.variation_embolden = embolden
	return fv


## 正文（Noto Sans SC Regular → 系统中文字体）
static func regular(tracking: float = 0.0) -> FontVariation:
	return spaced(UITheme.font(), tracking)


## 中等字重（用加粗变体模拟，避免同字体多字重共享字形缓存的问题）
static func medium(tracking: float = 0.8) -> FontVariation:
	return spaced(UITheme.font(), tracking, 0.3)


## 英文等宽小字（DM Mono 子集）
static func mono(tracking: float) -> FontVariation:
	if _mono_font == null:
		var p := "res://assets/fonts/ui_mono.ttf"
		if ResourceLoader.exists(p):
			var mf: FontFile = load(p)
			var mfb: Array[Font] = [UITheme.font(false)]   # 等宽子集只含 ASCII，中文回退到界面字体
			mf.fallbacks = mfb
			_mono_font = mf
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["DM Mono", "SF Mono", "Menlo", "Consolas", "monospace"])
			_mono_font = sf
	return spaced(_mono_font, tracking)


## 标题宋体（Noto Serif SC Black 子集，仅含标题用字），缺字回退到系统粗体
static func serif(tracking: float) -> FontVariation:
	if _serif_font == null:
		var p := "res://assets/fonts/title_serif.ttf"
		if ResourceLoader.exists(p):
			var f: FontFile = load(p)
			var fb: Array[Font] = [UITheme.font(true)]
			f.fallbacks = fb
			_serif_font = f
		else:
			_serif_font = UITheme.font(true)
	return spaced(_serif_font, tracking)


## 渐变圆角矩形贴图（带描边与抗锯齿），用于渐变按钮
static func gradient_box(sz: Vector2i, colors: Array, offsets: Array, radius: int, border: Color, bw: float, vertical := false) -> ImageTexture:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colors)
	var img := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	var half := Vector2(sz) / 2.0
	for y in sz.y:
		for x in sz.x:
			# 圆角矩形有符号距离（负数在内部）
			var q := (Vector2(x + 0.5, y + 0.5) - half).abs() - (half - Vector2(radius, radius))
			var d := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
			if d > 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var c := g.sample(float(y) / sz.y if vertical else float(x) / sz.x)
			if bw > 0.0 and d > -bw - 0.5:
				c = c.lerp(border, clampf(d + bw + 0.5, 0, 1))
			c.a *= clampf(0.5 - d, 0, 1)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func gradient_texture(colors: Array, horizontal: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0) if horizontal else Vector2(0, 1)
	gt.width = 256 if horizontal else 4
	gt.height = 4 if horizontal else 256
	return gt


static func flat(bg: Color, radius_px: float, border: Color = Color(0, 0, 0, 0), border_px: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(px(radius_px))
	sb.anti_aliasing = true
	if border_px > 0.0:
		sb.border_color = border
		sb.set_border_width_all(maxi(1, px(border_px)))
	return sb


## 鼠标指向手型 + 点击音效的无文字按钮，内容由调用方添加
static func bare_button(min_px: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_px * S
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	b.pressed.connect(UIKit._click_sfx)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## 按钮内部居中/靠左的一行内容
static func button_row(b: Button, sep_px: float, left_px: float = 0.0, right_px: float = 0.0, centered := true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", px(sep_px))
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = left_px * S
	row.offset_right = -right_px * S
	row.alignment = BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return row


## 圆角遮罩：嵌套的 clip_children 在兼容渲染器下不显示，内层圆角图片改用这个着色器。
## 以控件本地坐标计算，适用于 STRETCH_KEEP_ASPECT_COVERED 等 UV 不覆盖整个控件的情况。
static var _round_shader: Shader

static func round_corners(c: CanvasItem, radius_design_px: float) -> void:
	if _round_shader == null:
		_round_shader = Shader.new()
		_round_shader.code = """
shader_type canvas_item;
uniform vec2 rect_size = vec2(100.0);
uniform float radius = 8.0;
uniform float gray = 0.0;
varying vec2 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec2 half_size = rect_size * 0.5;
	vec2 q = abs(local_pos - half_size) - (half_size - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	float l = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(l * 0.75 + 0.05), gray);
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _round_shader
	m.set_shader_parameter("radius", radius_design_px * S)
	c.material = m
	if c is Control:
		var ctl := c as Control
		var upd := func(): m.set_shader_parameter("rect_size", ctl.size)
		ctl.resized.connect(upd)
		upd.call()
