class_name UITheme
extends RefCounted
## 统一的颜色、字体与控件样式系统。

const BG_DEEP := Color("0b0e1a")
const PANEL := Color(0.075, 0.085, 0.14, 0.88)
const PANEL_SOFT := Color(0.12, 0.13, 0.2, 0.78)
const CARD := Color(1, 1, 1, 0.06)
const CARD_HOVER := Color(1, 1, 1, 0.12)
const BORDER := Color(1, 1, 1, 0.12)
const ACCENT := Color("ff7aa2")
const ACCENT_2 := Color("7ac8ff")
const GOLD := Color("ffd27a")
const GOOD := Color("7be0a6")
const BAD := Color("ff7a7a")
const TEXT := Color("f4f1f8")
const TEXT_DIM := Color("aeaabf")

const SIZE_TITLE := 72
const SIZE_H1 := 40
const SIZE_H2 := 30
const SIZE_BODY := 26
const SIZE_SMALL := 22

const FONT_NAMES := [
	"PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Microsoft YaHei UI",
	"Noto Sans CJK SC", "Source Han Sans SC", "WenQuanYi Micro Hei", "sans-serif",
]

static var _font: Font
static var _font_bold: Font


## 优先使用 assets/fonts/main.ttf（可放入开源中文字体），否则使用系统中文字体。
static func font(bold := false) -> Font:
	if bold:
		if _font_bold == null:
			_font_bold = _make_font(true)
			if _font_bold is SystemFont:
				# 系统字体：粗体用常规字体 + 加粗变体实现。同一字体家族建两个 SystemFont 会共享字形缓存，
				# 导致常规文字里混入粗体字形。
				var fv := FontVariation.new()
				fv.base_font = font(false)
				fv.variation_embolden = 0.55
				_font_bold = fv
		return _font_bold
	if _font == null:
		_font = _make_font(false)
	return _font


static func _make_font(bold: bool) -> Font:
	var base := "res://assets/fonts/main_bold" if bold else "res://assets/fonts/main"
	for ext in [".ttf", ".otf"]:
		if ResourceLoader.exists(base + ext):
			var f = load(base + ext)
			if f is Font:
				return f
	var sf := SystemFont.new()
	# 只传入一个已安装的字体名：传入多个名字时，部分平台会逐字回退到不同字体，导致中文字形粗细混杂。
	var installed := OS.get_system_fonts()
	var chosen := PackedStringArray(FONT_NAMES)
	for n in FONT_NAMES:
		if installed.has(n):
			chosen = PackedStringArray([n])
			break
	sf.font_names = chosen
	sf.font_weight = 600 if bold else 400
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return sf


static func box(bg: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), border_w: int = 0, shadow: int = 0, pad: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.38)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 4)
	s.set_content_margin_all(pad)
	return s


static func button_styles(base: Color, accent: Color) -> Dictionary:
	var n := box(base, 14, Color(1, 1, 1, 0.16), 1, 0, 10)
	n.content_margin_left = 22
	n.content_margin_right = 22
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(accent, 0.32)
	h.border_color = Color(accent, 0.9)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = Color(accent, 0.55)
	p.border_color = accent
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(1, 1, 1, 0.03)
	d.border_color = Color(1, 1, 1, 0.06)
	return {"normal": n, "hover": h, "pressed": p, "hover_pressed": p, "disabled": d, "focus": StyleBoxEmpty.new()}


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = SIZE_BODY
	t.set_color("font_color", "Label", TEXT)
	var bs := button_styles(Color(1, 1, 1, 0.07), ACCENT)
	for cls in ["Button", "OptionButton"]:
		for k in bs:
			t.set_stylebox(k, cls, bs[k])
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, Color.WHITE)
		t.set_color("font_hover_pressed_color", cls, Color.WHITE)
		t.set_color("font_focus_color", cls, TEXT)
		t.set_color("font_disabled_color", cls, Color(1, 1, 1, 0.32))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 22, BORDER, 1, 14, 20))
	t.set_stylebox("panel", "Panel", box(PANEL, 22, BORDER, 1, 14, 20))
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.35), 12, Color(1, 1, 1, 0.18), 1, 0, 12))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), 12, ACCENT, 2, 0, 12))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.10), 8, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, 8, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.14), 6, Color(0, 0, 0, 0), 0, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", box(Color(ACCENT, 0.8), 6, Color(0, 0, 0, 0), 0, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, 6, Color(0, 0, 0, 0), 0, 0, 4))
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, box(Color(1, 1, 1, 0.04), 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber", sb, box(Color(1, 1, 1, 0.22), 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber_highlight", sb, box(Color(ACCENT, 0.6), 6, Color(0, 0, 0, 0), 0, 0, 3))
		t.set_stylebox("grabber_pressed", sb, box(ACCENT, 6, Color(0, 0, 0, 0), 0, 0, 3))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.05, 0.06, 0.1, 0.96), 10, BORDER, 1, 6, 10))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", SIZE_SMALL)
	t.set_stylebox("panel", "PopupMenu", box(Color(0.08, 0.09, 0.15, 0.98), 12, BORDER, 1, 8, 8))
	t.set_stylebox("hover", "PopupMenu", box(Color(ACCENT, 0.35), 8, Color(0, 0, 0, 0), 0, 0, 6))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("font_color", "CheckBox", TEXT)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", TEXT)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	var line := StyleBoxLine.new()
	line.color = Color(1, 1, 1, 0.12)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	return t
