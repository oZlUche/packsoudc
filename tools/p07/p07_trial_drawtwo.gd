## P07-T30 one appraisal shows two, and the original stays (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_drawtwo.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Rows come from L2-12's practice with 08S2 held (its pieces, its seed). Exit 0 = the tables were written and the item
## uid counter, the global random stream and every file under user:// are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const PT := preload("res://tools/p07/p07_appraiser_check.gd")

const SEED := 20261230


func run() -> void:
	var files := PT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func table() -> String:
	var lines: Array[String] = ["## 两把同名剑每个槽的预览（只看，不抽、不扣）", "",
		"| 件 | 槽 | 原条 | 合法数 | 合法备选 | 能否揭晓两条 |", "|---|---|---|---|---|---|"]
	for r in T.table():
		lines.append("| %s | %d | %s | %d | %s | %s |" % [r["key"], int(r["slot"]) + 1, r["orig"], int(r["legal"]),
			", ".join(r["ids"]), "可以" if String(r["why"]) == "" else String(r["why"])])
	var s := T.fresh()
	var pv: Dictionary = T.preview(T.select(s, T.uid_of(s, T.SW_A), 0)["state"])
	lines.append_array(["", "## sw_a 第 1 槽：首抽概率与入选两条的概率（分开列）", "", "| 备选 | 类别 | 首抽 | 入选两条 |", "|---|---|---|---|"])
	for row in pv["rows"]:
		lines.append("| %s | %s | %.1f%% | %.1f%% |" % [row["id"], row["cat"], float(row["p"]) * 100.0, float(row["two"]) * 100.0])
	lines.append_array(["", "## 同一起点的三种结局（sw_a 第 1 槽）", "", "| 选择 | 揭晓的两条 | 处理后词条 | 加工次数 | 达成 |", "|---|---|---|---|---|"])
	var names := {T.KEEP: "保留原条", 0: "采用第一条", 1: "采用第二条"}
	for e in T.endings():
		lines.append("| %s | %s | %s | %d | %s |" % [names[int(e["k"])], ", ".join(e["shown"]), ", ".join(e["after"]), int(e["proc"]),
			"是" if bool(e["met"]) else "否"])
	return "\n".join(lines)
