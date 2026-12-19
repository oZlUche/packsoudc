## MOD-522 证据：godot --headless --path . --script res://tools/mod_522_slot_anchors.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_522/mod522_fill.gd")


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


static func _steps(a: Array) -> String:
	return "<br>".join(a.map(func(s: Dictionary) -> String:
		var where := "%s → %d" % [snappedf(float(s["ideal"]), 0.01), int(s["base"])]
		var how := String(s["how"])
		if how == "有锚":
			how = "有锚，挪 %d 步" % int(s["step"]) if int(s["step"]) > 0 else "有锚"
		return "%s：%s → **%d**（可接 %s）" % [where, how, int(s["pick"]), _list(s["reach"])])) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var lk: Dictionary = X.look()
	L.append("# MOD-522 不同环槽数下的内环投影与实际填点（工具 tools/mod_522_slot_anchors.gd 生成）")
	L.append("")
	L.append("「独立」用整数判锚：内环槽 s（共 N_in）与本环槽 t（共 N）的距离 × N_in = |t·N_in − s·N| 折成环，2 × 它 ≤ (2 × edge_max_slot_offset + 1) × N_in 即有锚；要几个 = 夹到 min(N − 1, floor(N × fill_cap))（至少 1，0 或不少于 N 按上限）；同一随机状态 randf 一次转角度；每个理想位置四舍五入成槽，从 0 步起先 + 后 − 找没占过且有锚的，最远 floor(步长) 步；找不到退回理想槽，占了往后挪。与原 _choose_filled_slots 的所选槽、随机状态逐项比。「可接」= 有锚范围里的内环槽。")
	L.append("")
	L.append("| 情形 | 本环 / 内环槽数 | 内环已选 | 槽位偏移上限 | 要 → 上限 → 实取 | 步长 / 转角 | 逐个：理想 → 槽：结果（可接） | 所选槽 | 原所选 | 浮点!=整数的槽 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var fd: Array = (r["float_diff"] as Array).map(func(d: Dictionary) -> String: return "%d（浮点%s、整数%s）" % [int(d["slot"]), "有" if d["float"] else "无", "有" if d["exact"] else "无"])
		L.append("| %s | %d / %d | %s | %d | %d → %d → %d | %s | %s | %s | %s | %s | %s |" % [r["name"], int(r["slots"]), int(r["inner_slots"]), _list(r["inner"]),
			int(r["max_slot"]), int(r["want"]), int(r["cap"]), int(r["n"]), "全填，不耗随机数" if r["full"] else "%s / %s" % [snappedf(float(r["stride"]), 0.01), snappedf(float(r["offset"]), 0.01)],
			_steps(r["steps"]), _list(r["out"]), _list(r["host_out"]), _list(fd), ("一致" if not r["by_float"] else "浮点临界：按浮点判重放得 %s，与原一致" % _list(r["float_out"])) if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	var fz := X.fuzz(3000, 522)
	if int(fz["bad"]) > 0:
		bad += 1
	L.append("随机槽表 3000 组（本环 4～30 槽、内环 1～30 槽随机占、要 0～槽数 + 2、偏移上限 0～2、fill_cap 0.5～0.95）：不一致 %d，浮点临界 %d，退回理想槽 %d 次，其中往后挪 %d 次，挪 2 步及以上才找到锚 %d 次。" % [
		int(fz["bad"]), int(fz["by_float"]), int(fz["fallback"]), int(fz["moved"]), int(fz["far"])])
	L.append("")
	L.append("## 正式环图（free_mode；规模按开局路径深拷贝后 apply_scale）")
	L.append("")
	L.append("每次 _choose_filled_slots 调用（整图重试一轮调一圈，由内向外）：")
	L.append("")
	L.append("| 种子 · 规模 | 第几次 | 本环 / 内环槽数 | 内环已选数 | 要 → 实取 | 所选槽 | 退回理想槽 | 与原一致 | 随机状态 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		if not (r["bad"] as Array).is_empty():
			bad += 1
		var i := 0
		for c: Dictionary in r["rows"]:
			i += 1
			var fb := (c["steps"] as Array).filter(func(s: Dictionary) -> bool: return String(s["how"]).begins_with("退回")).size()
			L.append("| %s | %d | %d / %d | %d | %d → %d | %s | %d | %s | %s |" % ["%d · %s" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置"] if i == 1 else "",
				i, int(c["slots"]), int(c["inner_slots"]), (c["inner"] as Array).size(), int(c["want"]), int(c["n"]), _list(c["out"]), fb,
				"是" if c["same"] else ("浮点临界" if c.get("by_float", false) else "**否**"), "一致" if c["rng_same"] else "**不同**"])
	L.append("")
	L.append("成图（最后一轮）逐点：可接 = 有锚范围里的内环槽；候选 = 连候选边那一步后实际连上的内环槽；成图 = 最后路网里向内的边数（断边、隔离之后）。第 1 环直接连核心。")
	L.append("")
	L.append("| 种子 · 规模 | 环 | 槽 | 点 | 可接 | 候选向内 | 成图向内边数 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var i := 0
		for n: Dictionary in r["nodes"]:
			i += 1
			L.append("| %s | %d | %d | %d | %s | %s | %d |" % ["%d · %s" % [int(r["seed"]), r["scale"] if r["scale"] != "" else "章节原配置"] if i == 1 else "",
				int(n["ring"]), int(n["slot"]), int(n["id"]), _list(n["reach"]), _list(n["cand"]), int(n["final"])])
	L.append("")
	L.append("扫描（每档 80 个种子 5101～5180）：")
	L.append("")
	L.append("| 规模 | 出图 | 选槽调用 | 逐个落点 | 退回理想槽 | 其中往后挪 | 挪 2 步及以上 | 浮点临界 | 第 2 环起的点 | 可接 | 无锚 | 候选有向内边 | 可接却没连候选 | 无锚却有候选 | 候选超出可接 | 成图没有向内边 | 第 1 环成图没连核心 | 对照不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc: String in ["", "small", "medium", "large"]:
		var s := X.scan(sc, 5101, 80)
		if int(s["bad"]) > 0:
			bad += 1
		L.append("| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [sc if sc != "" else "章节原配置", int(s["made"]), int(s["calls"]),
			int(s["steps"]), int(s["fallback"]), int(s["moved"]), int(s["far"]), int(s["by_float"]), int(s["nodes"]) - int(s["core"]), int(s["anchored"]), int(s["unanchored"]),
			int(s["cand_in"]), int(s["anchored_no_cand"]), int(s["unanchored_cand"]), int(s["cand_outside"]), int(s["final_none"]), int(s["core_final_none"]), int(s["bad"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 原注释说「先在半步之内找，找不到再放宽到一整步」，代码从 0 步起直接找到 floor(步长) 步，先 + 后 −。锚稀时几个理想位置都被吸到同一锚点两边（跨零例：12 槽要 3 个，挤成 0 1 11，第一个从理想槽 4 挪了 3 步）。")
	L.append("- 退回理想槽后撞到已占的只往 + 方向挪，挪到的槽不再查锚（填充上限·自动例末个挪 4 步落 3）。")
	L.append("- 判锚用浮点：投影正好落在半槽边界时会差一点（浮点半槽临界例：39 槽、内环 26 槽、偏移上限 0，槽 23 离锚 22.5 被判无锚，原选了 24）；正式配置（偏移上限 1、≤ 28 槽）下扫描未出现。")
	L.append("- 第 1 环的内环记作核心 1 个槽、投到槽 0，第 1 环找锚只认槽 0 附近；第 1 环的点实际都直连核心，这个锚只影响落点，不影响能否向内连。")
	L.append("- 正式图第 2 环起的点全部有锚（无锚 0）；退回理想槽落下的点都在第 1 环或挪到了有锚的槽。可接只说明「够得着」：候选向内边都在可接范围里、可接的点都至少连上一条；成图里因断边 / 隔离没有向内边的点另列，不算选槽的结果。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
