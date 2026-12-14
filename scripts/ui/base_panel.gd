class_name BasePanel
extends Control
## 所有弹出面板的基类：半透明遮罩 + 居中面板 + 标题栏 + 关闭按钮 + 开关动画。
## 子类重写 build()，向 content 中添加内容。

signal closed

var panel_title := ""
var panel_size := Vector2(1200, 800)
var close_on_dim := true
var frame: PanelContainer
var header: HBoxContainer
var content: VBoxContainer
var _closing := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, 26, UITheme.BORDER, 1, 24, 0))
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -panel_size.x / 2.0
	frame.offset_right = panel_size.x / 2.0
	frame.offset_top = -panel_size.y / 2.0
	frame.offset_bottom = panel_size.y / 2.0
	frame.pivot_offset = panel_size / 2.0
	add_child(frame)
	var root := UIKit.vbox(14)
	frame.add_child(UIKit.margin(root, 34, 26, 34, 30))
	header = UIKit.hbox(16)
	root.add_child(header)
	header.add_child(UIKit.title(panel_title, UITheme.SIZE_H1))
	header.add_child(UIKit.spacer(0, 0, true))
	_build_header_extra(header)
	header.add_child(UIKit.button("×", close, 34, Vector2(56, 52)))
	root.add_child(HSeparator.new())
	content = UIKit.vbox(14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	build()
	_animate_in()


## 子类在此构建内容
func build() -> void:
	pass


func _build_header_extra(_h: HBoxContainer) -> void:
	pass


func _animate_in() -> void:
	modulate.a = 0.0
	frame.scale = Vector2(0.95, 0.95)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	tw.tween_property(frame, "scale", Vector2.ONE, 0.26)


func close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_property(frame, "scale", Vector2(0.97, 0.97), 0.16)
	await tw.finished
	closed.emit()
	queue_free()


func _on_dim_input(event: InputEvent) -> void:
	if close_on_dim and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
