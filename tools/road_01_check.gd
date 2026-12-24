## DAILY-01：连着许多天的【今天的路】走不走得通 —— 每天那一身交给 [InsightBench] 的机器人走整局，数撤离几成。
## 同一个种子同一种走法，每次都一样，所以头三局用当天的种子走三种玩法，后面的把种子往后挪：图的底子、角色、装备不变，路和敌人换。
## 机器人不卖东西：不要钱的撤离点关了、手里不够付费的，它就困在图里，也算没撤出来。
## godot --headless --path . --script res://tools/road_01_check.gd -- <起始日期> <天数> <每天几局> [day|week] [只列不走 = list]
extends CliTool


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var from := a[0] if a.size() > 0 else SameRoad.today()
	var days := int(a[1]) if a.size() > 1 else 7
	var runs := int(a[2]) if a.size() > 2 else 4
	var kind := StringName(a[3]) if a.size() > 3 else SameRoad.DAY
	var ctx := InsightBench.content()
	var chapters: Array[ChapterDef] = []
	chapters.assign(ContentPaths.load_typed("res://data/chapters", ChapterDef))
	var characters: Array[CharacterDef] = []
	characters.assign(ContentPaths.load_typed("res://data/characters", CharacterDef))
	var bad := 0
	for i in days:
		var key := SameRoad.key_of(kind, SameRoad.back(from, -i * (7 if kind == SameRoad.WEEK else 1)))
		var p := SameRoad.plan(kind, key, chapters, characters, ctx["items"])
		var names: Array = (p["layout"] as Array).map(func(r: Dictionary) -> String: return Names.of(ctx["items"].get_def(StringName(String(r["id"])))))
		print("%s %s %s %s %s｜%s" % [key, p["chapter"], p["scale"], p["character"], p["rules"], "、".join(PackedStringArray(names))])
		if a.size() > 4 or runs <= 0:
			continue
		var out := 0
		for k in runs:
			var row := InsightBench.play(ctx, {"chapter": p["chapter"], "character": p["character"], "preset": "", "layout": p["layout"], "scale": p["scale"],
				"seed": int(p["seed"]) + floori(k / 3.0), "strategy": ["rush", "tier1", "explore"][k % 3]})
			out += 1 if row["outcome"] == "extracted" else 0
		bad += 1 if out < runs * 0.2 else 0
		print("  撤离 %d / %d" % [out, runs])
	print("不到两成的天数 %d / %d" % [bad, days])
	finish(0)
