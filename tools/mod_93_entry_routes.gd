## MOD-93 逐入口路线表（只读，不存档、不开局）：
##     godot --headless --path . --script res://tools/mod_93_entry_routes.gd -- --seed 7 --out table.md
## slice_ruins（预设）与 free_mode（生成）同种子 × 全开 / 关宝箱 / 关商店 / 关搜索 / 关事件 / 四项全关：
## 每个入口的结果、终点种类与路线（点号序列，逐边已核），或受阻点号、键、原因与断路来源；并列 MOD-06 开局前拒绝。退出码 0。
extends SceneTree

const CFGS := [["全开", {}], ["关宝箱", {"map.chest": false}], ["关商店", {"map.shop": false}], ["关搜索", {"map.search": false}],
	["关事件", {"map.events": false}], ["四项全关", {"map.chest": false, "map.shop": false, "map.search": false, "map.events": false}]]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var sd := 7
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	i = args.find("--seed")
	if i >= 0 and i + 1 < args.size():
		sd = int(args[i + 1])
	var lines: Array[String] = ["# MOD-93 出发前逐入口路线（种子 %d）" % sd, "",
		"| 章 | 配置 | 入口 | 结果 | 终点 | 路线 / 受阻 | 复核 | MOD-06 拒绝 |", "|---|---|---|---|---|---|---|---|"]
	for cid in ["slice_ruins", "free_mode"]:
		var ch := load(ContentPaths.asset_file("chapters", cid)) as ChapterDef
		var g: MapGraph = Mod93Routes.graph_of(ch, sd)["graph"]
		for c in CFGS:
			var r := Mod93Run.precheck(ch, Mod06Config.from(c[1]), sd)
			var refuse := ",".join((r["refuse"] as Array).map(func(x: Dictionary) -> String: return "%d(%s)" % [int(x["id"]), String(x["key"])]))
			for e in r["report"]["entries"]:
				var what := ""
				var ok := ""
				if bool(e["ok"]):
					var p: Array = e["routes"][e["kind"]]
					what = "→".join(p.map(func(x: Variant) -> String: return str(int(x))))
					ok = "合法" if Mod93Routes.verify(g, r["report"], p) == "" else Mod93Routes.verify(g, r["report"], p)
				else:
					what = " ".join((e["blocked"] as Array).map(func(m: Dictionary) -> String: return "%d %s %s" % [int(m["id"]), String(m["key"]), String(m["reason"])]))
					ok = String(e["cause"])
				lines.append("| %s | %s | %d | %s | %s | %s | %s | %s |" % [cid, String(c[0]), int(e["entry"]), "可达" if bool(e["ok"]) else "受阻",
					"%s %d" % [String(e["kind"]), int(e["end"])] if bool(e["ok"]) else "—", what, ok, refuse if refuse != "" else "—"])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
