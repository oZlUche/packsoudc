extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const G := preload("res://tests/meta/test_growers_342b3.gd")
const ROPE := &"rope_coil"
const SHIELD := &"steel_round_shield"


static func _setup() -> GameFlow:
	var f: GameFlow = W._flow()
	Q._open(f)
	return f


static func _give(m: MetaState, def: ItemDef) -> ItemInstance:
	var inst: ItemInstance = ItemInstance.create(def)
	inst.uid = m.allocate_uid()
	if not m.warehouse.try_add(inst, true):
		push_error("carry supply test failed to place %s" % def.id)
	return inst


static func _row(plan: Dictionary, id: StringName) -> Dictionary:
	var rows: Array = plan.get("rows", []) as Array
	for raw: Variant in rows:
		var row: Dictionary = raw as Dictionary
		if StringName(String(row.get("id", ""))) == id:
			return row
	return {}


static func run_supply_plan(t: TestCase) -> void:
	t.begin("Q119 本次补给 · 合并同款、净缺口、共享余额且不改长期心愿")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	_give(m, f.items.get_def(ROPE))
	m.last_carry = [
		{"id": String(ROPE), "origin": [0, 0], "rot": 0},
		{"id": String(ROPE), "origin": [1, 0], "rot": 0},
		{"id": String(SHIELD), "origin": [2, 0], "rot": 0}
	]
	m.market_wishes = {String(ROPE): 5}
	m.funds = 100000
	var wish_before: Dictionary = m.market_wishes.duplicate(true)
	var before: Dictionary = m.to_dict().duplicate(true)
	var uid_before: int = ItemInstance._next_uid
	var plan: Dictionary = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(bool(plan.get("available", false)) and bool(plan.get("show_entry", false)), "有效清单可提供入口")
	var rows: Array = plan.get("rows", []) as Array
	t.eq(rows.size(), 2, "同款合并后只列两类")
	var rope: Dictionary = _row(plan, ROPE)
	var shield: Dictionary = _row(plan, SHIELD)
	t.eq(int(rope.get("target", -1)), 2, "上回同款合计两件")
	t.eq(int((rope.get("held", {}) as Dictionary).get("stored", -1)), 1, "现有同款一件")
	t.eq(int(rope.get("need", -1)), 1, "本次只补净缺口一件")
	t.eq(int(shield.get("target", -1)), 1, "盾牌上回一件")
	t.eq(int(shield.get("need", -1)), 1, "盾牌缺口一件")
	t.eq(int(rope.get("long_term", -1)), 5, "长期目标独立另列")
	var batch: Dictionary = rope.get("batch", {}) as Dictionary
	var locations: Array = batch.get("locations", []) as Array
	t.check(int(batch.get("buyable", 0)) >= 1 and not locations.is_empty(), "本次非空需求进入批量只读试算")
	t.eq(m.market_wishes, wish_before, "补给不改写长期心愿")
	t.eq(m.to_dict(), before, "只读预览不改存档状态")
	t.eq(ItemInstance._next_uid, uid_before, "只读预览不分配编号")
	var rope_price: int = Market.price_of(f.market(), f.items.get_def(ROPE))
	m.funds = rope_price
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	rope = _row(plan, ROPE)
	shield = _row(plan, SHIELD)
	t.check(int((rope.get("batch", {}) as Dictionary).get("buyable", -1)) == 1, "共享余额先试算愿序前项")
	t.eq(String((shield.get("batch", {}) as Dictionary).get("stop_reason", "")), "funds", "后项因共享余额停下")
	m.funds = 100000
	var bought: ItemInstance = Market.buy_listed(m, f.market(), f.items, Market.stall(&"goods"), ROPE)
	t.check(bought != null and m.warehouse.has_item(bought.uid), "原入口手买后实物入仓")
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	rope = _row(plan, ROPE)
	t.check(int(rope.get("need", -1)) == 0, "买后本次同款缺口消失")
	t.eq(m.market_wishes, wish_before, "买后长期心愿仍保持原目标")
	t.eq(MarketWishes.plan(m, f.market(), f.items)[0].need, 3, "长期仍缺三卷")
	m.last_carry.pop_back()
	t.check(CarrySupplyPlan.build(m, f.market(), f.items).batch.is_empty(), "补齐后不转长期心愿")
	m.board = GridInventory.new(Vector2i(8, 8), MetaState.BOARD_ID, false)
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	var returned := ItemInstance.create(f.items.get_def(ROPE))
	returned.uid = m.allocate_uid()
	t.check(m.board.try_add(returned, true), "地上一卷待收好")
	rope = _row(CarrySupplyPlan.build(m, f.market(), f.items), ROPE)
	t.check(rope.held.returning == 1 and rope.need == 1 and rope.batch.is_empty(), "待整理项不先占预算")
	W._cleanup()


static func run_manual_pending_and_uncertain(t: TestCase) -> void:
	t.begin("Q119 本次补给 · 锁定收藏状态、待领与重复编号")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	var rope_def: ItemDef = f.items.get_def(ROPE)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	var held_rope: ItemInstance = _give(m, rope_def)
	held_rope.set_locked(true)
	m.toggle_favorite(ROPE)
	held_rope.state["affixes"] = ["different"]
	m.last_carry = [
		{"id": String(ROPE), "origin": [0, 0], "rot": 0},
		{"id": String(ROPE), "origin": [1, 0], "rot": 0}
	]
	var plan: Dictionary = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	var rope: Dictionary = _row(plan, ROPE)
	var manual: Dictionary = rope.get("manual", {}) as Dictionary
	t.check(int(rope.get("need", -1)) == 1, "特殊同款仍计入持有")
	t.check(int(manual.get("count", 0)) >= 1 and int(manual.get("locked", 0)) >= 1 and int(manual.get("favorite", 0)) >= 1 and int(manual.get("state", 0)) >= 1, "锁定收藏状态逐项提示手动核对")
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.reward_pending.clear()
	m.last_carry = [{"id": String(SHIELD), "origin": [0, 0], "rot": 0}]
	var pending: ItemInstance = ItemInstance.create(shield_def)
	pending.uid = m.allocate_uid()
	m.reward_pending.append(pending)
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	var shield: Dictionary = _row(plan, SHIELD)
	var pending_entry: Dictionary = shield.get("batch", {}) as Dictionary
	t.eq(int((shield.get("held", {}) as Dictionary).get("pending", -1)), 1, "待领单列")
	t.eq(String(pending_entry.get("state", "")), "pending", "待领项不直接报价")
	t.check((pending_entry.get("locations", []) as Array).is_empty(), "待领项无购买定位")
	m.reward_pending.clear()
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	var stored: ItemInstance = _give(m, rope_def)
	var duplicate: ItemInstance = ItemInstance.create(rope_def)
	duplicate.uid = stored.uid
	m.reward_pending.append(duplicate)
	m.last_carry = [
		{"id": String(ROPE), "origin": [0, 0], "rot": 0},
		{"id": String(ROPE), "origin": [1, 0], "rot": 0}
	]
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	rope = _row(plan, ROPE)
	var uncertain_entry: Dictionary = rope.get("batch", {}) as Dictionary
	t.check(bool((rope.get("held", {}) as Dictionary).get("uncertain", false)), "重复编号标为归属不明")
	t.eq(String(uncertain_entry.get("state", "")), "uncertain", "归属不明先整理再报价")
	t.check((uncertain_entry.get("locations", []) as Array).is_empty(), "不生成购买定位")
	W._cleanup()


static func run_harvest_and_empty_fallback(t: TestCase) -> void:
	t.begin("Q119 本次补给 · 成熟先收，空清单不串长期心愿")
	var f: GameFlow = W._flow()
	S.pass_tutorials(f)
	G._open(f)
	Q._open(f)
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.last_carry = [
		{"id": String(ROPE), "origin": [0, 0], "rot": 0},
		{"id": String(ROPE), "origin": [1, 0], "rot": 0}
	]
	m.market_wishes = {String(SHIELD): 2}
	m.funds = 100000
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播种相关成熟作物")
	for k: int in 3:
		Nursery.advance(m, "q119carry%d" % k)
	var plan: Dictionary = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	var rope: Dictionary = _row(plan, ROPE)
	var entry: Dictionary = rope.get("batch", {}) as Dictionary
	t.check(not (rope.get("plots", []) as Array).is_empty(), "成熟相关项列出地块")
	t.eq(String(entry.get("state", "")), "harvest", "成熟项先收获后重算")
	t.check((entry.get("locations", []) as Array).is_empty(), "成熟项不冒充现价定位")
	t.eq(f.harvest_crop(0).get("why", ""), "", "实际收获")
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	rope = _row(plan, ROPE)
	t.eq(int(rope.get("need", -1)), 1, "收获入仓后按实际重算")
	t.eq(String((rope.get("batch", {}) as Dictionary).get("state", "")), "direct", "重算后转直接报价")
	m.last_carry = []
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(not bool(plan.get("available", true)), "空历史不提供补给")
	var empty_plan: Dictionary = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(not bool(empty_plan.get("available", true)) and (empty_plan.get("rows", []) as Array).is_empty(), "空清单不调用长期心愿合算")
	m.last_carry = [{"id": "missing_item", "origin": [0, 0], "rot": 0}]
	empty_plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(not bool(empty_plan.get("available", true)) and (empty_plan.get("rows", []) as Array).is_empty(), "无可用项不生成跨心愿串单")
	var normal_batch: Dictionary = WishBatchPlan.build(m, f.market(), f.items)
	t.check(not (normal_batch.get("rows", []) as Array).is_empty(), "原长期心愿调用仍保持原行为")
	W._cleanup()


static func run_record_scope(t: TestCase) -> void:
	t.begin("Q119 本次补给 · 失效记录、未开放集市与范围排除")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	m.last_carry = [
		{"id": String(ROPE), "origin": [0, 0], "rot": 0},
		{"id": "missing_item", "origin": [1, 0], "rot": 0},
		{"id": "", "origin": [0, 0], "rot": 0}
	]
	var count_before: int = m.warehouse.item_count()
	var plan: Dictionary = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(bool(plan.get("available", false)) and (plan.get("excluded", []) as Array).size() >= 2, "有效项保留且明示排除范围")
	t.eq(m.warehouse.item_count(), count_before, "历史记录不生成实物")
	m.facility_levels[Market.ID] = 0
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(not bool(plan.get("available", true)) and String(plan.get("reason", "")) == "market", "集市未开放不提供")
	m.facility_levels[Market.ID] = 3
	plan = CarrySupplyPlan.build(m, f.market(), f.items, false, null)
	t.check(not bool(plan.get("available", true)) and String(plan.get("reason", "")) == "record", "无效回营记录不提供")
	m.last_carry = []
	plan = CarrySupplyPlan.build(m, f.market(), f.items, true, null)
	t.check(not bool(plan.get("available", true)) and String(plan.get("reason", "")) == "empty", "旧档空记录不提供")
	W._cleanup()


static func run_record_valid_fields(t: TestCase) -> void:
	t.begin("Q119 本次补给 · 有效历史字段与失效判定")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.last_character = &"hero_q119"
	m.last_carry = [{"id": String(ROPE), "origin": [0, 0], "rot": 0}]
	m.history.clear()
	var good: Dictionary = {"outcome": "extracted", "character": "hero_q119", "chapter": "free_mode", "scale": 0, "difficulty": 0}
	m.history.append(good)
	t.check(CarrySupplyPlan.record_valid(m), "已完成回营且字段完整有效")
	var bad: Dictionary = good.duplicate(true)
	bad.erase("scale")
	m.history[0] = bad
	t.check(not CarrySupplyPlan.record_valid(m), "缺规模字段不接受")
	bad = good.duplicate(true)
	bad.erase("difficulty")
	m.history[0] = bad
	t.check(not CarrySupplyPlan.record_valid(m), "缺难度字段不接受")
	bad = good.duplicate(true)
	bad["outcome"] = "running"
	m.history[0] = bad
	t.check(not CarrySupplyPlan.record_valid(m), "非已完成回营结局不接受")
	bad = good.duplicate(true)
	bad["character"] = ""
	m.history[0] = bad
	t.check(not CarrySupplyPlan.record_valid(m), "空角色字段不接受")
	m.history[0] = good
	m.last_character = &""
	t.check(not CarrySupplyPlan.record_valid(m), "当前记录角色失效不接受")
	m.last_character = &"hero_q119"
	m.history.clear()
	t.check(not CarrySupplyPlan.record_valid(m), "无历史不视为有效")
	W._cleanup()
