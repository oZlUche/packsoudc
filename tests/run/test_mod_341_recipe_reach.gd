## MOD-341：锻造材料来源与配方链可达性（最小互依组合用自建的小物品库；实配方用正式物品库、两张图、种子 1..2）。
extends RefCounted

const Q := preload("res://core/run/mod_341/mod341_recipe_reach.gd")
const A := preload("res://tests/run/test_material_supply_303.gd")

static var _real: Dictionary = {}


static func mini_db() -> ItemDatabase:
	var items := ItemDatabase.new()
	for d in [A._def("t_ore", 1, ["material"], "metal"), A._def("t_ingot", 2, ["material"], "metal"), A._def("t_loop", 2, ["material"], "metal"),
			A._def("t_orphan", 2, ["material"], "bone"), A._def("t_rare", 4, ["material"], "metal", "ach_t"),
			A._def("t_a", 1, ["material"], "wood"), A._def("t_b", 1, ["material"], "wood"),
			A._def("t_sword", 1, ["weapon"]), A._def("t_blade", 2, ["weapon"]), A._def("t_relic", 3, ["weapon"]),
			A._def("t_bow", 1, ["weapon"]), A._def("t_club", 1, ["weapon"]), A._def("t_wand", 1, ["weapon"])]:
		items.register(d)
	return items


static func mini_recipes() -> Array:
	return [
		A._recipe("smelt", "t_ingot", {"t_ore": 2}, {}),     # 外部矿 → 锭（蓝）
		A._recipe("loop", "t_loop", {"t_loop": 1}, {}),     # 只有自己产自己
		A._recipe("up", "t_blade", {"t_sword": 1}, {"metal": 2}),     # 金属 ≥ 蓝：绿矿不顶，锭顶
		A._recipe("relic", "t_relic", {"t_blade": 1}, {"metal": 4}, "t_tech"),     # 要科技 + 锁着的料
		A._recipe("ab", "t_a", {"t_b": 1}, {}),     # 互依：a 要 b、b 要 a
		A._recipe("ba", "t_b", {"t_a": 1}, {}),
		A._recipe("orphan", "t_club", {"t_orphan": 1}, {}),     # 有件无来源
		A._recipe("none", "t_wand", {}, {"cloth": 1}),     # 无匹配件
	]


static func mini_ext(seed_a := false) -> Dictionary:
	var ext := {"t_ore": [{"kind": "search", "where": "c", "share": 0.1}], "t_sword": [{"kind": "shop", "where": "c", "share": -1.0}],
		"t_rare": [{"kind": "chest", "where": "c", "share": 0.01}]}
	if seed_a:
		ext["t_a"] = [{"kind": "node:grove", "where": "c", "share": 0.2}]
	return ext


static func by_slot(ex: Dictionary) -> Dictionary:
	var out := {}
	for row in ex["rows"]:
		out["%s/%s" % [row["recipe"], row["slot"]]] = row
	return out


static func run_mini(t: TestCase) -> void:
	t.begin("MOD-341 · 最小组合：无匹配件、有件无来源、只靠自身循环、互依环、科技门槛、同材质不同稀有度、仅单渠道；追踪集合 = 原 reachable")
	var items := mini_db()
	var rs := mini_recipes()
	var ex := Q.explain(items, null, rs, [], mini_ext())
	t.check(bool(ex["same"]), "两种口径的追踪集合都和原 reachable 一样")
	var by := by_slot(ex)
	var none: Dictionary = by["none/cloth"]
	t.eq([none["status"], none[Q.NEW]["why"]["code"], none[Q.FULL]["why"]["code"]], ["no_item", Q.NO_ITEM, Q.NO_ITEM], "无匹配件：原 no_item，两口径都 no_item")
	var orphan: Dictionary = by["orphan/id:t_orphan"]
	t.eq([orphan["status"], orphan[Q.FULL]["why"]["code"]], ["no_source", Q.NO_SOURCE], "有件无来源：no_source")
	var lp: Dictionary = by["loop/id:t_loop"]
	t.eq([lp["status"], lp[Q.FULL]["why"]["code"]], ["no_source", Q.LOOP], "只靠自身循环：原 no_source，本卡分出 loop")
	t.eq(lp[Q.FULL]["why"]["cycle"], ["t_loop", "t_loop"], "环 = t_loop > t_loop")
	var ab: Dictionary = by["ab/id:t_b"]
	t.eq([ab["status"], ab[Q.FULL]["why"]["code"]], ["no_source", Q.LOOP], "a、b 互依：loop")
	t.eq(ab[Q.FULL]["why"]["cycle"], ["t_b", "t_a", "t_b"], "环 = b > a > b")
	var up: Dictionary = by["up/metal"]
	t.check(bool(up[Q.NEW]["ok"]) and up[Q.NEW]["id"] == "t_ingot", "金属 ≥ 蓝：绿矿不顶，第一件拿得到的是锭")
	t.eq((up[Q.NEW]["chain"] as Array).map(func(s: Dictionary) -> String: return "%s:%s" % [s["how"], s["id"]]), ["ext:t_ore", "smith:t_ingot"], "链：外部矿 → 冶炼锭")
	var relic: Dictionary = by["relic/metal"]
	t.eq([relic["status"], relic[Q.NEW]["why"]["code"], bool(relic[Q.FULL]["ok"])], ["gated", Q.LOCKED, true], "锁着的料：新档 locked、全开拿得到")
	t.eq(relic[Q.NEW]["why"].get("gate", ""), "ach_t", "锁的是 ach_t")
	var rv := Q.recipe_view(rs[3], ex["trace"][Q.NEW], true)
	var rf := Q.recipe_view(rs[3], ex["trace"][Q.FULL], false)
	t.check(bool(rv["tech_blocked"]) and not bool(rv["reachable"]) and bool(rf["made_here"]), "要科技的配方：新档不打、全开打出")
	t.eq((rf["chain"] as Array).map(func(s: Dictionary) -> String: return String(s["id"])), ["t_sword", "t_ore", "t_ingot", "t_blade", "t_rare", "t_relic"], "全开下t_relic的整条链")
	var relic_why := Q.why_not("t_relic", items, rs, [], mini_ext(), ex["trace"][Q.NEW], true)
	t.eq([relic_why["code"], relic_why["producers"][0]["tech"]], [Q.TECH, "t_tech"], "新档t_relic阻断：科技 t_tech")
	t.eq([by["up/id:t_sword"]["status"], by["up/id:t_sword"]["kinds"]], ["thin", ["shop"]], "仅单渠道：原 thin，渠道只有 shop")
	t.check(bool(by["up/id:t_sword"][Q.NEW]["ok"]), "单渠道照样拿得到（thin 只是记一笔）")


static func run_seed(t: TestCase) -> void:
	t.begin("MOD-341 · 外部种子打破循环：a 有外部来源后 a、b 都拿得到，链从外部 a 起")
	var items := mini_db()
	var rs := mini_recipes()
	var ex := Q.explain(items, null, rs, [], mini_ext(true))
	t.check(bool(ex["same"]), "追踪集合 = 原 reachable")
	var ab: Dictionary = by_slot(ex)["ab/id:t_b"]
	t.check(bool(ab[Q.NEW]["ok"]) and ab["status"] == "thin", "b 这一格拿得到（只靠配方派生 = thin）")
	t.eq((ab[Q.NEW]["chain"] as Array).map(func(s: Dictionary) -> String: return "%s:%s" % [s["how"], s["id"]]), ["ext:t_a", "smith:t_b"], "链：外部 a → 配方 b")
	t.eq(Q.why_not("t_b", items, rs, [], mini_ext(true), ex["trace"][Q.FULL], false), {}, "拿得到就没有原因")


static func run_count(t: TestCase) -> void:
	t.begin("MOD-341 · 存在一种材料 不等于 凑足件数：固定料要够数，材料格一件顶一格，门槛高的格先挑")
	var items := mini_db()
	var r := A._recipe("pair", "t_blade", {"t_ore": 2}, {})
	r.material_slots = [{"material": "metal", "min": 2, "count": 2}, {"material": "metal", "min": 4, "count": 1}]
	var f0 := Q.fill(r, {"t_ore": 1, "t_ingot": 1, "t_rare": 1}, items)
	t.check(not bool(f0["ok"]), "矿 1 件（要 2）、蓝以上只够一格：凑不够")
	t.eq(f0["short"], [{"slot": "id:t_ore", "need": 2, "got": 1}, {"slot": "metal@0", "need": 2, "got": 1}], "缺：矿差 1、金属 ≥ 蓝那格差 1")
	t.eq(f0["used"].get("t_rare", 0), 1, "金色先给门槛高的那格")
	var f1 := Q.fill(r, {"t_ore": 3, "t_ingot": 2, "t_rare": 1}, items)
	t.check(bool(f1["ok"]) and f1["used"] == {"t_ore": 2, "t_ingot": 2, "t_rare": 1}, "够了：矿 2、锭 2、金 1，多的矿不动")
	var f2 := Q.fill(r, {"t_ore": 2, "t_rare": 3}, items)
	t.check(bool(f2["ok"]), "高档顶低门槛：3 件金色顶三格")
	var ex := Q.explain(items, null, [r], [], mini_ext())
	t.check(bool(by_slot(ex)["pair/metal@0"][Q.FULL]["ok"]), "来源上这一格拿得到（存在），件数要另看 fill")


static func real() -> Dictionary:
	if _real.is_empty():
		var items := A._items()
		var enemies := EnemyDatabase.new()
		enemies.load_all()
		var ext := MaterialSupplyAudit.external_sources(items, enemies, MaterialSupplyAudit.CHAPTERS, 2)
		_real = {"items": items, "ex": Q.explain(items, enemies, [], [], ext)}
	return _real


static func run_real(t: TestCase) -> void:
	t.begin("MOD-341 · 实配方：追踪集合 = 原 reachable；全开拿得到 当且仅当 原结论不是 no_item / no_source；每条链按依赖先后、终点就是那一件")
	var ex: Dictionary = real()["ex"]
	t.check(bool(ex["same"]), "两口径追踪集合与原 reachable 一样")
	var rows: Array = ex["rows"]
	t.check(rows.size() > 20, "实配方格数 %d" % rows.size())
	var bad_full: Array = []
	var bad_chain: Array = []
	var derived := 0
	for row in rows:
		var v: Dictionary = row[Q.FULL]
		var want: bool = row["status"] != "no_item" and row["status"] != "no_source"
		if bool(v["ok"]) != want:
			bad_full.append("%s/%s" % [row["recipe"], row["slot"]])
		for mode in [Q.NEW, Q.FULL]:
			var c: Array = row[mode]["chain"]
			if not bool(row[mode]["ok"]):
				continue
			var seen := {}
			var ok: bool = c.size() > 0 and c[-1]["id"] == row[mode]["id"]
			for s in c:
				for u in s.get("uses", []):
					ok = ok and seen.has(String(u["id"]))
				seen[String(s["id"])] = true
			if not ok:
				bad_chain.append("%s/%s/%s" % [row["recipe"], row["slot"], mode])
	t.eq(bad_full, [], "全开结论与原结论一致")
	t.eq(bad_chain, [], "链都按依赖先后")
	for r in SmithRecipeDef.load_all():
		var rv := Q.recipe_view(r, ex["trace"][Q.FULL], false)
		var c: Array = rv["chain"]
		if bool(rv["reachable"]) and c.size() > 1 and c[-1]["id"] == rv["output"] and c[-1]["how"] != "ext":
			derived += 1
	t.check(derived > 0, "全开下有 %d 张配方的产物经配方链做出" % derived)


static func run_real_new(t: TestCase) -> void:
	t.begin("MOD-341 · 实配方新档：本卡拿得到的格原结论都是 ok / thin；原结论 ok / thin 而新档拿不到的，列出原因（锁着的件顶了材料格）")
	var ex: Dictionary = real()["ex"]
	var odd: Array = []
	var wrong: Array = []
	for row in ex["rows"]:
		var v: Dictionary = row[Q.NEW]
		var said_ok: bool = row["status"] == "ok" or row["status"] == "thin"
		if bool(v["ok"]) and not said_ok:
			wrong.append("%s/%s" % [row["recipe"], row["slot"]])
		elif said_ok and not bool(v["ok"]):
			odd.append("%s/%s: %s" % [row["recipe"], row["slot"], Q.why_line(v["why"])])
	t.eq(wrong, [], "新档拿得到 → 原结论 ok / thin")
	t.check(odd.all(func(s: String) -> bool: return s.contains(Q.LOCKED)), "原 ok / thin、新档拿不到的都是锁着的件（%d 格）%s" % [odd.size(), odd])
