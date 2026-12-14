class_name GalleryPanel
extends BasePanel
## 鉴赏模式：人物图鉴、CG、剧情回顾、动态 CG、角色语音、解锁进度。

signal replay_requested(event_id: String)

var tabs: HBoxContainer
var area: VBoxContainer
var _tab := "cg"


func _init() -> void:
	super._init()
	panel_title = "鉴赏"
	panel_size = Vector2(1780, 1000)


func build() -> void:
	tabs = UIKit.hbox(10)
	content.add_child(tabs)
	for t in [["chars", "人物图鉴"], ["cg", "CG"], ["story", "剧情回顾"], ["video", "动态 CG"], ["voice", "角色语音"], ["progress", "解锁进度"]]:
		var key: String = t[0]
		var b := UIKit.button(t[1], func(): _show(key), 24, Vector2(170, 52))
		b.toggle_mode = true
		b.set_meta("key", key)
		tabs.add_child(b)
	area = UIKit.vbox(12)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(area)
	_show("cg")


func _show(key: String) -> void:
	_tab = key
	for b in tabs.get_children():
		(b as Button).button_pressed = b.get_meta("key") == key
	UIKit.clear(area)
	match key:
		"chars":
			var cp := CharacterPanel.new()
			cp.gallery_mode = true
			add_child(cp)
			cp.closed.connect(func(): _show("cg"))
		"cg":
			_show_cg()
		"story":
			_show_story()
		"video":
			_show_video()
		"voice":
			_show_voice()
		"progress":
			_show_progress()


func _show_cg() -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	area.add_child(UIKit.scroll(grid))
	for c in DataDB.gallery["cg"]:
		var id := str(c.get("id", ""))
		var unlocked := Gallery.has("cg", id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(390, 260)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true
		grid.add_child(b)
		if unlocked:
			var cv := CGView.new()
			cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cv.offset_left = 6
			cv.offset_top = 6
			cv.offset_right = -6
			cv.offset_bottom = -46
			b.add_child(cv)
			cv.set_cg(id)
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.pressed.connect(func(): _view_cg(id))
		var l := UIKit.label(str(c.get("title", id)) if unlocked else "？？？（未解锁）", 22, UITheme.TEXT if unlocked else UITheme.TEXT_DIM)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -42
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)


func _view_cg(id: String) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var bgc := ColorRect.new()
	bgc.color = Color.BLACK
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bgc)
	var cv := CGView.new()
	cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cv)
	cv.set_cg(id)
	layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	get_tree().root.add_child(layer)
	UIKit.pop_in(layer)


func _show_story() -> void:
	var list := UIKit.vbox(10)
	area.add_child(UIKit.scroll(list))
	var cur_char := "__"
	for ev in Gallery.replayable_events():
		var id := str(ev["id"])
		var ch := str(ev.get("char", ""))
		if ch != cur_char:
			cur_char = ch
			list.add_child(UIKit.title(Characters.display_name(ch) if ch != "" else "日常", 28, Characters.color(ch) if ch != "" else UITheme.TEXT_DIM))
		var seen := Gallery.has("events", id)
		var row := UIKit.hbox(14)
		row.add_child(UIKit.hexpand(UIKit.label(str(ev.get("title", id)) if seen else "？？？", 25, UITheme.TEXT if seen else UITheme.TEXT_DIM)))
		var b := UIKit.button("回放", func(): _replay(id), 22, Vector2(110, 48))
		b.disabled = not seen
		row.add_child(b)
		list.add_child(row)


func _replay(id: String) -> void:
	replay_requested.emit(id)


func _show_video() -> void:
	var list := UIKit.vbox(12)
	area.add_child(UIKit.scroll(list))
	if DataDB.gallery["videos"].is_empty():
		list.add_child(UIKit.label("暂无动态 CG。", 26, UITheme.TEXT_DIM))
	for vdata in DataDB.gallery["videos"]:
		var id := str(vdata.get("id", ""))
		var unlocked := Gallery.has("videos", id)
		var row := UIKit.hbox(14)
		row.add_child(UIKit.hexpand(UIKit.label(str(vdata.get("title", id)) if unlocked else "？？？（未解锁）", 26, UITheme.TEXT if unlocked else UITheme.TEXT_DIM)))
		var b := UIKit.button("播放", func():
			var vo := VideoOverlay.new()
			get_tree().root.add_child(vo)
			vo.play(id), 22, Vector2(110, 48))
		b.disabled = not unlocked
		row.add_child(b)
		list.add_child(row)


func _show_voice() -> void:
	var list := UIKit.vbox(10)
	area.add_child(UIKit.scroll(list))
	for cid in Characters.ids():
		var met := Gallery.has("met", str(cid))
		list.add_child(UIKit.title(Characters.display_name(cid) if met else "？？？", 28, Characters.color(cid)))
		if not met:
			list.add_child(UIKit.label("认识她之后解锁。", 22, UITheme.TEXT_DIM))
			continue
		for vo in Characters.data(cid).get("voices", []):
			var vid := "%s/%s" % [cid, vo.get("id", "")]
			var row := UIKit.hbox(14)
			row.add_child(UIKit.hexpand(UIKit.label("「%s」" % vo.get("text", ""), 24, UITheme.TEXT, true)))
			var has_file := Assets.get_audio("voice", vid) != null
			row.add_child(UIKit.label("" if has_file else "未导入", 20, UITheme.TEXT_DIM))
			var b := UIKit.button("播放", func():
				if not AudioManager.play_voice(vid):
					Bus.notify("语音文件未导入：assets/audio/voice/%s.ogg" % vid, "warn"), 22, Vector2(100, 46))
			row.add_child(b)
			list.add_child(row)


func _show_progress() -> void:
	var p := Gallery.progress()
	var v := UIKit.vbox(22)
	area.add_child(v)
	var rows := [["人物图鉴", "chars"], ["CG", "cg"], ["剧情回顾", "events"], ["动态 CG", "videos"], ["结局", "endings"]]
	var total_a := 0
	var total_b := 0
	for r in rows:
		var pair: Array = p[r[1]]
		total_a += int(pair[0])
		total_b += int(pair[1])
		var row := UIKit.hbox(16)
		var l := UIKit.label(r[0], 28)
		l.custom_minimum_size = Vector2(200, 0)
		row.add_child(l)
		var b := UIKit.bar(int(pair[0]), maxi(1, int(pair[1])), UITheme.ACCENT, 820, 18)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		row.add_child(UIKit.label("%d / %d" % [int(pair[0]), int(pair[1])], 26, UITheme.GOLD))
		v.add_child(row)
	v.add_child(HSeparator.new())
	var pct := 0 if total_b == 0 else int(round(100.0 * total_a / total_b))
	v.add_child(UIKit.title("总解锁进度：%d%%" % pct, 40, UITheme.ACCENT))
	var endings: Dictionary = DataDB.config.get("endings", {})
	for e in endings:
		v.add_child(UIKit.label(("★ " if Gallery.has("endings", str(e)) else "☆ ") + (str(endings[e]) if Gallery.has("endings", str(e)) else "？？？"), 26, UITheme.GOLD if Gallery.has("endings", str(e)) else UITheme.TEXT_DIM))
