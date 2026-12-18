## MOD-294：掉落 / 搜索清单的赐福替换逐位解释（真物品库 + 真信仰表），逐种子对照 Blessings.substitute。
extends RefCounted

const Q := preload("res://core/run/mod_294/mod294_bless_explain.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")

static var _db: ItemDatabase = null


static func db() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func faiths() -> Array:
	var ids: Array = FaithDef.load_all().keys()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	return ids


## 真物品库里每种情况挑一件（按 id 文本排，取第一件）
static func samples() -> Dictionary:
	var d := db()
	var fs := faiths()
	var out := {}
	for id in all_ids():
		var def := d.get_def(id)
		var why := Q.ineligible_why(def)
		var n := Blessings.faiths_with_variant(d, id, fs).size()
		if why == &"":
			if n >= 2 and not out.has("multi"):
				out["multi"] = id
			if n == 1 and not out.has("single"):
				out["single"] = id
			if n == 0 and not out.has("none"):
				out["none"] = id
		elif not out.has(String(why)):
			out[String(why)] = id
		if def.is_blessed() and not out.has("blessed"):
			out["blessed"] = id     # 赐福版本身带神，先落在 faith_item 上
		if def.is_unique() and not out.has("unique"):
			out["unique"] = id
	return out


## 全库（含赐福版、独一物等不进随机来源的）
static func all_ids() -> Array:
	var ids: Array = db().ids_where(func(_d): return true)
	ids.sort_custom(func(a, b): return String(a) < String(b))
	return ids


static func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func run_why(t: TestCase) -> void:
	t.begin("MOD-294 · 不能赐福的原因和 Blessings.eligible 逐件一致（真物品库全部）；每种情况都找得到样例")
	var d := db()
	var bad := 0
	for id in all_ids():
		var def := d.get_def(id)
		if (Q.ineligible_why(def) == &"") != Blessings.eligible(def):
			bad += 1
	t.eq(bad, 0, "全库 %d 件：原因为空 = 能赐福" % all_ids().size())
	var s := samples()
	for k in ["multi", "none", "blessed", "unique", "bag", "faith_item"]:
		t.check(s.has(k), "样例 %s：%s" % [k, s.get(k, "缺")])
	t.eq(Q.ineligible_why(null), &"not_found", "没这件：not_found")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-294 · 逐种子对照原函数：已奉 / 未奉 × 概率 0、0.5、1 × 混合清单（含重复 ID、没这件）：结果、顺序、件数、之后的下一个随机值都一样")
	var s := samples()
	var list: Array[StringName] = []
	for k in ["multi", "none", "multi", "blessed", "unique", "bag", "single", "faith_item", "multi"]:
		if s.has(k):
			list.append(s[k])
	list.append(&"no_such_item_294")
	var fs := faiths()
	var fails := 0
	var runs := 0
	for active in [&"", fs[0], fs[fs.size() - 1]]:
		for ch in [0.0, 0.5, 1.0]:
			for sd in range(1, 41):
				var c := Q.check(list, db(), active, fs, ch, ch, rng(sd))
				runs += 1
				if not bool(c["ok"]) or (c["got"] as Array).size() != list.size():
					fails += 1
	t.eq(fails, 0, "%d 组全一致（清单 %d 件）" % [runs, list.size()])
	var none := Q.check(list, db(), &"", fs, 1.0, 1.0, null)
	t.check(bool(none["same_out"]) and none["got"] == list, "没随机流：原样返回")


static func run_rows(t: TestCase) -> void:
	t.begin("MOD-294 · 逐位说明：候选来源（已奉只看那位神 / 未奉看有变体的诸神）、掷值、中没中、挑到的神；不能赐福的不取随机")
	var s := samples()
	var fs := faiths()
	var multi: StringName = s["multi"]
	var list: Array[StringName] = [multi, s["none"], s["blessed"], s["unique"], multi]
	var e := Q.preview(list, db(), &"", fs, 1.0, 1.0, rng(9))
	var rows: Array = e["rows"]
	t.eq(rows.size(), list.size(), "每位一行")
	t.check(rows[0]["source"] == &"idle" and (rows[0]["cands"] as Array).size() >= 2 and bool(rows[0]["hit"]) and int(rows[0]["pick"]) >= 0, "未奉、概率 1：多位神里挑一位 %s" % rows[0]["faith"])
	t.eq(rows[0]["out"], Blessings.variant_id(multi, rows[0]["faith"]), "结果 = 原 id + 神")
	t.check(db().get_def(rows[0]["out"]) != null, "换成的是已有变体")
	t.eq(rows[1]["why"], &"no_variant", "没有变体：no_variant")
	t.check(rows[2]["why"] != &"" and rows[2]["why"] == Q.ineligible_why(db().get_def(s["blessed"])), "已赐福：不再换（%s）" % rows[2]["why"])
	t.check(rows[3]["why"] != &"" and rows[3]["why"] == Q.ineligible_why(db().get_def(s["unique"])), "独一物：不换（%s）" % rows[3]["why"])
	t.check(float(rows[1]["roll"]) < 0.0 and float(rows[2]["roll"]) < 0.0 and float(rows[3]["roll"]) < 0.0, "不换的三位不取随机")
	t.eq(int(e["draws"]), 4, "两件能换 × (掷 + 挑) = 4 次随机")
	t.check(rows[4]["at"] == 4 and rows[4]["id"] == multi, "重复 ID 各占一位")
	var act: StringName = rows[0]["faith"]
	var a := Q.preview(list, db(), act, fs, 0.0, 1.0, rng(9))
	var r0: Dictionary = (a["rows"] as Array)[0]
	t.check(r0["source"] == &"active" and r0["cands"] == [act] and r0["faith"] == act and int(r0["pick"]) == -1, "已奉：只看那位神，不挑")
	t.eq(int(a["draws"]), 2, "已奉：每件能换的只掷一次")
	var zero := Q.preview(list, db(), act, fs, 1.0, 0.0, rng(9))
	t.check(not bool((zero["rows"] as Array)[0]["hit"]) and float((zero["rows"] as Array)[0]["roll"]) >= 0.0, "概率 0：照样掷、不中")
	var no_var: Array[StringName] = [s["none"]]
	var nv := Q.preview(no_var, db(), act, fs, 1.0, 1.0, rng(9))
	t.eq((nv["rows"] as Array)[0]["why"], &"no_variant", "已奉但这位神没这件的变体：no_variant，不掷")


static func run_isolation(t: TestCase) -> void:
	t.begin("MOD-294 · 关掉解释不影响实际结果：preview 不动传入的流；同流先看再走原函数 = 不看直接走原函数")
	var s := samples()
	var fs := faiths()
	var list: Array[StringName] = [s["multi"], s["single"], s["none"], s["multi"]]
	var a := rng(31)
	var b := rng(31)
	var before := all_ids().size()
	Q.preview(list, db(), &"", fs, 0.5, 0.5, a)
	var got := Blessings.substitute(list, db(), &"", fs, 0.5, 0.5, a)
	var want := Blessings.substitute(list, db(), &"", fs, 0.5, 0.5, b)
	t.eq(got, want, "结果一样")
	t.eq(a.randf(), b.randf(), "之后的随机值一样")
	t.eq(all_ids().size(), before, "物品库件数不变（不派生）")
	var c := rng(31)
	var d := rng(31)
	var e := Q.explain(list, db(), &"", fs, 0.5, 0.5, c)
	t.eq(e["out"], Blessings.substitute(list, db(), &"", fs, 0.5, 0.5, d), "explain 吃流的方式和原函数一样，可直接代替")
	t.eq(c.randf(), d.randf(), "explain 之后下一个随机值一样")


static func run_for_run(t: TestCase) -> void:
	t.begin("MOD-294 · 真一局：神坛模块入口 = 解释；暂停 / 没开信仰时原样、不取随机")
	var cs = NodeScreens._content()
	var f: GameFlow = Support.flow(cs, "294")
	f.faith_defs = FaithDef.load_all()
	var run := f.begin(cs.chapter, NodeScreens._kit(cs), 4)
	if run == null:
		t.check(false, "开局")
		Support.cleanup("294")
		return
	var s := samples()
	var list: Array[StringName] = [s["multi"], s["none"], s["multi"]]
	var altar := AltarModule.of(run)
	for sd in [3, 4, 5]:
		var e := Q.for_run(run, list, 1.0, 1.0, rng(sd))
		t.eq(e["out"], altar.bless_substitute(list, 1.0, 1.0, rng(sd)), "种子 %d：未奉 = 神坛入口" % sd)
	run.choose_starting_faith(&"brute")
	var ea := Q.for_run(run, list, 0.0, 1.0, rng(6))
	t.eq(ea["out"], altar.bless_substitute(list, 0.0, 1.0, rng(6)), "奉蛮神 = 神坛入口")
	altar.paused = true
	var r := rng(6)
	var st := r.state
	var ep := Q.for_run(run, list, 1.0, 1.0, r, true)
	t.check(ep["out"] == list and (ep["rows"] as Array)[0]["why"] == &"module_paused" and r.state == st, "暂停：原样、不取随机")
	altar.paused = false
	run.faith_enabled = false
	var eo := Q.for_run(run, list, 1.0, 1.0, r, true)
	t.check(eo["out"] == list and (eo["rows"] as Array)[0]["why"] == &"faith_off" and r.state == st, "没开信仰：原样、不取随机")
	t.eq(altar.bless_substitute(list, 1.0, 1.0, r), list, "原入口同样不换")
	run.faith_enabled = true
	Support.cleanup("294")
