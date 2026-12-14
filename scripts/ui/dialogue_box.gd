extends Control
## 对话界面：背景、立绘（表情切换/说话者高亮）、逐字文本、多选项、
## 历史记录、自动播放、快进（按钮或按住 Ctrl）、隐藏界面（右键）、CG 与动态 CG。

const POSITIONS := {"left": 0.25, "center": 0.5, "right": 0.75, "left2": 0.36, "right2": 0.64}
const PORTRAIT_SIZE := Vector2(720, 960)   ## 半身立绘 3:4

var bg: BackgroundView
var cg_view: CGView
var portrait_layer: Control
var portraits: Dictionary = {}
var ui_root: Control
var text_panel: PanelContainer
var name_panel: PanelContainer
var player_bust: PortraitView   ## 主角说话时左下角的半身像（没有主角立绘时为 null）
var _bust_tw: Tween
var name_label: Label
var text_label: RichTextLabel
var next_indicator: Label
var choice_box: VBoxContainer
var btn_auto: Button
var btn_skip: Button
var history_layer: Control
var history_list: VBoxContainer
var history_scroll: ScrollContainer
var flash_rect: ColorRect

var typing := false
var auto_mode := false
var skip_mode := false
var _shown := 0.0
var _total := 0
var _wait := 0.0
var _waiting_advance := false
var _blocked := false
var _ui_hidden := false
var _fade_tw: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	DialogueManager.started.connect(_on_started)
	DialogueManager.line.connect(_on_line)
	DialogueManager.choices.connect(_on_choices)
	DialogueManager.command.connect(_on_command)
	DialogueManager.finished.connect(_on_finished)
	visible = false
	set_process(false)


# ---------------------------------------------------------------- 构建

func _build() -> void:
	bg = BackgroundView.new()
	add_child(bg)
	portrait_layer = Control.new()
	portrait_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait_layer)
	cg_view = CGView.new()
	cg_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cg_view.visible = false
	add_child(cg_view)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_root)

	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.6))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	grad.texture = gt
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.anchor_left = 0
	grad.anchor_right = 1
	grad.anchor_top = 1
	grad.anchor_bottom = 1
	grad.offset_top = -440
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(grad)

	if Assets.get_portrait("player") != null:
		player_bust = PortraitView.new()
		player_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player_bust.anchor_top = 1
		player_bust.anchor_bottom = 1
		player_bust.offset_left = -10
		player_bust.offset_right = 440
		player_bust.offset_top = -660
		player_bust.offset_bottom = -60
		player_bust.modulate.a = 0.0
		ui_root.add_child(player_bust)   # 在文本框之前加入：下半身被文本框挡住
		player_bust.setup("player")

	text_panel = PanelContainer.new()
	text_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.06, 0.07, 0.12, 0.84), 26, Color(1, 1, 1, 0.14), 1, 18, 0))
	text_panel.anchor_left = 0
	text_panel.anchor_right = 1
	text_panel.anchor_top = 1
	text_panel.anchor_bottom = 1
	text_panel.offset_left = 150
	text_panel.offset_right = -150
	text_panel.offset_top = -290
	text_panel.offset_bottom = -34
	text_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(text_panel)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.scroll_active = false
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_font_size_override("normal_font_size", 31)
	text_label.add_theme_font_size_override("bold_font_size", 31)
	text_label.add_theme_font_override("bold_font", UITheme.font(true))
	text_label.add_theme_constant_override("line_separation", 12)
	text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	var tm := UIKit.margin(text_label, 60, 50, 60, 26)
	tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_panel.add_child(tm)

	next_indicator = UIKit.label("▼", 24, UITheme.ACCENT)
	next_indicator.anchor_left = 1
	next_indicator.anchor_right = 1
	next_indicator.anchor_top = 1
	next_indicator.anchor_bottom = 1
	next_indicator.offset_left = -210
	next_indicator.offset_top = -80
	next_indicator.visible = false
	ui_root.add_child(next_indicator)
	var blink := next_indicator.create_tween().set_loops()
	blink.tween_property(next_indicator, "modulate:a", 0.2, 0.5)
	blink.tween_property(next_indicator, "modulate:a", 1.0, 0.5)

	name_panel = PanelContainer.new()
	var nsb := UITheme.box(Color(UITheme.ACCENT, 0.92), 16, Color(1, 1, 1, 0.3), 1, 8, 8)
	nsb.content_margin_left = 30
	nsb.content_margin_right = 30
	name_panel.add_theme_stylebox_override("panel", nsb)
	name_panel.anchor_top = 1
	name_panel.anchor_bottom = 1
	name_panel.offset_left = 200
	name_panel.offset_top = -322
	name_panel.offset_bottom = -266
	name_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label = UIKit.title("", 30)
	name_panel.add_child(name_label)
	ui_root.add_child(name_panel)

	var ctrl := UIKit.hbox(10)
	ctrl.anchor_left = 1
	ctrl.anchor_right = 1
	ctrl.anchor_top = 1
	ctrl.anchor_bottom = 1
	ctrl.offset_left = -640
	ctrl.offset_right = -170
	ctrl.offset_top = -340
	ctrl.offset_bottom = -296
	ctrl.alignment = BoxContainer.ALIGNMENT_END
	ui_root.add_child(ctrl)
	ctrl.add_child(UIKit.button("历史", _open_history, 22, Vector2(92, 42)))
	btn_auto = UIKit.button("自动", _toggle_auto, 22, Vector2(92, 42))
	btn_auto.toggle_mode = true
	ctrl.add_child(btn_auto)
	btn_skip = UIKit.button("快进", _toggle_skip, 22, Vector2(92, 42))
	btn_skip.toggle_mode = true
	ctrl.add_child(btn_skip)
	ctrl.add_child(UIKit.button("隐藏", _toggle_ui, 22, Vector2(92, 42)))

	choice_box = UIKit.vbox(18)
	choice_box.set_anchors_preset(Control.PRESET_CENTER)
	choice_box.offset_left = -500
	choice_box.offset_right = 500
	choice_box.offset_top = -330
	choice_box.offset_bottom = 120
	choice_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ui_root.add_child(choice_box)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash_rect)

	_build_history()


func _build_history() -> void:
	history_layer = Control.new()
	history_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	history_layer.visible = false
	add_child(history_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	history_layer.add_child(dim)
	var p := UIKit.panel(UITheme.PANEL, 24, 28)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -700
	p.offset_right = 700
	p.offset_top = -450
	p.offset_bottom = 450
	history_layer.add_child(p)
	var v := UIKit.vbox(14)
	p.add_child(v)
	var h := UIKit.hbox()
	h.add_child(UIKit.title("对话记录", UITheme.SIZE_H1))
	h.add_child(UIKit.spacer(0, 0, true))
	h.add_child(UIKit.button("关闭", func(): history_layer.visible = false, 24, Vector2(120, 50)))
	v.add_child(h)
	history_list = UIKit.vbox(16)
	history_scroll = UIKit.scroll(history_list)
	v.add_child(history_scroll)


# ---------------------------------------------------------------- 信号处理

func _on_started(_id: String) -> void:
	visible = true
	if _fade_tw and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween()
	_fade_tw.tween_property(self, "modulate:a", 1.0, 0.3)
	for pv in portraits.values():
		pv.queue_free()
	portraits.clear()
	cg_view.visible = false
	UIKit.clear(choice_box)
	text_label.text = ""
	name_panel.visible = false
	text_panel.visible = true
	next_indicator.visible = false
	skip_mode = false
	btn_skip.button_pressed = false
	_blocked = false
	_ui_hidden = false
	ui_root.visible = true
	var ctx := DialogueManager.ctx
	var bgid := str(ctx.get("bg", ""))
	if bgid == "":
		bgid = GameState.location if GameState.in_game else "title"
	bg.set_background(bgid)
	if GameState.in_game:
		bg.set_time_of_day(TimeManager.get_slot(), TimeManager.weather)
	else:
		bg.set_time_of_day("forenoon", "sunny")
	set_process(true)


func _on_line(d: Dictionary) -> void:
	text_panel.visible = true
	var nm := str(d.get("name", ""))
	name_panel.visible = nm != ""
	name_label.text = nm
	var sb := name_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		var col: Color = d.get("color", UITheme.ACCENT)
		sb.bg_color = Color(col.darkened(0.25), 0.92) if str(d.get("who", "")) != "" else Color(UITheme.ACCENT, 0.92)
	text_label.text = str(d.get("text", ""))
	_total = text_label.get_total_character_count()
	_shown = 0.0
	text_label.visible_characters = 0
	typing = true
	_waiting_advance = false
	_wait = 0.0
	next_indicator.visible = false
	var who := str(d.get("who", ""))
	if DataDB.characters.has(who):
		_ensure_portrait(who, str(d.get("expr", "")), "")
		for id in portraits:
			portraits[id].set_dimmed(id != who)
	elif who == "player":
		for id in portraits:
			portraits[id].set_dimmed(true)
	else:
		for id in portraits:
			portraits[id].set_dimmed(false)
	_show_player_bust(who == "player")
	var voice := str(d.get("voice", ""))
	if voice != "":
		AudioManager.play_voice(voice)
	else:
		AudioManager.stop_voice()


func _on_choices(opts: Array) -> void:
	skip_mode = false
	btn_skip.button_pressed = false
	_waiting_advance = false
	if typing:
		_finish_typing()
	next_indicator.visible = false
	UIKit.clear(choice_box)
	var i := 0
	for o in opts:
		var idx := int(o["index"])
		var b := UIKit.button(str(o["text"]), func(): _pick(idx), 28, Vector2(1000, 74))
		b.add_theme_stylebox_override("normal", UITheme.box(Color(0.08, 0.09, 0.15, 0.88), 18, Color(1, 1, 1, 0.22), 1, 10, 12))
		b.disabled = not bool(o.get("enabled", true))
		choice_box.add_child(b)
		UIKit.pop_in(b, i * 0.06)
		i += 1


func _pick(idx: int) -> void:
	UIKit.clear(choice_box)
	DialogueManager.choose(idx)


func _on_command(c: Dictionary) -> void:
	if c.has("bg"):
		bg.set_background(str(c["bg"]))
		if GameState.in_game:
			bg.set_time_of_day(str(c.get("slot", TimeManager.get_slot())), TimeManager.weather)
	if c.has("show") and bool(c.get("intro", false)):
		_play_intro(c)
		return
	if c.has("show"):
		_ensure_portrait(str(c["show"]), str(c.get("expr", "normal")), str(c.get("pos", "")), str(c.get("outfit", "")))
	if c.has("hide"):
		var target := str(c["hide"])
		for id in portraits.keys():
			if target == "all" or target == id:
				var pv: Control = portraits[id]
				portraits.erase(id)
				var tw := pv.create_tween()
				tw.tween_property(pv, "modulate:a", 0.0, 0.25)
				tw.tween_callback(pv.queue_free)
		_layout_portraits()
	if c.has("cg"):
		var id := str(c["cg"])
		if id == "":
			var tw2 := create_tween()
			tw2.tween_property(cg_view, "modulate:a", 0.0, 0.4)
			tw2.tween_callback(func(): cg_view.visible = false)
		else:
			cg_view.set_cg(id)
			cg_view.visible = true
			cg_view.modulate.a = 0.0
			create_tween().tween_property(cg_view, "modulate:a", 1.0, 0.6)
	if c.has("bgm"):
		AudioManager.play_bgm(str(c["bgm"]))
	if c.has("stop_bgm"):
		AudioManager.stop_bgm()
	if c.has("sfx"):
		AudioManager.play_sfx(str(c["sfx"]))
	if c.has("flash"):
		flash_rect.color = Color(1, 1, 1, 0.85)
		create_tween().tween_property(flash_rect, "color:a", 0.0, 0.5)
	if c.has("shake"):
		var tw3 := create_tween()
		for i in 6:
			tw3.tween_property(portrait_layer, "position", Vector2(randf_range(-14, 14), randf_range(-8, 8)), 0.04)
		tw3.tween_property(portrait_layer, "position", Vector2.ZERO, 0.04)
	if c.has("wait"):
		_blocked = true
		text_panel.visible = false
		name_panel.visible = false
		await get_tree().create_timer(float(c["wait"])).timeout
		_blocked = false
		DialogueManager.next()
	if c.has("video"):
		_blocked = true
		var vo := VideoOverlay.new()
		add_child(vo)
		vo.play(str(c["video"]))
		await vo.finished
		_blocked = false
		DialogueManager.next()


## 人物首次登场演出：播完后再放入普通立绘并继续剧情
func _play_intro(c: Dictionary) -> void:
	_blocked = true
	text_panel.visible = false
	name_panel.visible = false
	var id := str(c["show"])
	# 放在独立画布层上：不受对话框自身淡入透明度影响，完整盖住普通 UI
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var ci := CharacterIntro.new()
	layer.add_child(ci)
	ci.play(id, str(c.get("expr", "normal")), str(c.get("outfit", "")), skip_mode)
	await ci.finished
	layer.queue_free()
	_blocked = false
	_ensure_portrait(id, str(c.get("expr", "normal")), str(c.get("pos", "")), str(c.get("outfit", "")))
	if DialogueManager.intro_pending:
		DialogueManager.next()


func _on_finished(_id: String, _ctx: Dictionary) -> void:
	set_process(false)
	_show_player_bust(false)
	typing = false
	AudioManager.stop_voice()
	UIKit.clear(choice_box)
	if _fade_tw and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween()
	_fade_tw.tween_property(self, "modulate:a", 0.0, 0.3)
	_fade_tw.tween_callback(func():
		if not DialogueManager.active:
			visible = false
			for pv in portraits.values():
				pv.queue_free()
			portraits.clear())


# ---------------------------------------------------------------- 立绘

func _show_player_bust(on: bool) -> void:
	if player_bust == null:
		return
	var target := 1.0 if on else 0.0
	if is_equal_approx(player_bust.modulate.a, target):
		return
	if _bust_tw and _bust_tw.is_valid():
		_bust_tw.kill()
	_bust_tw = create_tween()
	_bust_tw.tween_property(player_bust, "modulate:a", target, 0.18)


func _ensure_portrait(id: String, expr: String, pos: String, outfit: String = "") -> void:
	var pv: PortraitView = portraits.get(id)
	if pv == null:
		pv = PortraitView.new()
		pv.size = PORTRAIT_SIZE
		portrait_layer.add_child(pv)
		pv.setup(id, expr if expr != "" else "normal", outfit)
		portraits[id] = pv
		pv.modulate.a = 0.0
		pv.create_tween().tween_property(pv, "modulate:a", 1.0, 0.3)
		if pos != "":
			pv.set_meta("pos", pos)
		_layout_portraits(true)
	else:
		if expr != "" or outfit != "":
			pv.set_expression(expr, outfit)
		if pos != "":
			pv.set_meta("pos", pos)
			_layout_portraits()


func _layout_portraits(instant_new := false) -> void:
	var ids := portraits.keys()
	var n := ids.size()
	var auto := []
	match n:
		1:
			auto = [0.5]
		2:
			auto = [0.33, 0.67]
		_:
			for i in n:
				auto.append(0.22 + 0.56 * i / maxf(1.0, n - 1.0))
	var w := size.x if size.x > 0 else 1920.0
	var h := size.y if size.y > 0 else 1080.0
	for i in n:
		var pv: PortraitView = portraits[ids[i]]
		var x: float = auto[i]
		if pv.has_meta("pos"):
			x = float(POSITIONS.get(str(pv.get_meta("pos")), x))
		var target := Vector2(w * x - PORTRAIT_SIZE.x / 2.0, h - PORTRAIT_SIZE.y + 60)
		if instant_new and pv.position == Vector2.ZERO:
			pv.position = target
		else:
			pv.create_tween().tween_property(pv, "position", target, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- 播放控制

func _process(delta: float) -> void:
	var fast := skip_mode or Input.is_key_pressed(KEY_CTRL)
	if typing:
		if fast:
			_finish_typing()
		else:
			_shown += delta * Settings.text_speed
			text_label.visible_characters = int(_shown)
			if _shown >= _total:
				_finish_typing()
		return
	if not _waiting_advance or _blocked or choice_box.get_child_count() > 0 or history_layer.visible:
		return
	_wait += delta
	if fast:
		if _wait >= 0.06:
			_advance()
	elif auto_mode:
		if _wait >= Settings.auto_delay + _total * 0.025 and not AudioManager.voice_playing():
			_advance()


func _finish_typing() -> void:
	typing = false
	text_label.visible_characters = -1
	_waiting_advance = true
	_wait = 0.0
	next_indicator.visible = true


func _advance() -> void:
	_waiting_advance = false
	next_indicator.visible = false
	DialogueManager.next()


func _on_click() -> void:
	if history_layer.visible or _blocked:
		return
	if _ui_hidden:
		_toggle_ui()
		return
	if skip_mode:
		skip_mode = false
		btn_skip.button_pressed = false
	if choice_box.get_child_count() > 0:
		return
	if typing:
		_finish_typing()
		return
	if _waiting_advance:
		_advance()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_on_click()
				accept_event()
			MOUSE_BUTTON_RIGHT:
				_toggle_ui()
				accept_event()
			MOUSE_BUTTON_WHEEL_UP:
				_open_history()
				accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not DialogueManager.active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_click()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and history_layer.visible:
			history_layer.visible = false
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_A:
			_toggle_auto()
		elif event.keycode == KEY_L:
			_open_history()


func _toggle_auto() -> void:
	auto_mode = not auto_mode
	btn_auto.button_pressed = auto_mode
	_wait = 0.0


func _toggle_skip() -> void:
	skip_mode = not skip_mode
	btn_skip.button_pressed = skip_mode


func _toggle_ui() -> void:
	_ui_hidden = not _ui_hidden
	ui_root.visible = not _ui_hidden


func _open_history() -> void:
	UIKit.clear(history_list)
	var hist: Array = DialogueManager.history
	var start := maxi(0, hist.size() - 150)
	for i in range(start, hist.size()):
		var e: Dictionary = hist[i]
		var row := UIKit.vbox(4)
		if str(e.get("name", "")) != "":
			row.add_child(UIKit.title(str(e["name"]), 24, e.get("color", UITheme.ACCENT)))
		var t := UIKit.label(str(e.get("text", "")), 26, UITheme.TEXT, true)
		row.add_child(t)
		history_list.add_child(row)
	history_layer.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	history_scroll.scroll_vertical = int(history_scroll.get_v_scroll_bar().max_value)
