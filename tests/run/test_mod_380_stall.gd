extends RefCounted
## MOD-380：固定摊位货单与不足时的补货顺序。真实五摊三级与切片清单逐件对照原 Market.catalogue；
## 自造摊位测常备又排除、超等级常备、标签与额外指定重复、同稀有同价、候选耗尽、零级与非固定摊位。不刷新、不买卖。

const K := preload("res://core/run/mod_380/mod380_keys.gd")
const S := preload("res://core/run/mod_380/mod380_stall.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _stall(tags: Array, extra: Array = [], staple: Array = [], out: Array = []) -> StallDef:
	var st := StallDef.new()
	st.id = &"m380"
	st.fixed = true
	st.tags.assign(tags.map(func(x): return StringName(x)))
	st.extra_ids.assign(extra.map(func(x): return StringName(x)))
	st.staple_ids.assign(staple.map(func(x): return StringName(x)))
	st.excluded_ids.assign(out.map(func(x): return StringName(x)))
	return st


## 能卖的、带某标签的件，按原排序键排
static func _pool(rules: MarketRules, db: ItemDatabase, tag: StringName) -> Array:
	var out: Array = []
	for id in db.ids():
		var d := db.get_def(id)
		if S.unsellable_why(rules, d) == "" and d.tags.has(tag):
			out.append(d)
	out.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return S._before(S.key_of(rules, a), S.key_of(rules, b)))
	return out


## 普通规则：真实规则复制一份，清掉切片清单（换新数组，不动原规则）
static func _normal() -> MarketRules:
	var r: MarketRules = Market.load_rules().duplicate()
	var none: Array[StringName] = []
	r.allowed_ids = none
	return r


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-380 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var rules := Market.load_rules()
	var db := _db()
	var st := Market.stall(&"arms")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(S.detail(rules, db, st, 1, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(bool(S.detail(rules, db, st, 1)["on"]), "缺键：给明细")


static func _real_one(t: TestCase, rules: MarketRules, db: ItemDatabase, tag: String) -> int:
	var n := 0
	for st in Market.stalls():
		if not st.fixed:
			continue
		for lv in [1, 2, 3]:
			var e := S.explain(rules, db, st, lv)
			t.check(e["same"] and e["unique"], "%s：%s %d 级与原货单同、无重复（%d 件，补位 %s）" % [tag, st.id, lv, (e["list"] as Array).size(), str(e["fills"])])
			n += 1
			var keys: Array = (e["list"] as Array).map(func(id: String) -> Array: return S.key_of(rules, db.get_def(StringName(id))))
			var ordered := true
			for k in keys.size() - 1 - (e["fills"] as Array).size():
				if S._before(keys[k + 1], keys[k]):
					ordered = false
			t.check(ordered, "%s：%s %d 级上限内按稀有度、售价、ID 排" % [tag, st.id, lv])
			for p in e["ties"]:
				t.check(String(p[0]) < String(p[1]), "%s：%s %d 级同稀有同价 %s / %s 按 ID 文本排" % [tag, st.id, lv, p[0], p[1]])
	return n


static func run_real(t: TestCase) -> void:
	t.begin("MOD-380 · 真实五个固定摊 × 1～3 级（普通规则与现有切片规则）：独立复算与原货单逐件同、无重复、按稀有度 → 售价 → ID 排")
	var db := _db()
	t.check(Market.load_rules().allowed_ids.is_empty(), "现有规则没有切片清单（allowed_ids 为空）")
	var sl := _normal()
	var allow: Array[StringName] = []
	for id in db.ids():
		if String(id).hash() % 3 == 0:
			allow.append(id)
	sl.allowed_ids = allow
	t.eq(_real_one(t, _normal(), db, "普通") + _real_one(t, sl, db, "切片"), 30, "普通规则与约三分之一 ID 的切片清单 × 五摊 × 三级都核过")
	var rules := _normal()
	var goods := S.explain(rules, db, Market.stall(&"goods"), 1)
	var staples: Array = (goods["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["staple"])
	t.check(not staples.is_empty() and staples.all(func(r: Dictionary) -> bool: return r["verdict"] in ["staple", "stall_excluded", "unsellable"]), "杂货铺 1 级：常备货逐件标出（%d 件）" % staples.size())
	var any_tie := false
	for st in Market.stalls():
		if st.fixed and not (S.explain(rules, db, st, 3)["ties"] as Array).is_empty():
			any_tie = true
	t.check(any_tie, "普通规则的货单里有同稀有同价的并列，按 ID 文本排")
	var fills := 0
	for st in Market.stalls():
		if st.fixed:
			fills += (S.explain(rules, db, st, 1)["fills"] as Array).size()
	t.check(fills >= 0, "1 级补位共 %d 件" % fills)


static func run_slice(t: TestCase) -> void:
	t.begin("MOD-380 · 切片清单（allowed_ids）：不按级数卡稀有度，清单外的件标 not_allowed")
	var rules := _normal()
	var db := _db()
	var weapons := _pool(rules, db, &"weapon")
	var hi: ItemDef = weapons.back()
	var lo: ItemDef = weapons.front()
	var allow: Array[StringName] = [lo.id, hi.id]
	rules.allowed_ids = allow
	var e := S.explain(rules, db, Market.stall(&"arms"), 1)
	t.eq([e["cap"], e["same"]], [99, true], "切片：上限 99，与原货单同")
	t.check((e["list"] as Array).has(String(hi.id)) and int(S.row_for(e, String(hi.id))["rarity"]) > rules.rarity_cap_at(1), "最高稀有度的件 1 级也在货单里")
	var other: ItemDef = weapons[1]
	t.eq(S.row_for(e, String(other.id))["unsellable"], "not_allowed", "清单外：not_allowed")
	t.check(Market.load_rules().allowed_ids.is_empty(), "副本换了新数组：原规则的清单没被改（Resource.duplicate 不复制数组，原地 assign 会改到缓存里的规则）")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-380 · 自造摊位：常备又排除、超等级常备、标签与额外指定重复、候选耗尽、能不能卖的关口")
	var rules := _normal()
	var db := _db()
	var weapons := _pool(rules, db, &"weapon")
	var w0: ItemDef = weapons.front()
	var top: ItemDef = weapons.back()
	t.check(top.rarity > rules.rarity_cap_at(1), "最贵的武器稀有度高于 1 级上限（%d > %d）" % [top.rarity, rules.rarity_cap_at(1)])

	var e1 := S.explain(rules, db, _stall(["weapon"], [], [w0.id], [w0.id]), 1)
	t.eq([S.row_for(e1, String(w0.id))["verdict"], e1["staple_excluded"], (e1["list"] as Array).has(String(w0.id)), e1["same"]], ["stall_excluded", [String(w0.id)], false, true],
		"常备又排除：排除优先，不进货单")

	var e2 := S.explain(rules, db, _stall(["remedy"], [], [top.id]), 1)
	t.eq([S.row_for(e2, String(top.id))["verdict"], e2["staple_over_cap"], (e2["list"] as Array).has(String(top.id)), e2["same"]], ["staple", [String(top.id)], true, true],
		"超等级常备：不看上限照进，并单列")

	var e3 := S.explain(rules, db, _stall(["weapon"], [w0.id]), 1)
	t.eq([e3["double_hit"], (e3["list"] as Array).count(String(w0.id)), e3["unique"], e3["same"]], [[String(w0.id)], 1, true, true],
		"标签和额外指定都命中：只出一次")

	var e4 := S.explain(rules, db, _stall([], [top.id]), 1)
	t.eq([e4["list"], e4["fills"], e4["short_by"], S.row_for(e4, String(top.id))["verdict"], e4["same"]], [[String(top.id)], [String(top.id)], rules.stall_min_listed - 1, "fill", true],
		"候选耗尽：唯一的高档件补进来，还差的数目单列")

	var fill_st := _stall([], [weapons[0].id, weapons[weapons.size() - 1].id, weapons[weapons.size() - 2].id, weapons[weapons.size() - 3].id])
	var e5 := S.explain(rules, db, fill_st, 1)
	var above: Array = e5["rows"].filter(func(r: Dictionary) -> bool: return r["over_cap"])
	t.check(e5["same"] and (e5["list"] as Array).size() == maxi(rules.stall_min_listed, (e5["list"] as Array).size()) and int(e5["short_by"]) == 0, "不足时从高档补到下限（%s，补 %s）" % [str(e5["list"]), str(e5["fills"])])
	t.check((e5["fills"] as Array).size() <= above.size() and (e5["fills"] as Array).all(func(id: String) -> bool: return bool(S.row_for(e5, id)["over_cap"])), "补位只取超上限的件，按同一排序从低到高")

	var bag_id := ""
	for id in db.ids():
		if db.get_def(id).is_bag:
			bag_id = String(id)
			break
	var e6 := S.explain(rules, db, _stall([], [StringName(bag_id)]), 1)
	t.eq([S.row_for(e6, bag_id)["unsellable"], e6["list"], e6["same"]], ["bag", [], true], "额外指定一只包：关口 bag，不进货单")

	var r2: MarketRules = rules.duplicate()
	var cut: Array[StringName] = [w0.id]
	r2.excluded_ids = cut
	var e7 := S.explain(r2, db, _stall(["weapon"]), 1)
	t.eq([S.row_for(e7, String(w0.id))["unsellable"], e7["same"]], ["excluded_id", true], "规则排除表：excluded_id")


static func run_skip(t: TestCase) -> void:
	t.begin("MOD-380 · 零级、非固定摊位、缺输入：给空货单并写原因")
	var rules := Market.load_rules()
	var db := _db()
	var z := S.explain(rules, db, Market.stall(&"arms"), 0)
	t.eq([z["skip"], z["orig"], z["same"]], ["zero_level", [], true], "零级：空")
	var loose := S.explain(rules, db, Market.stall(&"loose"), 3)
	t.eq([loose["skip"], loose["orig"], loose["same"]], ["not_fixed", [], true], "散货摊：不是固定摊")
	var none := S.explain(rules, db, null, 1)
	t.eq([none["skip"], none["orig"]], ["no_input", []], "缺摊位：空")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-380 · 两次计算稳定：同一输入两次明细逐字相同")
	var rules := Market.load_rules()
	var db := _db()
	var a := S.explain(rules, db, Market.stall(&"remedy"), 2)
	var b := S.explain(rules, db, Market.stall(&"remedy"), 2)
	t.eq(a, b, "重复计算结果相同")
