## MOD-445 证据：godot --headless --path . --script res://tools/mod_445_bag_budget.gd -- --out <md>
extends SceneTree


static func _rules(rs: Array) -> String:
	var parts: Array = []
	for i in rs.size():
		var r: Dictionary = rs[i]
		var bits: Array = []
		for f: Array in r["fixed"]:
			bits.append("%s %s" % [f[0], f[1]])
		for s: Array in r["stat"]:
			bits.append("%s 读 %s（写 %s）" % [s[0], s[1], s[2]])
		var lim := "无限" if int(r["uses"]) < 0 else "限 %d" % int(r["uses"])
		var other := "" if (r["other"] as Array).is_empty() else " + " + ",".join(r["other"])
		parts.append("%d：%s；%s%s" % [i, "，".join(bits), lim, other])
	return "<br>".join(parts)


static func _stats(st: Dictionary) -> String:
	var bits: Array = []
	for k in Mod445Budget.RES_KEYS:
		bits.append("%s %s" % [k, st.get(k, "-")])
	return "，".join(bits)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod445Budget.look(Mod445Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-445 包内规则的回复倍率与每场限次（工具 tools/mod_445_bag_budget.gd 生成）")
	L.append("")
	L.append("通用消耗品（标签 consumable + potion）四条规则，每 1 秒自发：0 固定回血 5 限 2 次；1 按属性 heal_amount 回血 + 固定扣耐力 2，限 1 次且另耗 1 耐力；2 固定回耐力 3 无限次；3 固定回血 1、限次写 0。")
	L.append("自身属性：max_hp 3、regen_hp 5、max_stamina -2、heal_amount 6。主人上限 %d、当前 %d，实战 %s 秒，固定种子。" % [Mod445Budget.OWN_MAX, Mod445Budget.OWN_CUR, Mod445Budget.FIGHT_SEC])
	L.append("")
	L.append("| 场景 | UID | 倍率 / 加次 | 资源基础值（编译后） | 规则：固定获得量 / 按属性读取 / 每场限次 | 实战出手次数（规则 0..3） / 回血每次 | 一致 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in res["rows"]:
		var live := "—"
		if r.has("live"):
			live = "%s / %s" % [str(r["live"]["fires"]), str(r["live"]["heals"])]
		L.append("| %s | %d | ×%s / +%d | %s | %s | %s | %s |" % [r["name"], r["uid"], r["mult"], r["extra"], _stats(r["got"].get("stats", {})), _rules(r["got"].get("rules", [])), live, "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
			L.append("| -> 预期 | | | %s | %s | %s | |" % [_stats(r["want"]["stats"]), _rules(r["want"]["rules"]), str(r.get("live_want", "—"))])
	L.append("")
	L.append("## 副本与原件")
	L.append("")
	var want_notes := {"two_copies_apart": true, "scaled_not_def": true, "recompile_same": true, "def_potion": true, "def_wide": true, "def_food": true, "bags_unchanged": true}
	for k in res["notes"]:
		var v: Variant = res["notes"][k]
		var ok: bool = not want_notes.has(k) or v == want_notes[k]
		L.append("- %s %s：%s" % ["✓" if ok else "✗", k, str(v)])
		if not ok:
			bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
