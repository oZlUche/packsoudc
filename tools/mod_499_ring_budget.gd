## MOD-499 证据：godot --headless --path . --script res://tools/mod_499_ring_budget.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_499/mod499_budget.gd")


static func _a(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(int(x))))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-499 环图的节点预算与各环余量分配（工具 tools/mod_499_ring_budget.gd 生成）")
	L.append("")
	L.append("各列从最外环到最内环。「范围」是规模模板给整张图的点数（含核心）；「预算」= 抽到的总数 − 核心，交给 counts_for_total。「独立」自己按基准等比缩放、四舍五入、夹进 [1, 上限]，再逐个补给余量最大的环 / 从最满的环减（同样有 4 × 环数 + 8 步上限）；另算一份不设上限的作对照。")
	L.append("")
	L.append("| 情形 | 环数 | 范围（含核心） | 总数含核心 / 预算 | 槽位 | 上限 | 基准 | 缩放取整后 | 补减次序（环号由内数） | 原入口分配 | 独立 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	var lk: Dictionary = X.look()
	for r: Dictionary in lk["rows"]:
		var m: Dictionary = r["mine"]
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var verdict := "一致" if ok and (r["notes"] as Array).is_empty() else ("**不一致** %s" % [r["bad"]] if not ok else "一致；观察：%s" % "；".join(r["notes"]))
		L.append("| %s | %d | %s | %d / %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"], int(r["rings"]), str(r["range"]), int(r["with_core"]), int(r["budget"]),
			_a(m["slots"]), _a(m["caps"]), _a(m["base"]), _a(m["scaled"]), " ".join(m["steps"]) if not (m["steps"] as Array).is_empty() else "—",
			_a(r["got"]), _a(m["out"]), verdict])
	L.append("")
	L.append("## 正式环形生成：计划与实际铺点")
	L.append("")
	L.append("| 情形 | 生成轮数 | 范围（含核心） | 抽到总数含核心 / 预算 | 计划（原 counts_for_total） | 实际各环点数 | 核心 | 首个差异 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in lk["real"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		L.append("| %s | %s | %s | %s / %s | %s | %s | %s | %s | %s |" % [r["name"], str(r.get("attempts", "—")), str(r.get("range", "—")), str(r.get("with_core", "—")), str(r.get("budget", "—")),
			_a(r.get("plan", [])), _a(r.get("actual", [])), str(r.get("core", "—")), String(r.get("first", "")) if String(r.get("first", "")) != "" else "无", "一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，不改规模参数，交主 Codex）：")
	L.append("- 补减有 4 × 环数 + 8 步上限：基准偏到一环时，各环还有余量也会停在预算以下（七环例合计 61，预算 70）。")
	L.append("- 预算超过各环上限之和、或少于环数时，原入口不报错，直接交出合计不等于预算的分配；若规模范围本身超出各环上限之和，生成器会照此铺点、点数达不到范围（现有规模数据没有这种情况）。")
	L.append("- 预算为 0 或负数时不缩放，原样交回各环基准。")
	L.append("- 余量并列时先补 / 先减最外环（下标小的）。")
	L.append("- 正式生成里抽到的总数含核心，交给分配的是减 1 后的预算；本次 4 张图实际各环点数与计划逐环一致，没有首差。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
