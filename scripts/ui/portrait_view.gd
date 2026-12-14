class_name PortraitView
extends Control
## 人物立绘：优先加载透明背景立绘图片（按角色/服装/表情），
## 缺失时根据角色数据中的 placeholder 配色程序化绘制带表情的占位立绘。

signal clicked(char_id: String)

const BASE := Vector2(600, 1000)

var char_id := ""
var expr := "normal"
var outfit := "default"
var interactive := false
## half：半身（按角色数据 portrait_half 裁切，所有界面统一使用）；full：全身（目前未使用）
var framing := "half"
## 高度填满：立绘高度 = 控件高度，并按立绘比例自动设置最小宽度（用于面板左侧大立绘）
var fill_height := false
## 底部渐隐比例（0 = 不渐隐；0.15 = 底部 15% 渐隐为透明，让裁切边自然消失）
var fade_bottom := 0.0
var tex_rect: TextureRect
var _p: Dictionary = {}
var _hovered := false

const _FADE_SHADER := """
shader_type canvas_item;
uniform float v0 = 0.0;   // 立绘区域在贴图中的 UV 上下边（AtlasTexture 裁切时不是 0..1）
uniform float v1 = 1.0;
uniform float fade = 0.15;
void fragment() {
	float t = (UV.y - v0) / max(v1 - v0, 0.0001);
	// Godot 4 中 COLOR 进来时已是 贴图颜色 × modulate，只改透明度，不能再乘一次贴图（会发黑）
	COLOR.a *= 1.0 - smoothstep(1.0 - fade, 1.0, t);
}
"""
static var _fade_shader: Shader


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect = TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex_rect)
	resized.connect(queue_redraw)
	resized.connect(_fit)


func setup(id: String, e: String = "normal", o: String = "") -> PortraitView:
	char_id = id
	expr = e if e != "" else "normal"
	outfit = o if o != "" else str(Characters.state(id).get("outfit", "default"))
	_p = DataDB.characters.get(id, {}).get("placeholder", {})
	_refresh()
	return self


func set_expression(e: String, o: String = "") -> void:
	if e != "":
		expr = e
	if o != "":
		outfit = o
	_refresh()


func set_framing(f: String) -> PortraitView:
	framing = f
	if char_id != "":
		_refresh()
	return self


func _refresh() -> void:
	var tex := Assets.get_portrait(char_id, expr, outfit)
	if tex != null and framing == "half":
		tex = _half(tex)
	tex_rect.texture = tex
	tex_rect.visible = tex != null
	_apply_fade()
	_fit()
	queue_redraw()


func _apply_fade() -> void:
	var tex := tex_rect.texture
	if fade_bottom <= 0.0 or tex == null:
		tex_rect.material = null
		return
	if _fade_shader == null:
		_fade_shader = Shader.new()
		_fade_shader.code = _FADE_SHADER
	var v0 := 0.0
	var v1 := 1.0
	if tex is AtlasTexture:
		var h := float(tex.atlas.get_height())
		v0 = tex.region.position.y / h
		v1 = tex.region.end.y / h
	var m := ShaderMaterial.new()
	m.shader = _fade_shader
	m.set_shader_parameter("v0", v0)
	m.set_shader_parameter("v1", v1)
	m.set_shader_parameter("fade", fade_bottom)
	tex_rect.material = m


## 半身裁切：portrait_half = [x, y, w, h]（立绘原图像素）；未配置时取上部 52%
func _half(tex: Texture2D) -> Texture2D:
	var sz := tex.get_size()
	var r: Array = DataDB.characters.get(char_id, {}).get("portrait_half", [])
	if char_id == "player":   # 主角：config.player.portrait_half
		r = DataDB.config.get("player", {}).get("portrait_half", [])
	var rect := Rect2(0, 0, sz.x, sz.y * 0.52)
	if r.size() == 4:
		rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).intersection(Rect2(Vector2.ZERO, sz))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = rect
	return at


## 等比缩放、水平居中、底边对齐（半身立绘贴着画面/对话框底部）
func _fit() -> void:
	var tex := tex_rect.texture
	if tex == null or size.x <= 0 or size.y <= 0:
		return
	var ts := tex.get_size()
	if fill_height:
		# 宽度跟随高度按比例变化；先更新最小宽度，容器会据此重新分配宽度
		var want := ceilf(size.y * ts.x / ts.y)
		if absf(custom_minimum_size.x - want) > 0.5:
			custom_minimum_size.x = want
	var k := size.y / ts.y if fill_height else minf(size.x / ts.x, size.y / ts.y)
	tex_rect.size = ts * k
	tex_rect.position = Vector2((size.x - tex_rect.size.x) / 2.0, size.y - tex_rect.size.y)
	tex_rect.pivot_offset = tex_rect.size / 2.0


func set_interactive(v: bool) -> void:
	interactive = v
	mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW


func set_dimmed(v: bool) -> void:
	var tw := create_tween()
	tw.tween_property(self, "self_modulate", Color(0.62, 0.62, 0.7) if v else Color.WHITE, 0.2)
	tw.parallel().tween_property(tex_rect, "modulate", Color(0.62, 0.62, 0.7) if v else Color.WHITE, 0.2)


func _gui_input(event: InputEvent) -> void:
	if interactive and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(char_id)
		accept_event()


func _notification(what: int) -> void:
	if not interactive:
		return
	if what == NOTIFICATION_MOUSE_ENTER:
		_hovered = true
		create_tween().tween_property(self, "modulate", Color(1.12, 1.1, 1.12), 0.15)
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hovered = false
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)


func _c(key: String, fallback: String) -> Color:
	return UIKit.hex(str(_p.get(key, fallback)), Color.html(fallback))


func _outfit_info() -> Dictionary:
	var outfits: Dictionary = _p.get("outfits", {})
	return outfits.get(outfit, outfits.get("default", {"cloth": "#e8e2da", "accent": "#7a5a48", "style": "casual"}))


# ---------------------------------------------------------------- 占位立绘绘制

func _draw() -> void:
	if tex_rect.visible or char_id == "":
		return
	var s: float = minf(size.x / BASE.x, size.y / BASE.y)
	var o := Vector2((size.x - BASE.x * s) / 2.0, size.y - BASE.y * s)
	draw_set_transform(o, 0.0, Vector2(s, s))
	_draw_figure()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, from_a := 0.0, to_a := TAU) -> void:
	var pts := PackedVector2Array()
	var n := 40
	for i in n + 1:
		var a := from_a + (to_a - from_a) * i / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw_figure() -> void:
	var hair := _c("hair", "#3b2a24")
	var skin := _c("skin", "#f7dccb")
	var eye := _c("eye", "#4a2f25")
	var of := _outfit_info()
	var cloth := UIKit.hex(str(of.get("cloth", "#e8e2da")))
	var acc := UIKit.hex(str(of.get("accent", "#7a5a48")))
	var style := str(of.get("style", "casual"))
	var hs := str(_p.get("hair_style", "long"))
	var head := Vector2(300, 300)

	# 后发
	match hs:
		"long":
			_ellipse(Vector2(300, 330), 150, 180, hair)
			draw_rect(Rect2(150, 330, 300, 330), hair)
			_ellipse(Vector2(300, 660), 150, 40, hair)
		"bob":
			_ellipse(Vector2(300, 305), 145, 165, hair)
			draw_rect(Rect2(160, 300, 280, 130), hair)
		"ponytail":
			_ellipse(Vector2(300, 285), 128, 145, hair)
			draw_colored_polygon(PackedVector2Array([Vector2(380, 200), Vector2(480, 330), Vector2(500, 520), Vector2(440, 560), Vector2(450, 380), Vector2(370, 260)]), hair)
			draw_circle(Vector2(395, 215), 16, acc)

	# 身体
	var body := PackedVector2Array([Vector2(110, 1000), Vector2(140, 590), Vector2(200, 500), Vector2(300, 482), Vector2(400, 500), Vector2(460, 590), Vector2(490, 1000)])
	draw_colored_polygon(body, cloth)
	draw_rect(Rect2(268, 400, 64, 95), skin.darkened(0.08))
	_ellipse(Vector2(300, 490), 34, 18, skin.darkened(0.08), 0, PI)
	match style:
		"apron":
			draw_colored_polygon(PackedVector2Array([Vector2(205, 600), Vector2(395, 600), Vector2(410, 1000), Vector2(190, 1000)]), acc)
			draw_line(Vector2(215, 600), Vector2(240, 495), acc, 10)
			draw_line(Vector2(385, 600), Vector2(360, 495), acc, 10)
			draw_rect(Rect2(250, 700, 100, 60), acc.lightened(0.15))
		"blazer":
			draw_colored_polygon(PackedVector2Array([Vector2(255, 492), Vector2(300, 640), Vector2(345, 492)]), Color("f4f4f6"))
			draw_colored_polygon(PackedVector2Array([Vector2(200, 500), Vector2(255, 492), Vector2(300, 700), Vector2(240, 640)]), acc)
			draw_colored_polygon(PackedVector2Array([Vector2(400, 500), Vector2(345, 492), Vector2(300, 700), Vector2(360, 640)]), acc)
			draw_circle(Vector2(300, 760), 8, acc.darkened(0.3))
		"sport":
			draw_colored_polygon(PackedVector2Array([Vector2(150, 640), Vector2(450, 560), Vector2(455, 600), Vector2(148, 690)]), acc)
			_ellipse(Vector2(300, 500), 70, 26, acc, 0, PI)
		_:
			_ellipse(Vector2(300, 498), 60, 30, skin.darkened(0.08), 0, PI)
			for i in 3:
				draw_circle(Vector2(240 + i * 60, 720 + (i % 2) * 40), 14, acc)

	# 耳朵、头部
	_ellipse(Vector2(196, 310), 15, 24, skin.darkened(0.05))
	_ellipse(Vector2(404, 310), 15, 24, skin.darkened(0.05))
	_ellipse(head, 106, 126, skin)

	# 刘海
	var bang := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		bang.append(head + Vector2(cos(a) * 114, sin(a) * 134))
	bang.append(Vector2(410, 300))
	bang.append(Vector2(380, 250))
	bang.append(Vector2(350, 228))
	bang.append(Vector2(318, 258))
	bang.append(Vector2(290, 222))
	bang.append(Vector2(255, 255))
	bang.append(Vector2(228, 230))
	bang.append(Vector2(200, 268))
	bang.append(Vector2(190, 300))
	draw_colored_polygon(bang, hair)
	if hs == "long":
		draw_colored_polygon(PackedVector2Array([Vector2(186, 280), Vector2(206, 300), Vector2(200, 470), Vector2(170, 440)]), hair)
		draw_colored_polygon(PackedVector2Array([Vector2(414, 280), Vector2(394, 300), Vector2(400, 470), Vector2(430, 440)]), hair)

	_draw_face(eye, skin)


func _draw_face(eye: Color, skin: Color) -> void:
	var le := Vector2(258, 318)
	var re := Vector2(342, 318)
	var brow := eye.darkened(0.2)
	var mouth := Color("b45a5e")
	match expr:
		"smile":
			draw_arc(le + Vector2(0, 6), 17, PI * 1.1, PI * 1.9, 12, eye, 5.0)
			draw_arc(re + Vector2(0, 6), 17, PI * 1.1, PI * 1.9, 12, eye, 5.0)
			draw_line(Vector2(236, 272), Vector2(278, 268), brow, 4)
			draw_line(Vector2(322, 268), Vector2(364, 272), brow, 4)
			_ellipse(Vector2(300, 368), 22, 14, mouth, 0, PI)
		"shy":
			draw_arc(le + Vector2(0, 6), 15, PI * 1.15, PI * 1.85, 12, eye, 4.0)
			draw_arc(re + Vector2(0, 6), 15, PI * 1.15, PI * 1.85, 12, eye, 4.0)
			_ellipse(Vector2(238, 352), 26, 11, Color(1.0, 0.45, 0.5, 0.45))
			_ellipse(Vector2(362, 352), 26, 11, Color(1.0, 0.45, 0.5, 0.45))
			draw_line(Vector2(236, 276), Vector2(278, 278), brow, 4)
			draw_line(Vector2(322, 278), Vector2(364, 276), brow, 4)
			draw_arc(Vector2(300, 362), 9, 0.2, PI - 0.2, 8, mouth, 3.0)
		"sad":
			_eyes(le, re, eye, 0.85)
			draw_line(Vector2(236, 280), Vector2(276, 268), brow, 4)
			draw_line(Vector2(324, 268), Vector2(364, 280), brow, 4)
			draw_arc(Vector2(300, 380), 14, PI * 1.2, PI * 1.8, 10, mouth, 3.5)
		"surprised":
			_eyes(le, re, eye, 1.15)
			draw_line(Vector2(234, 258), Vector2(278, 252), brow, 4)
			draw_line(Vector2(322, 252), Vector2(366, 258), brow, 4)
			_ellipse(Vector2(300, 372), 9, 12, mouth)
		"angry":
			_eyes(le, re, eye, 0.9)
			draw_line(Vector2(234, 264), Vector2(278, 280), brow, 5)
			draw_line(Vector2(322, 280), Vector2(366, 264), brow, 5)
			draw_line(Vector2(284, 372), Vector2(316, 370), mouth, 4)
		_:
			_eyes(le, re, eye, 1.0)
			draw_line(Vector2(236, 274), Vector2(278, 270), brow, 4)
			draw_line(Vector2(322, 270), Vector2(364, 274), brow, 4)
			draw_arc(Vector2(300, 356), 14, 0.35, PI - 0.35, 10, mouth, 3.5)
	draw_line(Vector2(300, 330), Vector2(296, 346), skin.darkened(0.18), 3)


func _eyes(le: Vector2, re: Vector2, eye: Color, k: float) -> void:
	for c in [le, re]:
		_ellipse(c, 16 * k, 22 * k, Color.WHITE)
		_ellipse(c + Vector2(0, 2), 13 * k, 19 * k, eye)
		draw_circle(c + Vector2(-5, -7) * k, 5 * k, Color(1, 1, 1, 0.9))
		draw_line(c + Vector2(-19, -20) * k, c + Vector2(19, -22) * k, eye.darkened(0.4), 4)
