## P07-T32 swap in the same-named sword after a precheck (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_checkedgear.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Rows come from L2-12's practice with 08P1 (numeric) and 08P3. Exit 0 = the tables were written and the item uid
## counter, the global random stream and every file under user:// are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const PT := preload("res://tools/p07/p07_appraiser_check.gd")

const SEED := 20261232
const STATE_TEXT := {"before": "加工前，三件有效", "processed": "A 已加工，原条仍启用", "swapped": "卸下 A，换上未查的 C", "checked": "C 已预查并换上"}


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
	var lines: Array[String] = ["## 卡上四种对照（实测 plan()，行内为 件(演练编号→实例编号)）", "",
		"| 对照状态 | 开场盾 | 直伤增幅 | 08P1 计入 | 08P1 超限 | 08P3 计入 | 08P3 超限 |", "|---|---|---|---|---|---|---|"]
	for r in T.table():
		lines.append("| %s | %d | %d%% | %s | %s | %s | %s |" % [STATE_TEXT[r["state"]], int(r["shield"]), int(r["pct"]),
			", ".join(r["p1"]), ", ".join(r["p1_over"]), ", ".join(r["p3"]), ", ".join(r["p3_over"])])
	var s := T.fresh()
	lines.append_array(["", "## 挑战开局（第 2 章）的三把同名剑", "", "| 件 | 在位 | 预查槽 | 加工 | 08P1 | 08P3 |", "|---|---|---|---|---|---|"])
	for w in T.swords(s):
		lines.append("| %s %s | %s | %s | %d | %s | %s |" % [w["key"], w["tag"], "是" if bool(w["on"]) else "候补", str(w["checked"]),
			int(w["proc"]), "计入" if String(w["p1"]) == "" else T.text(String(w["p1"])), "计入" if String(w["p3"]) == "" else T.text(String(w["p3"]))])
	var fc := T.fight_compare(s)
	lines.append_array(["", "## 开局一战：带牌 vs 同布局无牌", "",
		"开场授予 %d，实吸收 %.1f；直伤 +%d%%；武器直接伤害带牌 %.1f / 同布局无牌 %.1f（加成 %d 次命中）。" % [int(fc["granted"]),
			StatMath.to_float(int(fc["absorbed"])), int(fc["pct"]), StatMath.to_float(int(fc["dealt_with"])), StatMath.to_float(int(fc["dealt_plain"])),
			int(fc["boosted"])]])
	return "\n".join(lines)
