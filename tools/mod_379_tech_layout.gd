## MOD-379 科技树节点对照表（只读定义，不提交、不升级、不写文件）：
##     godot --headless --path . --script res://tools/mod_379_tech_layout.gd -- --table
## 退出 0 = 实树无环、无缺前置、无负 lift、原实现与独立计算一致、倒序复核一致，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_379/mod379_tech_layout.gd")
const T := preload("res://tests/run/test_mod_379_tech_layout.gd")
const SEED := 20263790

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 实树 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "合预期" if all_ok else "不合预期"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _ids(a: Array) -> String:
	var s: Array[String] = []
	for x in a:
		s.append(String(x))
	return "，".join(s) if not s.is_empty() else "—"


static func _section(title: String, defs: Array, meta: MetaState = null) -> Array[String]:
	var rows := M.table(defs, meta)
	var lines: Array[String] = ["", "## " + title, "", "| id | 列 | lift（用到） | 前置 | 缺 | 角色 | 原深度 | 独立深度 | 原层 | 独立层 | 照写层 | 画在 | 同格 | 前置满足 |",
		"|---|---:|---|---|---|---|---:|---:|---:|---:|---:|---|---|---|"]
	for at in rows:
		var met := "—" if at.met == null else ("是" if at.met else "否（%s）" % at.met_why)
		lines.append("| %s%s | %d | %d（%d） | %s | %s | %s | %d | %s | %d | %s | %s | (%d, %d) | %s | %s |" % [String(at.id), "（第二份）" if at.dup else "",
			at.column, at.lift, at.lift_used, _ids(at.requires), _ids(at.missing), at.role, at.depth, "—" if at.dup else str(at.own_depth),
			at.row, "—" if at.dup else str(at.own_row), "—" if at.dup else str(at.raw_row), at.cell.x, at.cell.y, _ids(at.shares), met])
	var probs := M.problems(rows)
	lines.append("")
	lines.append("闭合路径：%s；原 cycle_members：%s" % [str(M.closed_paths(defs)), _ids(TechService.cycle_members(defs))])
	var oc := M.order_check(defs)
	lines.append("倒序复核：%s%s" % ["一致" if oc.same else "不一致 " + "；".join(oc.diffs), "（同 id 不比：%s）" % _ids(oc.dup_ids) if not oc.dup_ids.is_empty() else ""])
	if probs.is_empty():
		lines.append("问题：无")
	else:
		lines.append("问题：")
		for p in probs:
			lines.append("- %s · %s · %s" % [p.id, p.kind, p.note])
	return lines


static func table() -> String:
	var lines: Array[String] = ["# MOD-379 科技树节点对照"]
	var all := GameFlow.load_techs()
	for tree in TechDef.TREES:
		var defs := TechService.of_tree(all, tree)
		lines.append_array(_section("实树 · " + String(tree), defs))
		for p in M.problems(M.table(defs)):
			if p.kind != "shared_cell":
				all_ok = false
		if not M.order_check(defs).same or not M.closed_paths(defs).is_empty():
			all_ok = false
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.tech_levels = {"a": 1, "b": 1}
	lines.append_array(_section("自造 · 菱形与长链（a、b 已点）", T._diamond(), meta))
	lines.append_array(_section("自造 · 多根、缺前置、负 lift、同格", [T._t("r1"), T._t("r2", [], 1), T._t("x", ["r1", "r2"], 2), T._t("m", ["ghost"], 3),
		T._t("n", ["r1"], 0, -1), T._t("s1", [], 4), T._t("s2", [], 4)]))
	lines.append_array(_section("自造 · 环与下游", [T._t("root"), T._t("x", ["y", "root"], 1), T._t("y", ["x"], 1), T._t("z", ["x"], 2), T._t("k", ["z", "root"], 2),
		T._t("w", ["w"], 3), T._t("free", ["root"], 4)]))
	lines.append_array(_section("自造 · 同 id 两份", [T._t("a"), T._t("dd", [], 1), T._t("dd", ["a"], 2)]))
	return "\n".join(lines)
