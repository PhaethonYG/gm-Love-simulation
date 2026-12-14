class_name SettingsPanel
extends BasePanel
## 设置：音量、文字速度、自动播放间隔、全屏、自定义素材目录、返回标题。

signal title_requested


func _init() -> void:
	super._init()
	panel_title = "系统设置"
	panel_size = Vector2(1100, 900)


func build() -> void:
	var v := UIKit.vbox(18)
	content.add_child(UIKit.scroll(v))
	_slider(v, "主音量", "master_volume", 0.0, 1.0, 0.05)
	_slider(v, "背景音乐", "bgm_volume", 0.0, 1.0, 0.05)
	_slider(v, "音效", "sfx_volume", 0.0, 1.0, 0.05)
	_slider(v, "角色语音", "voice_volume", 0.0, 1.0, 0.05)
	_slider(v, "文字速度（字/秒）", "text_speed", 10.0, 120.0, 5.0)
	_slider(v, "自动播放间隔（秒）", "auto_delay", 0.3, 4.0, 0.1)
	var fs := CheckButton.new()
	fs.text = "全屏显示"
	fs.button_pressed = Settings.fullscreen
	fs.focus_mode = Control.FOCUS_NONE
	fs.add_theme_font_size_override("font_size", 26)
	fs.toggled.connect(func(on): Settings.set_value("fullscreen", on))
	v.add_child(fs)
	v.add_child(HSeparator.new())
	v.add_child(UIKit.label("自定义素材：将 AI 生成或自制的背景、立绘、CG、语音、视频按约定命名放入以下目录，重启游戏或点击「重新加载素材」即可替换占位图。", 22, UITheme.TEXT_DIM, true))
	v.add_child(UIKit.label(Assets.custom_dir_global(), 20, UITheme.ACCENT_2, true))
	var h := UIKit.hbox(12)
	h.add_child(UIKit.button("打开素材目录", func(): OS.shell_open(Assets.custom_dir_global()), 24, Vector2(0, 56)))
	h.add_child(UIKit.button("重新加载素材", func():
		Assets.reload()
		Bus.notify("素材已重新加载，切换场景后生效", "info"), 24, Vector2(0, 56)))
	v.add_child(h)
	if GameState.in_game:
		v.add_child(HSeparator.new())
		var ht := UIKit.hbox(12)
		ht.add_child(UIKit.button("返回标题画面", func():
			var c := ConfirmPanel.new().setup("返回标题画面？未保存的进度将会丢失。", "返回标题")
			c.confirmed.connect(func(): title_requested.emit())
			add_child(c), 24, Vector2(0, 56)))
		v.add_child(ht)


func _slider(parent: Control, text: String, key: String, mn: float, mx: float, step: float) -> void:
	var row := UIKit.hbox(16)
	var l := UIKit.label(text, 26)
	l.custom_minimum_size = Vector2(300, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(460, 36)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var val := UIKit.label(_fmt(key, s.value), 24, UITheme.ACCENT)
	row.add_child(val)
	s.value_changed.connect(func(x):
		val.text = _fmt(key, x)
		Settings.set(key, x)
		Settings.apply())
	s.drag_ended.connect(func(_c): Settings.save_settings())
	parent.add_child(row)


func _fmt(key: String, x: float) -> String:
	if key.ends_with("volume"):
		return "%d%%" % int(round(x * 100))
	if key == "text_speed":
		return "%d" % int(x)
	return "%.1f" % x


func close() -> void:
	Settings.save_settings()
	super.close()
