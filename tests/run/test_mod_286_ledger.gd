extends RefCounted
## MOD-286：装备属性乘算、加算与显示取整。手算样例（正负相抵、低于 −100%、非整数、读缓存后追加、克隆后分改、换序、显示取整不回写）；
## 真包体加成（军用行囊、腰包、镶钉挎包）编译后的属性与账本逐键相同。

const K := preload("res://core/run/mod_286/mod286_keys.gd")
const M := preload("res://core/run/mod_286/mod286_ledger.gd")
const ONE := StatMath.ONE


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-286 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 2}) == {"on": false, "why": "bad_value"}, "数字：只停这一项")
	var l := M.new(StatValue.new(10 * ONE))
	l.add_flat(3 * ONE)
	t.check(l.detail({K.KEY: false}) == {"on": false, "why": "set"} and l.value.total() == 13 * ONE, "关了只给开关结果，实际终值照算")


static func run_hand(t: TestCase) -> void:
	t.begin("MOD-286 · 手算：乘区合计、下限、后加固定值、显示整数")
	var l := M.new(StatValue.new(10 * ONE))
	l.add_percent(25.0, "a")
	l.add_percent(-10.0, "b")
	l.add_flat(3 * ONE, "c")
	var d := l.detail()
	t.eq([d["percent_sum"], d["factor"], d["scaled"], d["flat_sum"], d["total"], d["shown"]], [1500, 11500, 115000, 30000, 145000, 15], "10 × (1 + 25% − 10%) + 3 = 14.5 → 显示 15")
	t.check(d["matches"], "与真 StatValue 对账")
	var z := M.new(StatValue.new(8 * ONE))
	z.add_percent(20.0)
	z.add_percent(-20.0)
	t.eq([z.detail()["factor"], z.detail()["total"]], [ONE, 8 * ONE], "正负相抵：系数 1")
	var low := M.new(StatValue.new(10 * ONE))
	low.add_percent(-150.0)
	low.add_flat(2 * ONE)
	var dl := low.detail()
	t.eq([dl["factor_raw"], dl["factor"], dl["floored"], dl["scaled"], dl["total"]], [-5000, 0, true, 0, 2 * ONE], "低于 −100%：钳到 0，后加的 2 照加")
	var odd := M.new(StatValue.new(StatMath.from_float(7.3)))
	odd.add_percent(33.0)
	odd.add_flat(StatMath.from_float(0.05))
	var dodd := odd.detail()
	t.eq([dodd["scaled"], dodd["total"], dodd["shown"]], [StatMath.mul(73000, 13300), StatMath.mul(73000, 13300) + 500, 10], "非整数：7.3 × 1.33 + 0.05 = 9.759 → 显示 10")
	t.check(dodd["matches"], "对账")
	var neg := M.new(StatValue.new(-3 * ONE))
	neg.add_percent(50.0)
	t.eq([neg.detail()["total"], neg.detail()["shown"]], [-45000, -5], "负的基础值：−4.5 → 显示 −5（原取整往远离 0）")


static func run_cache_clone(t: TestCase) -> void:
	t.begin("MOD-286 · 读缓存后追加、克隆后分改、换序不变、显示取整不回写")
	var l := M.new(StatValue.new(12 * ONE))
	l.add_percent(10.0)
	var first := l.value.total()
	l.add_flat(ONE)
	t.eq([first, l.value.total(), l.detail()["matches"]], [132000, 142000, true], "读过缓存再追加：重算且对账")
	var c := l.clone()
	c.add_percent(50.0)
	t.eq([l.value.total(), c.value.total(), l.rows.size(), c.rows.size()], [142000, 202000, 2, 3], "克隆后分改：原份不动")
	t.check(c.detail()["matches"] and l.detail()["matches"], "两份各自对账")
	var mods := [["p", 25.0], ["p", -40.0], ["f", 2 * ONE], ["p", 7.5], ["f", -ONE], ["x", 1250]]
	var totals := {}
	for perm in [[0, 1, 2, 3, 4, 5], [5, 4, 3, 2, 1, 0], [2, 0, 4, 1, 5, 3], [3, 5, 0, 2, 1, 4]]:
		var p := M.new(StatValue.new(StatMath.from_float(9.9)))
		for i in perm:
			var m: Array = mods[i]
			if m[0] == "p":
				p.add_percent(float(m[1]))
			elif m[0] == "f":
				p.add_flat(int(m[1]))
			else:
				p.add_percent_fixed(int(m[1]))
		totals[p.value.total()] = true
		if not p.detail()["matches"]:
			totals["bad"] = true
	t.eq(totals.size(), 1, "四种次序：同一终值且都对账")
	var s := M.new(StatValue.new(StatMath.from_float(2.5)))
	var before := s.value.total()
	var shown := s.value.total_int()
	t.eq([shown, s.value.total(), s.detail()["total"]], [3, before, before], "显示取整 3，计算仍是 2.5")
	var zero := StatModifier.make(&"damage", StatModifier.Mode.MULT, 0.0)
	s.add_mod(zero)
	t.eq([s.rows.back()["kind"], s.value.total()], ["skip", before], "数为 0 的修正：原 apply_to 不施加，记一行 skip")


static func _bag_case(db: ItemDatabase, bag_id: StringName) -> Dictionary:
	var bag := db.get_def(bag_id)
	for id in db.ids():
		var def := db.get_def(id)
		if def == null or def.is_bag or not bag.bag_targets(def) or BattleCompiler.profile_of(def, false) == null:
			continue
		var g := GridInventory.new(Vector2i(8, 6), 1, true)
		var b := ItemInstance.create(bag, 0)
		if not g.place(b, Vector2i(0, 0), 0):
			return {}
		for rot in [0, 1]:
			for y in 6:
				for x in 8:
					var it := ItemInstance.create(def, rot)
					if g.can_place_item(it, Vector2i(x, y), rot) and g.place(it, Vector2i(x, y), rot):
						if BattleCompiler.bag_fx_of(g, it.uid) == bag:
							return {"board": g, "item": it, "bag": bag}
						g.remove(it.uid)
	return {}


static func run_real(t: TestCase) -> void:
	t.begin("MOD-286 · 真包体加成：编译后每个属性与账本（同一份基础值 + 同一批 StatModifier）相同")
	var db := _db()
	var checked := 0
	var bad := 0
	var stats_seen := {}
	for bag_id in [&"war_pack", &"fanny_pack", &"studded_satchel"]:
		var cs := _bag_case(db, bag_id)
		t.check(not cs.is_empty(), "%s：找到一件对口的道具" % bag_id)
		if cs.is_empty():
			continue
		var spec := BattleCompiler.compile(cs["board"])
		var compiled: CompiledItem = null
		for ci in spec.items:
			if ci.source_uid == (cs["item"] as ItemInstance).uid:
				compiled = ci
		t.not_null(compiled, "%s：编译里有这件" % bag_id)
		if compiled == null:
			continue
		var set_ := StatSet.new()
		BattleCompiler.profile_of((cs["item"] as ItemInstance).def, false).seed_stats(set_)
		BattleCompiler.quality_stats(set_, BattleCompiler.profile_of((cs["item"] as ItemInstance).def, false), (cs["item"] as ItemInstance).quality())
		var ledgers := {}
		for mod in (cs["bag"] as ItemDef).bag_mods:
			var m := mod as StatModifier
			if not ledgers.has(m.stat):
				ledgers[m.stat] = M.adopt(set_.ensure(m.stat))
			(ledgers[m.stat] as Mod286Ledger).add_mod(m, 1, String(bag_id))
			stats_seen[m.stat] = true
		for key in ledgers:
			checked += 1
			var d := (ledgers[key] as Mod286Ledger).detail()
			if not d["matches"] or int(d["total"]) != compiled.stats.total_of(key):
				bad += 1
	t.check(checked >= 4, "核对了 %d 个属性（%s）" % [checked, str(stats_seen.keys())])
	t.eq(bad, 0, "账本终值 = 编译值，且对账")
