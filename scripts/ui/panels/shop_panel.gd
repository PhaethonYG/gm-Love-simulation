class_name ShopPanel
extends BasePanel
## 商店：购买物品（商品由 items.json 中的 shops 字段决定）。

var shop_id := ""
var money_label: Label
var list: VBoxContainer


func _init() -> void:
	super._init()
	panel_size = Vector2(1300, 880)


func setup(id: String) -> ShopPanel:
	shop_id = id
	panel_title = str(DataDB.config.get("shops", {}).get(id, "商店"))
	return self


func _build_header_extra(h: HBoxContainer) -> void:
	money_label = UIKit.title(UIKit.fmt_money(GameState.money), 32, UITheme.GOLD)
	h.add_child(money_label)


func build() -> void:
	list = UIKit.vbox(12)
	content.add_child(UIKit.scroll(list))
	_refresh()


func _refresh() -> void:
	money_label.text = UIKit.fmt_money(GameState.money)
	UIKit.clear(list)
	for id in DataDB.items:
		var it: Dictionary = DataDB.items[id]
		if not it.get("shops", []).has(shop_id):
			continue
		var card := UIKit.card(14)
		var row := UIKit.hbox(18)
		card.add_child(row)
		row.add_child(InventoryPanel.ItemCard.icon(str(id), 72))
		var v := UIKit.vbox(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.title(str(it.get("name", id)), 28))
		v.add_child(UIKit.label(str(it.get("desc", "")), 22, UITheme.TEXT_DIM, true))
		row.add_child(v)
		var own := GameState.item_count(str(id))
		if own > 0:
			row.add_child(UIKit.label("已有 %d" % own, 22, UITheme.TEXT_DIM))
		var price := int(it.get("price", 0))
		row.add_child(UIKit.label(UIKit.fmt_money(price), 28, UITheme.GOLD))
		var item_id := str(id)
		var b := UIKit.accent_button("购买", func(): _buy(item_id), 24, Vector2(120, 56))
		b.disabled = GameState.money < price
		row.add_child(b)
		list.add_child(card)


func _buy(id: String) -> void:
	var price := int(DataDB.items[id].get("price", 0))
	if GameState.money < price:
		Bus.notify("金钱不足", "warn")
		return
	GameState.change_money(-price)
	GameState.add_item(id, 1)
	AudioManager.play_sfx("buy")
	Bus.notify("购买了「%s」" % DataDB.item_name(id), "gain")
	_refresh()
