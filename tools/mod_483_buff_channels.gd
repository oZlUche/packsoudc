## MOD-483 证据：godot --headless --path . --script res://tools/mod_483_buff_channels.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_483/mod483_channels.gd")


static func _d(d: Dictionary) -> String:
	if d.is_empty():
		return "—"
	var parts: Array = []
	for k: Variant in d:
		parts.append("%s %s→%s" % [k, d[k][0], d[k][1]])
	return "；".join(parts)


static func _rows(a: Array, with_what: bool = true) -> String:
	if a.is_empty():
		return "—"
	return " ".join(a.map(func(r: Dictionary) -> String: return "%d.%s#%d%s" % [int(r["slot"]), r["src"], int(r["n"]), (":" + String(r["what"])) if with_what and r.has("what") else ""]))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	var res := X.look()
	L.append("# MOD-483 混合增益列表在局内、掉落和战斗的实际贡献（工具 tools/mod_483_buff_channels.gd 生成）")
	L.append("")
	L.append("实装通用增益取自 data/run_buffs（guard_mainspring、card_weapon_damage、tech_hauling_1、marked、weakened，避开信仰卡）；实装增益里没有掉落效果，另拼一个通用定义 mod483_mixed（额外抽取 +2、稀有度 3 偏好 +10、负重 +2、加算伤害 +3）。")
	L.append("子项写作「槽.来源#子项序:类」。局内 / 掉落合计写作「字段 前→后」；有初值的掉落上下文 = 抽取 2、幸运 4、稀有度 3 偏好 5。")
	L.append("")
	if res.has("stopped"):
		L.append("停：%s" % res["stopped"])
		bad += 1
	for r: Dictionary in res.get("rows", []):
		var sp: Dictionary = r["split"]
		if not (r["bad"] as Array).is_empty():
			bad += 1
		L.append("## %s" % r["name"])
		L.append("")
		L.append("| 项 | 内容 |")
		L.append("|---|---|")
		L.append("| 列表 | %s |" % " / ".join(r["slots"]))
		L.append("| 局内子项 | %s |" % _rows(sp["run"]))
		L.append("| 局内单项增量 | %s |" % " / ".join((r["run_singles"] as Array).map(func(x: Dictionary) -> String: return "%s:%s %s" % [x["src"], x["what"], _d(x["delta"])])))
		L.append("| 局内合计（原 context） | %s |" % _d(r["run_total"]))
		L.append("| 掉落子项 | %s |" % _rows(sp["loot"]))
		L.append("| 掉落（新建上下文） | %s |" % _d(r["loot_fresh"]))
		L.append("| 掉落（有初值，施一次 / 同一上下文施两次） | %s / %s |" % [_d(r["loot_once"]), _d(r["loot_twice"])])
		L.append("| 两路都不收的效果 | %s |" % _rows(sp["other"]))
		L.append("| 战斗属性（原 combat_mods，顺序 = 分列） | %s |" % _rows(sp["mods"], false))
		L.append("| 规则（原 combat_rules，顺序 = 分列） | %s |" % _rows(sp["rules"], false))
		L.append("| 标签 | %s |" % (", ".join(sp["tags"]) if not (sp["tags"] as Array).is_empty() else "—"))
		L.append("| 改返回数组后重读 | %s；返回的战斗属性与定义里%s同一对象 |" % ["定义未被改动" if not bool(r["polluted"]) else "**被改动**", "是" if bool(r["shared"]) else "不是（无属性）"])
		L.append("| 对照 | %s |" % ("一致" if (r["bad"] as Array).is_empty() else "**不一致** %s" % [r["bad"]]))
		L.append("")
	var again := str(X.digest(X.look())) == str(X.digest(X.look()))
	if not again:
		bad += 1
	L.append("两轮重放逐字一致（去掉对象编号）：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 局内与掉落都不是幂等的：同一上下文再施一次就再累加一次（掉落有初值时 2 → 4 → 6）；重复定义各算一次。")
	L.append("- combat_mods / combat_rules 返回新数组，改数组不改到定义；但元素与定义是同一对象，改元素本身会改到定义。")
	L.append("- 列表里的空槽、非定义资源、无名空定义都静默跳过。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
