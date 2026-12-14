class_name ItemIcon
extends Control
## 物品图标：优先使用道具图片（assets/items/<id>.png / .webp，或 user://custom_assets/items/，透明背景），
## 缺失时显示统一风格的临时图标（物品主色的柔和圆角底 + 线性图标），不使用单字或 Emoji。

var item_id := ""
var _tex: Texture2D
var _icon: LineIcon


static func make(id: String, px: float) -> ItemIcon:
	var ic := ItemIcon.new()
	ic.item_id = id
	ic.custom_minimum_size = Vector2(px, px)
	return ic


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tex = Assets.get_item_icon(item_id)
	if _tex != null:
		var tr := TextureRect.new()
		tr.texture = _tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		return
	_icon = LineIcon.new(placeholder_kind(item_id), 24, tint().lerp(Color.WHITE, 0.55))
	add_child(_icon)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if _icon == null:
		return
	# 线条图标占底板的 56%，居中
	var s := minf(size.x, size.y)
	var inner := s * 0.56
	_icon.custom_minimum_size = Vector2.ZERO
	_icon.position = (size - Vector2(inner, inner)) / 2.0
	_icon.size = Vector2(inner, inner)
	_icon.stroke = 1.6
	queue_redraw()


func _draw() -> void:
	if _tex != null:
		return
	# 临时图标底板：物品主色调成低饱和的柔和色块
	var s := minf(size.x, size.y)
	var r := Rect2((size - Vector2(s, s)) / 2.0, Vector2(s, s))
	var c := tint()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(c.darkened(0.35), 0.34)
	sb.border_color = Color(c, 0.42)
	sb.set_border_width_all(maxi(1, int(s / 64.0)))
	sb.set_corner_radius_all(int(s * 0.22))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func tint() -> Color:
	return tint_of(item_id)


## 物品主色（用于临时图标底板与详情光晕）
static func tint_of(id: String) -> Color:
	var it: Dictionary = DataDB.items.get(id, {})
	var c := UIKit.hex(str(it.get("color", "#f5b8db")), Color("#f5b8db"))
	# 过暗的主色（如黑胶唱片）提亮，保证线条可见
	if c.get_luminance() < 0.25:
		c = c.lerp(Color("#c9a6e8"), 0.6)
	return c


## 按物品类型 / 标签选择临时图标造型
static func placeholder_kind(id: String) -> String:
	var it: Dictionary = DataDB.items.get(id, {})
	var t := str(it.get("type", ""))
	var tags: Array = it.get("tags", [])
	match t:
		"consumable":
			return "cup"
		"book":
			return "book"
		"clothes":
			return "shirt"
		"key":
			return "ticket" if tags.has("movie") else "key"
	if tags.has("flower"):
		return "flower"
	if tags.has("book"):
		return "book"
	if tags.has("music"):
		return "note"
	return "gift"
