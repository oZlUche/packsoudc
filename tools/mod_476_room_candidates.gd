## MOD-476 证据：godot --headless --path . --script res://tools/mod_476_room_candidates.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_476/mod476_room.gd")


static func _yn(b: bool) -> String:
	return "成立" if b else "不成立"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-476 留白词条候选与背包实际容纳能力（工具 tools/mod_476_room_candidates.gd 生成）")
	L.append("")
	L.append("每个情形：原 `ItemAffixes.room_possible` 与 `candidates`（只放留白一行的规则表）照跑；独立按包的真实占格枚举物品四向平移（自己转、自己平移）；再在独立的要包棋盘上把包放在 (0,0)，逐原点四朝向问原 `can_place_def` 复核。")
	L.append("「包围盒重述」= 用原式口径（非独一非封存、标签只看 tags、占格数够、包围盒够）重算，应与原式同；「轮廓 / 原盘」= 不同落法数，应相等（收货不收时原盘应为 0）。")
	L.append("")
	L.append("| 情形 | 包 | 占格 / 需要 | 排除原因（原式口径） | 包围盒 | 轮廓落法 | 原盘落法 | 原式 | 真实 | candidates 留白 | 首个差异 | 模型 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		if not bool(r["model_ok"]):
			bad += 1
		var first := true
		for b: Dictionary in r["rows"]:
			L.append("| %s | %s | %d / %d | %s | %s | %d | %d | %s | %s | %s | %s | %s |" % [r["name"] if first else "", String(b["bag"]).trim_prefix("mod476_"),
				int(b["area"]), int(b["need"]), b["why"] if String(b["why"]) != "" else "—", "够" if bool(b["bbox"]) else "不够", int(b["outline"]), int(b["board"]),
				_yn(bool(r["host"])) if first else "", _yn(bool(r["real"])) if first else "",
				("合法" if bool(r["cand_ok"]) else "排除：" + String(r["cand_why"])) if first else "",
				(String(r["first"]).trim_prefix("mod476_") if String(r["first"]) != "" else "—") if first else "",
				("一致" if bool(r["model_ok"]) else "**不一致** %s" % [r["geom_bad"]]) if first else ""])
			first = false
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。无数据库时原式不成立，但 `candidates(def, null)` 不查这一项，留白仍列为合法。" % ("是" if again else "否"))
	L.append("")
	var db := ItemDatabase.new()
	db.load_dir()
	var c := X.content(db)
	L.append("## 实装通用数据（data/items + affix_rules.json，余量 %d）" % int(c["free"]))
	L.append("")
	L.append("能得词条的道具 %d 件、包 %d 个；原式与真实轮廓分歧 %d 件。" % [int(c["items"]), int(c["bags"]), (c["diffs"] as Array).size()])
	L.append("")
	L.append("非矩形的包（占格 < 包围盒）：%s；有收货标签的包：%s。凹形差异与材质差异在实装数据里%s。" % [
		", ".join(c["shaped"]) if not (c["shaped"] as Array).is_empty() else "无", ", ".join(c["gated"]) if not (c["gated"] as Array).is_empty() else "无",
		"没有走到" if (c["diffs"] as Array).is_empty() else "走到了（见下表）"])
	if not (c["diffs"] as Array).is_empty():
		L.append("")
		L.append("| 道具 | 原式 | 真实 | 原式靠哪个包成立 |")
		L.append("|---|---|---|---|")
		for d: Dictionary in c["diffs"]:
			L.append("| %s | %s | %s | %s |" % [d["id"], _yn(bool(d["host"])), _yn(bool(d["real"])), d["via"] if String(d["via"]) != "" else "—"])
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
