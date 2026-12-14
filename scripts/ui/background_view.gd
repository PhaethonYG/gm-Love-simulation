class_name BackgroundView
extends Control
## 场景背景：优先显示图片资源；缺失时按地点类型程序化绘制占位背景。
## 叠加时段色调与雨雪天气效果。

const OUTDOOR := ["street", "park", "title"]

var bg_id := ""
var kind := "street"
var c_top := Color("1b2140")
var c_bottom := Color("3a2f5a")
var accent := Color("ff9ec0")
var tex_rect: TextureRect
var tint_rect: ColorRect
var weather_fx: WeatherLayer
var _seed := 0
var _day_tex: Texture2D
var _night_tex: Texture2D   ## <bg>_night 图（可选）：晚上 / 深夜时切换


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect = TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.visible = false
	add_child(tex_rect)
	tint_rect = ColorRect.new()
	tint_rect.color = Color(0, 0, 0, 0)
	tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint_rect)
	weather_fx = WeatherLayer.new()
	add_child(weather_fx)
	resized.connect(queue_redraw)


func set_background(id: String) -> void:
	bg_id = id
	_seed = hash(id)
	var info: Dictionary = DataDB.locations.get(id, DataDB.config.get("backgrounds", {}).get(id, {}))
	kind = str(info.get("kind", "street"))
	var cols: Array = info.get("colors", ["#1b2140", "#3a2f5a", "#ff9ec0"])
	c_top = UIKit.hex(str(cols[0]) if cols.size() > 0 else "", c_top)
	c_bottom = UIKit.hex(str(cols[1]) if cols.size() > 1 else "", c_bottom)
	accent = UIKit.hex(str(cols[2]) if cols.size() > 2 else "", accent)
	var bg_file := str(info.get("bg", id))
	var tex := Assets.get_background(bg_file)
	_day_tex = tex
	_night_tex = Assets.get_background(bg_file + "_night") if tex != null else null
	tex_rect.texture = tex
	tex_rect.visible = tex != null
	queue_redraw()


func set_time_of_day(slot: String, weather: String = "sunny") -> void:
	var outdoor := OUTDOOR.has(kind)
	var c := Color(0, 0, 0, 0)
	match slot:
		"morning":
			c = Color(1.0, 0.85, 0.6, 0.10)
		"afternoon":
			c = Color(1.0, 0.95, 0.8, 0.04)
		"dusk":
			c = Color(1.0, 0.45, 0.25, 0.22 if outdoor else 0.10)
		"evening":
			c = Color(0.08, 0.1, 0.35, 0.38 if outdoor else 0.16)
		"late_night":
			c = Color(0.02, 0.03, 0.15, 0.58 if outdoor else 0.3)
	# 有夜景图时晚上直接换图，色调只保留很淡的一层
	var night := slot == "evening" or slot == "late_night"
	if _day_tex != null:
		var want := _night_tex if night and _night_tex != null else _day_tex
		if tex_rect.texture != want:
			tex_rect.texture = want
		if night and _night_tex != null:
			c = Color(0.02, 0.03, 0.15, 0.25 if slot == "late_night" else 0.08)
	if outdoor and (weather == "rain" or weather == "snow"):
		c = c.lerp(Color(0.2, 0.25, 0.35, 0.3), 0.5)
	var tw := create_tween()
	tw.tween_property(tint_rect, "color", c, 0.6)
	weather_fx.set_weather(weather if outdoor else "")


# ---------------------------------------------------------------- 程序化绘制

func _draw() -> void:
	if tex_rect.visible:
		return
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_grad(Rect2(0, 0, w, h), c_top, c_bottom)
	match kind:
		"title":
			_draw_title(w, h, rng)
		"street":
			_draw_street(w, h, rng)
		"park":
			_draw_park(w, h, rng)
		"cafe":
			_draw_cafe(w, h, rng)
		"gym":
			_draw_gym(w, h, rng)
		"company":
			_draw_company(w, h, rng)
		"apartment":
			_draw_apartment(w, h, rng)
		"restaurant":
			_draw_restaurant(w, h, rng)
		"cinema":
			_draw_cinema(w, h, rng)
		_:
			_draw_street(w, h, rng)
	# 底部暗角，增强 UI 可读性
	_grad(Rect2(0, h * 0.72, w, h * 0.28), Color(0, 0, 0, 0), Color(0, 0, 0, 0.35))


func _grad(r: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


func _hgrad(r: Rect2, left: Color, right: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([left, right, right, left]))


func _glow(c: Vector2, radius: float, col: Color, steps := 8) -> void:
	for i in steps:
		var t := float(i) / steps
		draw_circle(c, radius * (1.0 - t), Color(col, col.a * (0.08 + t * 0.12)))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _skyline(w: float, base_y: float, min_h: float, max_h: float, col: Color, rng: RandomNumberGenerator, windows := true) -> void:
	var x := -20.0
	while x < w:
		var bw := rng.randf_range(80, 190)
		var bh := rng.randf_range(min_h, max_h)
		draw_rect(Rect2(x, base_y - bh, bw - 6, bh), col)
		if windows:
			var wy := base_y - bh + 18
			while wy < base_y - 20:
				var wx := x + 12
				while wx < x + bw - 26:
					if rng.randf() < 0.45:
						draw_rect(Rect2(wx, wy, 10, 14), Color(1.0, 0.85, 0.55, rng.randf_range(0.25, 0.8)))
					wx += 22
				wy += 30
		x += bw


func _draw_title(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for i in 120:
		draw_circle(Vector2(rng.randf() * w, rng.randf() * h * 0.55), rng.randf_range(0.8, 2.2), Color(1, 1, 1, rng.randf_range(0.2, 0.8)))
	_glow(Vector2(w * 0.78, h * 0.22), 160, Color(1.0, 0.9, 0.95, 0.5))
	draw_circle(Vector2(w * 0.78, h * 0.22), 58, Color(1.0, 0.95, 0.97))
	_skyline(w, h * 0.92, 260, 560, Color(0.07, 0.07, 0.17), rng)
	_skyline(w, h * 1.0, 160, 380, Color(0.04, 0.04, 0.1), rng)
	_grad(Rect2(0, h * 0.55, w, h * 0.45), Color(accent, 0.0), Color(accent, 0.18))


func _draw_street(w: float, h: float, rng: RandomNumberGenerator) -> void:
	_skyline(w, h * 0.68, 220, 520, Color(c_top.darkened(0.45), 0.9), rng)
	_skyline(w, h * 0.78, 120, 300, Color(c_bottom.darkened(0.55), 1.0), rng)
	_grad(Rect2(0, h * 0.78, w, h * 0.22), Color(0.16, 0.15, 0.22), Color(0.08, 0.08, 0.12))
	var x := 80.0
	while x < w:
		var sign_c := Color.from_hsv(rng.randf(), 0.55, 1.0, 0.9)
		_glow(Vector2(x + 60, h * 0.66), 90, Color(sign_c, 0.35))
		draw_rect(Rect2(x, h * 0.63, 120, 44), sign_c)
		draw_rect(Rect2(x + 8, h * 0.635, 104, 34), Color(sign_c.darkened(0.4)))
		x += rng.randf_range(260, 420)
	for i in range(6):
		var lx := w * (i + 0.5) / 6.0
		draw_line(Vector2(lx, h * 0.78), Vector2(lx, h * 0.52), Color(0.1, 0.1, 0.15), 6)
		_glow(Vector2(lx, h * 0.52), 70, Color(1.0, 0.85, 0.6, 0.6))
	for i in range(14):
		draw_rect(Rect2(i * w / 14.0 + 20, h * 0.9, w / 28.0, 8), Color(1, 1, 1, 0.12))


func _draw_park(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var hill := PackedVector2Array()
	for i in 33:
		var x := w * i / 32.0
		hill.append(Vector2(x, h * 0.6 - sin(i * 0.35) * 40 - 20))
	hill.append(Vector2(w, h))
	hill.append(Vector2(0, h))
	draw_colored_polygon(hill, Color("4f8a5b"))
	_grad(Rect2(0, h * 0.7, w, h * 0.3), Color("5c9a62"), Color("3d6e48"))
	var path := PackedVector2Array([Vector2(w * 0.42, h * 0.62), Vector2(w * 0.5, h * 0.62), Vector2(w * 0.72, h), Vector2(w * 0.2, h)])
	draw_colored_polygon(path, Color("c9b48d"))
	for i in 9:
		var tx := rng.randf_range(0, w)
		var ty := rng.randf_range(h * 0.55, h * 0.75)
		var s := rng.randf_range(0.7, 1.3)
		draw_rect(Rect2(tx - 10 * s, ty - 10, 20 * s, 120 * s), Color("5b3f2c"))
		var g := Color("2f6b3c").lightened(rng.randf_range(0, 0.25))
		draw_circle(Vector2(tx, ty - 50 * s), 80 * s, g)
		draw_circle(Vector2(tx - 55 * s, ty - 10 * s), 60 * s, g.darkened(0.1))
		draw_circle(Vector2(tx + 55 * s, ty - 10 * s), 60 * s, g.darkened(0.05))
	draw_rect(Rect2(w * 0.12, h * 0.8, 260, 18), Color("6b4a32"))
	draw_rect(Rect2(w * 0.12, h * 0.76, 260, 14), Color("7a573c"))
	draw_rect(Rect2(w * 0.12 + 20, h * 0.8, 12, 60), Color("3a2a1e"))
	draw_rect(Rect2(w * 0.12 + 228, h * 0.8, 12, 60), Color("3a2a1e"))
	draw_line(Vector2(w * 0.86, h * 0.85), Vector2(w * 0.86, h * 0.5), Color(0.15, 0.15, 0.18), 8)
	_glow(Vector2(w * 0.86, h * 0.5), 80, Color(1.0, 0.9, 0.6, 0.5))


func _draw_cafe(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var wx := w * 0.08 + i * w * 0.2
		draw_rect(Rect2(wx, h * 0.14, w * 0.17, h * 0.42), Color("9fc6e0"))
		_grad(Rect2(wx, h * 0.14, w * 0.17, h * 0.42), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.0))
		draw_rect(Rect2(wx, h * 0.14, w * 0.17, h * 0.42), Color("5a3b28"), false, 10)
		draw_line(Vector2(wx + w * 0.085, h * 0.14), Vector2(wx + w * 0.085, h * 0.56), Color("5a3b28"), 6)
	for i in 4:
		var sy := h * 0.2 + i * 70
		draw_rect(Rect2(w * 0.7, sy, w * 0.26, 10), Color("6b4630"))
		var cx := w * 0.71
		while cx < w * 0.95:
			draw_rect(Rect2(cx, sy - 34, 22, 34), Color.from_hsv(rng.randf_range(0.0, 0.12), 0.4, rng.randf_range(0.6, 0.95)))
			cx += rng.randf_range(30, 52)
	_grad(Rect2(0, h * 0.66, w, h * 0.34), Color("6b4630"), Color("3e281b"))
	draw_rect(Rect2(w * 0.55, h * 0.6, w * 0.45, h * 0.12), Color("8a5a3c"))
	draw_rect(Rect2(w * 0.55, h * 0.6, w * 0.45, 12), Color("b07a52"))
	for i in 4:
		var lx := w * (0.15 + i * 0.22)
		draw_line(Vector2(lx, 0), Vector2(lx, h * 0.12), Color(0.1, 0.08, 0.06), 3)
		_glow(Vector2(lx, h * 0.13), 110, Color(1.0, 0.78, 0.45, 0.75))
		draw_circle(Vector2(lx, h * 0.13), 18, Color(1.0, 0.9, 0.7))
	draw_circle(Vector2(w * 0.04, h * 0.6), 60, Color("3f7a4a"))
	draw_rect(Rect2(w * 0.02, h * 0.6, 70, 90), Color("c46f4a"))


func _draw_gym(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var mx := w * 0.05 + i * w * 0.18
		draw_rect(Rect2(mx, h * 0.12, w * 0.16, h * 0.5), Color(0.75, 0.85, 0.95, 0.25))
		draw_line(Vector2(mx + 30, h * 0.15), Vector2(mx + 110, h * 0.35), Color(1, 1, 1, 0.25), 6)
	for i in 6:
		draw_rect(Rect2(w * (0.05 + i * 0.16), 20, w * 0.1, 14), Color(0.9, 0.95, 1.0, 0.9))
		_glow(Vector2(w * (0.1 + i * 0.16), 30), 90, Color(0.8, 0.9, 1.0, 0.4))
	_grad(Rect2(0, h * 0.64, w, h * 0.36), Color("3a3f4a"), Color("23262e"))
	draw_rect(Rect2(w * 0.6, h * 0.58, w * 0.35, 14), Color(0.2, 0.2, 0.22))
	for i in 7:
		var dx := w * 0.62 + i * 90
		draw_circle(Vector2(dx, h * 0.56), 26 - i, Color(0.12, 0.12, 0.14))
		draw_circle(Vector2(dx, h * 0.56), 10, Color(accent, 0.8))
	draw_rect(Rect2(w * 0.1, h * 0.72, 360, 30), Color(accent, 0.7))
	draw_rect(Rect2(w * 0.1 + 20, h * 0.75, 14, 90), Color(0.15, 0.15, 0.17))
	draw_rect(Rect2(w * 0.1 + 326, h * 0.75, 14, 90), Color(0.15, 0.15, 0.17))
	var _r := rng.randf()


func _draw_company(w: float, h: float, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(0, h * 0.1, w, h * 0.5), Color("8fb4d8"))
	_skyline(w, h * 0.6, 120, 380, Color("5d7fa3"), rng, false)
	for i in 9:
		draw_line(Vector2(w * i / 8.0, h * 0.1), Vector2(w * i / 8.0, h * 0.6), Color("dfe6ee"), 10)
	draw_rect(Rect2(0, h * 0.1, w, h * 0.5), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(0, 0, w, h * 0.1), Color("e8ecf2"))
	for i in 5:
		draw_rect(Rect2(w * (0.06 + i * 0.19), h * 0.03, w * 0.12, 16), Color(1, 1, 1))
	_grad(Rect2(0, h * 0.6, w, h * 0.4), Color("c7ccd6"), Color("9aa1ad"))
	for i in 4:
		var dx := w * (0.05 + i * 0.24)
		draw_rect(Rect2(dx, h * 0.68, w * 0.2, 22), Color("f2f2f2"))
		draw_rect(Rect2(dx + 60, h * 0.6, 120, 76), Color("2a2f3a"))
		draw_rect(Rect2(dx + 66, h * 0.606, 108, 60), Color(0.45, 0.7, 1.0, 0.8))
		draw_rect(Rect2(dx + 110, h * 0.676, 20, 10), Color("2a2f3a"))


func _draw_apartment(w: float, h: float, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(w * 0.55, h * 0.12, w * 0.34, h * 0.42), Color("2a3560"))
	_skyline(w * 0.34, h * 0.42, 60, 160, Color("141a33"), rng)
	draw_rect(Rect2(w * 0.55, h * 0.12, w * 0.34, h * 0.42), Color("e9e1d3"), false, 14)
	draw_line(Vector2(w * 0.72, h * 0.12), Vector2(w * 0.72, h * 0.54), Color("e9e1d3"), 8)
	draw_rect(Rect2(w * 0.53, h * 0.1, 30, h * 0.5), Color(accent, 0.5))
	draw_rect(Rect2(w * 0.88, h * 0.1, 30, h * 0.5), Color(accent, 0.5))
	_grad(Rect2(0, h * 0.68, w, h * 0.32), Color("9b7a5c"), Color("6d5440"))
	_ellipse(Vector2(w * 0.45, h * 0.86), w * 0.2, 60, Color(accent, 0.35))
	draw_rect(Rect2(w * 0.04, h * 0.58, w * 0.34, h * 0.2), Color("f1ece4"))
	draw_rect(Rect2(w * 0.04, h * 0.54, w * 0.08, h * 0.26), Color("8a6a4f"))
	draw_rect(Rect2(w * 0.14, h * 0.6, w * 0.24, h * 0.07), Color(accent.darkened(0.1)))
	draw_rect(Rect2(w * 0.05, h * 0.56, 120, 40), Color("ffffff"))
	draw_rect(Rect2(w * 0.04, h * 0.16, w * 0.12, h * 0.34), Color("7a5a40"))
	for i in 4:
		var sy := h * 0.2 + i * 80
		var bx := w * 0.05
		while bx < w * 0.15:
			draw_rect(Rect2(bx, sy, 16, 60), Color.from_hsv(rng.randf(), 0.4, 0.8))
			bx += 20
	_glow(Vector2(w * 0.95, h * 0.58), 140, Color(1.0, 0.8, 0.5, 0.7))
	draw_rect(Rect2(w * 0.93, h * 0.58, 50, 140), Color("3a3a3a"))


func _draw_restaurant(w: float, h: float, rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(w * 0.1, h * 0.08, w * 0.8, h * 0.45), Color("141a36"))
	_skyline(w * 0.8, h * 0.53, 80, 300, Color("0b0f22"), rng)
	draw_rect(Rect2(w * 0.1, h * 0.08, w * 0.8, h * 0.45), Color("3a2418"), false, 14)
	for i in 3:
		var cx := w * (0.25 + i * 0.25)
		_glow(Vector2(cx, h * 0.06), 160, Color(1.0, 0.8, 0.5, 0.6))
		draw_circle(Vector2(cx, h * 0.06), 30, Color(1.0, 0.9, 0.7))
	_grad(Rect2(0, h * 0.62, w, h * 0.38), Color("4a2a1c"), Color("2a1710"))
	for i in 4:
		var tx := w * (0.14 + i * 0.24)
		_ellipse(Vector2(tx, h * 0.76), 150, 44, Color("f5efe6"))
		draw_rect(Rect2(tx - 8, h * 0.76, 16, 120), Color("2a1a12"))
		_glow(Vector2(tx, h * 0.72), 60, Color(1.0, 0.75, 0.4, 0.8))
		draw_rect(Rect2(tx - 5, h * 0.7, 10, 30), Color("fff3dd"))


func _draw_cinema(w: float, h: float, rng: RandomNumberGenerator) -> void:
	_glow(Vector2(w * 0.5, h * 0.3), w * 0.45, Color(0.6, 0.75, 1.0, 0.25), 10)
	var scr := Rect2(w * 0.17, h * 0.08, w * 0.66, h * 0.42)
	_grad(scr, Color("cfe4ff"), Color("7c9cd6"))
	draw_rect(scr, Color("1a1a24"), false, 10)
	draw_rect(Rect2(0, 0, w * 0.12, h), Color("5a1622"))
	draw_rect(Rect2(w * 0.88, 0, w * 0.12, h), Color("5a1622"))
	for row in 4:
		var y := h * 0.62 + row * 95
		var x := w * 0.1 - row * 40
		while x < w * 0.9 + row * 40:
			draw_rect(Rect2(x, y, 92, 70), Color(0.25 - row * 0.04, 0.05, 0.08))
			draw_rect(Rect2(x + 4, y, 84, 16), Color(0.35 - row * 0.05, 0.08, 0.12))
			x += 104
	for i in 10:
		draw_circle(Vector2(w * 0.5 + (i - 5) * 4, h * 0.98), 4, Color(1.0, 0.8, 0.4, 0.8))
	var _r := rng.randf()


# ---------------------------------------------------------------- 天气效果层

class WeatherLayer extends Control:
	var mode := ""
	var drops: Array = []

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func set_weather(w: String) -> void:
		mode = w if (w == "rain" or w == "snow") else ""
		drops.clear()
		if mode != "":
			for i in 160:
				drops.append(Vector3(randf() * 1920.0, randf() * 1080.0, randf_range(0.5, 1.0)))
		set_process(mode != "")
		queue_redraw()

	func _process(delta: float) -> void:
		var sp := 1300.0 if mode == "rain" else 80.0
		var h := maxf(size.y, 1080.0)
		var w := maxf(size.x, 1920.0)
		for i in drops.size():
			var d: Vector3 = drops[i]
			d.y += sp * delta * d.z
			d.x += (-180.0 if mode == "rain" else sin(d.y * 0.01) * 30.0) * delta
			if d.y > h:
				d.y = -30.0
				d.x = randf() * w
			if d.x < -20:
				d.x = w
			drops[i] = d
		queue_redraw()

	func _draw() -> void:
		for d in drops:
			var p := Vector2(d.x, d.y)
			if mode == "rain":
				draw_line(p, p + Vector2(-5, 26) * d.z, Color(0.8, 0.85, 1.0, 0.35 * d.z), 1.5)
			elif mode == "snow":
				draw_circle(p, 3.0 * d.z, Color(1, 1, 1, 0.75 * d.z))
