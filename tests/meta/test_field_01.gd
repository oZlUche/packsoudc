## FIELD-01 田里的摆件：买、摆、搬、收；挨着的算、斜着的不算；水缸一株只少一局；堆肥交什么扣什么；蜂箱要两种作物；没买时一切照旧
extends RefCounted

const M := preload("res://tests/meta/test_faction03.gd")


static func _flow(t: TestCase, rep: int = 100) -> GameFlow:
	var f := M._flow(t, {}, 0, rep)
	f.meta.commissions.grants["nursery"] = true
	return f


## 买一件摆在 [param at]，返回编号
static func _put(t: TestCase, f: GameFlow, id: StringName, at: Vector2i, rot: int = 0, plot: int = 0) -> int:
	if FieldGear.shed_count(f.meta.nursery, id) == 0:
		t.eq(f.field_gear(&"buy", id, plot), "", "买 %s" % id)
	t.eq(f.field_gear(&"put", id, plot, 0, at, rot), "", "摆 %s 在 %s" % [id, at])
	return _at(f, at, plot)


static func _sow(t: TestCase, f: GameFlow, crop: StringName, at: Vector2i, rot: int = 0, plot: int = 0) -> int:
	for id in Nursery.CROPS[crop]["seed"]:
		M.t_add(f, StringName(id))
	t.eq(f.sow_crop(plot, crop, at, rot), "", "种 %s 在 %s" % [crop, at])
	return _at(f, at, plot)


static func _at(f: GameFlow, at: Vector2i, plot: int) -> int:
	for it: ItemInstance in f.meta.nursery.field(plot).items():
		if it.def.cells_rotated(it.rotation).any(func(c: Vector2i) -> bool: return it.origin + c == at):
			return it.uid
	return 0


static func run_buy(t: TestCase) -> void:
	t.begin("FIELD-01 · 买：25 声望开放，照价扣钱，同一种最多两件，钱不够不给")
	var f := _flow(t, 24)
	t.eq(f.field_gear(&"buy", FieldGear.JAR, 0), FieldGear.WHY_LOCKED, "24 声望买不到")
	f.meta.commissions.rep["growers"] = 25
	for id in FieldGear.ORDER:
		var had := f.meta.funds
		t.eq([f.field_gear(&"buy", id, 0), f.field_gear(&"buy", id, 0), f.field_gear(&"buy", id, 0)], ["", "", FieldGear.WHY_MAX], "%s 买两件为止" % id)
		t.eq(had - f.meta.funds, FieldGear.price(id) * 2, "扣两件的钱")
		t.check(f.items.get_def(id) == null, "不在道具库里：随机池、图鉴、仓库都碰不到")
	f = _flow(t)
	f.meta.funds = 39
	t.eq([f.field_gear(&"buy", FieldGear.JAR, 0), f.meta.funds], [FieldGear.WHY_POOR, 39], "差 1 金：不卖、不扣")
	t.eq(f.field_gear(&"put", FieldGear.JAR, 0), FieldGear.WHY_NONE, "没有的摆不出来")


static func run_move(t: TestCase) -> void:
	t.begin("FIELD-01 · 摆、收都不花钱；占格子，播种绕开；作物照旧动不了；三片地各自独立")
	var f := _flow(t)
	var n := f.meta.nursery
	var jar := _put(t, f, FieldGear.JAR, Vector2i.ZERO)
	var had := f.meta.funds
	t.eq(f.sow_crop(0, &"wild_scallion"), "", "种下")
	var crop := _at(f, Vector2i(1, 0), 0)
	t.check(n.growth.has(crop) and n.gear.has(jar), "播种绕开了水缸")
	t.eq([n.field(0).is_locked(crop), n.field(0).is_locked(jar)], [true, false], "作物动不了，水缸能搬")
	t.eq([f.sow_crop(0, &"wild_scallion", Vector2i.ZERO), f.plant_dropped(), n.field(0).has_item(jar)], [Nursery.WHY_ROOM, 0, true], "压不到水缸上；别的种苗落地时水缸不会被清走")
	t.eq([n.plants(0).size(), n.is_empty(0)], [1, false], "摆件不算作物")
	t.eq([f.field_gear(&"stow", &"", 0, jar), FieldGear.shed_count(n, FieldGear.JAR), n.field(0).has_item(jar)], ["", 1, false], "收起来")
	t.eq([f.field_gear(&"stow", &"", 0, crop), n.field(0).has_item(crop)], [FieldGear.WHY_NONE, true], "作物收不起来")
	var other := _put(t, f, FieldGear.JAR, Vector2i(1, 1), 0, 1)
	t.eq([FieldGear.placed(n, 0).size(), FieldGear.placed(n, 1).size(), n.is_empty(1)], [0, 1, true], "摆到第二片，只在第二片；只有摆件的地算空地")
	t.check(not FieldGear.near(n, 0, crop, FieldGear.JAR), "第一片的作物挨不着第二片的")
	t.eq(f.meta.funds, had, "搬来搬去没花钱")
	var back := MetaState.from_dict(f.meta.to_dict(), f.items)
	t.eq(back.nursery.to_dict(), n.to_dict(), "存读一样")
	t.eq(back.nursery.field(1).get_item(other).def.id, FieldGear.JAR, "读回来还在原处")
	t.check(back.allocate_uid() > other, "新编号不会撞上摆件")


static func run_jar(t: TestCase) -> void:
	t.begin("FIELD-01 · 水缸：挨着的少一局，斜着的不算；一株只少一局；最少一局；和催熟床不叠")
	var f := _flow(t)
	var n := f.meta.nursery
	var jar := _put(t, f, FieldGear.JAR, Vector2i(1, 1))
	var near := _sow(t, f, &"mint_bundle", Vector2i(1, 0))
	var slant := _sow(t, f, &"mint_bundle", Vector2i(2, 2))
	var quick := _sow(t, f, &"wild_scallion", Vector2i(0, 1))
	t.eq([FieldGear.waits(n, 0, near), FieldGear.waits(n, 0, slant), FieldGear.waits(n, 0, quick)], [2, 3, 1], "还差几局先写明")
	Nursery.advance(f.meta, "r1")
	t.eq([n.left_of(near), n.left_of(slant), n.unit_ripe(quick)], [1, 2, true], "过一局：挨着的走两格")
	f.field_gear(&"stow", &"", 0, jar)
	jar = _put(t, f, FieldGear.JAR, Vector2i(2, 1))
	t.check(FieldGear.near(n, 0, slant, FieldGear.JAR), "搬到斜角那株旁边")
	_put(t, f, FieldGear.JAR, Vector2i(0, 0))
	Nursery.advance(f.meta, "r2")
	t.eq([n.left_of(near), n.unit_ripe(slant)], [0, true], "先前那株没有再少，第二株少了一局")
	t.eq([Nursery.advance(f.meta, "r2")], [false], "同一局不推进两次")

	f = _flow(t)
	n = f.meta.nursery
	near = _sow(t, f, &"cabbage", Vector2i(0, 0))
	t.check(f.nursery_perk(&"hasten", 0), "催熟")
	_put(t, f, FieldGear.JAR, Vector2i(2, 0))
	Nursery.advance(f.meta, "a")
	t.eq(n.left_of(near), 3, "催熟过的不再看水缸：5 − 1 − 1")
	f = _flow(t)
	n = f.meta.nursery
	near = _sow(t, f, &"cabbage", Vector2i(0, 0))
	_put(t, f, FieldGear.JAR, Vector2i(2, 0))
	_put(t, f, FieldGear.JAR, Vector2i(2, 1))
	Nursery.advance(f.meta, "a")
	t.eq(n.left_of(near), 3, "挨着两口水缸只少一局")
	t.check(not f.nursery_perk(&"hasten", 0), "水缸帮过的不能再催熟")
	n = MetaState.from_dict(f.meta.to_dict(), f.items).nursery
	t.eq(FieldGear.waits(n, 0, near), 3, "读档以后也不再少")
	f = _flow(t)
	n = f.meta.nursery
	near = _sow(t, f, &"cabbage", Vector2i(0, 0))
	n.growth[near][TradeKits.GRAFTED] = true     # 【构造】接穗剪标过的那株（KIT-03）
	_put(t, f, FieldGear.JAR, Vector2i(2, 0))
	Nursery.advance(f.meta, "a")
	t.eq(n.left_of(near), 4, "接穗剪少等过的也不再看水缸：5 − 1")


static func run_scarecrow(t: TestCase) -> void:
	t.begin("FIELD-01 · 稻草人：偶尔多收的机会 +15 个百分点，两个也只加一次")
	var f := _flow(t)
	var n := f.meta.nursery
	_put(t, f, FieldGear.SCARECROW, Vector2i(1, 0))
	var a := _sow(t, f, &"sour_wheat", Vector2i(0, 0))
	var b := _sow(t, f, &"sour_wheat", Vector2i(2, 2))
	t.eq([FieldGear.bonus_chance(n, 0, a), FieldGear.bonus_chance(n, 0, b)], [0.15, 0.0], "挨着才加，斜着不加")
	_put(t, f, FieldGear.SCARECROW, Vector2i(0, 1))
	t.eq([FieldGear.beside(n.field(0), a).size(), FieldGear.bonus_chance(n, 0, a)], [2, 0.15], "挨着两个也只加一次")
	var hits := [0, 0]
	for k in 2:
		for i in 600:
			var g := Nursery.new()
			var m := MetaState.new(f.meta.rules)
			m.commissions = f.meta.commissions
			m.nursery = g
			g.seq = i
			var it := ItemInstance.create(f.items.get_def(&"sour_wheat"), 0)
			g.field(0).place(it, Vector2i.ZERO, 0)
			g.growth[it.uid] = {"crop": "sour_wheat", "left": 0}
			if k == 1:
				g.shed.append({"id": String(FieldGear.SCARECROW)})
				FieldGear.put(m, 0, FieldGear.SCARECROW, Vector2i(1, 0))
			hits[k] += int(Nursery.harvest(m, 0, f.items)["items"]) - 1
	t.check(absf(hits[0] / 600.0 - 0.15) < 0.04 and absf(hits[1] / 600.0 - 0.30) < 0.05, "600 次里多收 %d → %d" % hits)


static func run_compost(t: TestCase) -> void:
	t.begin("FIELD-01 · 堆肥：交什么扣什么，多收选中的那株一件；不交不扣；每次收获一次；仓库放不下整体退回")
	var f := _flow(t)
	var n := f.meta.nursery
	_put(t, f, FieldGear.COMPOST, Vector2i(1, 0))
	var a := _sow(t, f, &"wild_scallion", Vector2i(0, 0))
	var far := _sow(t, f, &"wild_scallion", Vector2i(3, 3))
	t.check(FieldGear.compost_targets(n, 0).is_empty(), "没熟的不算")
	Nursery.advance(f.meta, "r1")
	M.t_add(f, &"turnip")
	M.t_add(f, &"rope_coil")
	var feed := FieldGear.compost_feed(f.meta)
	t.eq([feed.size(), feed[0].def.id, FieldGear.compost_targets(n, 0).map(func(i: ItemInstance) -> int: return i.uid)], [1, &"turnip", [a]], "只收食材；只给挨着的")
	for bad in [{"give": feed[0].uid, "to": far}, {"give": 999999, "to": a}]:
		t.eq([f.harvest_crop(0, bad)["why"], M._count(f, &"turnip"), n.ripe_units(0).size()], [FieldGear.WHY_COMPOST, 1, 2], "不对的一笔：不扣、不收")
	var got := f.harvest_crop(0, {"give": feed[0].uid, "to": a})
	t.eq([got["why"], got["items"], M._count(f, &"wild_scallion"), M._count(f, &"turnip")], ["", 3, 3, 0], "扣 1 件大头菜，野葱多 1 件")
	_sow(t, f, &"wild_scallion", Vector2i(0, 0))
	Nursery.advance(f.meta, "r2")
	t.eq([f.harvest_crop(0)["items"], M._count(f, &"wild_scallion")], [1, 4], "没选就不交")

	a = _sow(t, f, &"wild_scallion", Vector2i(0, 0))
	Nursery.advance(f.meta, "r3")
	M.t_add(f, &"turnip")
	var quote := Nursery.replant_quote(f.meta, 0, f.items)
	var before := [M._count(f, &"wild_scallion"), M._count(f, &"turnip")]
	got = f.harvest_replant(0, quote, {"give": FieldGear.compost_feed(f.meta)[0].uid, "to": a})
	t.eq([got["why"], got.get("bonus"), n.plants(0).size(), FieldGear.placed(n, 0).size()], ["", 1, 1, 1], "收获并复种也能堆，摆件留在原处")
	t.eq(M._count(f, &"wild_scallion") + M._count(f, &"turnip"), int(before[0]) + int(before[1]) + 1, "交 1 件、收 1 件、多 1 件")


static func run_hive(t: TestCase) -> void:
	t.begin("FIELD-01 · 蜂箱：挨着两种作物，每 3 局一罐；只剩一种就停；蜜随收获进仓库；收起来不丢")
	var f := _flow(t)
	var n := f.meta.nursery
	var hive := _put(t, f, FieldGear.HIVE, Vector2i(1, 1))
	_sow(t, f, &"cabbage", Vector2i(2, 1))
	_sow(t, f, &"cabbage", Vector2i(1, 2), 0, 1)
	for k in 3:
		Nursery.advance(f.meta, "a%d" % k)
	t.eq([FieldGear.hive_kinds(n, 0, hive), FieldGear.honey(n, 0)], [1, 0], "一种作物：不出")
	_sow(t, f, &"honey_pomelo", Vector2i(0, 2))
	t.eq(FieldGear.hive_kinds(n, 0, hive), 2, "两种")
	Nursery.advance(f.meta, "b0")
	Nursery.advance(f.meta, "b1")
	t.eq(FieldGear.honey(n, 0), 0, "两局还没有")
	f.field_gear(&"stow", &"", 0, hive)
	hive = _put(t, f, FieldGear.HIVE, Vector2i(1, 1))
	Nursery.advance(f.meta, "b2")
	t.eq([FieldGear.honey(n, 0), n.is_ripe(0)], [1, true], "搬过以后接着攒，第三局出一罐")
	n.field(0).remove(n.plants(0)[0].uid)
	var crops := n.ripe_units(0).size()
	var perks := n.perks.duplicate(true)
	var got := f.harvest_crop(0)
	t.eq([got["why"], M._count(f, FieldGear.HONEY), FieldGear.honey(n, 0)], ["", 1, 0], "收到 1 罐")
	if crops == 0:
		t.eq(n.perks, perks, "只收蜜不动留种和轮作")
	t.eq(f.harvest_crop(0)["why"], Nursery.WHY_UNRIPE, "没有第二罐")


static func run_untouched(t: TestCase) -> void:
	t.begin("FIELD-01 · 没买过：存档里没有新东西；旧存档的田原样；收成和以前一样")
	var f := _flow(t)
	_sow(t, f, &"sour_wheat", Vector2i(0, 0))
	var d := f.meta.nursery.to_dict()
	t.check(not d.has("gear") and not d.has("shed"), "不写新的键")
	t.eq(Nursery.from_dict(d, f.items).to_dict(), d, "旧存档读出来原样")
	var seen := []
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([i, 0, "bonus"])
		var m := MetaState.new(f.meta.rules)
		m.nursery.seq = i
		var it := ItemInstance.create(f.items.get_def(&"sour_wheat"), 0)
		m.nursery.field(0).place(it, Vector2i.ZERO, 0)
		m.nursery.growth[it.uid] = {"crop": "sour_wheat", "left": 0}
		if int(Nursery.harvest(m, 0, f.items)["items"]) != (2 if rng.randf() < 0.15 else 1):
			seen.append(i)
	t.eq(seen, [], "40 个流水号的额外收成和原来的抽法一致")


static func run_broken_save(t: TestCase) -> void:
	t.begin("FIELD-01 · 存档里摆不回去的摆件收进来，不丢；认不得的不要")
	var f := _flow(t)
	_sow(t, f, &"wild_scallion", Vector2i(0, 0))
	var d := f.meta.nursery.to_dict()
	d["gear"] = [{"id": "field_jar", "uid": 900001, "field": 0, "at": [0, 0], "rot": 0}, {"id": "nope", "uid": 900002, "field": 0, "at": [1, 1], "rot": 0}, 3]
	d["shed"] = [{"id": "field_hive", "run": 2}, {"id": "nope"}]
	var n := Nursery.from_dict(d, f.items)
	t.eq([n.gear.size(), n.shed], [0, [{"id": "field_jar"}, {"id": "field_hive", "run": 2}]], "压在作物上的水缸收着")
