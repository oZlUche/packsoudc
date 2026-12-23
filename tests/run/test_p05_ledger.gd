## P05-2 经济账（P05.md §4）：同起终点比较资金、尘、每种道具；真实服务走一圈，期望值独立手算（不调用被测的报价 / 回收函数）。
## 后面各步（P05-3 起的制作、刷新、补槽、转移）都用 [code]p05_ledger.gd[/code] 记前后账
extends RefCounted

const Ledger := preload("res://tests/run/p05_ledger.gd")

## 手算用：稀有度 → 每格基础价（和 ItemValue 文档写的同一张表，这里独立抄一份，不调用它）
const PER_CELL: Array[int] = [5, 12, 30, 75, 200]


static func _hand_value(def: ItemDef) -> int:
	if def.value > 0:
		return def.value
	return PER_CELL[clampi(def.rarity, 0, 4)] * def.cell_count()


static func _meta() -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.facility_levels[Smithy.ID] = 3
	m.facility_levels[Market.ID] = Market.load_rules().slots_per_level.size()
	m.funds = 100000
	m.dust = 10000
	return m


static func _stall(meta: MetaState, items: ItemDatabase, id: StringName) -> StallDef:
	for st in Market.stalls():
		if st.fixed and Market.catalogue(Market.load_rules(), items, st, Market.level(meta)).has(id):
			return st
	return null


static func run_verdict(t: TestCase) -> void:
	t.begin("P05-2 · 账的判定：全不减且有增 = 只增不减；全不增 = 亏或持平；一增一减另走反向兑换")
	var a := {"funds": 100, "dust": 10, "items": {"knife": 2}}
	t.eq(Ledger.verdict(Ledger.diff(a, {"funds": 101, "dust": 10, "items": {"knife": 2}})), Ledger.GROW, "只多 1 块钱 = 只增不减")
	t.eq(Ledger.verdict(Ledger.diff(a, {"funds": 100, "dust": 10, "items": {"knife": 3}})), Ledger.GROW, "多一把刀 = 只增不减")
	t.eq(Ledger.verdict(Ledger.diff(a, a)), Ledger.LOSS, "原样 = 持平")
	t.eq(Ledger.verdict(Ledger.diff(a, {"funds": 90, "dust": 10, "items": {}})), Ledger.LOSS, "少钱少刀 = 亏")
	t.eq(Ledger.verdict(Ledger.diff(a, {"funds": 90, "dust": 40, "items": {"knife": 2}})), Ledger.MIXED, "钱少尘多 = 一增一减")
	var d := Ledger.diff(a, {"funds": 70, "dust": 10, "items": {"knife": 1, "antler": 1}})
	t.eq(Ledger.describe(d), "资金 -30，尘 +0，antler +1，knife -1", "说明一行，道具按 id 排")


static func run_buy_craft_sell(t: TestCase) -> void:
	t.begin("P05-2 · 买料→造→卖：料全能在固定摊买到的每张配方，真实服务走一圈，资金净额 = 手算（料价 + 工钱 − 卖价），没有一张只增不减")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var items: ItemDatabase = c.items
	var mult := Market.load_rules().price_mult
	var ratio := GameFlow.load_meta_rules().sell_ratio
	var walked := 0
	for rec in SmithRecipeDef.load_all():
		if not rec.material_slots.is_empty() or not rec.material_inputs.is_empty():
			continue     # 材料格要挑具体哪件，手算另见工具 economy_loops；这里只走点名料的配方
		var m := _meta()
		if rec.tech != &"":
			m.tech_levels[String(rec.tech)] = rec.tech_level
		var hand := 0
		var ok := true
		for key in rec.inputs:
			var def := items.get_def(StringName(String(key)))
			var st := _stall(m, items, StringName(String(key)))
			if def == null or st == null:
				ok = false
				break
			hand += maxi(1, roundi(float(_hand_value(def)) * mult)) * int(rec.inputs[key])
		if not ok:
			continue
		var before := Ledger.snapshot(m)
		for key in rec.inputs:
			for i in int(rec.inputs[key]):
				Market.buy_listed(m, Market.load_rules(), items, _stall(m, items, StringName(String(key))), StringName(String(key)))
		var made := Smithy.forge(m, rec, items)
		t.not_null(made, "%s 造得出" % rec.id)
		if made == null:
			continue
		var out_def := items.get_def(rec.output)
		var hand_sell := floori(float(_hand_value(out_def)) * ratio)
		t.eq(m.sell_item(made.uid, ratio), hand_sell, "%s 卖价 = 手算 %d" % [rec.id, hand_sell])
		var d := Ledger.diff(before, Ledger.snapshot(m))
		t.eq(int(d["funds"]), hand_sell - hand - rec.funds, "%s 资金净额 = 卖 %d − 料 %d − 工钱 %d" % [rec.id, hand_sell, hand, rec.funds])
		t.check(Ledger.verdict(d) != Ledger.GROW, "%s 不只增不减（%s）" % [rec.id, Ledger.describe(d)])
		walked += 1
	t.check(walked >= 8, "走了 %d 张（至少 8 张）" % walked)


static func run_dust_loops(t: TestCase) -> void:
	t.begin("P05-2 · 尘补料→造→炼：首制以后整张能用尘补的配方，每圈都要工钱，资金只减不增，不构成只增不减")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var items: ItemDatabase = c.items
	var ar := Alchemy.load_rules()
	var walked := 0
	for rec in SmithRecipeDef.load_all():
		var dust := {}
		var all := true
		for key in Smithy.line_keys(rec):
			if key.begins_with("slot:"):
				var slot := rec.slots()[int(key.substr(5))]
				if Alchemy.slot_dustable(slot, ar):
					dust[key] = int(slot["count"])
				else:
					all = false
			else:
				var def := items.get_def(StringName(key))
				var n := 0
				for k in rec.inputs:
					if String(k) == key:
						n = int(rec.inputs[k])
				if Alchemy.input_dustable(def, ar):
					dust[key] = n
				else:
					all = false
		if not all or dust.is_empty():
			continue
		var m := _meta()
		if rec.tech != &"":
			m.tech_levels[String(rec.tech)] = rec.tech_level
		m.mark_forged(rec.id)
		var before := Ledger.snapshot(m)
		var made := Smithy.forge(m, rec, items, dust)
		if made == null:
			t.check(false, "%s 尘造得出（%s）" % [rec.id, Smithy.can_forge(m, rec, items, dust)])
			continue
		Alchemy.dissolve(m, [made.uid], ar, items)
		var d := Ledger.diff(before, Ledger.snapshot(m))
		t.eq(int(d["funds"]), -rec.funds, "%s 资金正好少工钱 %d" % [rec.id, rec.funds])
		t.check(Ledger.verdict(d) != Ledger.GROW, "%s 不只增不减（%s）" % [rec.id, Ledger.describe(d)])
		walked += 1
	t.check(walked >= 20, "走了 %d 张（至少 20 张）" % walked)


static func run_split_merge(t: TestCase) -> void:
	t.begin("P05-2 · 炼化拆批 / 整批：整批不少于逐件，多出的只是取整的那点（少于件数）；卖拆批和整批同价")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var items: ItemDatabase = c.items
	var ar := Alchemy.load_rules()
	var ids := [&"bandage", &"whetstone", &"wool_cloth", &"viper_gall"]
	var one := _meta()
	var all := _meta()
	var uids_one: Array = []
	var uids_all: Array = []
	for id in ids:
		for box in [[one, uids_one], [all, uids_all]]:
			var inst := ItemInstance.create(items.get_def(id))
			inst.uid = (box[0] as MetaState).allocate_uid()
			t.check((box[0] as MetaState).warehouse.try_add(inst, true), "%s 放进仓库" % id)
			(box[1] as Array).append(inst.uid)
	var split := 0
	for u in uids_one:
		split += int(Alchemy.dissolve(one, [u], ar, items)["dust"])
	var whole := int(Alchemy.dissolve(all, uids_all, ar, items)["dust"])
	var hand_split := 0
	var hand_sum := 0
	for id in ids:
		var v := _hand_value(items.get_def(id))
		hand_split += maxi(1, floori(float(v) * (1.0 - ar.loss) + 0.0001))
		hand_sum += v
	t.eq(split, hand_split, "逐件 = 手算 %d" % hand_split)
	t.eq(whole, maxi(ids.size(), floori(float(hand_sum) * (1.0 - ar.loss) + 0.0001)), "整批 = 手算")
	t.check(whole >= split and whole - split < ids.size(), "整批 %d − 逐件 %d 在 [0, %d) 里" % [whole, split, ids.size()])
	var s1 := _meta()
	var s2 := _meta()
	var a: Array = []
	var b: Array = []
	for id in ids:
		var i1 := ItemInstance.create(items.get_def(id))
		i1.uid = s1.allocate_uid()
		s1.warehouse.try_add(i1, true)
		a.append(i1.uid)
		var i2 := ItemInstance.create(items.get_def(id))
		i2.uid = s2.allocate_uid()
		s2.warehouse.try_add(i2, true)
		b.append(i2.uid)
	var f1 := 0
	for u in a:
		f1 += s1.sell_item(int(u))
	var f2 := int(s2.sell_selected(b)["funds"])
	t.eq(f1, f2, "卖：逐件 %d = 整批 %d（逐件取整，拆批合批一样）" % [f1, f2])
