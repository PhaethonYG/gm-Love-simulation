class_name UIKit
extends RefCounted
## 常用 UI 构建函数，保证全局风格一致。


static func label(text: String, size: int = UITheme.SIZE_BODY, color: Color = UITheme.TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size: int = UITheme.SIZE_H1, color: Color = UITheme.TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", UITheme.font(true))
	return l


static func shadowed(l: Label, outline := 8) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", outline)
	return l


static func button(text: String, cb: Callable = Callable(), size: int = UITheme.SIZE_BODY, min_size: Vector2 = Vector2(0, 56)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	b.pressed.connect(_click_sfx)
	return b


static func accent_button(text: String, cb: Callable = Callable(), size: int = UITheme.SIZE_BODY, min_size: Vector2 = Vector2(0, 56)) -> Button:
	var b := button(text, cb, size, min_size)
	var st := UITheme.button_styles(Color(UITheme.ACCENT, 0.55), UITheme.ACCENT)
	(st["hover"] as StyleBoxFlat).bg_color = Color(UITheme.ACCENT, 0.8)
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	return b


static func _click_sfx() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var am = tree.root.get_node_or_null("AudioManager")
	if am:
		am.play_sfx("click")


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	return h


static func margin(child: Control, l: int, t: int = -1, r: int = -1, b: int = -1) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t if t >= 0 else l)
	m.add_theme_constant_override("margin_right", r if r >= 0 else l)
	m.add_theme_constant_override("margin_bottom", b if b >= 0 else (t if t >= 0 else l))
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	if child:
		m.add_child(child)
	return m


static func panel(bg: Color = UITheme.PANEL, radius: int = 20, pad: int = 20, border := true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(bg, radius, UITheme.BORDER, 1 if border else 0, 0, pad))
	return p


static func card(pad: int = 16) -> PanelContainer:
	return panel(UITheme.CARD, 16, pad)


static func bar(value: float, max_v: float, color: Color, w: float = 200.0, h: float = 14.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = maxf(max_v, 1.0)
	pb.value = value
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(w, h)
	pb.add_theme_stylebox_override("fill", UITheme.box(color, int(h / 2), Color(0, 0, 0, 0), 0, 0, 0))
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb


static func spacer(h: float = 0.0, w: float = 0.0, expand := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func hexpand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func vexpand(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func chip(text: String, color: Color, size: int = UITheme.SIZE_SMALL) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UITheme.box(Color(color, 0.22), 12, Color(color, 0.7), 1, 0, 4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(label(text, size, color.lightened(0.3)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func hex(s: String, fallback: Color = Color.WHITE) -> Color:
	return Color.html(s) if Color.html_is_valid(s) else fallback


static func pop_in(c: Control, delay: float = 0.0, dur: float = 0.28) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	if delay > 0:
		tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func fmt_money(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + "¥" + s + out


static func fmt_playtime(sec: int) -> String:
	return "%d:%02d:%02d" % [sec / 3600, (sec / 60) % 60, sec % 60]
