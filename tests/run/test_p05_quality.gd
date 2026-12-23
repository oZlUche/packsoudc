## P05-2 品质（Q48）：新品质只记打造结果，编译不再按品质加数；旧品质（P05 之前打出的、没有版本标记的）照原样享倍率，
## 旧档读写不写回标记；旧品质不能再做新加工（不叠加）；铁匠铺按开关决定打出哪一种；导入拦非法开关
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const T251 := preload("res://tests/meta/test_smithy_251.gd")
const T279R := preload("res://tests/meta/test_anvil_recipes_279.gd")
const SAVES := "res://tests/fixtures/saves/2026-12-14-p05-"


static func _db() -> ItemDatabase:
	return T110._db()


static func _inst(db: ItemDatabase, id: StringName, q: int, new_kind: bool) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), 0)
	if new_kind:
		inst.set_new_quality(q)
	else:
		inst.set_quality(q)
	return inst


static func _compiled(inst: ItemInstance) -> CompiledItem:
	var board := GridInventory.new(Vector2i(6, 6), 0, false)
	board.place(inst, Vector2i.ZERO, 0)
	return BattleCompiler.compile_board(board).item_of(inst.uid)


## 一件编译后能比较的全部数：各属性合计 + 每条规则每个效果的个数
static func _sig(item: CompiledItem) -> String:
	var parts: Array[String] = []
	for key in [BattleStats.DAMAGE, BattleStats.BLOCK, BattleStats.MAX_ARMOR, BattleStats.CRIT_CHANCE]:
		parts.append("%s=%d" % [key, item.stats.total_of(key)])
	for r in item.rules:
		for e in (r as AbilityRule).effects:
			if e is ApplyStatus:
				parts.append("st%d" % (e as ApplyStatus).stacks)
			elif e is ShiftAxis:
				parts.append("ax%d" % (e as ShiftAxis).delta)
			elif e is DealDamage:
				parts.append("dd%s" % (e as DealDamage).amount)
			elif e is PrimeNextHit:
				parts.append("pn%s" % (e as PrimeNextHit).amount)
	return ",".join(parts)


static func run_marker(t: TestCase) -> void:
	t.begin("P05-2 · 新品质的版本标记：写了才算新品质；0 档两个键都不写；存档往返还是整数")
	ItemInstance.reset_uid_counter()
	var db := _db()
	var old := _inst(db, &"broadsword", 2, false)
	t.check(old.legacy_quality(), "没有标记的品质是旧品质")
	t.eq(old.quality_power(), 2, "旧品质编译按 2 档加数")
	var fresh := _inst(db, &"broadsword", 2, true)
	t.check(not fresh.legacy_quality(), "有标记的不是旧品质")
	t.eq(fresh.quality(), 2, "新品质还记着 2 档（打造结果）")
	t.eq(fresh.quality_power(), 0, "新品质编译不加数")
	t.eq(int(fresh.state[ItemInstance.QUALITY_V_KEY]), ItemInstance.QUALITY_V_NEW, "标记 = 2")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(fresh.to_dict())), db)
	t.eq(typeof(back.state[ItemInstance.QUALITY_V_KEY]), TYPE_INT, "存档往返：标记还是整数")
	t.eq(JSON.stringify(back.state), JSON.stringify(fresh.state), "存档往返：字段逐字相同")
	var zero := _inst(db, &"broadsword", 0, true)
	t.check(not zero.state.has(ItemInstance.QUALITY_KEY) and not zero.state.has(ItemInstance.QUALITY_V_KEY), "新品质 0 档不写键")
	t.check(not _inst(db, &"broadsword", 0, false).legacy_quality(), "没有品质的不是旧品质")


static func run_compile(t: TestCase) -> void:
	t.begin("P05-2 · 编译：新品质 1、2 档和 0 档逐项相同（属性、规则个数）；旧品质照 279 的数")
	var db := _db()
	for id in [&"steel_broadsword", &"bone_battle_axe", &"club", &"bonefang_dagger", &"round_shield", &"leather_armor", &"meteor_maul"]:
		if db.get_def(id) == null:
			t.check(false, "%s 在道具库里" % id)
			continue
		var base := _sig(_compiled(_inst(db, id, 0, false)))
		for q in [1, 2]:
			t.eq(_sig(_compiled(_inst(db, id, q, true))), base, "%s 新品质 %d 档 = 0 档" % [id, q])
		t.check(_sig(_compiled(_inst(db, id, 2, false))) != base, "%s 旧品质 2 档和 0 档不同（还享倍率）" % id)
	var b := _compiled(_inst(db, &"steel_broadsword", 2, false))
	t.check(is_equal_approx(StatMath.to_float(b.stats.total_of(BattleStats.DAMAGE)), 15.6), "旧品质钢阔剑 2 档伤害仍是 15.6")
	var def_rule := BattleCompiler.profile_of(db.get_def(&"steel_broadsword"), false).rules[0] as AbilityRule
	t.eq((def_rule.effects[1] as DealDamage).amount, 6.0, "共享定义不碰")


static func run_battle(t: TestCase) -> void:
	t.begin("P05-2 · 实战：同定义、同布局、同词条，新品质 2 档和 0 档打出逐事件相同的一场；旧品质 2 档打得不一样")
	var db := _db()
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(400.0)
	var foe := BattleCompiler.compile(null, foe_in)
	var logs := {}
	for kind in ["q0", "new2", "old2"]:
		ItemInstance.reset_uid_counter()
		var board := GridInventory.new(Vector2i(6, 6), 0, false)
		var sword := _inst(db, &"steel_broadsword", 0 if kind == "q0" else 2, kind == "new2")
		var shield := _inst(db, &"round_shield", 0 if kind == "q0" else 2, kind == "new2")
		shield.state[ItemAffixes.KEY] = {"v": 1, "src": "search", "slots": 1, "rolls": [{"id": "flat", "value": 1}]}
		board.place(sword, Vector2i.ZERO, 0)
		board.place(shield, Vector2i(4, 0), 0)
		var me := BattleCompiler.compile_board(board, CombatantBaseline.with_hp(400.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var res := BattleSim.run(me, foe, rng, 12.0)
		var lines: Array[String] = []
		for ev in res.log:
			var e := ev as BattleEvent
			lines.append("%d:%s:%d:%s" % [e.time, e.name, e.side, JSON.stringify(e.payload)])
		logs[kind] = "\n".join(lines)
		t.check(not lines.is_empty(), "%s 打出了事件" % kind)
	t.eq(logs["new2"], logs["q0"], "新品质 2 档 = 0 档，逐事件相同")
	t.check(logs["old2"] != logs["q0"], "旧品质 2 档和 0 档打得不一样")


static func run_forge_switch(t: TestCase) -> void:
	t.begin("P05-2 / P05-3c D1 · 铁匠铺品质开关：legacy 照旧打出旧品质；p05 只对标准制作清单里开放的配方打出新品质（编译不加数），清单外保留旧品质；关回 legacy 不改已经打出的")
	var real := ItemAffixes.rules()
	t.eq(ItemAffixes.quality_mode(real), ItemAffixes.QUALITY_P05, "正式规则表现在是 p05（D1：随白绿标准制作按开放范围启用）")
	var db := _db()
	var short_rec: SmithRecipeDef = null
	for rec in SmithRecipeDef.load_all():
		if rec.id == &"smith_shortsword":
			short_rec = rec
	t.check(short_rec != null and StandardCraft.listed(short_rec, db), "短剑在标准制作清单里")
	t.check(not StandardCraft.listed(T279R.bone_broadsword(), db), "骨钢阔剑（测试配方）不在清单里")
	var made := {}
	for mode in [ItemAffixes.QUALITY_LEGACY, ItemAffixes.QUALITY_P05]:
		ItemInstance.reset_uid_counter()
		var r := real.duplicate(true)
		r["quality_mode"] = mode
		ItemAffixes.set_rules_for_test(r)
		var m := T251._meta(1)
		m.funds = 1000
		T110._add(m, db, &"broadsword")
		T110._add(m, db, &"beast_claw")     # 骨、蓝：比要求的绿高一档
		made[mode] = Smithy.forge(m, T279R.bone_broadsword(), db)
		var m2 := T251._meta(1)
		m2.funds = 1000
		for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
			T110._add(m2, db, id)
		for v in m2.warehouse.items():
			if (v as ItemInstance).def.id == &"hardwood_plank":
				(v as ItemInstance).set_quality(1)     # 点名件带旧品质 1（原路的品质来源）
		made["short_" + mode] = Smithy.forge(m2, short_rec, db)
	var a := made[ItemAffixes.QUALITY_LEGACY] as ItemInstance
	var b := made[ItemAffixes.QUALITY_P05] as ItemInstance
	var sa := made["short_" + ItemAffixes.QUALITY_LEGACY] as ItemInstance
	var sb := made["short_" + ItemAffixes.QUALITY_P05] as ItemInstance
	t.check(a != null and b != null and sa != null and sb != null, "两种开关、两张配方都打得出")
	if a == null or b == null or sa == null or sb == null:
		ItemAffixes.set_rules_for_test(real)
		return
	t.eq(a.quality(), 1, "legacy：高一档料 → 1 档")
	t.check(a.legacy_quality(), "legacy：打出旧品质（享倍率）")
	t.check(b.quality() == 1 and b.legacy_quality(), "p05 · 清单外：照旧打出旧品质（保留未开放路径的原收益）")
	t.check(sa.quality() == 1 and sa.legacy_quality(), "legacy · 短剑：旧品质")
	t.eq(sb.quality(), 1, "p05 · 短剑：同样记 1 档打造结果")
	t.check(not sb.legacy_quality() and sb.quality_power() == 0, "p05 · 短剑：新品质，编译不加数")
	t.eq(_sig(_compiled(sb)), _sig(_compiled(_inst(db, sb.def.id, 0, false))), "p05 · 短剑和 0 档编译相同")
	var back := real.duplicate(true)
	back["quality_mode"] = ItemAffixes.QUALITY_LEGACY
	ItemAffixes.set_rules_for_test(back)
	t.check(not sb.legacy_quality() and sb.quality_power() == 0, "开关关回 legacy 后，已经打出的新品质还是新品质")
	t.eq(_sig(_compiled(sb)), _sig(_compiled(_inst(db, sb.def.id, 0, false))), "关回 legacy：短剑编译不变（不重解释）")
	t.eq(a.quality_power(), 1, "关回 legacy：旧品质件照旧加数")
	ItemAffixes.set_rules_for_test(real)


static func run_compat(t: TestCase) -> void:
	t.begin("P05-2 · 不叠加：旧品质不能再做新加工（给理由）；新品质和没有品质的可以")
	var db := _db()
	t.check(ItemAffixes.compat_problem(_inst(db, &"broadsword", 1, false)).contains("旧品质"), "旧品质 1 档：拦下，理由提旧品质")
	t.eq(ItemAffixes.compat_problem(_inst(db, &"broadsword", 2, true)), "", "新品质：不拦")
	t.eq(ItemAffixes.compat_problem(_inst(db, &"broadsword", 0, false)), "", "没有品质：不拦")
	t.check(not ItemAffixes.compat_problem(null).is_empty(), "空的：给理由")


static func run_samples(t: TestCase) -> void:
	t.begin("P05-2 · 旧档：P05-0 样本读两次写两次，旧品质照原样（没有标记、照旧加数），不写回新标记")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	for name in ["warehouse", "full", "settle_full"]:
		var text := FileAccess.get_file_as_string(SAVES + name + "/meta.json")
		var m := MetaSave.from_text(text, c.items, c.meta_rules, [])
		t.not_null(m, "%s 读回" % name)
		if m == null:
			continue
		var m2 := MetaSave.from_text(MetaSave.to_text(m), c.items, c.meta_rules, [])
		t.check(not MetaSave.to_text(m2).contains(ItemInstance.QUALITY_V_KEY), "%s 写两次都没有新品质标记" % name)
		var legacy := m2.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.quality() > 0)
		t.check(not legacy.is_empty(), "%s 里有旧品质" % name)
		for inst in legacy:
			var it := inst as ItemInstance
			t.check(it.legacy_quality() and it.quality_power() == it.quality(), "%s：%s 旧品质照旧加 %d 档" % [name, it.def.id, it.quality()])


static func run_import(t: TestCase) -> void:
	t.begin("P05-2 · 导入：quality_mode 只认 legacy / p05")
	for pair in [["legacy", true], ["p05", true], ["auto", false], [1, false]]:
		var r := ItemAffixes.rules().duplicate(true)
		r["quality_mode"] = pair[0]
		var report := ImportReport.new()
		ContentImporter._validate_affix_sources(report, r)
		t.eq(report.errors.is_empty(), bool(pair[1]), "quality_mode = %s %s" % [JSON.stringify(pair[0]), "通过" if pair[1] else "被拦"])


static func run_price(t: TestCase) -> void:
	t.begin("P05-2 · 价格只看本体：旧品质、新品质、词条、临时赐福层都不抬卖价和炼化尘值")
	var db := _db()
	var plain := _inst(db, &"round_shield", 0, false)
	var base_sell := MetaState.sell_price_of(plain)
	var base_dust := Alchemy.dust_value_of(plain)
	var marked := _inst(db, &"round_shield", 0, false)
	marked.state[TempLayers.MARK_KEY] = {"layer": "earth_guard"}
	var affixed := _inst(db, &"round_shield", 0, false)
	affixed.state[ItemAffixes.KEY] = {"v": 1, "src": "search", "slots": 1, "rolls": [{"id": "flat", "value": 3}]}
	var cases := {"旧品质 2 档": _inst(db, &"round_shield", 2, false), "新品质 2 档": _inst(db, &"round_shield", 2, true),
		"带词条": affixed, "挂临时层": marked}
	for k in cases:
		t.eq(MetaState.sell_price_of(cases[k]), base_sell, "%s 卖价 = 本体 %d" % [k, base_sell])
		t.eq(Alchemy.dust_value_of(cases[k]), base_dust, "%s 尘值 = 本体 %d" % [k, base_dust])
