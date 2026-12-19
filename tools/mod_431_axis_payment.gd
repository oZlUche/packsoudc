## MOD-431 证据表：门槛三种取层、轴条件、经原 _settle 的付前付后层数、实战响应次数。
## godot --headless --path . --script res://tools/mod_431_axis_payment.gd
extends SceneTree

const X := preload("res://core/run/mod_431/mod431_axis.gd")
const LAYER := ["合计", "内容层", "系统层"]


func _b(v: Variant) -> String:
	return "是" if bool(v) else "否"


func _l(d: Dictionary) -> String:
	return "内容 %d / 系统 %d / 合计 %d" % [int(d["content"]), int(d["system"]), int(d["total"])]


func _init() -> void:
	var out: Array[String] = ["# MOD-431 正负轴门槛与实际付层（轴 damage_dealt，无 buff 带层）", "", "## 门槛 OnAxisAtLeast.matches", "", "| 门槛 | 取层 | 看谁 | 那一边的层 | 响应 |", "| --- | --- | --- | --- | --- |"]
	for c in [[2, 0, true, 1, 1], [2, 1, true, 1, 1], [2, 2, true, 0, 2], [2, 0, true, 1, 0], [2, 0, true, 2, 0], [-2, 0, true, -2, 0], [-2, 0, true, -1, 0], [-2, 0, true, 0, -2], [0, 0, true, 0, 0], [0, 0, true, 1, 0], [0, 0, true, -3, 0], [2, 0, false, 2, 0]]:
		var p := X.probe_trigger(c[0], c[1], c[2], c[3], c[4])
		out.append("| %d | %s | %s | %s | %s |" % [c[0], LAYER[c[1]], "自己" if c[2] else "对手", _l(p["layers"]), _b(p["match"])])
	out.append("")
	out.append("看自己的门槛收到对手那边的轴事件：响应 %s。" % _b(X.probe_trigger(2, 0, true, 3, 0, 1)["match"]))
	out.append("")
	out.append("## 轴条件 AxisCondition.can_pay（看合计）")
	out.append("")
	out.append("| 条件 | 看谁 | 取反 | 那一边的层 | 放行 |")
	out.append("| --- | --- | --- | --- | --- |")
	for c in [[2, true, false, 1, 1], [2, true, false, 1, 0], [-2, true, false, -2, 0], [-2, true, false, -1, 0], [2, false, false, 2, 0], [2, true, true, 2, 0], [2, true, true, 1, 0], [0, true, false, 5, 0], [0, true, true, 5, 0]]:
		var p := X.probe_condition(c[0], c[1], c[2], c[3], c[4])
		out.append("| %d | %s | %s | %s | %s |" % [c[0], "自己" if c[1] else "对手", _b(c[2]), _l(p["layers"]), _b(p["pass"])])
	out.append("")
	out.append("## 整条规则经原 RuleEngine._settle")
	out.append("")
	out.append("| 消耗顺序 | 付前 | 付后 | 出手 | 拦下 | 扣层事件 | 反向 | 系统层不动 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for s in [[[["cost", 2]], 3, 1], [[["cost", 2]], 1, 2], [[["cost", 2]], 0, 0], [[["cond", 2], ["cost", 2]], 1, 1], [[["cost", 2], ["cond", 5]], 3, 0], [[["cost", -2]], 1, 0], [[["cost", 0]], 1, 0]]:
		var r := X.probe_settle(s[0], s[1], s[2])
		var names: Array = (s[0] as Array).map(func(x: Array) -> String: return ("扣 %d" % int(x[1])) if x[0] == "cost" else ("条件 ≥%d" % int(x[1])))
		out.append("| %s | %s | %s | %s | %s | %d | %s | %s |" % ["、".join(names), _l(r["before"]), _l(r["after"]), _b(r["fired"]), r["skip"] if r["skip"] != "" else "—", int(r["shifts"]), _b(r["reversed"]), _b(r["system_kept"])])
	out.append("")
	out.append("## 实战（固定种子 7，每秒给自己 +1 内容层，6 秒；另一件听门槛，Always）")
	out.append("")
	out.append("| 门槛 | 消耗 | 自己的轴事件 | 响应 | 独立预期 | 截断 | 结束时 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for f in [[2, []], [2, [["cost", 1]]], [3, [["cost", 3]]], [0, []]]:
		var g := X.fight(f[0], 0, f[1])
		out.append("| %d | %s | %d | %d | %d | %d | %s |" % [f[0], "扣 %d" % int(f[1][0][1]) if not (f[1] as Array).is_empty() else "—", (g["events"] as Array).size(), int(g["fires"]), int(g["expect"]), int(g["overflow"]), _l(g["end"])])
		if f[0] == 2 and not (f[1] as Array).is_empty():
			out.append("| | 逐条 | %s | | | | |" % " → ".join((g["events"] as Array).map(func(e: Dictionary) -> String: return "%+d=%d" % [int(e["delta"]), int(e["content"])])))
	var dir := "res://docs/collaboration/推进/工作中/claude-4/MOD-431-evidence"
	DirAccess.make_dir_recursive_absolute(dir)
	var fo := FileAccess.open(dir.path_join("axis.md"), FileAccess.WRITE)
	fo.store_string("\n".join(out) + "\n")
	fo.close()
	print("\n".join(out))
	quit()
