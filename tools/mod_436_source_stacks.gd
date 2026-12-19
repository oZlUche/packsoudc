## MOD-436 证据：godot --headless --path . --script res://tools/mod_436_source_stacks.gd -- --out <md>
## 构造矩阵（候选值、期望、反推的量、两次执行结果）、实战组合、真实反应
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod436Source.look(Mod436Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-436 按层效果的取值来源与优先级（工具 tools/mod_436_source_stacks.gd 生成）")
	L.append("")
	L.append("候选值互异：反应 %d、状态层 %d、施加增量 %d、缺省 1。四种按层效果：伤害 1 点 / 对手轴 +1 / 对手探针状态 1 层 / 自己耐力 −1，各乘量；同一上下文连跑两次。" % [Mod436Source.R_VAL, Mod436Source.B_VAL, Mod436Source.D_VAL])
	L.append("")
	L.append("## 构造矩阵")
	L.append("")
	L.append("| 组合 | 实战可达 | 期望（来源） | 反推的量 | 第 1 次 伤/轴/状态/耐力 | 第 2 次 | 一致 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in res["probes"]:
		var a: Dictionary = r["rows"][0]
		var b: Dictionary = r["rows"][1]
		L.append("| %s | %s | %d（%s） | %s | %d/%d/%d/%d | %d/%d/%d/%d | %s |" % [r["name"], "是" if r["reachable"] else "仅构造", r["want"]["value"], r["want"]["from"], str(r["used"]),
			a["damage"], a["axis"], a["status"], a["stamina"], b["damage"], b["axis"], b["status"], b["stamina"], "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 实战组合（固定种子 %d）" % Mod436Source.SEED)
	L.append("")
	for f: Dictionary in res["fights"]:
		L.append("- %s %s：每下应 %d，实得 %s" % ["✓" if f["ok"] else "✗", f["kind"], f["want"], str(f["hits"])])
		if not f["ok"]:
			bad += 1
	L.append("")
	L.append("## 真实反应（不改配方）")
	L.append("")
	for pair in [[&"bleed", &"fire", 4, 6], [&"poison", &"fire", 6, 2], [&"bleed", &"ice", 3, 5], [&"poison", &"ice", 3, 5], [&"bleed", &"poison", 3, 5], [&"poison", &"lightning", 3, 5]]:
		var r := Mod436Source.reaction_fight(pair[0], pair[1], pair[2], pair[3])
		if r.has("skipped"):
			L.append("- 跳过 %s + %s：%s" % [pair[0], pair[1], str(r)])
			continue
		L.append("- %s %s（已有 %s %d + 新来 %s %d）：%s；同场普通规则 %s" % ["✓" if r["ok"] else "✗", r["reaction"], r["present_mark"], pair[2], r["incoming_mark"], pair[3], str(r["rows"]), str(r["plain"])])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
