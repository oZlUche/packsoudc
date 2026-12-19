## MOD-366：难度实验改数的倍率顺序和副本隔离。照原 BalanceMutation，真敌人库、标准遗迹池、真物品库；内容自造
extends RefCounted

const BM := preload("res://core/run/calibration/balance_mutation.gd")
const EK := preload("res://core/enemies/enemy_kit.gd")
const X := preload("res://core/run/mod_366/mod366_copy.gd")

static var _db: Array = []


static func _dbs() -> Array:
	if _db.is_empty():
		var items := ItemDatabase.new()
		items.load_dir()
		var enemies := EnemyDatabase.new()
		enemies.load_all()
		_db = [enemies, ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool, items]
	return _db


static func _brute(extra: Dictionary = {}) -> Dictionary:
	var c := {"enemy": "brute", "strength": 3, "board": [4, 3], "items": []}
	c.merge(extra, true)
	return c


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口改，不对照；未知键留；存读回一致")
	var db := _dbs()
	var cs := [{"tag": "a", "content": _brute(), "m": {"foe": {"brute": {"max_hp": 0.9}}}}]
	var off := X.look(cs, db[0], db[1], db[2], {Mod366Config.KEY: false})
	t.check(String(off["why"]) == "off" and (off["rows"][0] as Dictionary).has("out") and not (off["rows"][0] as Dictionary).has("control"), "关：照原入口改，不对照")
	t.eq(String(X.look(cs, db[0], db[1], db[2], {Mod366Config.KEY: 1})["why"]), "invalid", "写成数字：只停明细")
	t.eq(String(X.look(cs, db[0], db[1], db[2])["why"]), "", "缺省开")
	var cfg := Mod366Config.from({Mod366Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod366Run.restore(JSON.parse_string(JSON.stringify(Mod366Run.save(cfg)))).why(), "off", "存读回：关")


static func run_mults(t: TestCase) -> void:
	t.begin("倍率展开：空方案、表不是字典、只通配、只点名、通配×点名同属性相乘、别的敌人只吃通配；独立展开与原入口一致")
	var cases := [
		[{}, "brute", {}],
		[{"foe": []}, "brute", {}],
		[{"foe": {"*": "x"}}, "brute", {}],
		[{"foe": {"*": {"max_hp": 1.2}}}, "brute", {"max_hp": 1.2}],
		[{"foe": {"brute": {"max_hp": 0.9, "block": 2.0}}}, "brute", {"max_hp": 0.9, "block": 2.0}],
		[{"foe": {"*": {"max_hp": 1.2}, "brute": {"max_hp": 0.5}}}, "brute", {"max_hp": 0.6}],
		[{"foe": {"*": {"max_hp": 1.2}, "brute": {"max_hp": 0.5}}}, "raider", {"max_hp": 1.2}],
		[{"foe": {"raider": {"max_hp": 2.0}}}, "brute", {}],
	]
	for c in cases:
		var got := BM.foe_mults(c[0], c[1])
		var mine: Dictionary = X.plan(c[0], c[1])["product"]
		t.eq(got.keys(), (c[2] as Dictionary).keys(), "%s @ %s：属性" % [JSON.stringify(c[0]), c[1]])
		for k in c[2]:
			t.check(is_equal_approx(float(got[k]), float(c[2][k])) and is_equal_approx(float(mine[k]), float(c[2][k])), "%s：%s = %s（手算）" % [c[1], k, str(c[2][k])])
	var f: Array = X.plan({"foe": {"brute": {"max_hp": 0.5}, "*": {"max_hp": 1.2}}}, "brute")["factors"]
	t.eq(f.map(func(x: Dictionary) -> String: return String(x["from"])), ["*", "brute"], "表里点名写在前也是先通配后点名")


static func run_content(t: TestCase) -> void:
	t.begin("改内容：命中回独立副本、原件与档位表不动；未命中 / 空方案 / 缺敌人 / 无敌人库回原引用；已有节点覆盖；手算")
	var db := _dbs()
	var src := _brute()
	var m := {"foe": {"*": {"max_hp": 1.2}, "brute": {"max_hp": 0.5, "block": 2.0}}}
	var r := X.mutate(src, m, db[0], db[1])
	t.eq(String(r["why"]), "hit", "命中")
	t.check(not bool(r["same_ref"]), "命中回的是独立副本")
	t.check(bool(r["src_same"]) and bool(r["tier_same"]), "原内容、档位表不动")
	t.check(bool(r["others_same"]), "base_stats 以外的键原样")
	for stat in r["hand"]:
		var h: Dictionary = r["hand"][stat]
		t.check(is_equal_approx(float(h["got"]), float(h["want"])), "%s：基线 %.3f × %.3f = %.3f，读回 %.3f" % [stat, float(h["base"]), float(h["k"]), float(h["want"]), float(h["got"])])
	(r["out"]["items"] as Array).append({"id": "x"})
	t.eq((src["items"] as Array).size(), 0, "改副本的嵌套数组，原件不跟着变（深拷贝）")
	for c in [[src, {"foe": {"raider": {"max_hp": 2.0}}}, "miss"], [src, {}, "empty_plan"], [_brute({"enemy": "no_such"}), {"foe": {"*": {"max_hp": 2.0}}}, "no_enemy"]]:
		var q := X.mutate(c[0], c[1], db[0], db[1])
		t.check(String(q["why"]) == c[2] and bool(q["same_ref"]), "%s：回原引用" % c[2])
	var nodb := X.mutate(src, m, null, db[1])
	t.check(String(nodb["why"]) == "no_db" and bool(nodb["same_ref"]), "无敌人库：回原引用")
	var over := _brute({"base_stats": {"max_hp": 500.0, "speed": 1.5}})
	var o := X.mutate(over, {"foe": {"brute": {"max_hp": 0.9}}}, db[0], db[1])
	t.check(is_equal_approx(float(o["out"]["base_stats"]["max_hp"]), 450.0), "已有节点覆盖 500：以覆盖值为基线 × 0.9 = 450")
	t.eq(float(o["out"]["base_stats"]["speed"]), 1.5, "节点覆盖里别的键留着")
	t.eq(float(over["base_stats"]["max_hp"]), 500.0, "原件覆盖值不变")
	var nopool := X.mutate(src, {"foe": {"brute": {"max_hp": 0.5}}}, db[0], null)
	t.check(String(nopool["why"]) == "hit" and is_equal_approx(float(nopool["hand"]["max_hp"]["got"]), float(nopool["hand"]["max_hp"]["want"])), "没给池：不吃档位倍率，按敌人自己的基线乘")
	var unk := X.mutate(src, {"foe": {"brute": {"no_stat": 3.0}}}, db[0], db[1])
	t.eq(float(unk["out"]["base_stats"]["no_stat"]), 0.0, "差异：基线里没有的属性照写 0（0 × 3）")
	var legacy := X.mutate(_brute({"base_stats": {"armor": 4.0}}), {"foe": {"brute": {"armor": 2.0}}}, db[0], db[1])
	t.eq(float(legacy["out"]["base_stats"]["armor"]), 0.0, "差异：节点里老键 armor 乘倍率：基线已换名成 block，读到 0，写回 0")
	t.eq(float(legacy["hand"]["armor"]["got"]), 0.0, "差异：编译基线的格挡因此变成 0（原来是 4）")


static func run_hp(t: TestCase) -> void:
	t.begin("乘生命：原地改同一件；手算取整；空方案 / 1.0 不动；0 与负数不拦；字符串倍率照转")
	var db := _dbs()
	for k in [1.3, 0.75, 1.25, 1.0, 0.0]:
		var s := EK.spec_of(_brute(), db[0], db[1], db[2])
		var h := X.hp(s, {"hp": k})
		t.check(bool(h["same_ref"]) and int(h["got"]) == int(h["want"]), "hp ×%s：%d → %d（手算 roundi %d）" % [str(k), int(h["before"]), int(h["got"]), int(h["want"])])
	var s0 := EK.spec_of(_brute(), db[0], db[1], db[2])
	var keep := s0.max_hp
	BM.scale_hp(s0, {})
	t.eq(s0.max_hp, keep, "空方案不动")
	BM.scale_hp(s0, {"hp": 0.0})
	t.eq(s0.max_hp, 0, "差异：hp 0 照乘成 0（节点内容的生命倍率要求 > 0，这里不拦）")
	var s1 := EK.spec_of(_brute(), db[0], db[1], db[2])
	var h1 := s1.max_hp
	BM.scale_hp(s1, {"hp": "1.5"})
	t.eq(s1.max_hp, roundi(h1 * 1.5), "字符串 \"1.5\" 照转成 1.5")
	BM.scale_hp(null, {"hp": 2.0})
	t.check(true if s1 != null else false, "空编译件不报错")


static func run_pair(t: TestCase) -> void:
	t.begin("对照组与实验组：同一原件分开编译；实验件生命 = 手算；对照件做完实验不变；道具生命一起乘；节点生命倍率先取整")
	var db := _dbs()
	var m := {"foe": {"*": {"max_hp": 1.2}, "brute": {"max_hp": 0.5}}, "hp": 1.3}
	var p := X.pair(_brute(), m, db[0], db[1], db[2])
	t.check(not bool(p["same_spec"]), "两份编译件不是同一个")
	t.eq(int(p["control_after"]), int(p["control"]), "对照件生命做完实验不变")
	t.eq(int(p["test"]), int(p["hand_hp"]), "实验件 = roundi(改数后编译生命 × 1.3)")
	t.check(int(p["test_before_hp"]) < int(p["control"]), "×0.6 后编译生命比对照少")
	var bare := X.pair(_brute({"enemy": "cave_bear"}), {"hp": 1.3}, db[0], db[1], db[2])
	var with_item := X.pair(_brute({"enemy": "cave_bear", "items": [{"id": "beast_hide"}]}), {"hp": 1.3}, db[0], db[1], db[2])
	var item_hp := int(with_item["control"]) - int(bare["control"])
	t.check(item_hp > 0, "洞熊（魔兽面）身上的生兽皮加了 %.1f 生命" % (item_hp / 10000.0))
	t.eq(int(with_item["test"]), roundi((int(bare["control"]) + item_hp) * 1.3), "道具生命和基础生命一起乘")
	t.check(bool(with_item["same_ref"]), "只有 hp 没有 foe：内容回原引用（不必复制）")
	var mul := X.pair(_brute({"hp_mult": 1.1}), {"hp": 1.3}, db[0], db[1], db[2])
	var plain := EK.spec_of(_brute(), db[0], db[1], db[2]).max_hp
	t.eq(int(mul["control"]), roundi(plain * 1.1), "节点内容生命倍率 1.1：对照件 roundi(×1.1)")
	t.eq(int(mul["test"]), roundi(roundi(plain * 1.1) * 1.3), "实验件两次取整：roundi(roundi(×1.1) × 1.3)")


static func run_swap(t: TestCase) -> void:
	t.begin("连续两轮交换顺序：内容改数相乘可交换；生命两次取整的结果随顺序变")
	var db := _dbs()
	var a := {"foe": {"brute": {"max_hp": 0.9, "block": 1.5}}, "hp": 1.3}
	var b := {"foe": {"*": {"max_hp": 1.1}}, "hp": 0.77}
	var sw := X.swap(_brute(), a, b, db[0], db[1], db[2])
	var bs_keys: Array = (sw["ab"] as Dictionary).keys().filter(func(k: String) -> bool: return k != "spec_hp")
	for k in bs_keys:
		t.check(is_equal_approx(float(sw["ab"][k]), float(sw["ba"][k])), "%s：A 后 B %.4f = B 后 A %.4f" % [k, float(sw["ab"][k]), float(sw["ba"][k])])
	var h := EK.spec_of(BM.foe_content(BM.foe_content(_brute(), a, db[0], db[1]), b, db[0], db[1]), db[0], db[1], db[2]).max_hp
	t.eq(int(sw["ab"]["spec_hp"]), roundi(roundi(h * 1.3) * 0.77), "A 后 B 生命：roundi(roundi(h×1.3)×0.77)")
	t.eq(int(sw["ba"]["spec_hp"]), roundi(roundi(h * 0.77) * 1.3), "B 后 A 生命：roundi(roundi(h×0.77)×1.3)")
	var found := -1
	for base in range(1000000, 1000400):
		if roundi(roundi(base * 1.3) * 0.77) != roundi(roundi(base * 0.77) * 1.3):
			found = base
			break
	t.check(found > 0, "手算：生命 %d 时两种顺序取整不同（%d / %d）" % [found, roundi(roundi(found * 1.3) * 0.77), roundi(roundi(found * 0.77) * 1.3)])
	var tw := X.swap(_brute(), a, b, db[0], db[1], db[2])
	t.eq([tw["ab"], tw["ba"]], [sw["ab"], sw["ba"]], "第二轮同样两条：结果与第一轮相同（不串）")
	var again := BM.foe_content(BM.foe_content(_brute(), a, db[0], db[1]), a, db[0], db[1])
	var once := BM.foe_content(_brute(), a, db[0], db[1])
	t.check(is_equal_approx(float(again["base_stats"]["max_hp"]), float(once["base_stats"]["max_hp"]) * 0.9), "同一改数对副本再做一次会复利（×0.81）：实验只能对原件做一次")


static func run_isolation(t: TestCase) -> void:
	t.begin("原池、原编译件不变：同一原件前后编译一致，档位表与池里各档摘要不变")
	var db := _dbs()
	var pool: EnemyPool = db[1]
	var before: Array = pool.tiers.map(func(x: StrengthTier) -> String: return JSON.stringify(x.stat_scale, "", true) if x != null else "")
	var src := _brute({"items": [{"id": "beast_hide"}]})
	var s_before := EK.spec_of(src, db[0], pool, db[2]).max_hp
	for i in 2:
		var p := X.pair(src, {"foe": {"*": {"max_hp": 2.0, "block": 3.0}}, "hp": 1.7}, db[0], pool, db[2])
		t.check(bool(p["src_same"]) and bool(p["tier_same"]), "第 %d 轮：原内容、档位表不动" % (i + 1))
	t.eq(pool.tiers.map(func(x: StrengthTier) -> String: return JSON.stringify(x.stat_scale, "", true) if x != null else ""), before, "池里各档倍率不变")
	t.eq(EK.spec_of(src, db[0], pool, db[2]).max_hp, s_before, "原件再编译生命不变")
	var def: EnemyDef = (db[0] as EnemyDatabase).enemy(&"brute")
	var raw := JSON.stringify(def.base_stats, "", true)
	X.pair(_brute(), {"foe": {"brute": {"max_hp": 0.1}}}, db[0], pool, db[2])
	t.eq(JSON.stringify(def.base_stats, "", true), raw, "敌人定义的基础属性不变")
