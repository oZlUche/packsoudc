## MOD-459（QA-Entrust-Coverage「MOD-453、459 请检验线按原分工去重后分别派修」第 2 项）：查看数量（容量试算 room_for）
## 不得消耗正式编号、不得改后续同种子成长抽选；试算件数 = 实放件数；实购按实际创建取号。
## 照检验线 bags.txt / formal.txt：未买、限 3、末次失败、准入拒绝、重复查看、随后实购
extends RefCounted


static func _pair() -> ItemDef:
	var d := ItemDef.new()
	d.id = &"qa459_pair"
	d.shape = ItemShape.from_ascii(["11"])
	return d


static func _one() -> ItemDef:
	var d := ItemDef.new()
	d.id = &"qa459_one"
	d.shape = ItemShape.from_ascii(["1"])
	return d


static func _stage() -> GrowthStage:
	var st := GrowthStage.new()
	st.bonus_count = 2
	for j in 8:
		st.bonus_pool.append(GrowthBonus.new())
	return st


## 照试算之后真放：一件件正式创建、放进去，放不下为止（最多 limit 件），返回放进去的件数
static func _real_fill(g: GridInventory, def: ItemDef, limit: int) -> int:
	var n := 0
	while n < limit:
		if not g.try_add(ItemInstance.create(def, 0)):
			break
		n += 1
	return n


## 一块棋盘的状态（不含编号以外的东西没意义：to_dict 已包含 uid、位置、朝向）
static func _grid(mode: String, one: ItemDef) -> GridInventory:
	var g := GridInventory.new(Vector2i(4, 3))
	if mode == "fail_last":
		var a := ItemInstance.create(one, 0)
		g.place(a, Vector2i(3, 2))     # 角上占一格：两格件只放得下 5 件，第 6 件试放失败
	if mode == "reject":
		g.only_tags.append(&"food")
	return g


static func run_isolated(t: TestCase) -> void:
	t.begin("MOD-459 · 隔离：未查看 / 限 3 / 放满 / 末次失败 / 准入拒绝 / 重复查看，试算不动正式计数，同种子抽选同未查看组，试算 = 实放")
	var pair := _pair()
	var one := _one()
	var st := _stage()
	# 组：[模式, 查看上限, 查看次数, 期望件数]
	var cases := [["none", 0, 0, -1], ["limit", 3, 1, 3], ["full", 10, 1, 6], ["fail_last", 10, 1, 5], ["reject", 10, 1, 0], ["repeat", 10, 3, 6]]
	for c in cases:
		var mode := String(c[0])
		var g := _grid(mode, one)
		var shot := g.to_dict()
		var before := ItemInstance._next_uid
		var room := -1
		for k in int(c[2]):
			room = g.room_for(pair, int(c[1]))
		t.eq(ItemInstance._next_uid, before, "%s：查看后正式计数不变" % mode)
		t.check(g.to_dict() == shot, "%s：查看不改棋盘" % mode)
		var probe := ItemInstance.create(pair, 0)
		t.eq(probe.uid, before, "%s：下一正式号 = 未查看时的下一个" % mode)
		t.eq(GrowthProfile.pick_bonuses(st, 7, probe.uid, 1), GrowthProfile.pick_bonuses(st, 7, before, 1), "%s：同种子成长抽选同未查看组" % mode)
		if int(c[2]) > 0:
			t.eq(room, int(c[3]), "%s：试算 %d 件" % [mode, int(c[3])])
			var start := ItemInstance._next_uid
			var real := _real_fill(g, pair, int(c[1]))
			t.eq(real, room, "%s：实放件数 = 试算" % mode)
			var created := real + (1 if real < int(c[1]) else 0)     # 放不下那一件也是正式创建过的
			t.eq(ItemInstance._next_uid - start, created, "%s：实放按实际创建取号（%d 个）" % [mode, created])


static func run_market(t: TestCase) -> void:
	t.begin("MOD-459 · 集市入口：查看数量（含重复）与取消不动正式计数；随后实购件数 = 试算，按实际创建取号")
	var pair := _pair()
	var st := _stage()
	var meta := MetaState.new()
	meta.warehouse = Warehouse.new(Vector2i(4, 3))
	meta.funds = 1000
	var before := ItemInstance._next_uid
	var first := Market.qty_limits(meta, MarketRules.new(), pair)
	for k in 2:
		Market.qty_limits(meta, MarketRules.new(), pair)     # 重复查看、取消（只看不买）
	t.eq(ItemInstance._next_uid, before, "查看三次后正式计数不变")
	t.eq(int(first["room"]), 6, "空仓库 4×3 放得下 6 件两格件")
	var probe := ItemInstance.create(pair, 0)
	t.eq(probe.uid, before, "下一正式号同未查看")
	t.eq(GrowthProfile.pick_bonuses(st, 7, probe.uid, 1), GrowthProfile.pick_bonuses(st, 7, before, 1), "同种子抽选同未查看")
	var start := ItemInstance._next_uid
	var got := 0
	while got < 10 and meta.warehouse.try_add(ItemInstance.create(pair, 0), true):
		got += 1
	t.eq(got, int(first["room"]), "实购件数 = 查看时的容量")
	t.eq(ItemInstance._next_uid - start, got + 1, "实购按实际创建取号（含放不下那一件）")
	t.eq(int(Market.qty_limits(meta, MarketRules.new(), pair)["room"]), 0, "买满后再看：0")
