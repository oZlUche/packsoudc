extends RefCounted

const Rates := preload("res://core/inventory/sale_rates.gd")
const Hint := preload("res://ui/widgets/sale_hint.gd")


static func run_quotes(t: TestCase) -> void:
	t.begin("单件报价按占格和基础重量分别展示，零重不除，缺价不展示")
	var both := Rates.calculate(5, 2, 4)
	t.eq(Hint.describe(both, false), "每格 2.50 金 · 每基础重量 1.25 金", "中文")
	t.eq(Hint.describe(both, true), "2.50 gold/cell · 1.25 gold/base weight", "英文")
	t.eq(Hint.describe(Rates.calculate(0, 3, 0), false), "每格 0.00 金", "零价与零重")
	t.eq(Hint.describe(Rates.calculate(1, 0, 3), true), "0.33 gold/base weight", "无占格")
	t.eq(Hint.describe(Rates.calculate(-1, 1, 1), false), "", "无报价")


static func run_button(t: TestCase) -> void:
	t.begin("单卖使用实际报价，禁售保留原因，其他操作无提示")
	var db := ItemDatabase.new()
	db.load_dir()
	var inst := ItemInstance.create(db.get_def(&"longsword"))
	var price := MetaState.sell_price_of(inst, 0.3)
	var sell := ItemActions.sell(inst, price, Callable())
	var button := TipButton.make(sell, TipButton.HALF)
	t.eq(sell.coin, price, "价格不变")
	t.check(sell.danger, "仍需二次确认")
	t.eq(button.tooltip_text, Hint.describe(Rates.calculate(price, inst.def.cell_count(), ItemWeight.of(inst.def)), UiText.lang == "en"), "报价传到按钮")
	button.free()
	inst.set_locked(true)
	var locked := TipButton.make(ItemActions.sell(inst, price, Callable()), TipButton.HALF)
	t.eq(locked.tooltip_text, UiText.t("act.locked"), "锁定优先")
	locked.free()
	var buy := TipButton.make(ItemActions.make(&"buy", "买", Callable()), TipButton.FULL)
	t.eq(buy.tooltip_text, "", "不影响购买")
	buy.free()


static func frame_rack(t: TestCase, root: Window) -> void:
	t.begin("基地仓库包架的单卖按钮只显示每格收益，成交与报价一致")
	const Base := preload("res://tests/ui/test_base_warehouse_178.gd")
	var f := Base._flow()
	f.meta.grant_bags([f.items.get_def(&"sack")])
	var screen = Base._screen(f, root)
	screen.show_tab("warehouse")
	var rack: BagRackView = screen._wh.rack_view()
	var uid := rack.uid_at_local(rack.slot_rect(0).get_center())
	var action: ItemActions.Action = rack.actions_for.call(uid)[0]
	var button := TipButton.make(action, TipButton.FULL)
	t.check(button.tooltip_text.contains("每格") or button.tooltip_text.contains("/cell"), "有每格收益")
	t.check(not button.tooltip_text.contains("重量") and not button.tooltip_text.contains("weight"), "包不计重")
	var before := f.meta.funds
	action.run.call()
	t.eq(f.meta.funds - before, action.coin, "实际入账")
	button.free()
	screen.queue_free()
	Base._cleanup()
