extends CanvasLayer
## 场景切换与全屏淡入淡出（Autoload: Router）。同时负责应用全局 UI 主题。

const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const GAME := "res://scenes/world/game.tscn"

var fade: ColorRect
var caption: Label
var busy := false


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.02, 0.05, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	caption = UIKit.title("", 54)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.modulate.a = 0.0
	add_child(caption)
	get_tree().root.theme = UITheme.build_theme()
	# 全局回退字体：不在根窗口主题链下的控件（弹窗、测试场景等）也使用中文字体
	ThemeDB.fallback_font = UITheme.font()
	ThemeDB.fallback_font_size = UITheme.SIZE_BODY
	var dt := ThemeDB.get_default_theme()
	if dt:
		dt.default_font = UITheme.font()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_min_size(Vector2i(960, 540))


func goto(path: String) -> void:
	if busy:
		return
	busy = true
	await fade_out(0.35)
	DialogueManager.abort()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(0.45)
	busy = false


func goto_main_menu() -> void:
	GameState.in_game = false
	goto(MAIN_MENU)


func goto_game() -> void:
	goto(GAME)


func fade_out(dur := 0.3) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, dur)
	await tw.finished


func fade_in(dur := 0.3) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, dur)
	await tw.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_caption(text: String, hold := 1.0) -> void:
	caption.text = text
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.35)
	tw.tween_interval(hold)
	tw.tween_property(caption, "modulate:a", 0.0, 0.35)
	await tw.finished
