extends RefCounted
## MOD-382：锻造材料格共用与自动选件。宽窄格共用材料、必须换位才可满足、多件同格、同稀有并列、缺一件；
## 锁定件与配方点名的材料不进候选；与小规模全部列举对照最大可填数和稀有度合计；交换仓内顺序复测。不消耗材料、不锻造。

const K := preload("res://core/run/mod_382/mod382_keys.gd")
const M := preload("res://core/run/mod_382/mod382_match.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const T251 := preload("res://tests/meta/test_smithy_251.gd")


static func _recipe(slots: Array, inputs: Dictionary = {}) -> SmithRecipeDef:
	var r := SmithRecipeDef.new()
	r.id = &"t_m382"
	r.output = &"longsword"
	r.group = "blade"
	for s in slots:
		r.material_slots.append(s)
	r.inputs = inputs
	return r


static func _meta(db: ItemDatabase, ids: Array) -> MetaState:
	var m := T251._meta(3)
	for id in ids:
		T110._add(m, db, StringName(id))
	return m


static func _uid(m: MetaState, id: String, nth: int = 0) -> int:
	var n := 0
	for i in m.warehouse.items():
		if String((i as ItemInstance).def.id) == id:
			if n == nth:
				return (i as ItemInstance).uid
			n += 1
	return -1


static func _sound(t: TestCase, r: Dictionary, tag: String) -> void:
	t.check((r["dup"] as Array).is_empty() and (r["bad"] as Array).is_empty() and (r["used_excluded"] as Array).is_empty() and r["is_max"] and int(r["rarity_sum"]) == int(r["min_rarity"]),
		"%s：每件只用一次、都合格、不用排除件；与全部列举同为最大（%d / %d），稀有度合计也是最低（%d / %d）" % [tag, r["total"], r["max"], r["rarity_sum"], r["min_rarity"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-382 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var db := T110._db()
	var m := _meta(db, ["copper_ingot"])
	var r := _recipe([{"material": "metal", "min": 1, "count": 1}])
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.detail(m, r, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(bool(M.detail(m, r)["on"]), "缺键：给明细")


static func run_wide_narrow(t: TestCase) -> void:
	t.begin("MOD-382 · 宽窄格共用材料：门槛高的格先分、低档先用；交换仓内顺序结果形状不变")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe([{"material": "metal", "min": 1, "count": 1}, {"material": "metal", "min": 3, "count": 1}])
	t.eq(M.units_of(r), [1, 0], "位顺序：窄格（≥3）在前")
	var m := _meta(db, ["pale_shard", "copper_ingot", "mithril_ingot"])
	var rep := M.report(m, r)
	t.eq([rep["rows"][0]["got"], rep["rows"][1]["got"]], [[_uid(m, "copper_ingot")], [_uid(m, "mithril_ingot")]], "宽格用铜锭、窄格用秘银锭，白碎片留着")
	t.eq([rep["rows"][0]["alone"], rep["rows"][1]["alone"], rep["rows"][0]["gap"], rep["rows"][1]["gap"]], [1, 1, 0, 0], "单格最多能填与缺口")
	t.eq((rep["rows"][1]["cands"] as Array).map(func(c: Array) -> int: return int(c[1])), [4, 3], "窄格的候选按仓内次序列出稀有度（4、3）")
	_sound(t, rep, "宽窄共用")
	var back := M.report(_meta(db, ["mithril_ingot", "copper_ingot", "pale_shard"]), r)
	t.eq(M.shape_of(back), M.shape_of(rep), "换仓内顺序：各格分到的稀有度一样")
	_sound(t, back, "换序后")
	t.eq(m.warehouse.items().size(), 3, "没有消耗材料")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-382 · 必须换位才可满足：宽格先占了唯一够档的那件，原增广路把它挪走")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe([{"material": "metal", "min": 1, "count": 1}, {"material": "metal", "min": 3, "count": 1}])
	var m := _meta(db, ["mithril_ingot", "copper_ingot"])
	var insts: Array = m.warehouse.items()
	var a := M.assign_with(r, insts, [0, 1])
	t.eq([a["filled"], a["swaps"]], [2, 1], "宽格在前、按仓内顺序：秘银锭先给了宽格，窄格来时换位一次，两格都满")
	t.eq(a["got"], [[_uid(m, "copper_ingot")], [_uid(m, "mithril_ingot")]], "换位后：宽格铜锭、窄格秘银锭")
	var host := M.report(m, r)
	t.eq([host["total"], host["max"]], [2, 2], "原顺序（窄格在前、低档先）不用换位也满")
	t.check(int(M.assign_with(r, insts, [1, 0])["swaps"]) == 0, "窄格在前：不换位")
	var only := _meta(db, ["mithril_ingot"])
	var o := M.report(only, r)
	t.eq([o["total"], o["max"], o["rows"][0]["gap"], o["rows"][1]["gap"], o["rows"][0]["alone"]], [1, 1, 1, 0, 1], "只有一件够档：给窄格，宽格缺 1（单看宽格能填 1）")


static func run_multi(t: TestCase) -> void:
	t.begin("MOD-382 · 多件同格、同稀有并列：低档先用，同档按仓内次序；换序只换 UID 不换稀有度")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe([{"material": "bone", "min": 1, "count": 3}])
	var m := _meta(db, ["bone_dice", "beast_claw", "antler", "beast_fang"])
	var rep := M.report(m, r)
	t.eq(rep["rows"][0]["rarities"], [2, 1, 1], "×3 的格分到兽爪、鹿角、兽牙（按仓内次序列；骨骰 3 档留着）")
	t.check(not (rep["rows"][0]["got"] as Array).has(_uid(m, "bone_dice")), "最高档没用")
	_sound(t, rep, "多件同格")
	var tie := _recipe([{"material": "bone", "min": 1, "count": 1}])
	var m1 := _meta(db, ["antler", "beast_fang"])
	var m2 := _meta(db, ["beast_fang", "antler"])
	var p1 := M.report(m1, tie)
	var p2 := M.report(m2, tie)
	t.eq([p1["rows"][0]["got"], p2["rows"][0]["got"]], [[_uid(m1, "antler")], [_uid(m2, "beast_fang")]], "同稀有并列：取仓内靠前的那件")
	t.eq(M.shape_of(p1), M.shape_of(p2), "换序：稀有度相同")


static func run_short(t: TestCase) -> void:
	t.begin("MOD-382 · 缺一件、锁定件、点名材料、独一件：缺口、排除原因与最大可填数")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var r := _recipe([{"material": "metal", "min": 3, "count": 2}])
	var m := _meta(db, ["mithril_ingot", "copper_ingot"])
	var rep := M.report(m, r)
	t.eq([rep["total"], rep["need"], rep["max"], rep["rows"][0]["gap"], rep["rows"][0]["alone"]], [1, 2, 1, 1, 1], "要两件 ≥3 只有一件：分到 1，缺 1，全部列举也只能 1")
	_sound(t, rep, "缺一件")

	var r2 := _recipe([{"material": "metal", "min": 2, "count": 2}], {"steel_ingot": 1})
	var m2 := _meta(db, ["steel_ingot", "silver_ingot", "mithril_ingot", "mithril_ingot"])
	var locked := m2.warehouse.get_item(_uid(m2, "mithril_ingot", 0))
	locked.set_locked(true)
	var rep2 := M.report(m2, r2)
	t.eq(rep2["excluded"], [[_uid(m2, "steel_ingot"), "named"], [locked.uid, "locked"]], "点名的钢锭、锁着的秘银锭不进候选")
	t.eq(rep2["rows"][0]["got"], [_uid(m2, "silver_ingot"), _uid(m2, "mithril_ingot", 1)], "格里用银锭和没锁的那块秘银锭")
	_sound(t, rep2, "锁定与点名")
	t.check(locked.is_locked_by_player() and m2.warehouse.items().size() == 4, "锁照旧、一件没少")

	var uniq := ""
	for id in db.ids():
		var d := db.get_def(id)
		if d.is_unique() and d.tags.has(&"material"):
			uniq = String(id)
			break
	if uniq == "":
		t.check(true, "没有带素材标签的独一件：跳过")
	else:
		var d := db.get_def(StringName(uniq))
		var r3 := _recipe([{"material": String(d.material), "min": 0, "count": 1}])
		var rep3 := M.report(_meta(db, [uniq]), r3)
		t.eq([rep3["total"], rep3["rows"][0]["alone"]], [0, 0], "独一件 %s 不顶任何格" % uniq)


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-382 · 空仓库、零件数格、全部列举上限")
	var db := T110._db()
	var r := _recipe([{"material": "metal", "min": 1, "count": 0}, {"material": "bone", "min": 1, "count": 1}])
	var rep := M.report(_meta(db, []), r)
	t.eq([rep["need"], rep["total"], rep["max"], rep["rows"][0]["gap"], rep["rows"][1]["gap"]], [1, 0, 0, 0, 1], "零件数格不出位；空仓库缺 1")
	var big := _recipe([{"material": "bone", "min": 0, "count": 9}])
	var rb := M.report(_meta(db, ["antler"]), big)
	t.eq([rb["too_big"], rb["is_max"], rb["total"]], [true, true, 1], "位数超过全部列举上限：单列 too_big，不比较")
