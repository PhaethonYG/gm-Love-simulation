extends Node
## 玩家设置（音量、文字速度、全屏等），保存在 user://settings.cfg

signal changed

const PATH := "user://settings.cfg"

var master_volume := 0.8
var bgm_volume := 0.6
var sfx_volume := 0.8
var voice_volume := 1.0
var text_speed := 45.0   ## 每秒显示字数
var auto_delay := 1.2    ## 自动播放时每句额外停顿（秒）
var fullscreen := false
var char_intro := true   ## 人物首次登场演出
var reduce_flash := false   ## 减少闪光（登场演出等处的闪白改为柔和暗转）


func _ready() -> void:
	load_settings()
	apply.call_deferred()


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	master_volume = float(cf.get_value("audio", "master", master_volume))
	bgm_volume = float(cf.get_value("audio", "bgm", bgm_volume))
	sfx_volume = float(cf.get_value("audio", "sfx", sfx_volume))
	voice_volume = float(cf.get_value("audio", "voice", voice_volume))
	text_speed = float(cf.get_value("text", "speed", text_speed))
	auto_delay = float(cf.get_value("text", "auto_delay", auto_delay))
	fullscreen = bool(cf.get_value("display", "fullscreen", fullscreen))
	char_intro = bool(cf.get_value("text", "char_intro", char_intro))
	reduce_flash = bool(cf.get_value("display", "reduce_flash", reduce_flash))


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "master", master_volume)
	cf.set_value("audio", "bgm", bgm_volume)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.set_value("audio", "voice", voice_volume)
	cf.set_value("text", "speed", text_speed)
	cf.set_value("text", "auto_delay", auto_delay)
	cf.set_value("display", "fullscreen", fullscreen)
	cf.set_value("text", "char_intro", char_intro)
	cf.set_value("display", "reduce_flash", reduce_flash)
	cf.save(PATH)


func apply() -> void:
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		if fullscreen and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not fullscreen and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	save_settings()
	apply()
