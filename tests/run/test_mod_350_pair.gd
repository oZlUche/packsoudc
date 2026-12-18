extends RefCounted
## MOD-350：配装变动的配对结果与连带影响。无关联件、相邻加成、成套、同名多实例、UID 不存在、平局；种子顺序、差值方向、
## 配对数、区间复现、原输入不变；有连带变化时不归因为那一件的单独贡献。只用原有通用物品。

const K := preload("res://core/run/mod_350/mod350_keys.gd")
const P := preload("res://core/run/mod_350/mod350_pair.gd")


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _board(ids: Array, db: ItemDatabase) -> GridInventory:
	var typed: Array[StringName] = []
	for i in ids:
		typed.append(StringName(i))
	return LootPacker.board_of(typed, Vector2i(5, 5), db)


static func _uid_of(board: GridInventory, id: String, nth: int = 0) -> int:
	var hits: Array = []
	for inst in board.items():
		if String((inst as ItemInstance).def.id) == id:
			hits.append((inst as ItemInstance).uid)
	hits.sort()
	return int(hits[nth]) if nth < hits.size() else -1


static func _enc(spec: CombatantSpec) -> String:
	var rules: Array[AbilityRule] = []
	return JSON.stringify(BattleInputCodec.encode(spec, rules, {}))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-350 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有种子")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var db := _items()
	var me := FeelScenarios.player(["longsword"], 100.0, db)
	t.eq(P.trace(me, me, me, [] as Array[int], BattleSim.DEFAULT_TIME_LIMIT, null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var e := P.trace(me, me, me, [] as Array[int])
	t.eq([e["why"], e["n"], e["mean"]["win"], e["dir"]["win"]], ["no_seeds", 0, null, "none"], "没有种子：不报差值")


static func run_pairs(t: TestCase) -> void:
	t.begin("MOD-350 · 配对：逐种子与原 paired 同；种子顺序、差值方向、配对数、区间复现；平局")
	var db := _items()
	var a := FeelScenarios.player(["longsword", "shortsword"], 100.0, db)
	var b := FeelScenarios.player(["longsword"], 100.0, db)
	var foe := FeelScenarios.player(["knife", "salve"], 120.0, db)
	var seeds := BattleFactor.seeds_from(5, 8)
	var tra := P.trace(a, b, foe, seeds)
	var orig := BattleFactor.paired(a, b, foe, seeds)
	t.eq(tra["rows"].map(func(r: Dictionary) -> int: return r["seed"]), Array(seeds), "逐场照种子顺序")
	for key in ["win", "hp", "duration"]:
		var o: Dictionary = orig["%s_diff" % key]
		t.eq(int(tra["pairs"][key]), int(o["n"]), "%s：配对数 %d 与原表同" % [key, o["n"]])
		t.check((tra["mean"][key] == null and o["diff"] == null) or absf(float(tra["mean"][key]) - float(o["diff"])) < 1e-9, "%s：差值均值与原表同（%s）" % [key, str(tra["mean"][key])])
	var rev := P.trace(b, a, foe, seeds)
	for key in ["win", "hp", "duration"]:
		var m: Variant = tra["mean"][key]
		t.check(m == null or absf(float(rev["mean"][key]) + float(m)) < 1e-9, "%s：两侧对调差值反号" % key)
	t.eq([tra["dir"]["duration"] != rev["dir"]["duration"] or tra["dir"]["duration"] == "same"], [true], "方向跟着两侧对调")
	var again := BattleFactor.paired(a, b, foe, seeds)
	t.eq([again["win_diff"]["lo"], again["win_diff"]["hi"], again["hp_diff"]["lo"]], [orig["win_diff"]["lo"], orig["win_diff"]["hi"], orig["hp_diff"]["lo"]], "同种子再算：区间端点相同")
	t.eq(JSON.stringify(P.trace(a, b, foe, seeds)["rows"]), JSON.stringify(tra["rows"]), "明细复跑逐场相同")
	var dr := P.trace(a, b, foe, seeds, 0.5)
	t.eq([dr["draws"], dr["mean"]["win"], dr["dir"]["win"]], [{"a": 8, "b": 8}, 0.0, "same"], "时限 0.5 秒：两侧都平，胜负差 0（平局另记，不算输）")


static func run_cut(t: TestCase) -> void:
	t.begin("MOD-350 · 拿掉一件：重新编译与按 UID 移除并排；无关联件、相邻加成、同名多实例、UID 不存在；原输入不变")
	var db := _items()
	var base := CombatantBaseline.with_hp(100.0)
	var plain := _board(["longsword", "shortsword"], db)
	var before := _enc(BattleCompiler.compile_board(plain, base))
	var c1 := P.cut(plain, _uid_of(plain, "shortsword"), base)
	t.eq([c1["found"], c1["removed"], c1["rebuilt_collateral"], c1["restored"]], [true, "shortsword", [], true], "无关联件：重新编译只少那一件，没有连带")
	t.eq(_enc(BattleCompiler.compile_board(plain, base)), before, "原棋盘放回后编译结果不变")
	t.check((c1["cut_notes"] as Array).any(func(s: String) -> bool: return s.contains("相邻")), "按 UID 移除照例说明相邻加成没重算")
	var staff := _board(["magic_staff", "fire_crystal"], db)
	var c2 := P.cut(staff, _uid_of(staff, "fire_crystal"), base)
	t.check((c2["rebuilt_collateral"] as Array).any(func(s: String) -> bool: return s.begins_with("magic_staff")), "相邻加成：拿掉魔晶石后法杖也变了（%s）" % str(c2["rebuilt_collateral"]))
	t.check(not c2["single"], "有连带变化：不归因为魔晶石的单独贡献")
	t.check(not (c2["between"] as Array).is_empty(), "按 UID 移除与重新编译不一样（%s）" % str(c2["between"]))
	var twin := _board(["longsword", "longsword", "shortsword"], db)
	var c3 := P.cut(twin, _uid_of(twin, "longsword", 1), base)
	t.eq([c3["removed"], c3["same_name_left"]], ["longsword", 1], "同名两把：只拿掉指定 UID 那一把，还剩一把")
	var miss := P.cut(plain, 999999, base)
	t.eq([miss["found"], miss["cut_spec"], miss["single"]], [false, null, false], "UID 不存在：两边都不出配装")
	t.check(String(miss["cut_notes"][0]).contains("999999"), "说明：%s" % miss["cut_notes"][0])
	var rules: Array[AbilityRule] = [AbilityRule.new()]
	var c4 := P.cut(plain, _uid_of(plain, "shortsword"), base, rules)
	t.check((c4["cut_notes"] as Array).any(func(s: String) -> bool: return s.contains("套装")), "成套：按 UID 移除说明套装规则没重算")
	t.eq(c4["rebuilt"].set_rules.size(), 1, "重新编译时套装规则由调用方照传（本仓库没有套装数据，件数变化要调用方重算）")
