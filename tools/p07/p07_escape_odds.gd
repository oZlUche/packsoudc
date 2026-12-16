## P07-L2-16 Vanish in the Fuss odds (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_escape_odds.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
## Every row is a pure call on the chapter's load levels (the standard rules, or a hand-made one for "another chapter").
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const O := preload("res://core/run/faith/p07_escape_odds.gd")

const SEED := 20261216


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("usage: -- --table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func q(cells: int, weight: int, capacity: int = 48, rules: EncumbranceRules = null, probe: int = 0, std := true) -> Dictionary:
	return {"cells": cells, "weight": weight, "capacity": capacity, "rules": EncumbranceRules.standard() if std and rules == null else rules,
		"probe": probe}


static func pct(cells: int, weight: int, capacity: int = 48, probe: int = 0) -> int:
	return int(O.odds(q(cells, weight, capacity, null, probe))["pct"])


## The weight ranges of each row for [param capacity]: "≤57", "58～76", "77～105", "≥106"
static func ranges(capacity: int, rules: EncumbranceRules) -> Array[String]:
	var starts := O.level_starts(capacity, rules)
	var out: Array[String] = []
	var lo := 0
	for i in starts.size():
		out.append(("≤%d" % (starts[i] - 1)) if i == 0 else ("%d～%d" % [lo, starts[i] - 1]))
		lo = starts[i]
	out.append("≥%d" % lo)
	return out


static func level_label(rules: EncumbranceRules, level: int) -> String:
	if level <= 0:
		return O.text(O.LOAD_LIGHT)
	return Names.of(rules.row(level), "zh")


static func table() -> String:
	var std := EncumbranceRules.standard()
	var out := PackedStringArray()
	out.append("# P07-L2-16 趁乱脱身 · A1 表")
	out.append("")
	out.append("## 标准上限 48（章节档位 standard，分界 = 上限 × %s 后取整加一）" % " / ".join(PackedStringArray(std.levels.map(func(lv): return String.num(lv.over, 2)))))
	out.append("|负重|档位|行|单格|2～3 格|4 格以上|单格 + 探头|2～3 格 + 探头|4 格以上 + 探头|")
	out.append("|---|---|---|---:|---:|---:|---:|---:|---:|")
	var rs := ranges(48, std)
	var probe_w := [0] + Array(O.level_starts(48, std))
	for i in rs.size():
		var w: int = probe_w[i]
		var r := O.odds(q(1, w))
		out.append("|%s|%s|%s|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|" % [rs[i], level_label(std, i), O.text(String(r["row"])),
			pct(1, w), pct(2, w), pct(4, w), pct(1, w, 48, 1), pct(2, w, 48, 1), pct(4, w, 48, 1)])
	for why in [O.LOAD_OFF, O.LOAD_NO_CAP]:
		var qq := q(1, 200, 0 if why == O.LOAD_NO_CAP else 48, null, 0, why != O.LOAD_OFF)
		var row := []
		for c in [1, 2, 4]:
			for p in [0, 1]:
				var x := qq.duplicate()
				x["cells"] = c
				x["probe"] = p
				row.append(int(O.odds(x)["pct"]))
		out.append("|任意|%s|%s|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|" % [O.text(why), O.text(String(O.odds(qq)["row"])), row[0], row[2], row[4], row[1], row[3], row[5]])
	out.append("")
	out.append("## 分界对照（单格、无探头）")
	out.append("|负重|档位|概率|")
	out.append("|---:|---|---:|")
	for w in [57, 58, 76, 77, 105, 106]:
		var r := O.odds(q(1, w))
		out.append("|%d|%s|%d%%|" % [w, O.load_name(r, std, "zh"), int(r["pct"])])
	out.append("")
	out.append("## 两格、三格、四格（各档位分界两侧）")
	out.append("|负重|1 格|2 格|3 格|4 格|5 格|")
	out.append("|---:|---:|---:|---:|---:|---:|")
	for w in [57, 58, 76, 77, 105, 106]:
		out.append("|%d|%d%%|%d%%|%d%%|%d%%|%d%%|" % [w, pct(1, w), pct(2, w), pct(3, w), pct(4, w), pct(5, w)])
	out.append("")
	out.append("## 修正")
	out.append("|情形|概率|")
	out.append("|---|---:|")
	out.append("|轻装单格（57），无探头|%d%%|" % pct(1, 57))
	for p in [1, 2, 3]:
		out.append("|轻装单格（57），探头付 %d 点|%d%%|" % [p, pct(1, 57, 48, p)])
	out.append("|轻装单格（57），暗记 2 处、踩点 3 份、无探头|%d%%|" % int(O.odds({"cells": 1, "weight": 57, "capacity": 48, "rules": std, "marks": 2, "case": 3})["pct"]))
	out.append("|重载四格（106），无探头|%d%%|" % pct(4, 106))
	out.append("|重载四格（106），探头|%d%%|" % pct(4, 106, 48, 1))
	out.append("|两件单格（累计 2 格）轻装，探头|%d%%|" % pct(2, 30, 48, 1))
	out.append("|两件单格（累计 2 格）轻装，无探头|%d%%|" % pct(2, 30))
	out.append("")
	out.append("## 其他上限与其他章节档位（分界都由档位算出）")
	out.append("|上限|档位|各行负重|单格依次|")
	out.append("|---:|---|---|---|")
	var custom := EncumbranceRules.new()
	for over in [1.0, 1.5]:
		var lv := EncumbranceLevel.new()
		lv.over = over
		custom.levels.append(lv)
	for pair in [[30, std, "standard"], [60, std, "standard"], [48, custom, "自造 1.0 / 1.5"]]:
		var cap: int = pair[0]
		var rules: EncumbranceRules = pair[1]
		var cells_row: Array[String] = []
		var starts := [0] + Array(O.level_starts(cap, rules))
		for w in starts:
			cells_row.append("%d%%" % int(O.odds(q(1, w, cap, rules))["pct"]))
		out.append("|%d|%s|%s|%s|" % [cap, pair[2], "、".join(PackedStringArray(ranges(cap, rules))), " → ".join(PackedStringArray(cells_row))])
	out.append("")
	out.append("## 累计原始实格（L2-15 拿走记录，按身份只算一次）")
	var taken := [
		{"key": "s1:R1:m1:E1:loot#11", "hand": 1, "enc": 1, "cells": 3, "weight": 9, "count": 1},
		{"key": "s1:R1:m1:E1:loot#13", "hand": 2, "enc": 1, "cells": 1, "weight": 1, "count": 1, "dropped": true},
		{"key": "s1:R1:m1:E1:loot#12", "hand": 3, "enc": 2, "cells": 3, "weight": 9, "count": 1},
	]
	out.append("|记录|第 1 次遭遇|第 2 次遭遇|全部|")
	out.append("|---|---:|---:|---:|")
	out.append("|短剑 #11（3 格）、伤药 #13（1 格，已丢掉）；再入后短剑 #12（3 格）|%d|%d|%d|" % [O.stolen_cells(taken, 1), O.stolen_cells(taken, 2), O.stolen_cells(taken)])
	out.append("|同上，#11 重复列两次|%d|%d|%d|" % [O.stolen_cells(taken + [taken[0]], 1), O.stolen_cells(taken + [taken[0]], 2), O.stolen_cells(taken + [taken[0]])])
	out.append("")
	out.append("## 候选预计与整理后")
	var base_q := q(1, 50)
	var est := O.estimate(base_q, {"cells": 3, "weight": 9})
	var real := O.after_tidy(q(4, 59))
	var lighter := O.after_tidy(q(4, 55))
	out.append("|时机|累计格|负重|概率|一行|")
	out.append("|---|---:|---:|---:|---|")
	out.append("|候选中（已有 1 格，负重 50；候选 3 格重 9）|%d|%d|%d%%|%s|" % [int(est["cells"]), int(est["weight"]), int(est["pct"]), O.line(est, std, "zh")])
	out.append("|拿下并整理回原页（这件已在包里）|%d|%d|%d%%|%s|" % [int(real["cells"]), int(real["weight"]), int(real["pct"]), O.line(real, std, "zh")])
	out.append("|整理时另丢掉一件重 4 的东西|%d|%d|%d%%|%s|" % [int(lighter["cells"]), int(lighter["weight"]), int(lighter["pct"]), O.line(lighter, std, "en")])
	return "\n".join(out)
