class_name ConfirmPanel
extends BasePanel
## 通用确认对话框

signal confirmed

var message := ""
var ok_text := "确定"


func _init() -> void:
	super._init()
	panel_title = "确认"
	panel_size = Vector2(760, 380)


func setup(msg: String, ok: String = "确定") -> ConfirmPanel:
	message = msg
	ok_text = ok
	return self


func build() -> void:
	var l := UIKit.label(message, 28, UITheme.TEXT, true)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(l)
	var h := UIKit.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(UIKit.button("取消", close, 26, Vector2(160, 60)))
	h.add_child(UIKit.accent_button(ok_text, func():
		confirmed.emit()
		close(), 26, Vector2(160, 60)))
	content.add_child(h)
