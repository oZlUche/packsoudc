## MOD-490 证据：godot --headless --path . --script res://tools/mod_490_treasure_weights.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_490/mod490_treasure.gd")


static func _f(a: Array) -> String:
	return " / ".join(a.map(func(x: Variant) -> String: return ("%.2f" % float(x)).trim_suffix("0").trim_suffix("0").trim_suffix("."))) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-490 珍宝抽档、空档回退和多标签选件（工具 tools/mod_490_treasure_weights.gd 生成）")
	L.append("")
	L.append("库（登记次序）：t5a(5) / t4c(4, cursed) / t3b(3, armor) / t4a(4, weapon armor) / n4(4, weapon，无珍宝标签) / t4b(4, ring) / t3a(3, weapon)。珍宝概率固定 1、不吃修正，仍每次掷一次。")
	L.append("「档权重」按升序档位列；「档」= 抽中的档 → 实际取的档；「方式」= 本档 / 改取 / 全空 / 无可选档。下一随机值 = roll 结束后同一随机数再取一次。")
	L.append("")
	L.append("| 情形 | 配置 | 次 | 档权重 | 档 | 候选 | 件权重 | 抽中 | 方式 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var sc := X.scene(String(r["name"]))
		var conf := "权重 %s" % [sc["weights"]]
		for k: String in ["bias", "cat", "carried", "drop", "only"]:
			if sc.has(k):
				conf += "；%s %s" % [k, sc[k]]
		var first := true
		for t: Dictionary in r["mine"]["tries"]:
			L.append("| %s | %s | %d | %s | %s → %s（%s） | %s | %s | %s | %s | %s |" % [r["name"] if first else "", conf if first else "", int(t["no"]),
				_f(t["rarity_weights"]), str(t["rarity"]), str(t["took"]), t["rarity_by"], " ".join(t["cands"]) if not (t["cands"] as Array).is_empty() else "—",
				_f(t.get("item_weights", [])) + ("（%s）" % t["item_by"] if t.has("item_by") else ""), t["pick"] if String(t["pick"]) != "" else "—", t["kind"],
				("一致" if ok else "**不一致** %s" % [r["bad"]]) if first else ""])
			first = false
		L.append("| | | 合计 | | | | | %s | missing %d | 下一随机值 %.6f / %.6f |" % [" ".join(r["got"]["treasure"]) if not (r["got"]["treasure"] as Array).is_empty() else "—",
			int(r["got"]["missing"]), float(r["mine"]["next"]), float(r["got"]["next"])])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 权重表键写成「04」时，档位列表把它算作 4 档，但取权重按「4」查，得 0；该档实际永远抽不到，也不报错。")
	L.append("- 档权重全零时不掷随机数，直接取最高档；件权重全零时改用等概率（多掷一次 randi_range），两层的回退方向不同。")
	L.append("- 抽中空档后按升序改取第一个有件的档，不按权重重抽，所以改取总是偏向低档。")
	L.append("- 配置一档都没有（无可选档）与有档但无件（全空）都只记 treasure_missing，结果里分不出来。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
