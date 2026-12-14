extends Node
## 全局消息总线：UI 与系统之间通过信号解耦通信。

signal toast(text: String, kind: String)
signal hud_refresh


## 显示一条浮动提示。kind: info / gain / hint / phone / warn
func notify(text: String, kind: String = "info") -> void:
	toast.emit(text, kind)
