class_name CGView
extends Control
## 剧情 CG：优先加载 assets/cg/<id>.png，缺失时绘制占位画面（渐变 + 角色占位立绘 + 标题）。

var cg_id := ""
var info: Dictionary = {}
var tex_rect: TextureRect
var _chars: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_chars = Control.new()
	_chars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chars)
	tex_rect = TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex_rect)
	resized.connect(_layout)


func set_cg(id: String) -> void:
	cg_id = id
	info = DataDB.cg_info(id)
	var tex := Assets.get_cg(id)
	tex_rect.texture = tex
	tex_rect.visible = tex != null
	UIKit.clear(_chars)
	if tex == null:
		for c in info.get("chars", []):
			var pv := PortraitView.new()
			pv.setup(str(c), str(info.get("expr", "shy")))
			_chars.add_child(pv)
	_layout()
	queue_redraw()


func _layout() -> void:
	var n := _chars.get_child_count()
	for i in n:
		var pv: Control = _chars.get_child(i)
		var h := size.y * 0.95
		var w := h * 0.6
		pv.size = Vector2(w, h)
		pv.position = Vector2(size.x * (i + 1) / float(n + 1) - w / 2.0, size.y - h + size.y * 0.08)
	queue_redraw()


func _draw() -> void:
	if tex_rect.visible:
		return
	var cols: Array = info.get("colors", ["#2b2550", "#ff9ec0"])
	var a := UIKit.hex(str(cols[0]), Color("2b2550"))
	var b := UIKit.hex(str(cols[1]) if cols.size() > 1 else "#ff9ec0", Color("ff9ec0"))
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	draw_polygon(pts, PackedColorArray([a, a.lerp(b, 0.4), b, a.lerp(b, 0.7)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cg_id)
	var k := size.x / 1920.0
	for i in 40:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var r := rng.randf_range(10, 70) * k
		draw_circle(p, r, Color(1, 1, 1, rng.randf_range(0.03, 0.12)))
	var f := UITheme.font(true)
	var title := str(info.get("title", cg_id))
	draw_string(f, Vector2(0, size.y * 0.12), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(56 * k), Color(1, 1, 1, 0.92))
	draw_string(UITheme.font(), Vector2(0, size.y * 0.12 + 48 * k), "CG 占位图 · 放入 assets/cg/%s.png 即可替换" % cg_id, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(24 * k), Color(1, 1, 1, 0.6))
