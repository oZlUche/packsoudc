## MOD-477 证据：godot --headless --path . --script res://tools/mod_477_stat_presence.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_477/mod477_presence.gd")
const SHORT := {"haste": "速", "crit_chance": "暴率", "crit_damage": "暴伤", "damage": "伤", "stamina_cost": "耗"}


static func _cell(v: Array) -> String:
	if not bool(v[0]):
		return "无（%s / %s）" % [StatMath.to_float(int(v[1])), StatMath.to_float(int(v[2]))] if int(v[1]) == int(v[2]) else "无（%s / %d）" % [StatMath.to_float(int(v[1])), int(v[2])]
	var e: Array = v[5]
	return "%s=b%s f%s p%s ×%s" % [StatMath.to_float(int(v[1])), StatMath.to_float(int(e[0])), StatMath.to_float(int(e[1])), StatMath.to_float(int(e[2])), StatMath.to_float(int(v[3]))]


static func _side(s: Dictionary) -> String:
	var parts: Array = []
	for k: String in SHORT:
		var v: Array = s["vals"][k]
		if bool(v[0]) or k == "haste" or k == "crit_chance":
			parts.append("%s %s" % [SHORT[k], _cell(v)])
	return "；".join(parts)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-477 缺失属性、默认基础值与显式零（工具 tools/mod_477_stat_presence.gd 生成）")
	L.append("")
	L.append("每步在原 `StatSet` 上执行（基础用 `set_base`，加成用真实 `StatModifier.apply_to`），同时在自己的整数表上执行同样的规矩；每步读前读后各记一次键表（核读不建键），比键序与五项（速度、暴击率、暴击伤害、伤害、耐力消耗）的：有无、读数（回退 0 / 回退 −7）、基础 b、加算 f、乘算 p、乘算因子 ×。")
	L.append("缺键写作「无（回退 0 的读数 / 回退 −7 的读数）」；伤害与耐力消耗缺键时只在有键后列出。")
	L.append("")
	L.append("| 情形 | 操作 | 键序 | A 的读数 | B（副本）的读数 | 读不建键 | 对照 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		if not (r["bad"] as Array).is_empty():
			bad += 1
		var first := true
		for st: Dictionary in r["steps"]:
			var a: Dictionary = st["a"]
			var b: Dictionary = st.get("b", {})
			var made := bool(a["read_made"]) or (not b.is_empty() and bool(b["read_made"]))
			L.append("| %s | %s | %s | %s | %s | %s | %s |" % [r["name"] if first else "", st["op"], ",".join(a["keys"]) + ("；B " + ",".join(b["keys"]) if not b.is_empty() else ""),
				_side(a), _side(b) if not b.is_empty() else "—", "否" if made else "是",
				("一致" if (r["bad"] as Array).is_empty() else "**不一致** %s" % [r["bad"]]) if first else ""])
			first = false
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- `total_of` 的回退只对默认基础为 0 的属性起作用：暴击率、暴击伤害、速度缺键时一律返回默认值，传 −7 也一样。")
	L.append("- 显式写 0 的速度读 0（不回到单位元 1），与缺键读 1 不同。")
	L.append("- 暴击率 / 暴击伤害只收加算（导入时拦），但 `apply_to` 本身照样按乘算加。")
	L.append("- 次数 ≤ 0 或数值 0 时 `apply_to` 不建键；数值非 0 的乘算会先按默认基础建键（伤害建成 0）。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
