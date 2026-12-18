## MOD-329：真实一局（free_mode + 只开侵蚀的探针难度）实走与原地耗时，逐笔列每个结算点的深度、每个效果的门、请求、抗性、成功额、原因，
## 对照钱包 / 体力流水、原结算明细与 ActionPreview；再直接调效果列分层与余额边界。
##
##     godot --headless --path . --script res://tools/mod_329_erosion_costs.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_329_cost.gd")


static func _rows(p: Dictionary) -> String:
	var parts: PackedStringArray = []
	for n in p["nodes"]:
		if not bool(n["eroded"]):
			parts.append("点 %d 未侵蚀" % int(n["node"]))
			continue
		var es: PackedStringArray = []
		for r in n["rows"]:
			es.append("%s%s 请求 %d%s → %d（%s）" % [String(r["kind"]), "[" + String(r["gate"]) + "]" if String(r["gate"]) != "" else "", int(r["request"]),
				" −抗 %d" % int(r["resist"]) if int(r["resist"]) > 0 else "", int(r["got"]), String(r["why"]) if String(r["why"]) != "" else "门外"])
		parts.append("点 %d 深 %d：%s" % [int(n["node"]), int(n["depth"]), "；".join(es)])
	return "<br>".join(parts)


func _walk(lines: PackedStringArray, label: String, s: RunState, steps: int, waits: int) -> void:
	for i in steps + waits:
		if s.is_over():
			lines.append("| %s · 局终 | | | 体力 %d | | | | | |" % [label, s.vitality.current])
			break
		var r: Dictionary
		if i < steps:
			r = T._go(s)
		else:
			r = Mod329Cost.step(s, -1, 1)
		if r.is_empty():
			break
		var p: Dictionary = r["plan"]
		lines.append("| %s · %s %d | %d | %d → %d | %s | %s | %s | %d / %d | %d / %d | %s |" % [label, "走" if bool(p["entered"]) else "停", i + 1, int(p["actions"]),
			int(p["bands_before"]), int(p["bands"]["bands"]), _rows(p), str(r["flow"]) if not (r["flow"] as Array).is_empty() else "—",
			str(r["other"]) if not (r["other"] as Array).is_empty() else "—", int(r["money"]), int(r["vitality"]), int(r["preview"]["money"]), int(r["preview"]["vitality"]),
			"无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-329 侵蚀逐层费用与实际扣款", "",
		"free_mode 开局 + 只开侵蚀的探针难度（第 1 个行动点起，每 1 个行动点推进一带）。工具：`tools/mod_329_erosion_costs.gd`。", "",
		"## 实走与原地耗时（原 step_to / MapTravel.wait）", "",
		"「其他流水」里负数 = 回了（事件给的）。", "",
		"| 组 · 步 | 行动点 | 侵蚀带 | 逐效果（门 / 请求 / 抗性 → 实扣 / 原因） | 侵蚀流水 | 其他流水 | 实扣 钱 / 体力 | 预览 钱 / 体力 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var a := T._run([T._money(5, 1), T._vit(1, 1)])
	if a != null:
		a.wallet.balance = 200
		_walk(lines, "A 掉钱 5+1/层、体力 1+1/层", a, 6, 3)
	var b := T._run([T._money(30, 0), T._money(30, 0), T._vit(1, 0), T._vit(1, 0), T._money(1, 0, 0.5)])
	if b != null:
		b.wallet.balance = 40
		_walk(lines, "B 同类两次 + 概率 0.5（余额 40）", b, 5, 0)
	var r3 := T._run([T._vit(1, 1)], 2)
	if r3 != null:
		_walk(lines, "C 抗性 2、体力 1+1/层", r3, 5, 2)
	var d := T._run([T._money(5, 1), T._vit(1, 0)])
	if d != null:
		d.wallet.balance = 200
		_walk(lines, "D 掉钱 5+1/层、体力 1（连续停留）", d, 2, 3)
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	print(text)
	quit()
