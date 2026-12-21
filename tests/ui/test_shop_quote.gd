extends RefCounted

const Quote := preload("res://core/run/shop_quote.gd")
const Hint := preload("res://ui/widgets/shop_quote_hint.gd")
const Shop := preload("res://tests/ui/test_shop_keys.gd")


static func run_balance(t: TestCase) -> void:
	t.begin("放上桌前预览整单双方的应付额和缺口")
	t.eq(Hint.describe(Quote.preview(15, 4, 3, 5, 99), false), "上桌后整单：你需付 8 金（还差 3 金）", "玩家不足")
	t.eq(Hint.describe(Quote.preview(2, 4, 6, 99, 5), true), "Table after offer: merchant owes 8 gold (short 3 gold)", "商人不足")
	t.eq(Hint.describe(Quote.preview(4, 1, 3, 0, 0), false), "上桌后整单：两清", "抵消")
	t.eq(Hint.describe(Quote.preview(9, 0, 0, 9, 0), true), "Table after offer: you owe 9 gold", "零价且刚够")


static func frame_offer(t: TestCase, root: Window) -> void:
	t.begin("商店放上桌按钮预览随身格和实物抵扣，不改动交易")
	var o := Shop._open(root)
	var screen = o["screen"]
	var s: ShopSession = o["session"]
	var item: ItemInstance = null
	for it in s.home_board.items():
		if s.refuse_reason(it) == "" and not it.def.is_bag:
			item = it
			break
	t.not_null(item, "可卖道具")
	if item != null:
		item.set_locked(true)
		var locked: ItemActions.Action = screen._offer_action(item)
		t.eq(locked.reason, s.refuse_reason(item), "禁售原因优先")
		item.set_locked(false)
		t.eq(s.toggle_belt(0), "", "随身格计入")
		var before := s.wallet.balance
		var a: ItemActions.Action = screen._inv.board_actions(item.uid)[0]
		var b := TipButton.make(a, TipButton.FULL)
		t.eq(a.coin, s.sell_price_of(item.def, item), "单价保留")
		t.check(s.given.is_empty() and s.home_board.has_item(item.uid), "预览不搬运")
		t.check(screen.offer(item.uid), "上桌")
		var net := s.my_coins - s.his_coins
		var expected := Quote.preview(maxi(net, 0), maxi(-net, 0), 0, before, s.purse)
		t.eq(b.tooltip_text, Hint.describe(expected, UiText.lang == "en"), "与实际补差一致")
		t.eq(s.wallet.balance, before, "未成交不扣款")
		b.free()
	screen.queue_free()
	Shop.Support.cleanup(Shop.PREFIX)
