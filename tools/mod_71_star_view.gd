## MOD-71 对照表：MOD-24 六串样本在各开关组合下，MOD-24（临时改槽）与本层（替身）结果、记录是否一致、真实槽位是否原样，
## 以及每串最后的余次、已揭晓待选与改过的点数。
## 用法：godot --headless --path . --script res://tools/mod_71_star_view.gd [-- --out 路径]
extends SceneTree

const T := preload("res://tests/run/test_mod_71_star_view.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var cfgs := [["全开", {}], ["发起关", {"reroll.start": false}], ["双选关", {"reroll.two": false}], ["反悔关", {"reroll.regret": false}],
		["扩距 + 排除关", {"reroll.far": false, "reroll.avoid": false}],
		["抵达四项关", {"arrive.hit": false, "arrive.marker": false, "arrive.shield": false, "arrive.exp": false}]]
	var lines: Array[String] = ["| 开关 | 样本 | 成交 / 步数 | 余次 | 改过的点 | 槽位原样 | 与 MOD-24 同 |", "|---|---|---|---|---|---|---|"]
	for c in cfgs:
		for key in T.SEQS:
			var a := P.open(M.FULL, T.SEQS[key][0])
			var b := P.open(M.FULL, T.SEQS[key][0])
			var ra: Array = []
			for act in T.SEQS[key][1]:
				var cfg := Mod24Config.from(c[1])
				match String(act[0]):
					"confirm":
						ra.append(Mod24Star.confirm(a, cfg, int(act[1]), act[2] if act.size() > 2 else {}))
					"choose":
						ra.append(Mod24Star.choose(a, cfg, int(act[1])))
					"keep":
						ra.append(Mod24Star.keep(a, cfg))
					"adopt":
						ra.append(Mod24Star.adopt(a, cfg))
					"step":
						ra.append(Mod24Star.step_to(a, cfg, int(act[1])))
					"next":
						ra.append(Mod24Star.next_chapter(a, cfg))
			var rb := T._run71(b, Mod24Config.from(c[1]), T.SEQS[key][1])
			var ok := 0
			for r in rb[0]:
				ok += 1 if String((r as Dictionary).get("why", "x")) in ["", "ok"] else 0
			var same := T._strip(rb[0]) == T._strip(ra) and T._rec(a) == T._rec(b)
			lines.append("| %s | %s | %d / %d | %d | %d | %s | %s |" % [c[0], key, ok, (rb[0] as Array).size(), b.left(),
				(b.record["changed"] as Dictionary).size(), "是" if rb[1] else "否", "是" if same else "否"])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
	quit(0)
