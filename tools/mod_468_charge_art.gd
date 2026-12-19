## MOD-468 证据：godot --headless --path . --script res://tools/mod_468_charge_art.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_468/mod468_art.gd")


static func _v(v: int) -> String:
	return "本图" if v < 0 else "c%d" % v


static func _ivs(a: Array) -> String:
	return " ".join(a.map(func(r: Array) -> String: return "%s=%s" % [_v(int(r[0])), str(r[1]) if int(r[1]) == int(r[2]) else "%d～%d" % [int(r[1]), int(r[2])]]))


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-468 剩余耐久对应的图档与破损稀有度（工具 tools/mod_468_charge_art.gd 生成）")
	L.append("")
	L.append("普通物品留在 3×3 盘的 (1,1)，从起始剩余逐次 spend_charge(1) 到零，零再扣一次，再经 JSON 存读回。每步原 art_variant / rarity() 与整数区间还原对照。图号只按清单说有没有，未加载图片，不算渲染通过。")
	L.append("")
	L.append("| 情形 | 满 / 张数 / 降档 / 稀有度 | 起始 | 逐步 剩余:图号:稀有度 | 区间 | 零再扣 扣前→返回→扣后 | 读回 | 能取到而超出张数 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		var s: Dictionary = X.scene(String(r["name"]))
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var st := " ".join((r["steps"] as Array).map(func(x: Dictionary) -> String: return "%d:%s:%d" % [int(x["c"]), _v(int(x["art"])), int(x["rar"])]))
		var ag: Array = r["again"]
		var rb: Dictionary = r["readback"]
		L.append("| %s | %d / %d / %d / %d | %s | %s | %s | %d→%d→%d | 剩 %d、%s、稀有度 %d | %s | %s |" % [r["name"], int(s["max"]), int(s["levels"]), int(s["drop"]), int(s["rarity"]),
			"不写（按满）" if int(s["start"]) == X.NONE else str(s["start"]), st, _ivs(r["intervals"]), int(ag[0]), int(ag[1]), int(ag[2]),
			int(rb["c"]), _v(int(rb["art"])), int(rb["rar"]), ",".join((r["unpainted"] as Array).map(func(v: int) -> String: return "c%d" % v)) if not (r["unpainted"] as Array).is_empty() else "—",
			"一致" if ok else "**不一致** %s" % [r["bad"]]])
	L.append("")
	var diff := 0
	for m in range(1, 61):
		for lv in range(1, 16):
			var w := X.wear(m, lv, 0)
			for c in range(-1, m + 2):
				if w.art_variant(c) != X.band(c, m, lv):
					diff += 1
	L.append("浮点原式与整数区间逐值比：满 1～60 × 张数 1～15 × 剩余 -1～满 + 1，不同 %d 处。" % diff)
	if diff != 0:
		bad += 1
	L.append("")
	L.append("## 实装有耐久的道具（data/items）与图档清单（assets/items/manifest.json 的 variants）")
	L.append("")
	var db := ItemDatabase.new()
	db.load_dir()
	L.append("清单%s。" % ("在" if FileAccess.file_exists(X.MANIFEST) else "不在（不判有无图）"))
	L.append("")
	L.append("| 道具 | 满 / 张数 / 降档 / 稀有度 | 能取到 | 清单里有 | 能取到而清单没有（回落本图） |")
	L.append("|---|---|---|---|---|")
	var none_drawn := 0
	for r: Dictionary in X.content_rows(db):
		if (r["have"] as Array).is_empty():
			none_drawn += 1
			continue
		L.append("| %s | %d / %d / %d / %d | %s | %s | %s |" % [r["id"], int(r["max"]), int(r["levels"]), int(r["drop"]), int(r["rarity"]),
			",".join((r["taken"] as Array).map(func(v: int) -> String: return "c%d" % v)), ",".join(r["have"]),
			",".join((r["missing"] as Array).map(func(v: int) -> String: return "c%d" % v)) if not (r["missing"] as Array).is_empty() else "—"])
	L.append("")
	L.append("另有 %d 件有耐久的道具清单里没有任何变体图（没满时全部回落本图），逐件列在下面：" % none_drawn)
	L.append("")
	for r: Dictionary in X.content_rows(db):
		if (r["have"] as Array).is_empty():
			L.append("- %s：满 %d、%d 张、降 %d 档、稀有度 %d，能取到 %s" % [r["id"], int(r["max"]), int(r["levels"]), int(r["drop"]), int(r["rarity"]),
				",".join((r["taken"] as Array).map(func(v: int) -> String: return "c%d" % v))])
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
