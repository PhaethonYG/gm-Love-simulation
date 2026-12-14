class_name MapPanel
extends BasePanel
## 城市地图：插画地图 + 地标点位 + 地点详情。
## 按 Figma 设计稿「都市物语 · 城市地图（白日）」实现（面板 780×448 设计像素）。
## 地标位置来自 locations.json 的 map_pin（地图区 536×356 设计坐标）；没有 map_pin 的地点按 map_pos 换算并显示圆点。
## 顶部时段选项可预览各地点在该时段是否营业（人物行程只显示当前时段）。

signal location_selected(loc_id: String)

const S := TitleStyle.S
const MAP_SIZE := Vector2(536, 356)
## 城市底图：白日 / 夜景（设计稿「城市地图（白日）」「城市地图」深夜版）
const CITY_MAPS := {"day": "res://assets/map/city_day.jpg", "night": "res://assets/map/city_night.jpg"}
## 时段选项：显示名、预览用的小时、对应的 TimeManager 时段
const PERIODS := [
## look：使用哪套底图 / 外景图；tint：叠加色调（傍晚用白日图加暖色）
	{"name": "早晨", "hour": 7, "slots": ["morning"], "look": "day", "tint": Color(1.0, 0.85, 0.6, 0.08)},
	{"name": "白天", "hour": 13, "slots": ["forenoon", "afternoon"], "look": "day", "tint": Color(0, 0, 0, 0)},
	{"name": "傍晚", "hour": 18, "slots": ["dusk"], "look": "day", "tint": Color(1.0, 0.45, 0.25, 0.22)},
	{"name": "深夜", "hour": 22, "slots": ["evening", "late_night"], "look": "night", "tint": Color(0, 0, 0, 0)},
]
const C_TEXT := Color("#fff5fc")
const HOVER_SCALE := 1.15
const OUTLINE_SHADER := preload("res://assets/shaders/sticker_outline.gdshader")
const C_DIM := Color("#dcc4e0")

var _selected := ""
var _period := -1          ## 正在预览的时段；-1 = 当前时段
var _current_period := 1
var _tabs: Array[Button] = []
var _pins := {}            ## id -> {label: PanelContainer, icon: Control, dot: Panel}
var _detail: VBoxContainer
var _bottom: Control
var _map_bg: TextureRect
var _map_tint: ColorRect


func _init() -> void:
	super._init()
	panel_title = "城市地图"
	panel_size = DOCK_SIZE


func _ready() -> void:
	var slot := TimeManager.get_slot()
	for i in PERIODS.size():
		if PERIODS[i]["slots"].has(slot):
			_current_period = i
	var dim := ColorRect.new()
	dim.color = Color("#120a1cb0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var shadow := Panel.new()
	var ssb := TitleStyle.flat(Color("#23182e"), 12)
	ssb.shadow_color = Color("#0d0714b0")
	ssb.shadow_size = TitleStyle.px(18)
	ssb.shadow_offset = Vector2(0, 8) * S
	shadow.add_theme_stylebox_override("panel", ssb)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center(shadow)
	add_child(shadow)

	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#23182e"), 12))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_center(frame)
	frame.pivot_offset = panel_size / 2.0
	add_child(frame)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(body)
	body.add_child(_build_header())
	body.add_child(_build_map())
	body.add_child(_build_detail())
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 12, Color("#90678e"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(border)
	shadow.pivot_offset = frame.pivot_offset
	frame.item_rect_changed.connect(func(): shadow.scale = frame.scale)

	_refresh_tabs()
	_refresh_map()
	_refresh_pins()
	_select(GameState.location)
	_animate_in()


func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -panel_size.x / 2.0
	c.offset_right = panel_size.x / 2.0
	c.offset_top = -panel_size.y / 2.0
	c.offset_bottom = panel_size.y / 2.0


# ---------------------------------------------------------------- 标题栏

func _build_header() -> Control:
	var head := PanelContainer.new()
	var hsb := StyleBoxTexture.new()
	hsb.texture = TitleStyle.gradient_texture([Color("#39254a"), Color("#503051")], true)
	hsb.content_margin_left = 14 * S
	hsb.content_margin_right = 14 * S
	head.add_theme_stylebox_override("panel", hsb)
	head.size = Vector2(780, 52) * S
	head.custom_minimum_size = head.size
	var row := HBoxContainer.new()
	head.add_child(row)
	var left := _hbox(9)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(TitleStyle.icon("mp_title", Vector2(10, 10), 20))
	left.add_child(TitleStyle.text("城市地图", TitleStyle.serif(0.8), 22, C_TEXT))
	left.add_child(TitleStyle.text("CITY MAP", TitleStyle.mono(2), 10, Color("#ffc6e3")))
	row.add_child(left)
	var x := TitleStyle.bare_button(Vector2(30, 30), close)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#623c65"), 6, Color("#a8759d"), 1))
	x.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#7a4a7a"), 6, Color("#d6a8cb"), 1))
	x.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#4f2d52"), 6, Color("#a8759d"), 1))
	TitleStyle.button_row(x, 0).add_child(TitleStyle.icon("mp_close", Vector2(7.5, 7.5), 15))
	row.add_child(x)

	# 时段选项（设计稿 left 242 / top 9）
	var seg := PanelContainer.new()
	var ssb := TitleStyle.flat(Color("#26192fe0"), 8, Color("#bd8cb38c"), 1)
	ssb.content_margin_left = 4 * S
	ssb.content_margin_right = 4 * S
	ssb.content_margin_top = 3 * S
	ssb.content_margin_bottom = 3 * S
	seg.add_theme_stylebox_override("panel", ssb)
	seg.position = Vector2(242, 9) * S
	var tabs := _hbox(3)
	tabs.mouse_filter = Control.MOUSE_FILTER_PASS
	seg.add_child(tabs)
	for i in PERIODS.size():
		var b := TitleStyle.bare_button(Vector2(69, 26), _preview_period.bind(i))
		b.tooltip_text = "预览%s各地点的营业情况" % PERIODS[i]["name"]
		TitleStyle.button_row(b, 0).add_child(TitleStyle.text(PERIODS[i]["name"], TitleStyle.medium(0.65), 12, Color("#f8deef")))
		tabs.add_child(b)
		_tabs.append(b)
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(head)
	wrap.add_child(seg)
	return wrap


func _preview_period(i: int) -> void:
	_period = -1 if i == _current_period else i
	_refresh_tabs()
	_refresh_map()
	_refresh_pins()
	_select(_selected)


func _look() -> String:
	return str(PERIODS[_shown_period()]["look"])


## 按时段切换底图（夜景缺失时用白日图压暗）与色调
func _refresh_map() -> void:
	var look := _look()
	var path: String = CITY_MAPS.get(look, "")
	var tint: Color = PERIODS[_shown_period()]["tint"]
	_map_bg.modulate = Color.WHITE
	if not ResourceLoader.exists(path):
		path = CITY_MAPS["day"]
		if look == "night":
			_map_bg.modulate = Color(0.45, 0.45, 0.7)
	_map_bg.texture = load(path) if ResourceLoader.exists(path) else null
	_map_tint.color = tint
	# 地标插画：白天用 <icon>_day.png（设计稿「白日地标」），深夜用默认版
	for id in _pins:
		var ic: Control = _pins[id]["icon"]
		if ic is TextureRect and ic.has_meta("icon_path"):
			var base: String = ic.get_meta("icon_path")
			var day_path := base.get_basename() + "_day." + base.get_extension()
			var use := day_path if look != "night" and ResourceLoader.exists(day_path) else base
			(ic as TextureRect).texture = _padded_cached(use, int(ic.get_meta("pad")))


func _shown_period() -> int:
	return _current_period if _period < 0 else _period


func _refresh_tabs() -> void:
	var on := _shown_period()
	for i in _tabs.size():
		var b := _tabs[i]
		var lbl := b.get_child(0).get_child(0) as Label
		var active := i == on
		var bg := Color("#f4bddc") if active else Color(0, 0, 0, 0)
		var bd := Color("#ffdeef") if active else Color(0, 0, 0, 0)
		b.add_theme_stylebox_override("normal", TitleStyle.flat(bg, 5, bd, 1 if active else 0))
		b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#ffd0e8") if active else Color("#3d2a4a"), 5, bd, 1 if active else 0))
		b.add_theme_stylebox_override("pressed", TitleStyle.flat(bg, 5, bd, 1 if active else 0))
		lbl.add_theme_color_override("font_color", Color("#482540") if active else Color("#f8deef"))
		var name: String = PERIODS[i]["name"]
		lbl.text = name + "·现在" if i == _current_period and i != on else name


# ---------------------------------------------------------------- 地图

func _build_map() -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#201c35"), 8))
	box.position = Vector2(13, 52 + 12) * S
	box.size = MAP_SIZE * S
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	area.clip_contents = true
	box.add_child(area)
	_map_bg = TextureRect.new()
	_map_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TitleStyle.round_corners(_map_bg, 8)
	area.add_child(_map_bg)
	_map_tint = ColorRect.new()
	_map_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TitleStyle.round_corners(_map_tint, 8)
	area.add_child(_map_tint)
	for id in DataDB.location_order:
		_add_pin(area, str(id))
	# 当前位置：Google 地图式蓝色箭头，悬浮在所在地点地标的正上方
	if _pins.has(GameState.location):
		var ic: Control = _pins[GameState.location]["icon"]
		var arrow := LocationArrow.new()
		var top := Vector2(ic.position.x + ic.size.x / 2.0, ic.position.y + float(ic.get_meta("pad_px", 0.0)))
		arrow.position = top - Vector2(0, 2 * S)
		area.add_child(arrow)
	area.add_child(_build_legend())
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 8, Color("#785e86"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(border)
	return box


func _add_pin(area: Control, id: String) -> void:
	var loc := Activities.location(id)
	var pin: Dictionary = loc.get("map_pin", {})
	var label_pos: Vector2
	var icon: Control
	if pin.has("icon_rect") and ResourceLoader.exists(str(pin.get("icon", ""))):
		var r: Array = pin["icon_rect"]
		var tex: Texture2D = load(str(pin["icon"]))
		var rect := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		# icon_scale：以插画底边中点为基准放大（标签位置不变）
		var k := float(pin.get("icon_scale", 1.0))
		if k != 1.0:
			var bottom := Vector2(rect.get_center().x, rect.end.y)
			rect.size *= k
			rect.position = bottom - Vector2(rect.size.x / 2.0, rect.size.y)
		rect.position *= S
		rect.size *= S
		# 原始贴图按 contain 方式放进 icon_rect 时的缩放
		var shown := minf(rect.size.x / tex.get_width(), rect.size.y / tex.get_height())
		# 悬停白边宽 2 设计像素；贴图四周补透明边，避免描边被贴图边缘截断（缩放不变）
		var outline_tx := 2.0 * S / maxf(shown, 0.001)
		var pad := int(ceil(outline_tx + 2.0))
		var tr := TextureRect.new()
		tr.set_meta("icon_path", str(pin["icon"]))
		tr.set_meta("pad", pad)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect = rect.grow(pad * shown)
		tr.set_meta("pad_px", pad * shown)
		tr.position = rect.position
		tr.size = rect.size
		tr.pivot_offset = tr.size / 2.0
		var mat := ShaderMaterial.new()
		mat.shader = OUTLINE_SHADER
		mat.set_shader_parameter("width_texels", 0.0)
		mat.set_meta("hover_width", outline_tx)
		tr.material = mat
		icon = tr
		var lp: Array = pin.get("label", [r[0], float(r[1]) + float(r[3]) + 4])
		label_pos = Vector2(float(lp[0]), float(lp[1]))
	else:
		# 没有地标插画：按 map_pos（1920×1080 坐标）换算，画一个圆点
		var mp: Array = loc.get("map_pos", [960, 540])
		var c := Vector2(float(mp[0]) / 1920.0, float(mp[1]) / 1080.0) * MAP_SIZE
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#ef9bcc"), 9, Color("#fff5fc"), 2))
		dot.position = (c - Vector2(9, 9)) * S
		dot.size = Vector2(18, 18) * S
		icon = dot
		label_pos = c + Vector2(-20, 12)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(icon)

	var label := PanelContainer.new()
	label.position = label_pos * S
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := _hbox(3)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(5, 5) * S
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	row.add_child(TitleStyle.text(DataDB.location_name(id), TitleStyle.medium(0.2), 10, C_TEXT))
	var lock_ic := TitleStyle.icon("mp_lock", Vector2(5, 5.3), 10)
	row.add_child(lock_ic)
	label.add_child(row)
	area.add_child(label)
	# 未解锁：地标中央的锁形徽章
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#2a2a2eeb"), 10, Color("#8c8c92"), 1))
	badge.custom_minimum_size = Vector2(20, 20) * S
	badge.size = badge.custom_minimum_size
	badge.position = Rect2(icon.position, icon.size).get_center() - badge.size / 2.0
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bc := CenterContainer.new()
	bc.add_child(TitleStyle.icon("mp_lock", Vector2(6.5, 6.3), 13))
	badge.add_child(bc)
	area.add_child(badge)

	# 认识的人物：在标签上方显示小圆点
	var people := _hbox(2)
	people.position = (label_pos + Vector2(2, -7)) * S
	for cid in Characters.present_at(id):
		if Characters.is_met(cid):
			var p := Panel.new()
			p.custom_minimum_size = Vector2(7, 7) * S
			p.add_theme_stylebox_override("panel", TitleStyle.flat(Characters.color(cid), 4, Color("#fff5fc"), 1))
			p.tooltip_text = Characters.display_name(cid)
			people.add_child(p)
	area.add_child(people)

	# 点击区域覆盖地标与标签
	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.tooltip_text = DataDB.location_name(id)
	for st in ["normal", "hover", "pressed", "focus"]:
		hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var rect := Rect2(icon.position, icon.size).merge(Rect2(label.position, Vector2(80, 20) * S))
	hit.position = rect.position
	hit.size = rect.size
	hit.pressed.connect(_select.bind(id))
	hit.pressed.connect(UIKit._click_sfx)
	hit.mouse_entered.connect(func(): _hover(id, true))
	hit.mouse_exited.connect(func(): _hover(id, false))
	area.add_child(hit)
	_pins[id] = {"label": label, "icon": icon, "dot": dot, "people": people, "lock": lock_ic, "badge": badge, "hit": hit}


var _pad_cache := {}

func _padded_cached(path: String, pad: int) -> Texture2D:
	var key := "%s#%d" % [path, pad]
	if not _pad_cache.has(key):
		_pad_cache[key] = _padded(load(path), pad)
	return _pad_cache[key]


## 给贴图四周补 pad 像素透明边
func _padded(tex: Texture2D, pad: int) -> Texture2D:
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var out := Image.create(img.get_width() + pad * 2, img.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(pad, pad))
	return ImageTexture.create_from_image(out)


## 地标是否处于可用（彩色）状态：当前所在地，或已解锁且在所示时段营业
func _usable(id: String) -> bool:
	return id == GameState.location or (Activities.location_unlocked(id) and _open_in_period(id))


func _hover(id: String, on: bool) -> void:
	# 悬停：立刻出现白边并放大（以地标底部中心为轴，像从地面“弹起”）
	var ic: Control = _pins[id]["icon"]
	if on and not _usable(id):
		on = false   # 未解锁 / 已打烊（灰色）：不显示悬停效果
	var mat := ic.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("width_texels", float(mat.get_meta("hover_width")) if on else 0.0)
	ic.pivot_offset = Vector2(ic.size.x / 2.0, ic.size.y)
	ic.scale = Vector2.ONE * (HOVER_SCALE if on else 1.0)
	ic.z_index = 1 if on else 0


func _open_in_period(id: String) -> bool:
	if _period < 0:
		return Activities.location_open(id)
	return Activities.location_open(id, -1, int(PERIODS[_period]["hour"]))


func _refresh_pins() -> void:
	for id in _pins:
		var here: bool = id == GameState.location
		var locked := not Activities.location_unlocked(id)
		var open := _open_in_period(id) and not locked
		var sel: bool = id == _selected
		var label: PanelContainer = _pins[id]["label"]
		var sb: StyleBoxFlat
		if here:
			sb = TitleStyle.flat(Color("#f9d2e8fa"), 5)
		elif locked:
			sb = TitleStyle.flat(Color("#2b2b2ff0"), 5, Color("#b8b8be") if sel else Color("#56565c"), 1)
		elif sel:
			sb = TitleStyle.flat(Color("#4a2f55fa"), 5, Color("#f4bddc"), 1)
		else:
			var has_people := false
			for cid in Characters.present_at(id):
				if Characters.is_met(cid):
					has_people = true
			sb = TitleStyle.flat(Color("#271d38fa"), 5, Color("#a9789ee0") if has_people else Color("#685873e0"), 1)
		sb.content_margin_left = 6 * S
		sb.content_margin_right = 6 * S
		sb.content_margin_top = 2 * S
		sb.content_margin_bottom = 2 * S
		label.add_theme_stylebox_override("panel", sb)
		var name_lbl := label.get_child(0).get_child(1) as Label
		name_lbl.add_theme_color_override("font_color", Color("#54314e") if here else (Color("#a6a6ab") if locked else C_TEXT))
		(_pins[id]["lock"] as Control).visible = locked
		(_pins[id]["badge"] as Control).visible = locked
		(_pins[id]["hit"] as Button).mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _usable(id) else Control.CURSOR_ARROW
		var dot: Panel = _pins[id]["dot"]
		# 当前位置用粉色底标出（不再加点）；营业中加粉点；已打烊整体压暗
		dot.visible = open and not here
		dot.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#ef9bcc"), 3))
		var lit := open or here or locked   # 未解锁用灰度表现，不再额外压暗
		label.modulate = Color.WHITE if lit else Color(0.82, 0.78, 0.86, 0.85)
		var ic: Control = _pins[id]["icon"]
		ic.modulate = Color.WHITE if lit else Color(0.62, 0.6, 0.7, 0.85)
		if ic.material is ShaderMaterial:
			(ic.material as ShaderMaterial).set_shader_parameter("gray", 1.0 if locked else 0.0)
		elif locked:
			ic.modulate = Color(0.5, 0.5, 0.55)
		(_pins[id]["people"] as Control).visible = _period < 0 and not locked


func _build_legend() -> Control:
	var lg := PanelContainer.new()
	var sb := TitleStyle.flat(Color("#241b35f7"), 6, Color("#665374"), 1)
	sb.content_margin_left = 8 * S
	sb.content_margin_right = 8 * S
	sb.content_margin_top = 6 * S
	sb.content_margin_bottom = 6 * S
	lg.add_theme_stylebox_override("panel", sb)
	lg.position = Vector2(11, 315) * S
	lg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := _hbox(10)
	for it in [["mp_dot_here", "当前位置"], ["mp_dot_open", "营业中"]]:
		var g := _hbox(4)
		g.add_child(TitleStyle.icon(it[0], Vector2(3, 3), 6))
		g.add_child(TitleStyle.text(it[1], TitleStyle.regular(0), 9, Color("#ebd6ec")))
		row.add_child(g)
	lg.add_child(row)
	return lg


# ---------------------------------------------------------------- 地点详情

func _build_detail() -> Control:
	var box := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = TitleStyle.gradient_box(Vector2i(TitleStyle.px(204), TitleStyle.px(356)),
		[Color("#382640"), Color("#2c2037")], [0.0, 1.0], TitleStyle.px(8), Color("#805c83"), 1)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 10 * S)
	sb.content_margin_left = 13 * S
	sb.content_margin_right = 13 * S
	sb.content_margin_top = 12 * S
	sb.content_margin_bottom = 12 * S
	box.add_theme_stylebox_override("panel", sb)
	box.position = Vector2(13 + 536 + 12, 52 + 12) * S
	box.size = Vector2(204, 356) * S
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", TitleStyle.px(7))
	box.add_child(v)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", TitleStyle.px(7))
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_detail)
	_bottom = VBoxContainer.new()
	v.add_child(_bottom)
	return box


func _select(loc_id: String) -> void:
	_selected = loc_id
	_refresh_pins()
	UIKit.clear(_detail)
	UIKit.clear(_bottom)
	var loc := Activities.location(loc_id)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", TitleStyle.px(4))
	var tag := _hbox(5)
	tag.add_child(TitleStyle.icon("mp_loc", Vector2(6.5, 6.5), 13))
	tag.add_child(TitleStyle.text("LOCATION / " + str(PERIODS[_shown_period()]["name"]), TitleStyle.mono(1.6), 9, Color("#ffc6e3")))
	head.add_child(tag)
	var loc_name := str(loc.get("name", loc_id))
	var name := TitleStyle.text(loc_name, TitleStyle.serif(0.45), 23 if loc_name.length() <= 6 else 21, C_TEXT)
	name.clip_text = true
	head.add_child(name)
	_detail.add_child(head)
	var locked := not Activities.location_unlocked(loc_id)
	var pic := _location_picture(loc_id, locked)
	pic.tooltip_text = str(loc.get("desc", ""))
	_detail.add_child(pic)

	var open := _open_in_period(loc_id) and not locked
	var st := _hbox(7)
	var chip := PanelContainer.new()
	var csb := TitleStyle.flat(Color("#3a3a3f") if locked else (Color("#34534c") if open else Color("#5a2f43")), 12)
	csb.content_margin_left = 6 * S
	csb.content_margin_right = 6 * S
	csb.content_margin_top = 3 * S
	csb.content_margin_bottom = 3 * S
	chip.add_theme_stylebox_override("panel", csb)
	var cr := _hbox(3)
	var d := Panel.new()
	d.custom_minimum_size = Vector2(5, 5) * S
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#a0a0a6") if locked else (Color("#b4eccd") if open else Color("#ff9db3")), 3))
	cr.add_child(d)
	var st_text := "未解锁" if locked else ("营业中" if open else "已打烊")
	cr.add_child(TitleStyle.text(st_text, TitleStyle.medium(0), 10, Color("#d0d0d4") if locked else (Color("#c6f6dd") if open else Color("#ffd0da"))))
	chip.add_child(cr)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	st.add_child(chip)
	# 营业时间文字过长时换行，不撑宽详情栏
	var hours := TitleStyle.text(Activities.open_text(loc_id).replace("（", "\n（"), TitleStyle.regular(0), 10, C_DIM)
	hours.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_child(hours)
	_detail.add_child(st)

	# 设计稿：图片下方是场景描写（view_desc，深夜用 view_desc_night）；没有时显示玩法说明（desc）。玩法说明同时作为悬停提示
	var view_text := str(loc.get("view_desc", loc.get("desc", "")))
	if _look() == "night" and loc.has("view_desc_night"):
		view_text = str(loc["view_desc_night"])
	var desc := TitleStyle.text(view_text, TitleStyle.regular(0), 12, C_TEXT, 19)
	desc.tooltip_text = str(loc.get("desc", ""))
	desc.mouse_filter = Control.MOUSE_FILTER_PASS
	desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	desc.custom_minimum_size.x = 178 * S
	_detail.add_child(desc)
	var line := ColorRect.new()
	line.color = Color("#8f6b9191")
	line.custom_minimum_size.y = maxf(1.0, S * 0.75)
	_detail.add_child(line)

	var ppl := VBoxContainer.new()
	ppl.add_theme_constant_override("separation", TitleStyle.px(5))
	ppl.add_child(TitleStyle.text("可能遇到的人", TitleStyle.medium(0), 12, C_TEXT))
	if _period >= 0:
		ppl.add_child(TitleStyle.text("（人物行程只显示当前时段）", TitleStyle.regular(0), 11, C_DIM))
	else:
		var n := 0
		for id in Characters.present_at(loc_id):
			var t: String
			var col := C_DIM
			if Characters.is_met(id):
				t = "● %s（%s）" % [Characters.display_name(id), Characters.activity_of(id)]
				col = Characters.color(id).lerp(C_TEXT, 0.35)
			else:
				t = "● 某个陌生的身影"
			var l := TitleStyle.text(t, TitleStyle.regular(0), 11, col)
			l.clip_text = true
			ppl.add_child(l)
			n += 1
		if n == 0:
			ppl.add_child(TitleStyle.text("（暂时没有认识的人）", TitleStyle.regular(0), 11, C_DIM))
	_detail.add_child(ppl)

	# 底部：当前位置提示 / 前往按钮
	if loc_id == GameState.location:
		var here := PanelContainer.new()
		var hsb := TitleStyle.flat(Color("#553852"), 5, Color("#a57a91"), 1)
		hsb.content_margin_left = 9 * S
		hsb.content_margin_right = 9 * S
		hsb.content_margin_top = 7 * S
		hsb.content_margin_bottom = 7 * S
		here.add_theme_stylebox_override("panel", hsb)
		here.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var hr := _hbox(6)
		hr.add_child(TitleStyle.icon("mp_here", Vector2(7, 7), 14))
		hr.add_child(TitleStyle.text("你现在就在这里", TitleStyle.medium(0), 11, Color("#ffe0ba")))
		here.add_child(hr)
		_bottom.add_child(here)
	elif locked:
		var lk := PanelContainer.new()
		var lsb := TitleStyle.flat(Color("#2e2e32"), 5, Color("#5c5c62"), 1)
		lsb.content_margin_left = 9 * S
		lsb.content_margin_right = 9 * S
		lsb.content_margin_top = 7 * S
		lsb.content_margin_bottom = 7 * S
		lk.add_theme_stylebox_override("panel", lsb)
		var lr := _hbox(6)
		lr.add_child(TitleStyle.icon("mp_lock", Vector2(6.5, 6.3), 13))
		var ht := TitleStyle.text(Activities.unlock_hint(loc_id), TitleStyle.medium(0), 11, Color("#d0d0d4"))
		ht.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		ht.custom_minimum_size.x = 140 * S
		lr.add_child(ht)
		lk.add_child(lr)
		_bottom.add_child(lk)
	else:
		var mins := Activities.travel_minutes(GameState.location, loc_id)
		var can := TimeManager.can_spend(mins)
		var b := TitleStyle.bare_button(Vector2(178, 32), func():
			location_selected.emit(_selected)
			close())
		b.add_theme_stylebox_override("normal", TitleStyle.flat(Color("#f4bddc"), 5, Color("#ffdeef"), 1))
		b.add_theme_stylebox_override("hover", TitleStyle.flat(Color("#ffd0e8"), 5, Color("#fff0f8"), 1))
		b.add_theme_stylebox_override("pressed", TitleStyle.flat(Color("#e3a2c8"), 5, Color("#ffdeef"), 1))
		b.add_theme_stylebox_override("disabled", TitleStyle.flat(Color("#4a3a52"), 5, Color("#6e5a78"), 1))
		var r := TitleStyle.button_row(b, 6)
		r.add_child(TitleStyle.icon("mp_here", Vector2(7, 7), 14))
		var txt := "前往 · 约 %d 分钟" % mins if can else "太晚了，无法出门"
		r.add_child(TitleStyle.text(txt, TitleStyle.medium(0.3), 12, Color("#482540") if can else Color("#bfa9c6")))
		b.disabled = not can
		if can and not Activities.location_open(loc_id):
			b.tooltip_text = "现在已打烊，到了也做不了什么"
		_bottom.add_child(b)


## 详情图：深夜优先 map/views/<id>_night → map/views/<id>.jpg|png（白日外景）→ backgrounds/<id>.png → 地标插画
func _location_picture(loc_id: String, locked := false) -> Control:
	var pic := PanelContainer.new()
	pic.custom_minimum_size = Vector2(178, 91) * S
	var loc := Activities.location(loc_id)
	var cols: Array = loc.get("colors", ["#3a2a48", "#241830"])
	var bg := TitleStyle.flat(Color("#2a2a2e") if locked else Color(str(cols[0])).darkened(0.55), 6)
	pic.add_theme_stylebox_override("panel", bg)
	var tex: Texture2D = null
	var stretch := TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# 深夜优先 <id>_night；没有夜景图时用白日图并压暗。傍晚用白日图加暖色
	var look := _look()
	var tone := Color.WHITE
	var cands: Array = []
	if look == "night":
		cands += ["res://assets/map/views/%s_night.jpg" % loc_id, "res://assets/map/views/%s_night.png" % loc_id]
	cands += ["res://assets/map/views/%s.jpg" % loc_id, "res://assets/map/views/%s.png" % loc_id, "res://assets/backgrounds/%s.png" % loc_id]
	for p in cands:
		if ResourceLoader.exists(p):
			tex = load(p)
			if look == "night" and not str(p).contains("_night"):
				tone = Color(0.5, 0.5, 0.75)
			break
	var tint: Color = PERIODS[_shown_period()]["tint"]
	if tint.a > 0.0 and look != "night":
		tone = Color.WHITE.lerp(Color(tint.r, tint.g, tint.b), tint.a * 1.5)
	if tex == null:
		var pin: Dictionary = loc.get("map_pin", {})
		if ResourceLoader.exists(str(pin.get("icon", ""))):
			tex = load(str(pin["icon"]))
			stretch = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.add_child(holder)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = stretch
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.modulate = Color.WHITE if locked else tone
		if stretch == TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, TitleStyle.px(8))
		else:
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			TitleStyle.round_corners(tr, 6)
		if locked:
			# 未解锁：图片转灰度
			if tr.material is ShaderMaterial:
				(tr.material as ShaderMaterial).set_shader_parameter("gray", 1.0)
			else:
				var gm := ShaderMaterial.new()
				gm.shader = OUTLINE_SHADER
				gm.set_shader_parameter("gray", 1.0)
				tr.material = gm
		holder.add_child(tr)
	if locked:
		# 中央锁形徽章 + 遮暗
		var shade := ColorRect.new()
		shade.color = Color(0.08, 0.08, 0.09, 0.35)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		TitleStyle.round_corners(shade, 6)
		holder.add_child(shade)
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lb := PanelContainer.new()
		lb.add_theme_stylebox_override("panel", TitleStyle.flat(Color("#26262aeb"), 15, Color("#8c8c92"), 1))
		lb.custom_minimum_size = Vector2(30, 30) * S
		var lc := CenterContainer.new()
		lc.add_child(TitleStyle.icon("mp_lock", Vector2(6.5, 6.3), 13))
		lb.add_child(lc)
		cc.add_child(lb)
		holder.add_child(cc)
	var border := Panel.new()
	var bsb := TitleStyle.flat(Color(0, 0, 0, 0), 6, Color("#805c83"), 1)
	bsb.draw_center = false
	border.add_theme_stylebox_override("panel", bsb)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.add_child(border)
	return pic


func _hbox(sep: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", TitleStyle.px(sep))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## Google 地图式当前位置箭头：蓝色箭头 + 白色描边 + 投影，尖端朝下指向地标，上下轻微浮动
class LocationArrow extends Control:
	const BLUE := Color("#4285f4")
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 2

	func _process(delta: float) -> void:
		_t = fmod(_t + delta, TAU)
		queue_redraw()

	## 箭头形状（尖端在原点，向上展开）：w 半宽，h 高，notch 尾部内凹深度
	func _shape(w: float, h: float, notch: float, off: Vector2) -> PackedVector2Array:
		return PackedVector2Array([
			off, off + Vector2(-w, -h), off + Vector2(0, -h + notch), off + Vector2(w, -h),
		])

	func _draw() -> void:
		var s := TitleStyle.S
		var bob := sin(_t * 2.2) * 2.0 * s
		var tip := Vector2(0, bob)
		var w := 8.0 * s
		var h := 14.0 * s
		var notch := 4.5 * s
		# 地面上的淡蓝光点（随浮动缩放）
		var k := 1.0 - (bob / (2.0 * s)) * 0.15
		draw_set_transform(Vector2(0, 2.5 * s), 0, Vector2(1.0, 0.45) * k)
		draw_circle(Vector2.ZERO, 6.0 * s, Color(BLUE, 0.28))
		draw_set_transform(Vector2.ZERO)
		# 投影
		draw_colored_polygon(_shape(w + 1.5 * s, h + 2.5 * s, notch, tip + Vector2(0.6 * s, 2.2 * s)), Color(0, 0, 0, 0.3))
		# 白边
		draw_colored_polygon(_shape(w + 2.2 * s, h + 3.6 * s, notch + 0.6 * s, tip + Vector2(0, 1.8 * s)), Color.WHITE)
		# 蓝色箭头
		draw_colored_polygon(_shape(w, h, notch, tip), BLUE)
