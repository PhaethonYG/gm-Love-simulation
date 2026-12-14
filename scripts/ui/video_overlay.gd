class_name VideoOverlay
extends Control
## 动态 CG 播放层：播放 .ogv（Theora）视频；资源缺失时显示占位说明。点击或播放结束后关闭。

signal finished

var player: VideoStreamPlayer
var placeholder: Label
var _done := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	player = VideoStreamPlayer.new()
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.expand = true
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.finished.connect(close)
	add_child(player)
	placeholder = UIKit.label("", 30, UITheme.TEXT_DIM)
	placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(placeholder)
	var hint := UIKit.label("点击任意处关闭", 22, Color(1, 1, 1, 0.4))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = Vector2(-240, -60)
	add_child(hint)


func play(id: String) -> void:
	var info := DataDB.video_info(id)
	var stream := Assets.get_video(id)
	if stream != null:
		placeholder.visible = false
		player.stream = stream
		player.play()
	else:
		placeholder.visible = true
		placeholder.text = "动态 CG「%s」\n\n视频资源尚未导入\n放入 assets/videos/%s.ogv 后即可播放" % [info.get("title", id), id]


func close() -> void:
	if _done:
		return
	_done = true
	player.stop()
	finished.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()
