## MOD-70 对照表：同一串动作（Mod21Run.sample）在各开关组合下，MOD-21（临时改槽）与本层（隔离副本）结果是否一致、真实槽位是否原样。
## 用法：godot --headless --path . --script res://tools/mod_70_garden_view.gd [-- --out 路径]
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var cases := [["全开", {}], ["移种关", {"gather.transplant": false}], ["尝鲜关", {"gather.taste": false}],
		["移种 + 尝鲜关", {"gather.transplant": false, "gather.taste": false}], ["借地关", {"deal.soil": false}],
		["接枝关", {"harvest.graft": false}],
		["全关", {"gather.transplant": false, "gather.taste": false, "deal.soil": false, "harvest.graft": false}],
		["尝鲜坏值", {"gather.taste": "x"}]]
	var lines: Array[String] = ["| 开关 | 接枝 | 借地 | 经验 | 金 | 种类（两战） | 盾（两战） | 用牌 | 槽位原样 | 与 MOD-21 同 |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	for c in cases:
		var a := Mod21Run.sample(Mod21Config.from(c[1]))
		var b := Mod70Run.sample(Mod21Config.from(c[1]))
		var slots := bool(b["slots_ok"])
		b.erase("slots_ok")
		lines.append("| %s | %s | %s | %d | %d | %s | %s | %s | %s | %s |" % [c[0], _w(b["steps"][1][1]), _w(b["steps"][3][1]), b["xp"],
			b["gold"], str(b["kinds"]), str(b["shield"]), ",".join(PackedStringArray(b["uses"])), "是" if slots else "否",
			"是" if b == a else "否"])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
	quit(0)


static func _w(why: Variant) -> String:
	return "成交" if String(why) == "" else String(why)
