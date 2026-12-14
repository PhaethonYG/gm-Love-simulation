class_name SettingsPanel
extends BasePanel
## 系统设置：居中弹窗，左侧分类导航 + 右侧内容区，底部固定「恢复默认设置」「返回游戏」。
## 只负责界面；数值读写沿用 Settings（user://settings.cfg），素材操作沿用 Assets，不涉及游戏存档。

signal title_requested

const NAV := [
	{"key": "sound", "icon": "sound", "text": "声音设置"},
	{"key": "story", "icon": "story", "text": "剧情设置"},
	{"key": "display", "icon": "display", "text": "画面设置"},
	{"key": "assets", "icon": "folder", "text": "自定义素材"},
	{"key": "about", "icon": "info", "text": "关于游戏"},
]

var _current := "sound"
var _nav_buttons := {}      ## key -> Button
var _pages := {}            ## key -> Control
var _page_host: PanelContainer


func _init() -> void:
	super._init()
	panel_title = "系统设置"
	panel_en = "SETTINGS"
	title_icon = "dock_system"
	styled = true
	panel_size = DOCK_SIZE


func build() -> void:
	content.add_theme_constant_override("separation", 22)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	body.add_child(_build_nav())
	# 内容区：固定占满剩余空间，切换分类时尺寸不变
	_page_host = card_panel(0)
	_page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_page_host)
	_build_pages()
	content.add_child(_build_footer())
	_show(_current)


# ---------------------------------------------------------------- 结构

func _build_nav() -> Control:
	var nav := card_panel(8)
	nav.custom_minimum_size = Vector2(320, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	nav.add_child(v)
	var group := ButtonGroup.new()
	for item in NAV:
		var key := str(item["key"])
		var b := SettingsKit.nav_item(str(item["icon"]), str(item["text"]), group, _show.bind(key))
		v.add_child(b)
		_nav_buttons[key] = b
	return nav


func _build_pages() -> void:
	for c in _page_host.get_children():
		_page_host.remove_child(c)
		c.queue_free()
	_pages = {
		"sound": _page_sound(),
		"story": _page_story(),
		"display": _page_display(),
		"assets": _page_assets(),
		"about": _page_about(),
	}
	for key in _pages:
		var m := UIKit.margin(_pages[key], 44, 36, 44, 32)
		m.visible = false
		_page_host.add_child(m)
		_pages[key] = m


func _build_footer() -> Control:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 16)
	if GameState.in_game:
		f.add_child(UIKit.button("返回标题画面", _ask_title, 24, Vector2(200, 60)))
	f.add_child(UIKit.spacer(0, 0, true))
	f.add_child(UIKit.button("恢复默认设置", _ask_reset, 24, Vector2(220, 60)))
	f.add_child(primary_button("返回游戏" if GameState.in_game else "返回", close, 24, Vector2(220, 60)))
	return f


func _show(key: String) -> void:
	_current = key
	for k in _pages:
		(_pages[k] as Control).visible = k == key
	var b: Button = _nav_buttons.get(key)
	if b != null and not b.button_pressed:
		b.button_pressed = true


# ---------------------------------------------------------------- 各分类页

func _page_sound() -> Control:
	var v := SettingsKit.page("声音设置", "拖动滑块即时生效，关闭设置时自动保存。")
	_volume(v, "主音量", "master_volume")
	_volume(v, "背景音乐", "bgm_volume")
	_volume(v, "游戏音效", "sfx_volume")
	_volume(v, "角色语音", "voice_volume")
	return v


func _page_story() -> Control:
	var v := SettingsKit.page("剧情设置", "调整对话文字的显示节奏。")
	_slider(v, "文字显示速度", "text_speed", 10.0, 120.0, 5.0, func(x): return "%d 字/秒" % int(x))
	_slider(v, "自动播放间隔", "auto_delay", 0.3, 4.0, 0.1, func(x): return "%.1f 秒" % x)
	SettingsKit.segmented(v, "人物登场演出", ["开启", "关闭"], 0 if Settings.char_intro else 1,
		func(i: int): Settings.set_value("char_intro", i == 0))
	return v


func _page_display() -> Control:
	var v := SettingsKit.page("画面设置")
	SettingsKit.segmented(v, "显示模式", ["窗口模式", "全屏模式"], 1 if Settings.fullscreen else 0,
		func(i: int): Settings.set_value("fullscreen", i == 1))
	SettingsKit.segmented(v, "减少闪光", ["关闭", "开启"], 1 if Settings.reduce_flash else 0,
		func(i: int): Settings.set_value("reduce_flash", i == 1))
	return v


func _page_assets() -> Control:
	var v := SettingsKit.page("自定义素材", "把 AI 生成或自制的背景、立绘、CG、语音、视频按约定命名放进素材目录，即可替换游戏中的占位图。")
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 16)
	btns.add_child(UIKit.button("打开素材目录", func(): OS.shell_open(Assets.custom_dir_global()), 24, Vector2(220, 58)))
	btns.add_child(UIKit.button("重新加载素材", func():
		Assets.reload()
		Bus.notify("素材已重新加载，切换场景后生效", "info"), 24, Vector2(220, 58)))
	v.add_child(btns)
	# 完整路径只占一行小字，过长时省略，悬停可看完整路径，可一键复制
	var path_row := HBoxContainer.new()
	path_row.add_theme_constant_override("separation", 12)
	path_row.add_child(UIKit.label("目录位置", SettingsKit.FONT_HINT, SettingsKit.C_MUTED))
	var p := UIKit.label(Assets.custom_dir_global(), SettingsKit.FONT_HINT, SettingsKit.C_MUTED)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.clip_text = true
	p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.tooltip_text = Assets.custom_dir_global()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	path_row.add_child(p)
	path_row.add_child(UIKit.button("复制路径", func():
		DisplayServer.clipboard_set(Assets.custom_dir_global())
		Bus.notify("已复制素材目录路径", "info"), 20, Vector2(0, 44)))
	v.add_child(path_row)
	var notes := VBoxContainer.new()
	notes.add_theme_constant_override("separation", 10)
	notes.add_child(SettingsKit.subheading("使用说明"))
	for line in [
		"背景：backgrounds/<地点id>.png，1920×1080",
		"立绘：characters/<角色id>/<服装>/<表情>.png，透明背景；最少只需 characters/<角色id>/normal.png",
		"CG：cg/<CG id>.png；物品：items/<物品id>.png（256×256）",
		"音频：audio/bgm、audio/sfx、audio/voice/<角色id>/ 下放 .ogg；视频：videos/<视频id>.ogv",
		"放好后点击「重新加载素材」，或重启游戏。详细命名规则见游戏目录 docs/AI素材导入.md",
	]:
		notes.add_child(SettingsKit.hint("· " + line, SettingsKit.FONT_HINT, SettingsKit.C_DIM))
	v.add_child(notes)
	return v


func _page_about() -> Control:
	var v := SettingsKit.page("关于游戏")
	v.add_theme_constant_override("separation", 22)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	SettingsKit.info_row(info, "游戏名称", str(ProjectSettings.get_setting("application/config/name", "")))
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	SettingsKit.info_row(info, "游戏版本", ("v" + ver) if ver != "" else "—")
	var staff: Array = DataDB.config.get("about", {}).get("staff", [])
	var staff_text := PackedStringArray()
	for s in staff:
		if s is Dictionary:
			staff_text.append("%s：%s" % [s.get("role", ""), s.get("name", "")])
	SettingsKit.info_row(info, "制作人员", "\n".join(staff_text) if staff_text.size() > 0 else "—")
	v.add_child(info)
	v.add_child(HSeparator.new())
	v.add_child(SettingsKit.subheading("素材来源与授权"))
	# 长篇授权说明在独立滚动区内滚动，其余内容固定
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	for l in _credit_lines():
		lines.add_child(SettingsKit.hint(str(l), 19, SettingsKit.C_DIM))
	var sc := UIKit.scroll(lines)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	return v


## 素材授权与署名（音乐、音效来自 data/assets/audio_manifest.json；字体为 SIL OFL）
func _credit_lines() -> Array:
	var seen := {}
	var lines: Array = []
	for key in Assets.audio_manifest:
		var e: Dictionary = Assets.audio_manifest[key]
		var a := str(e.get("attribution", ""))
		if a == "" or seen.has(a):
			continue
		seen[a] = true
		lines.append(("音乐：" if str(e.get("kind", "")) == "bgm" else "音效：") + a)
	lines.sort()
	lines.append("界面音效（点击、提示、好感度等）与脚步声：本项目原创")
	lines.append("字体：Noto Serif SC、DM Mono（SIL Open Font License 1.1）")
	lines.append("完整清单与授权链接见游戏目录中的 CREDITS.md。")
	return lines


# ---------------------------------------------------------------- 控件 → Settings

func _volume(parent: Control, text: String, key: String) -> void:
	_slider(parent, text, key, 0.0, 1.0, 0.05, func(x): return "%d%%" % int(round(x * 100)))


func _slider(parent: Control, text: String, key: String, mn: float, mx: float, step: float, fmt: Callable) -> void:
	var s := SettingsKit.slider_row(parent, text, float(Settings.get(key)), mn, mx, step, fmt)
	s.value_changed.connect(func(x):
		Settings.set(key, x)
		Settings.apply())
	s.drag_ended.connect(func(_c): Settings.save_settings())


# ---------------------------------------------------------------- 操作

func _ask_reset() -> void:
	var c := ConfirmPanel.new().setup("将所有设置恢复为默认值？\n（只影响音量、文字速度、显示模式等设置，不会影响游戏存档。）", "恢复默认")
	c.confirmed.connect(_reset_defaults)
	add_child(c)


func _reset_defaults() -> void:
	# 默认值直接取自 Settings 脚本的初始值，避免在界面里重复维护
	var d: Node = (Settings.get_script() as GDScript).new()
	for key in ["master_volume", "bgm_volume", "sfx_volume", "voice_volume", "text_speed", "auto_delay", "fullscreen"]:
		Settings.set(key, d.get(key))
	d.free()
	Settings.save_settings()
	Settings.apply()
	_build_pages()
	_show(_current)
	Bus.notify("已恢复默认设置", "info")


func _ask_title() -> void:
	var c := ConfirmPanel.new().setup("返回标题画面？未保存的进度将会丢失。", "返回标题")
	c.confirmed.connect(func(): title_requested.emit())
	add_child(c)


func close() -> void:
	Settings.save_settings()
	super.close()
