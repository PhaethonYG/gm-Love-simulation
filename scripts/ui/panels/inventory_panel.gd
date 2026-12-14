class_name InventoryPanel
extends BasePanel
## 背包：左侧分类 + 自适应物品网格，右侧物品详情与操作。
## 只负责界面；物品数据（DataDB.items）、持有数量与使用逻辑（GameState.use_item → Fx.apply）保持不变。

## 分类只按现有物品类型归纳，不新增机制：
##   消耗品 = 可以使用的物品（consumable / book / clothes，均有 use_effects）
##   礼物 = gift；重要物品 = key
const TABS := [
	{"key": "all", "text": "全部"},
	{"key": "use", "text": "消耗品"},
	{"key": "gift", "text": "礼物"},
	{"key": "key", "text": "重要物品"},
]
const CELL_MIN := 150.0           ## 物品格子最小宽度；实际宽度按可用空间均分（近正方形，高 = 宽 + 12）
const CELL_GAP := 12
## 不同类型「使用」按钮的文字
const ACTION_TEXT := {"consumable": "使用", "book": "阅读", "clothes": "换上"}
## 属性效果的图标与文案
const STAT_ICON := {"stamina": "bolt", "mood": "heart", "charm": "sparkle", "intellect": "book", "fitness": "dumbbell", "money": "coin"}
const C_GOOD := Color("#7be0a6")
const C_BAD := Color("#ff8a8a")

var _tab := "all"
var _selected := ""
var _tab_buttons: Array = []
var _scroll: ScrollContainer
var _grid: GridContainer
var _group := ButtonGroup.new()
var _detail: VBoxContainer
var _cols := 0
var _cell_size := Vector2(150, 162)
var _grid_w := 0.0


func _init() -> void:
	super._init()
	panel_title = "背包"
	panel_en = "INVENTORY"
	title_icon = "dock_bag"
	styled = true
	panel_size = DOCK_SIZE


func build() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(h)
	# 左：分类 + 网格
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	var tabs := SettingsKit.seg_buttons(TABS.map(func(t): return t["text"]), 0, _on_tab, Vector2(150, 48), 22)
	tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(tabs)
	_tab_buttons = tabs.get_child(0).get_children()
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", CELL_GAP)
	_grid.add_theme_constant_override("v_separation", CELL_GAP)
	_scroll = UIKit.scroll(_grid)
	_scroll.resized.connect(_on_grid_resized)
	left.add_child(_scroll)
	# 右：详情
	var dp := card_panel(0)
	dp.custom_minimum_size = Vector2(500, 0)
	h.add_child(dp)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 14)
	dp.add_child(UIKit.margin(_detail, 28, 24, 28, 26))
	_refresh()


# ---------------------------------------------------------------- 数据

func _items_in(tab: String) -> Array:
	var ids: Array = GameState.inventory.keys().filter(func(id): return GameState.item_count(id) > 0)
	ids = ids.filter(func(id): return tab == "all" or _tab_of(str(id)) == tab)
	# 排序：消耗品 → 礼物 → 重要物品，同类按名称
	ids.sort_custom(func(a, b):
		var oa := ["use", "gift", "key"].find(_tab_of(str(a)))
		var ob := ["use", "gift", "key"].find(_tab_of(str(b)))
		return oa < ob if oa != ob else _item(str(a)).get("name", a) < _item(str(b)).get("name", b))
	return ids


func _tab_of(id: String) -> String:
	var it := _item(id)
	var t := str(it.get("type", ""))
	if t == "key":
		return "key"
	if _usable(it):
		return "use"
	return "gift"


func _item(id: String) -> Dictionary:
	return DataDB.items.get(id, {})


func _usable(it: Dictionary) -> bool:
	var eff = it.get("use_effects", [])
	return eff is Array and eff.size() > 0


# ---------------------------------------------------------------- 刷新

func _refresh() -> void:
	for i in TABS.size():
		(_tab_buttons[i] as Button).set_pressed_no_signal(TABS[i]["key"] == _tab)
		var n := _items_in(str(TABS[i]["key"])).size()
		(_tab_buttons[i] as Button).text = "%s %d" % [TABS[i]["text"], n] if n > 0 else str(TABS[i]["text"])
	var ids := _items_in(_tab)
	if not ids.has(_selected):
		_selected = str(ids[0]) if ids.size() > 0 else ""
	_fill_grid()
	_show_detail()


func _on_tab(i: int) -> void:
	_tab = str(TABS[i]["key"])
	_selected = ""
	_refresh()


func _on_grid_resized() -> void:
	if absf(_scroll.size.x - _grid_w) > 1.0:
		_fill_grid()


## 按可用宽度计算列数与格子尺寸：格子铺满整行，不留右侧空档
func _layout_cells() -> void:
	_grid_w = _scroll.size.x
	var w := _grid_w - 16.0   # 预留滚动条宽度
	_cols = maxi(1, int((w + CELL_GAP) / (CELL_MIN + CELL_GAP)))
	var cw := floorf((w - CELL_GAP * (_cols - 1)) / _cols)
	_cell_size = Vector2(cw, cw + 12)


## 物品格子 + 低对比度空格子，铺满可见区域
func _fill_grid() -> void:
	_layout_cells()
	_grid.columns = _cols
	UIKit.clear(_grid)
	var ids := _items_in(_tab)
	for id in ids:
		_grid.add_child(_cell(str(id)))
	var rows_visible := maxi(1, int((_scroll.size.y + CELL_GAP) / (_cell_size.y + CELL_GAP)))
	var total := maxi(ids.size(), _cols * rows_visible)
	total = int(ceil(total / float(_cols))) * _cols
	for i in total - ids.size():
		_grid.add_child(_empty_cell())


func _cell(id: String) -> Button:
	var it := _item(id)
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _group
	b.button_pressed = id == _selected
	b.custom_minimum_size = _cell_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = str(it.get("name", id))
	var n := TitleStyle.flat(Color("#2e213c"), 8, Color("#4a3552"), 1)
	var hv := TitleStyle.flat(Color("#3a2a4a"), 8, Color("#7d5a85"), 1)
	var sel := TitleStyle.flat(Color("#3a2747"), 8, Color("#f5b8db"), 2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.pressed.connect(UIKit._click_sfx)
	b.pressed.connect(func():
		_selected = id
		_show_detail())
	# 图标占主要空间，名称在下方
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 12
	v.offset_bottom = -10
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var icon_box := CenterContainer.new()
	icon_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(ItemIcon.make(id, roundf(_cell_size.x * 0.62)))
	v.add_child(icon_box)
	var nm := UIKit.label(str(it.get("name", id)), 19, SettingsKit.C_TEXT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(nm)
	# 数量：右下角小角标（图标区域内）
	var cnt := GameState.item_count(id)
	if cnt > 1 or str(it.get("type", "")) != "key":
		var badge := PanelContainer.new()
		var bsb := TitleStyle.flat(Color("#1c1426d9"), 6)
		bsb.content_margin_left = 8
		bsb.content_margin_right = 8
		bsb.content_margin_top = 1
		bsb.content_margin_bottom = 1
		badge.add_theme_stylebox_override("panel", bsb)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(UIKit.label("×%d" % cnt, 17, SettingsKit.C_DIM))
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.offset_right = -8
		badge.offset_bottom = -38
		b.add_child(badge)
	return b


func _empty_cell() -> Control:
	var p := Panel.new()
	p.custom_minimum_size = _cell_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", TitleStyle.flat(Color(1, 1, 1, 0.025), 8, Color(1, 1, 1, 0.04), 1))
	return p


# ---------------------------------------------------------------- 详情

func _show_detail() -> void:
	UIKit.clear(_detail)
	if _selected == "":
		_empty_state()
		return
	var id := _selected
	var it := _item(id)
	var t := str(it.get("type", ""))
	_detail.add_child(_hero(id))
	var name_row := VBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	name_row.add_child(UIKit.title(str(it.get("name", id)), 32, SettingsKit.C_TEXT))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 14)
	var type_name := str(DataDB.config.get("item_types", {}).get(t, t))
	var chip := UIKit.chip(type_name, Color("#efb2d6"), 19)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(chip)
	var cnt := UIKit.label("持有 %d" % GameState.item_count(id), 21, SettingsKit.C_MUTED)
	cnt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(cnt)
	name_row.add_child(meta)
	_detail.add_child(name_row)
	_detail.add_child(UIKit.label(str(it.get("desc", "")), 22, SettingsKit.C_DIM, true))
	# 用途：效果 / 赠送 / 重要物品
	if _usable(it):
		_detail.add_child(_effects_box(it.get("use_effects", [])))
	elif t == "key":
		_detail.add_child(_note("key", "重要物品，会在对应的地点或剧情中用到。"))
	if it.get("giftable", t == "gift"):
		_detail.add_child(_note("gift", "与人物互动时选择「送礼物」即可赠送。"))
	_detail.add_child(UIKit.spacer(0, 0, true))
	if _usable(it):
		_detail.add_child(primary_button(ACTION_TEXT.get(t, "使用"), _use.bind(id), 24, Vector2(0, 60)))


## 顶部大图：物品图标 + 低调的径向渐变光晕
func _hero(id: String) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(0, 230)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := TextureRect.new()
	var g := Gradient.new()
	var tint := ItemIcon.tint_of(id)
	g.colors = PackedColorArray([Color(tint, 0.22), Color(tint, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	glow.texture = gt
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_preset(Control.PRESET_CENTER)
	glow.offset_left = -170
	glow.offset_right = 170
	glow.offset_top = -125
	glow.offset_bottom = 125
	box.add_child(glow)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(ItemIcon.make(id, 168))
	box.add_child(cc)
	return box


func _effects_box(effects: Array) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UIKit.label("使用效果", 20, SettingsKit.C_ACCENT))
	for e in effects:
		if not (e is Dictionary):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		match str(e.get("type", "")):
			"stat":
				var s := str(e.get("stat", ""))
				var d := int(e.get("delta", 0))
				var col := C_GOOD if d >= 0 else C_BAD
				row.add_child(LineIcon.new(STAT_ICON.get(s, "sparkle"), 26, col))
				var label := ("恢复体力" if s == "stamina" and d > 0 else str(GameState.STAT_NAMES.get(s, s)))
				row.add_child(UIKit.label(label, 22, SettingsKit.C_TEXT))
				row.add_child(UIKit.label("%+d" % d, 22, col))
			"time":
				row.add_child(LineIcon.new("clock", 26, SettingsKit.C_MUTED))
				row.add_child(UIKit.label("耗时 %d 分钟" % int(e.get("minutes", 0)), 22, SettingsKit.C_MUTED))
			"money":
				var d := int(e.get("delta", 0))
				row.add_child(LineIcon.new("coin", 26, C_GOOD if d >= 0 else C_BAD))
				row.add_child(UIKit.label("金钱", 22, SettingsKit.C_TEXT))
				row.add_child(UIKit.label("%+d" % d, 22, C_GOOD if d >= 0 else C_BAD))
			_:
				continue
		v.add_child(row)
	return v


func _note(icon: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(LineIcon.new(icon, 24, SettingsKit.C_MUTED))
	var l := UIKit.label(text, 20, SettingsKit.C_MUTED, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _empty_state() -> void:
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := LineIcon.new("bag", 64, Color(SettingsKit.C_MUTED, 0.6))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var empty_bag := _items_in("all").is_empty()
	var t := UIKit.label("背包里还没有物品" if empty_bag else "这个分类里还没有物品", 24, SettingsKit.C_DIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UIKit.label("可以在商店购买，或在剧情中获得。", 20, SettingsKit.C_MUTED)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	cc.add_child(v)
	_detail.add_child(cc)


# ---------------------------------------------------------------- 操作

func _use(id: String) -> void:
	var msg := GameState.use_item(id)
	if msg != "":
		Bus.notify(msg, "gain")
	_refresh()


## 兼容旧接口：商店等处使用 InventoryPanel.ItemCard.icon(id, size)
class ItemCard:
	static func icon(id: String, s: int) -> Control:
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(ItemIcon.make(id, s))
		return cc
