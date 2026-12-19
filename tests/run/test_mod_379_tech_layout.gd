## MOD-379：科技前置深度与显示层级。实树（数值、机制两棵分别算）与自造依赖：菱形、多根、缺前置、负 lift、同格、成环与环的下游、
## 同 id 两份；每项都交换定义顺序复核。只读位置与依赖，不提交、不升级。
extends RefCounted

const M := preload("res://core/run/mod_379/mod379_tech_layout.gd")


static func _t(id: String, requires: Array = [], column: int = 0, lift: int = 0) -> TechDef:
	var def := TechDef.new()
	def.id = StringName(id)
	def.column = column
	def.lift = lift
	for r in requires:
		def.requires.append(StringName(String(r)))
	return def


static func _by(rows: Array, id: String) -> Dictionary:
	for at in rows:
		if String(at.id) == id and not at.dup:
			return at
	return {}


static func _kinds(probs: Array, id: String) -> Array:
	var out: Array = []
	for p in probs:
		if p.id == id:
			out.append(p.kind)
	return out


## 菱形加一条长链：a → b、c → d；a → e → f；g ← b、f（最长链 a-e-f-g = 3）
static func _diamond() -> Array:
	return [_t("a"), _t("b", ["a"]), _t("c", ["a"], 1), _t("d", ["b", "c"]), _t("e", ["a"], 2), _t("f", ["e"], 2), _t("g", ["b", "f"])]


static func run_diamond(t: TestCase) -> void:
	t.begin("MOD-379 · 菱形与长链：深度取最长前置链，层同深度（无 lift）")
	var defs := _diamond()
	var rows := M.table(defs)
	var want := {"a": 0, "b": 1, "c": 1, "d": 2, "e": 1, "f": 2, "g": 3}
	for id in want:
		var at := _by(rows, id)
		t.eq(at.own_depth, want[id], "%s 独立深度" % id)
		t.eq(at.depth, want[id], "%s 原 depth_of" % id)
		t.eq(at.row, want[id], "%s 原 row_of" % id)
	t.eq(_by(rows, "c").cell, Vector2i(1, 1), "c：第 1 列第 1 层")
	t.eq(_by(rows, "g").cell, Vector2i(0, 3), "g：走长链到第 3 层")
	t.check(M.closed_paths(defs).is_empty(), "菱形不是环（两条路汇合不算闭合）")
	t.check(TechService.cycle_members(defs).is_empty(), "原实现也不当环")
	var probs := M.problems(rows)
	t.eq(_kinds(probs, "d"), [], "d 没有问题")
	t.eq(_kinds(probs, "g"), [], "g 没有问题")
	t.check(M.order_check(defs).same, "倒序后一样")


static func run_roots_missing(t: TestCase) -> void:
	t.begin("MOD-379 · 多根与缺前置：缺的当没写，连线漏画；前置是否满足按等级")
	var defs := [_t("r1"), _t("r2", [], 1), _t("x", ["r1", "r2"], 2), _t("m", ["ghost"], 3), _t("m2", ["r1", "ghost"], 4)]
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.tech_levels = {"r1": 1, "ghost": 0}
	var rows := M.table(defs, meta)
	t.eq(_by(rows, "x").own_depth, 1, "两个根汇合：1")
	t.eq(_by(rows, "m").depth, 0, "前置查不到：原 depth_of 当根 0")
	t.eq(_by(rows, "m").own_depth, 0, "独立也 0")
	t.eq(_by(rows, "m2").own_depth, 1, "一个查得到一个查不到：按查得到的 1")
	t.eq(_by(rows, "m").missing, [&"ghost"] as Array[StringName], "列出缺的")
	t.eq(_by(rows, "x").met, false, "r2 没点：x 前置未满足")
	t.eq(_by(rows, "x").met_why, "r2", "缺 r2")
	t.eq(_by(rows, "m").met, false, "缺定义的前置永远 0 级：不满足")
	t.eq(_by(rows, "m").met_why, "ghost（查不到）", "标出查不到")
	t.eq(_by(rows, "r1").met, true, "根：满足")
	var probs := M.problems(rows)
	t.check("missing_prereq" in _kinds(probs, "m") and "missing_prereq" in _kinds(probs, "m2"), "缺前置报出")
	t.check(M.order_check(defs).same, "倒序后一样")


static func run_lift(t: TestCase) -> void:
	t.begin("MOD-379 · lift：正的整串往上挪，负的当 0 用（照写会压到前置同层）")
	var defs := [_t("a"), _t("p", [], 1, 2), _t("q", ["p"], 1), _t("n", ["a"], 0, -1), _t("n2", ["n"], 0)]
	var rows := M.table(defs)
	t.eq(_by(rows, "p").cell, Vector2i(1, 2), "根 lift 2：第 2 层")
	t.eq(_by(rows, "p").own_depth, 0, "深度不受 lift 影响")
	t.eq(_by(rows, "q").cell, Vector2i(1, 3), "q ← p：p 的层 + 1 = 3（lift 跟着下游走）")
	t.eq(_by(rows, "q").own_depth, 1, "q 深度 1")
	var n := _by(rows, "n")
	t.eq(n.cell, Vector2i(0, 1), "负 lift 当 0：第 1 层")
	t.eq(n.lift_used, 0, "用到的 lift 0")
	t.eq(n.raw_row, 0, "照写 −1 会落在第 0 层，和前置 a 同层")
	t.eq(_by(rows, "n2").cell, Vector2i(0, 2), "n2 跟着 n")
	var probs := M.problems(rows)
	t.check("negative_lift" in _kinds(probs, "n"), "负 lift 报出")
	t.eq(_kinds(probs, "p"), [], "正 lift 不算问题")
	t.check(M.order_check(defs).same, "倒序后一样")


static func run_shared_cell(t: TestCase) -> void:
	t.begin("MOD-379 · 同格：同列同层的并排（界面按 order、id 排）")
	var defs := [_t("s1", [], 3), _t("s2", [], 3), _t("s3", ["s1"], 3, -1)]
	var rows := M.table(defs)
	t.eq(_by(rows, "s1").shares, [&"s2"], "s1 与 s2 同格")
	t.eq(_by(rows, "s3").shares, [], "s3 负 lift 被挡住，没落到 s1 那格")
	t.check("shared_cell" in _kinds(M.problems(rows), "s2"), "同格报出")


static func run_cycles(t: TestCase) -> void:
	t.begin("MOD-379 · 成环：闭合路径上的和被牵连的下游分开；原实现都 −1、都画到第 0 层")
	var defs := [_t("root"), _t("x", ["y", "root"], 1), _t("y", ["x"], 1), _t("z", ["x"], 2), _t("k", ["z", "root"], 2), _t("w", ["w"], 3),
		_t("free", ["root"], 4)]
	t.eq(M.closed_paths(defs), [[&"w"], [&"x", &"y"]], "两条闭合路径：w 自己、x ↔ y")
	var orig := TechService.cycle_members(defs)
	t.eq(orig.size(), 5, "原 cycle_members 连下游 z、k 一起算进来：%s" % str(orig))
	var rows := M.table(defs)
	t.eq(_by(rows, "x").role, M.ROLE_MEMBER, "x 在环上")
	t.eq(_by(rows, "w").role, M.ROLE_MEMBER, "w 自己要求自己")
	t.eq(_by(rows, "z").role, M.ROLE_AFFECTED, "z 只是被牵连")
	t.eq(_by(rows, "k").role, M.ROLE_AFFECTED, "k 隔一层也被牵连")
	t.eq(_by(rows, "free").role, M.ROLE_NONE, "free 无关")
	t.eq(_by(rows, "free").own_depth, 1, "free 深度照常 1")
	for id in ["x", "y", "z", "k", "w"]:
		var at := _by(rows, id)
		t.eq(at.depth, -1, "%s 原 depth −1" % id)
		t.eq(at.row, -1, "%s 原 row −1" % id)
		t.eq(at.cell.y, 0, "%s layout 钳到第 0 层" % id)
		t.check(at.drift, "%s 位置偏差" % id)
	var probs := M.problems(rows)
	t.check("negative_depth" in _kinds(probs, "z"), "z 负深度报出")
	t.check("shared_cell" in _kinds(probs, "x"), "x、y 都挤在第 1 列第 0 层")
	t.check(M.order_check(defs).same, "倒序后一样：%s" % str(M.order_check(defs).diffs))


static func run_dup(t: TestCase) -> void:
	t.begin("MOD-379 · 同 id 两份：find 取第一份，layout 留最后一份的格位，两份画同格")
	var defs := [_t("a"), _t("dd", [], 1), _t("dd", ["a"], 2)]
	var rows := M.table(defs)
	t.eq(TechService.layout(defs)[&"dd"], Vector2i(2, 1), "layout 留后一份（第 2 列第 1 层）")
	t.eq(_by(rows, "dd").column, 1, "find 那份在第 1 列")
	t.check(_by(rows, "dd").drift, "第一份独立算第 0 层，被画到第 1 层")
	t.check("dup" in _kinds(M.problems(rows), "dd"), "同 id 报出")
	var oc := M.order_check(defs)
	t.eq(oc.dup_ids, [&"dd"], "倒序复核时同 id 单独列出，不比")
	var rev := defs.duplicate()
	rev.reverse()
	t.eq(TechService.layout(rev)[&"dd"], Vector2i(1, 0), "倒过来 layout 留第 1 列那份")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-379 · 实树：两棵树分别算，原实现与独立计算一致，无环、无缺前置、无负 lift")
	var all := GameFlow.load_techs()
	for tree in TechDef.TREES:
		var defs := TechService.of_tree(all, tree)
		var rows := M.table(defs)
		t.check(not rows.is_empty(), "%s 有节点" % tree)
		var bad: Array = []
		for p in M.problems(rows):
			if p.kind != "shared_cell":
				bad.append(p)
		t.eq(bad, [], "%s：除同格外没有问题" % tree)
		t.check(M.order_check(defs).same, "%s 倒序后一样" % tree)
		t.check(M.closed_paths(defs).is_empty(), "%s 无环" % tree)
	var stat := M.table(TechService.of_tree(all, TechDef.TREE_STAT))
	t.eq(_by(stat, "undaunted").shares, [&"board_cols"], "不屈与加宽背架同格并排（第 1 列第 2 层）")
	var mech := M.table(TechService.of_tree(all, TechDef.TREE_MECHANISM))
	t.eq(_by(mech, "pack").own_depth, 0, "行囊是根")
	t.eq(_by(mech, "pack").cell, Vector2i(0, 2), "行囊 lift 2：第 0 列第 2 层")
	t.eq(_by(mech, "staffcraft").cell, Vector2i(2, 2), "法杖 lift 1：第 2 列第 2 层")
