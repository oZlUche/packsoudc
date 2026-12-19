## MOD-444 证据：godot --headless --path . --script res://tools/mod_444_hp_share.gd -- --out <md>
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod444Share.look(Mod444Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-444 比例伤害的生命基数和受击方（工具 tools/mod_444_hp_share.gd 生成）")
	L.append("")
	L.append("主人 0 号：上限 %d、当前 %d；对手 1 号：上限 %d、当前 %d。暴击率 0，不按层。每包 = 基础值 + 比例部分；比例部分按这一包结算前的生命取基数。" % [Mod444Share.OWN_MAX, Mod444Share.OWN_CUR, Mod444Share.FOE_MAX, Mod444Share.FOE_CUR])
	L.append("")
	L.append("| 组合 | 基础值（来源） | 逐包：受击方 / 基数取自 / 基数 / 比例增量 / 原量 / 受击前→后 | 原记录一致 | 按战后终值倒推的原量 |")
	L.append("|---|---|---|---|---|")
	for r: Dictionary in res["cases"]:
		var parts: Array = []
		for w: Dictionary in r["want"]["rows"]:
			if w.has("skipped"):
				parts.append("%d / %d / %s / %s / 不打" % [w["victim"], w["base_hp_of"], w["base_hp"], w["part"]])
			else:
				parts.append("%d / %d / %s / %s / %s / %s→%s" % [w["victim"], w["base_hp_of"], w["base_hp"], w["part"], w["raw"], w["hp_before"], w["hp_after"]])
		L.append("| %s | %s（%s） | %s | %s | %s |" % [r["name"], r["want"]["base"], r["want"]["base_from"], "；".join(parts) if not parts.is_empty() else "无包", "✓" if r["ok"] else "✗", str(r["end_guess"])])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 满血（双方满血，BOTH 看自己，固定 1 + 10%）")
	L.append("")
	for r: Dictionary in res["full"]:
		L.append("- %s %s：%s" % ["✓" if r["ok"] else "✗", r["of"], JSON.stringify(r["got"])])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 实战三包（每秒：对手当前 10% + 固定 1）")
	L.append("")
	L.append("- %s %s" % ["✓" if res["fight"]["ok"] else "✗", JSON.stringify(res["fight"]["got"])])
	if not res["fight"]["ok"]:
		bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
