class_name LineIcon
extends Control
## 统一风格的线性图标：24×24 设计网格、圆角线条，颜色跟随 color 属性。
## 用于设置导航、背包分类、物品效果，以及缺少道具图片时的临时图标。不使用 Emoji。

var kind := "info"
var color := Color("#dcc4e0"):
	set(v):
		color = v
		queue_redraw()
## 线宽（设计网格单位）
var stroke := 1.8


func _init(k: String = "info", px: float = 30.0, c: Color = Color("#dcc4e0")) -> void:
	kind = k
	color = c
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resized.connect(queue_redraw)


var _k := 1.0
var _o := Vector2.ZERO


func _p(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _k


func _line(pts: Array, closed := false) -> void:
	var arr := PackedVector2Array()
	for q in pts:
		arr.append(_p(q[0], q[1]))
	if closed:
		arr.append(arr[0])
	draw_polyline(arr, color, stroke * _k, true)


func _circle(x: float, y: float, r: float, from := 0.0, to := TAU) -> void:
	draw_arc(_p(x, y), r * _k, from, to, 40, color, stroke * _k, true)


func _dot(x: float, y: float, r: float) -> void:
	draw_circle(_p(x, y), r * _k, color)


func _rrect(x: float, y: float, w: float, h: float, r: float) -> void:
	var pts := []
	var cs := [[x + r, y + r, PI], [x + w - r, y + r, PI * 1.5], [x + w - r, y + h - r, 0.0], [x + r, y + h - r, PI * 0.5]]
	for c in cs:
		for i in 7:
			var a: float = c[2] + PI * 0.5 * i / 6.0
			pts.append([c[0] + cos(a) * r, c[1] + sin(a) * r])
	_line(pts, true)


func _draw() -> void:
	_k = minf(size.x, size.y) / 24.0
	_o = (size - Vector2(24, 24) * _k) / 2.0
	match kind:
		"sound":
			_line([[4, 9.5], [8, 9.5], [13, 5], [13, 19], [8, 14.5], [4, 14.5]], true)
			_circle(13, 12, 4.0, -0.85, 0.85)
			_circle(13, 12, 7.5, -0.85, 0.85)
		"story", "book":
			_line([[12, 7], [8, 5], [3, 5], [3, 18], [8, 18], [12, 20]])
			_line([[12, 7], [16, 5], [21, 5], [21, 18], [16, 18], [12, 20]])
			_line([[12, 7], [12, 20]])
		"display":
			_rrect(3, 4.5, 18, 12, 2)
			_line([[12, 16.5], [12, 20]])
			_line([[8, 20], [16, 20]])
		"folder":
			_line([[3, 6], [9.5, 6], [11.5, 9], [21, 9], [21, 19], [3, 19]], true)
			_line([[3, 11.5], [21, 11.5]])
		"grid":
			_rrect(4, 4, 7, 7, 1.5)
			_rrect(13, 4, 7, 7, 1.5)
			_rrect(4, 13, 7, 7, 1.5)
			_rrect(13, 13, 7, 7, 1.5)
		"cup":
			_line([[5, 8], [16, 8], [15, 19], [6, 19]], true)
			_circle(16.2, 12.2, 3.0, -PI * 0.5, PI * 0.5)
			_line([[8.5, 3.5], [8.5, 5.5]])
			_line([[12, 3.5], [12, 5.5]])
		"gift":
			_rrect(4, 10, 16, 10, 1.5)
			_rrect(3, 7, 18, 3.5, 1)
			_line([[12, 7], [12, 20]])
			_circle(9.5, 5.2, 2.4, 0, TAU)
			_circle(14.5, 5.2, 2.4, 0, TAU)
		"key":
			_circle(8, 12, 4.2)
			_line([[12.2, 12], [21, 12]])
			_line([[18, 12], [18, 15.5]])
			_line([[15, 12], [15, 14.5]])
		"ticket":
			_line([[3, 7], [21, 7], [21, 10], [19.5, 12], [21, 14], [21, 17], [3, 17], [3, 14], [4.5, 12], [3, 10]], true)
			for y in [8.6, 11.0, 13.4]:
				_line([[15, y], [15, y + 1.2]])
		"bolt":
			_line([[13.5, 3], [6, 13.5], [11.5, 13.5], [10.5, 21], [18, 10.5], [12.5, 10.5]], true)
		"heart":
			var pts := []
			for i in 41:
				var t := TAU * i / 40.0
				var hx := 16.0 * pow(sin(t), 3)
				var hy := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
				pts.append([12.0 + hx * 0.52, 12.0 - hy * 0.52])
			_line(pts, true)
		"sparkle":
			_line([[12, 3], [13.8, 10.2], [21, 12], [13.8, 13.8], [12, 21], [10.2, 13.8], [3, 12], [10.2, 10.2]], true)
		"clock":
			_circle(12, 12, 8.5)
			_line([[12, 7.5], [12, 12], [15.5, 14]])
		"shirt":
			_line([[8.5, 4], [4, 6.5], [2.5, 11], [6, 12], [6, 20], [18, 20], [18, 12], [21.5, 11], [20, 6.5], [15.5, 4], [14, 6], [10, 6]], true)
		"flower":
			for i in 5:
				var a := TAU * i / 5.0 - PI * 0.5
				_circle(12 + cos(a) * 4.0, 9 + sin(a) * 4.0, 2.6)
			_dot(12, 9, 1.6)
			_line([[12, 14.5], [12, 21.5]])
			_line([[12, 18], [15.5, 15.5]])
		"note":
			_circle(8, 17.5, 3)
			_line([[11, 17.5], [11, 4], [18, 6], [18, 9], [11, 7]])
		"dumbbell":
			_line([[7.5, 12], [16.5, 12]])
			_rrect(4.5, 7.5, 3, 9, 1)
			_rrect(16.5, 7.5, 3, 9, 1)
			_line([[3, 10.5], [3, 13.5]])
			_line([[21, 10.5], [21, 13.5]])
		"coin":
			_circle(12, 12, 8.5)
			_line([[9, 8.5], [12, 12], [15, 8.5]])
			_line([[12, 12], [12, 17]])
			_line([[9.5, 13], [14.5, 13]])
		"bag":
			_rrect(5, 8, 14, 13, 2.5)
			_circle(12, 8, 3.5, PI, TAU)
			_line([[9, 13], [15, 13]])
		_:   # info
			_circle(12, 12, 9)
			_line([[12, 11], [12, 16.5]])
			_dot(12, 7.8, 1.2)
