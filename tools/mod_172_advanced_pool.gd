## MOD-172：替换分布表（只读预览，不提交）。同种子对照原版一步完成的回报。
##
##     godot --headless --path . --script res://tools/mod_172_advanced_pool.gd -- --out out.md
extends CliTool

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const A320 := preload("res://tests/run/test_ten_ascensions_320.gd")
const P := preload("res://core/run/mod_172/mod172_pool.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	var c = NodeScreens._content()
	var four := A320._by_id(&"ascension_4")
	var lines: Array[String] = ["| 种子 | 普通战斗 | 目标 | 换 | 没合适 | 换法 | 同原版 |", "|---|---|---|---|---|---|---|"]
	var pairs := {}
	for s in [3, 11, 29, 47, 58, 101, 137, 211]:
		var base := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], P.base_of(four))
		var host := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], four)
		var p := P.plan(base, four)
		var rep: Dictionary = p["report"]
		var how: Array[String] = []
		for r in p["rows"]:
			how.append("%d:%s→%s" % [r["id"], r["from"], r["to"]])
			var key := "%s→%s" % [r["from"], r["to"]]
			pairs[key] = int(pairs.get(key, 0)) + 1
		var same := JSON.stringify(rep.get("replaced", [])) == JSON.stringify(host.advanced_report.get("replaced", []))
		lines.append("| %d | %d | %d | %d | %d | %s | %s |" % [s, rep["battles"], rep["target"], (rep["replaced"] as Array).size(), (rep["missed"] as Array).size(), " ".join(how), same])
		base.dispose()
		host.dispose()
	lines.append("")
	lines.append("| 换法 | 次数 |")
	lines.append("|---|---|")
	for k in pairs:
		lines.append("| %s | %d |" % [k, pairs[k]])
	return "\n".join(lines) + "\n"
