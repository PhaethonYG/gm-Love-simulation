class_name InventoryPanel
extends BasePanel
## 背包：查看物品、使用消耗品/书籍/服装。

var grid: GridContainer
var detail: VBoxContainer
var _selected := ""


func _init() -> void:
	super._init()
	panel_title = "背包"
	panel_size = Vector2(1400, 860)


func build() -> void:
	var h := UIKit.hbox(22)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(h)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	h.add_child(UIKit.scroll(grid))
	var dp := UIKit.panel(UITheme.CARD, 18, 22)
	dp.custom_minimum_size = Vector2(440, 0)
	h.add_child(dp)
	detail = UIKit.vbox(14)
	dp.add_child(detail)
	_refresh()


func _refresh() -> void:
	UIKit.clear(grid)
	var ids: Array = GameState.inventory.keys()
	ids.sort()
	if ids.is_empty():
		grid.add_child(UIKit.label("背包空空如也。", 26, UITheme.TEXT_DIM))
	for id in ids:
		grid.add_child(ItemCard.make(str(id), GameState.item_count(id), func(): _select(str(id))))
	if _selected == "" or GameState.item_count(_selected) <= 0:
		_selected = str(ids[0]) if ids.size() > 0 else ""
	_select(_selected)


func _select(id: String) -> void:
	_selected = id
	UIKit.clear(detail)
	if id == "":
		detail.add_child(UIKit.label("选择一件物品查看详情。", 24, UITheme.TEXT_DIM))
		return
	var it: Dictionary = DataDB.items.get(id, {})
	detail.add_child(UIKit.title(str(it.get("name", id)), 34))
	detail.add_child(UIKit.chip(str(DataDB.config.get("item_types", {}).get(it.get("type", ""), it.get("type", ""))), UITheme.ACCENT_2))
	detail.add_child(UIKit.label("持有：%d" % GameState.item_count(id), 24, UITheme.TEXT_DIM))
	detail.add_child(UIKit.label(str(it.get("desc", "")), 25, UITheme.TEXT, true))
	if it.get("giftable", str(it.get("type", "")) == "gift"):
		detail.add_child(UIKit.label("可以当作礼物送给别人。", 22, UITheme.ACCENT))
	detail.add_child(UIKit.spacer(0, 0, true))
	var eff = it.get("use_effects", [])
	if eff is Array and eff.size() > 0:
		detail.add_child(UIKit.accent_button("使用", func():
			var msg := GameState.use_item(id)
			if msg != "":
				Bus.notify(msg, "gain")
			_refresh(), 28, Vector2(0, 64)))


class ItemCard:
	static func make(id: String, count: int, cb: Callable) -> Button:
		var it: Dictionary = DataDB.items.get(id, {})
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 150)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(cb)
		var v := UIKit.vbox(6)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		v.add_child(icon(id, 64))
		var n := UIKit.label(str(it.get("name", id)), 22, UITheme.TEXT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var c := UIKit.label("×%d" % count, 20, UITheme.TEXT_DIM)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
		return b

	## 物品图标：优先 assets/items/<id>.png，否则使用彩色圆角方块 + 首字
	static func icon(id: String, s: int) -> Control:
		var tex := Assets.get_item_icon(id)
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(s, s)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cc.add_child(tr)
			return cc
		var it: Dictionary = DataDB.items.get(id, {})
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(s, s)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UITheme.box(UIKit.hex(str(it.get("color", "#ff7aa2"))), int(s / 4.0), Color(1, 1, 1, 0.4), 2, 0, 0))
		var l := UIKit.title(str(it.get("name", "?")).substr(0, 1), int(s * 0.5), Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		cc.add_child(p)
		return cc
