## 苗圃 8×8（作者 12-24）：种苗钱让种来卖不赚；【种满】一直种到付不起；放不下的那几株留在地里；复种照付种苗钱；4×4 的老存档读回来放大
extends RefCounted

const M := preload("res://tests/meta/test_faction03.gd")


static func _flow(t: TestCase) -> GameFlow:
	var f := M._flow(t, {}, 0, 100)
	f.meta.commissions.grants["nursery"] = true
	return f


static func _wait(f: GameFlow, id: String, runs: int) -> void:
	for k in runs:
		Nursery.advance(f.meta, "%s_%d" % [id, k])


static func run_no_profit(t: TestCase) -> void:
	t.begin("苗圃 · 每种作物：净得的按卖价卖掉，连偶尔多收的期望算上，也抵不回种苗钱；种苗钱比去集市买便宜")
	var db := ItemDatabase.new()
	db.load_dir()
	var ratio := GameFlow.load_meta_rules().sell_ratio
	var market := Market.load_rules()
	for crop in Nursery.ORDER:
		var spec: Dictionary = Nursery.CROPS[crop]
		var product := db.get_def(StringName(spec["product"]))
		var net := int(spec["yield"]) - int((spec["seed"] as Dictionary).get(product.id, 0))
		var back := float(net * MetaState.sell_price_of(ItemInstance.create(product, 0), ratio))
		var bonus: Dictionary = spec.get("bonus", {})
		if not bonus.is_empty():
			back += float(bonus["chance"]) * MetaState.sell_price_of(ItemInstance.create(db.get_def(StringName(bonus["id"])), 0), ratio)
		t.check(back < Nursery.fee(crop), "%s：卖回 %.1f，种苗钱 %d" % [crop, back, Nursery.fee(crop)])
		t.check(Nursery.fee(crop) < net * Market.price_of(market, product), "%s：比买便宜" % crop)


static func run_fill(t: TestCase) -> void:
	t.begin("苗圃 · 种满：摆满 64 格、逐株付钱；钱不够就停在付得起的那几株；付不起时拖进去也不种")
	var f := _flow(t)
	var n := f.meta.nursery
	var fee := Nursery.fee(&"rope_hemp")
	var had := f.meta.funds
	t.eq([f.sow_fill(0, &"rope_hemp"), had - f.meta.funds, n.field(0).free_cell_count()], [64, 64 * fee, 0], "种满一片")
	f.meta.funds = fee * 2 + 1
	t.eq([f.sow_fill(1, &"rope_hemp"), f.meta.funds, f.sow_crop(1, &"rope_hemp")], [2, 1, Nursery.WHY_POOR], "只付得起两株")
	var herb := ItemInstance.create(f.items.get_def(&"dried_herbs"), 0)
	herb.uid = f.meta.allocate_uid()
	n.field(1).place(herb, Vector2i(5, 5), 0)
	t.eq([f.plant_dropped(), n.field(1).has_item(herb.uid), f.meta.warehouse.has_item(herb.uid)], [0, false, true], "种苗退回仓库")


static func run_partial(t: TestCase) -> void:
	t.begin("苗圃 · 仓库只剩三格：收三株，别的留在地里；复种先留种、付种苗钱，净得的整批放得下才成")
	var f := _flow(t)
	var n := f.meta.nursery
	for k in 6:
		f.sow_crop(0, &"rope_hemp")
	_wait(f, "a", 3)
	var fill: Array[int] = []
	while true:
		var x := ItemInstance.create(f.items.get_def(&"flint"), 0)
		x.uid = f.meta.allocate_uid()
		if not f.meta.warehouse.try_add(x):
			break
		fill.append(x.uid)
	for _k in 3:
		f.meta.warehouse.remove(fill.pop_back())
	var quote := Nursery.replant_quote(f.meta, 0, f.items)
	t.eq([f.harvest_replant(0, quote)["why"], n.ripe_units(0).size()], [Nursery.WHY_FULL, 6], "六件放不下：不复种")
	var got := f.harvest_crop(0)
	t.eq([got["why"], got["items"], got["left"], n.ripe_units(0).size()], ["", 3, 3, 3], "收三株、留三株")
	t.eq(f.harvest_crop(0)["why"], Nursery.WHY_FULL, "一株也放不下")
	for uid in fill:
		f.meta.warehouse.remove(uid)
	var had := f.meta.funds
	quote = Nursery.replant_quote(f.meta, 0, f.items)
	got = f.harvest_replant(0, quote)
	t.eq([got["why"], got["items"], n.plants(0).size(), had - f.meta.funds], ["", 3, 3, Nursery.fee(&"rope_hemp") * 3], "复种三株，付三株的钱")
	_wait(f, "b", 3)
	f.meta.funds = 0
	t.eq(Nursery.replant_quote(f.meta, 0, f.items)["why"], Nursery.WHY_POOR, "没钱不能复种")
	t.eq(f.harvest_crop(0)["items"], 3, "照样能收")


static func run_old_save(t: TestCase) -> void:
	t.begin("苗圃 · 4×4 的老存档：地变成 8×8，作物、摆件都在原位，还差几局不变")
	var f := _flow(t)
	f.meta.stash_item(M._inst(f, &"turnip"))
	t.eq(f.sow_crop(0, &"turnip", Vector2i(2, 2)), "", "种在右下角")
	t.eq([f.field_gear(&"buy", FieldGear.JAR, 0), f.field_gear(&"put", FieldGear.JAR, 0, 0, Vector2i(0, 3))], ["", ""], "水缸")
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.meta.nursery.to_dict()))
	for g: Dictionary in d["fields"]:
		g["size"] = [4, 4]
	var n := Nursery.from_dict(d, f.items)
	t.eq(n.fields.map(func(g: GridInventory) -> Vector2i: return g.size), n.fields.map(func(_g: GridInventory) -> Vector2i: return Vector2i(8, 8)), "都是 8×8")
	t.eq([n.plants(0)[0].origin, n.left_of(n.plants(0)[0].uid), FieldGear.placed(n, 0)[0].origin], [Vector2i(2, 2), 4, Vector2i(0, 3)], "原位")
