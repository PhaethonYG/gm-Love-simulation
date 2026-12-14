class_name InteractPanel
extends BasePanel
## 与角色互动：聊天（选择话题）、送礼、约会邀请。

signal talk_requested(char_id: String, topic: String)
signal gift_requested(char_id: String, item_id: String)
signal invite_requested(char_id: String)

var char_id := ""
var body: VBoxContainer


func _init() -> void:
	super._init()
	styled = true
	title_icon = "dock_chars"
	panel_size = Vector2(1180, 780)


func setup(id: String) -> InteractPanel:
	char_id = id
	panel_title = Characters.display_name(id)
	panel_en = str(Characters.data(id).get("name_en", "")).to_upper() if Characters.is_met(id) else ""
	return self


func build() -> void:
	var h := UIKit.hbox(28)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(h)
	# 与人物面板一致：左侧半身立绘撑满高度、底部渐隐
	h.add_child(big_portrait(char_id, "smile" if int(Characters.state(char_id).get("mood", 50)) >= 60 else "normal", 450))
	var right := UIKit.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	var d := Characters.data(char_id)
	var st := Characters.state(char_id)
	right.add_child(UIKit.label("%d 岁 · %s" % [int(d.get("age", 0)), d.get("job", "")], 24, UITheme.TEXT_DIM, true))
	var chips := UIKit.hbox(10)
	chips.add_child(UIKit.chip(DataDB.stage_name(Characters.stage_of(char_id)), Characters.color(char_id)))
	chips.add_child(UIKit.chip("心情：" + Characters.mood_label(char_id), UITheme.ACCENT_2))
	right.add_child(chips)
	right.add_child(UIKit.label("「%s」" % Characters.activity_of(char_id), 24, UITheme.TEXT_DIM))
	for key in ["affection", "trust", "intimacy"]:
		var row := UIKit.hbox(12)
		row.add_child(UIKit.label(Fx.REL_NAMES[key], 22, UITheme.TEXT_DIM))
		var col: Color = {"affection": UITheme.ACCENT, "trust": UITheme.ACCENT_2, "intimacy": UITheme.GOLD}[key]
		var b := UIKit.bar(int(st[key]), 100, col, 200, 14)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		row.add_child(UIKit.label("%d / %d" % [int(st[key]), Characters.cap(char_id, key)], 22, UITheme.TEXT))
		right.add_child(row)
	right.add_child(HSeparator.new())
	body = UIKit.vbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(body)
	_show_main()


func _show_main() -> void:
	UIKit.clear(body)
	var reason := Characters.can_talk(char_id)
	var b1 := UIKit.button("聊天（20 分钟）", _show_topics, 28, Vector2(0, 66))
	if reason != "":
		b1.disabled = true
		b1.tooltip_text = reason
	body.add_child(b1)
	var b2 := UIKit.button("送礼物", _show_gifts, 28, Vector2(0, 66))
	if bool(Characters.state(char_id).get("gift_today", false)):
		b2.disabled = true
		b2.tooltip_text = "今天已经送过礼物了"
	body.add_child(b2)
	if bool(Characters.state(char_id).get("contact", false)):
		body.add_child(UIKit.button("约会邀请（手机）", func():
			invite_requested.emit(char_id)
			close(), 28, Vector2(0, 66)))
	if reason != "":
		body.add_child(UIKit.label(reason, 22, UITheme.TEXT_DIM, true))
	body.add_child(UIKit.spacer(0, 0, true))
	# 与上方选项同高，灰色以区分「离开」
	body.add_child(muted_button(UIKit.button("告别", close, 28, Vector2(0, 66))))


func _show_topics() -> void:
	UIKit.clear(body)
	body.add_child(UIKit.label("想聊些什么？", 26, UITheme.TEXT_DIM))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	# 话题放在独立滚动区：话题多时也不撑高弹窗
	body.add_child(UIKit.scroll(grid))
	var known: Array = Characters.state(char_id).get("known_topics", [])
	var today: Array = Characters.state(char_id).get("topics_today", [])
	var topics: Dictionary = DataDB.config.get("topics", {})
	for t in topics:
		var label := str(topics[t])
		if known.has(t):
			label += " ♥"
		var b := UIKit.button(label, func():
			talk_requested.emit(char_id, t)
			close(), 23, Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if today.has(t):
			b.modulate = Color(1, 1, 1, 0.55)
		grid.add_child(b)
	body.add_child(UIKit.button("返回", _show_main, 24, Vector2(0, 52)))


func _show_gifts() -> void:
	UIKit.clear(body)
	var list := UIKit.vbox(10)
	var any := false
	for id in GameState.inventory:
		var it: Dictionary = DataDB.items.get(id, {})
		if not it.get("giftable", str(it.get("type", "")) == "gift"):
			continue
		any = true
		var row := UIKit.hbox(12)
		row.add_child(UIKit.hexpand(UIKit.label("%s ×%d" % [it.get("name", id), GameState.item_count(id)], 26)))
		var known: Array = Characters.state(char_id).get("known_gifts", [])
		if known.has(id):
			var sc := Characters.gift_score(char_id, id)
			row.add_child(UIKit.label(["讨厌", "不喜欢", "一般", "喜欢", "很喜欢", "最爱"][clampi(sc + 2, 0, 5)], 22, UITheme.TEXT_DIM))
		var item_id := str(id)
		row.add_child(UIKit.button("送出", func():
			gift_requested.emit(char_id, item_id)
			close(), 24, Vector2(110, 50)))
		list.add_child(row)
	if not any:
		list.add_child(UIKit.label("背包里没有可以送人的礼物。\n可以去商业街的礼品店看看。", 24, UITheme.TEXT_DIM, true))
	body.add_child(UIKit.scroll(list))
	body.add_child(UIKit.button("返回", _show_main, 24, Vector2(0, 52)))
