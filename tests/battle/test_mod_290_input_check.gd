## MOD-290：战斗诊断输入的双侧还原核对（只读）。真实编译的双方（六类场景 + 四位主神金样局）编解后逐项一样、各打一场逐事件一样；
## 同一规则实例多处引用与内容相同的独立实例分开核；连结、装载、免疫、套装、属性加算 / 乘算改一处都报得出第一处；
## 诊断包漏规则、错索引、错侧、外来构建、解了再编不一致都报得出，核对前后包和规则表不动
extends RefCounted

const C := preload("res://core/run/mod_290/mod290_input_check.gd")
const Diag := preload("res://tests/battle/test_diag_pack.gd")
const Gold := preload("res://tests/battle/test_compile_golden.gd")


static func _decode_pair(a: CombatantSpec, b: CombatantSpec) -> Array[CombatantSpec]:
	var rules: Array[AbilityRule] = []
	var index := {}
	var sides := [BattleInputCodec.encode(a, rules, index), BattleInputCodec.encode(b, rules, index)]
	return [BattleInputCodec.decode(sides[0], rules), BattleInputCodec.decode(sides[1], rules)] as Array[CombatantSpec]


static func _pack(a: CombatantSpec, b: CombatantSpec, s: int) -> BattleDiagPack:
	var rng := Diag._rng(s)
	return BattleDiagPack.capture(a, b, rng, 30.0, null, ExperimentManifest.stamp({"battle_id": "mod290:%d" % s}, ExperimentManifest.SYNTHETIC))


## 包的全部内容（两方 + 规则表按内容）：核对前后比
static func _pack_print(p: BattleDiagPack) -> String:
	var prints: Array = []
	for r in p.rules:
		prints.append(C.fingerprint(r) if r != null else "<null>")
	return JSON.stringify([JSON.from_native(p.sides), prints, p.meta, p.rng_seed, p.rng_state], "", true)


static func _rule_with_items(spec: CombatantSpec) -> Array:
	var out: Array = []
	for i in spec.items.size():
		if not spec.items[i].rules.is_empty():
			out.append(i)
	return out


static func run_real_sides(t: TestCase) -> void:
	t.begin("MOD-290 · 真实双方：六类场景和四位主神金样局，编解后逐项一样；原来和还原的各打一场逐事件一样")
	var db := Diag._items()
	var cases: Array = Diag._scenarios(db)
	var c := TestSupport.content()
	for faith in [&"brute", &"sun", &"nature", &"earth"]:
		var run := Gold._run_for(c, faith as StringName)
		if run == null:
			t.check(false, "%s：开局" % faith)
			continue
		cases.append(["金样 %s" % faith, run.compile_player(), Diag._foe(db)])
	var with_sets := 0
	var with_loaded := 0
	var with_immune := 0
	var k := 0
	for sc in cases:
		k += 1
		var a: CombatantSpec = sc[1]
		var b: CombatantSpec = sc[2]
		with_sets += 1 if not a.set_rules.is_empty() else 0
		with_immune += 1 if not a.immune_buffs.is_empty() else 0
		for it in a.items:
			with_loaded += 1 if not it.loaded.is_empty() else 0
		var r := C.check_specs(a, b)
		t.eq([r["ok"], r["first"]], [true, {}], "%s：编解后逐项一样（规则表 %d 条）" % [sc[0], r["rules"]])
		var rng := Diag._rng(700 + k)
		var d := C.duel(a, b, rng.seed, rng.state, 30.0)
		t.eq([d["ok"], d["first"]], [true, {}], "%s：各打一场逐事件一样（%d 条事件）" % [sc[0], int(d["origin"]["events"])])
		var pack := _pack(a, b, 800 + k)
		var before := _pack_print(pack)
		var p := C.check_pack(pack, [a, b])
		t.eq([p["ok"], p["trusted"], p["first"]], [true, true, {}], "%s：诊断包核对通过" % sc[0])
		t.eq(_pack_print(pack), before, "%s：核对不动包和规则表" % sc[0])
		var dp := C.duel(a, b, pack.rng_seed, pack.rng_state, pack.time_limit, null, pack.specs())
		t.check(bool(dp["ok"]), "%s：包里解出来的双方打一场也一样" % sc[0])
	t.check(with_sets > 0, "覆盖到套装规则（%d 局）" % with_sets)
	t.check(with_loaded > 0, "覆盖到装载（%d 件）" % with_loaded)
	t.check(with_immune > 0, "覆盖到免疫（%d 局）" % with_immune)


static func run_shared_vs_same(t: TestCase) -> void:
	t.begin("MOD-290 · 同一规则实例多处引用与内容相同的独立实例：表里一条 / 两条；共享关系变了报 rule_share")
	var db := Diag._items()
	var a := BattleCompiler.compile_board(Diag._board(["longsword", "shortsword", "knife"], Vector2i(6, 6), db), CombatantBaseline.with_hp(100.0))
	var foe := Diag._foe(db)
	var idx := _rule_with_items(a)
	if idx.size() < 3:
		t.check(false, "三件带规则的武器（%d）" % idx.size())
		return
	var shared: AbilityRule = a.items[idx[0]].rules[0]
	a.items[idx[1]].rules[0] = shared     # 同一个实例两处引用
	a.items[idx[2]].rules[0] = shared.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as AbilityRule     # 内容一样、独立的
	var r := C.check_specs(a, foe)
	t.eq([r["ok"], r["first"]], [true, {}], "两种都还原得一样")
	var rules: Array[AbilityRule] = []
	var index := {}
	var side := BattleInputCodec.encode(a, rules, index)
	var ids := [side["items"][idx[0]]["rules"][0], side["items"][idx[1]]["rules"][0], side["items"][idx[2]]["rules"][0]]
	t.eq(ids[0], ids[1], "同一实例：表里同一条")
	t.check(ids[2] != ids[0] and C.fingerprint(rules[ids[2]]) == C.fingerprint(rules[ids[0]]), "独立实例：另一条，内容一样")
	var back := _decode_pair(a, foe)
	back[0].items[idx[1]].rules[0] = back[0].items[idx[1]].rules[0].duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as AbilityRule
	var d := C.compare_specs([a, foe] as Array[CombatantSpec], back)
	t.eq([d.get("kind"), d.get("side"), d.get("item"), d.get("rule")], [C.RULE_SHARE, 0, idx[1], 0], "同一实例被拆成两个：报第 %d 件第 0 条" % idx[1])
	back = _decode_pair(a, foe)
	back[0].items[idx[2]].rules[0] = back[0].items[idx[0]].rules[0]
	d = C.compare_specs([a, foe] as Array[CombatantSpec], back)
	t.eq([d.get("kind"), d.get("item")], [C.RULE_SHARE, idx[2]], "独立实例被并成一个：报第 %d 件" % idx[2])
	var rng := Diag._rng(31)
	t.check(bool(C.duel(a, foe, rng.seed, rng.state, 30.0)["ok"]), "共享 / 独立两种都各打一场一样")


static func run_components(t: TestCase) -> void:
	t.begin("MOD-290 · 改一处报第一处：连结、装载、免疫、套装、属性基础 / 加算 / 乘算、单位字段")
	var db := Diag._items()
	var sc: Array = Diag._scenarios(db)[4]     # 品质与耐久：法杖装晶石
	var a: CombatantSpec = sc[1]
	var foe: CombatantSpec = sc[2]
	a.immune_buffs.append(&"poison")
	var gold := Gold._run_for(TestSupport.content(), &"brute")
	var sets: Array[AbilityRule] = gold.compile_player().set_rules if gold != null else ([] as Array[AbilityRule])
	t.check(not sets.is_empty(), "蛮神金样局有套装规则（%d 条）" % sets.size())
	a.set_rules = sets
	var host := -1
	for i in a.items.size():
		if not a.items[i].loaded.is_empty():
			host = i
	t.check(host >= 0, "法杖装着晶石")
	if host < 0:
		return
	var other := 1 - host if a.items.size() > 1 else host
	a.items[other].linked_uids.append(a.items[host].source_uid)
	a.items[host].linked_uids.append(a.items[other].source_uid)
	t.eq(C.check_specs(a, foe)["first"], {}, "原样：一样")
	var cases := [
		["连结", func(s: CombatantSpec): s.items[other].linked_uids.clear(), {"kind": C.ITEM, "item": other, "field": "linked_uids"}],
		["装载", func(s: CombatantSpec): s.items[host].loaded[0]["damage"] = int(s.items[host].loaded[0]["damage"]) + 1, {"kind": C.ITEM, "item": host, "field": "loaded"}],
		["免疫", func(s: CombatantSpec): s.immune_buffs.clear(), {"kind": C.UNIT, "field": "immune_buffs"}],
		["套装漏一条", func(s: CombatantSpec): s.set_rules.remove_at(0), {"kind": C.RULE_MISSING, "field": "set_rules"}],
		["套装换内容", func(s: CombatantSpec): s.set_rules[0] = s.items[host].rules[0], {"kind": C.RULE_INDEX, "field": "set_rules", "rule": 0}],
		["属性基础", func(s: CombatantSpec): s.items[host].stats.ensure(&"damage").base += 1, {"kind": C.STAT, "item": host, "key": "damage", "part": "base"}],
		["属性加算", func(s: CombatantSpec): s.items[host].stats.ensure(&"damage").flat += 1, {"kind": C.STAT, "item": host, "key": "damage", "part": "flat"}],
		["属性乘算", func(s: CombatantSpec): s.items[host].stats.ensure(&"damage").percent += 1, {"kind": C.STAT, "item": host, "key": "damage", "part": "percent"}],
		["生命", func(s: CombatantSpec): s.max_hp += 1, {"kind": C.UNIT, "field": "max_hp"}],
		["基线乘算", func(s: CombatantSpec): s.baseline.ensure(&"max_hp").percent += 1, {"kind": C.STAT, "field": "baseline", "part": "percent"}],
	]
	for row in cases:
		var back := _decode_pair(a, foe)
		(row[1] as Callable).call(back[0])
		var d := C.compare_specs([a, foe] as Array[CombatantSpec], back)
		var want: Dictionary = row[2]
		var got := {}
		for key in want:
			got[key] = d.get(key)
		t.eq(got, want, "%s：%s" % [row[0], JSON.stringify(got)])
		t.eq(d.get("side"), 0, "%s：报我方" % row[0])
	var foe_back := _decode_pair(a, foe)
	foe_back[1].max_hp += 1
	t.eq([C.compare_specs([a, foe] as Array[CombatantSpec], foe_back).get("side")], [1], "对方的不一致报对方")


static func run_pack_errors(t: TestCase) -> void:
	t.begin("MOD-290 · 诊断包：漏规则、错索引、错侧、外来构建、解了再编不一致都报得出；只核这份包，不改")
	var db := Diag._items()
	var a := BattleCompiler.compile_board(Diag._board(["longsword", "poisoned_knife"], Vector2i(5, 5), db), CombatantBaseline.with_hp(100.0))
	var foe := Diag._foe(db)
	var idx := _rule_with_items(a)
	# 漏规则：表里那一格空了
	var p := _pack(a, foe, 1)
	var hole := int(p.sides[0]["items"][idx[0]]["rules"][0])
	p.rules[hole] = null
	var before := _pack_print(p)
	var r := C.check_pack(p, [a, foe])
	t.eq([r["ok"], r["why"], r["first"].get("side"), r["first"].get("item")], [false, C.RULE_MISSING, 0, idx[0]], "漏规则：报我方第 %d 件" % idx[0])
	t.check(not (r["problems"] as Array).is_empty(), "原包自己的问题也列出来")
	t.eq(_pack_print(p), before, "核对不动包")
	# 下标指到表外
	p = _pack(a, foe, 2)
	(p.sides[1]["items"][0]["rules"] as Array).append(p.rules.size() + 3)
	r = C.check_pack(p)
	t.eq([r["why"], r["first"].get("side")], [C.RULE_MISSING, 1], "下标指到表外：报对方")
	# 错索引：换成另一条内容不同的规则
	p = _pack(a, foe, 3)
	var ids: Array = p.sides[0]["items"][idx[0]]["rules"]
	var swap := -1
	for k in p.rules.size():
		if C.fingerprint(p.rules[k]) != C.fingerprint(p.rules[int(ids[0])]):
			swap = k
			break
	t.check(swap >= 0, "表里有别的规则")
	ids[0] = swap
	r = C.check_pack(p, [a, foe])
	t.eq([r["why"], r["first"].get("side"), r["first"].get("item"), r["first"].get("rule")], [C.RULE_INDEX, 0, idx[0], 0], "错索引：报我方第 %d 件第 0 条" % idx[0])
	t.eq(C.check_pack(p)["ok"], true, "没给原来的双方：错索引看不出（包自己前后一致），所以要比原来的")
	# 错侧
	p = _pack(a, foe, 4)
	p.sides = [p.sides[1], p.sides[0]] as Array[Dictionary]
	r = C.check_pack(p, [a, foe])
	t.eq(r["why"], C.SIDE, "两方装反：报错侧")
	# 外来构建
	p = _pack(a, foe, 5)
	p.meta[ExperimentManifest.K_BUILD] = "other-build"
	r = C.check_pack(p, [a, foe])
	t.eq([r["ok"], r["trusted"], r["why"]], [false, false, C.BUILD], "别的构建抓的：不当可信输入")
	# 解了再编不一致：多了一个编解码不认的键
	p = _pack(a, foe, 6)
	p.sides[0]["bogus"] = 1
	r = C.check_pack(p)
	t.eq([r["why"], r["first"].get("field")], [C.ROUNDTRIP, "bogus"], "多出编解码不认的键：报出来")
	# 格式
	p = _pack(a, foe, 7)
	p.format = 99
	t.eq(C.check_pack(p)["why"], C.FORMAT, "格式不认得")
	t.eq(C.check_pack(null)["why"], C.FORMAT, "没有包")


static func run_unencoded_calls(t: TestCase) -> void:
	t.begin("MOD-290 · 发现：编解码不带 P04-4 调用关系（calls / stopped），核对报得出第一处")
	var db := Diag._items()
	var a := BattleCompiler.compile_board(Diag._board(["longsword", "shortsword"], Vector2i(5, 5), db), CombatantBaseline.with_hp(100.0))
	var foe := Diag._foe(db)
	var idx := _rule_with_items(a)
	if idx.size() < 2:
		t.check(false, "两件武器")
		return
	a.items[idx[0]].calls = a.items[idx[1]].source_uid
	a.items[idx[1]].stopped = true
	var r := C.check_specs(a, foe)
	t.eq([r["ok"], r["first"].get("kind"), r["first"].get("item"), r["first"].get("field")], [false, C.ITEM, idx[0], "calls"], "调用关系还原丢了：报第 %d 件 calls" % idx[0])
	var rng := Diag._rng(41)
	var d := C.duel(a, foe, rng.seed, rng.state, 30.0)
	t.eq([d["ok"], d["why"]], [false, C.EVENT], "各打一场：不一样（%s）" % JSON.stringify(d["first"]).left(160))
