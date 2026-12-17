## MOD-33 躲藏与轻步两键的对照表（T24 样本真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_33_dodge.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")
const R := preload("res://core/run/mod_33/mod33_dodge_rules.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const SEED := 20261733


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _keys(h: bool, l: bool) -> Dictionary:
	return K.resolve({K.HIDE_KEY: h, K.LIGHT_KEY: l})


static func table() -> String:
	var groups: Array = [["全带", T.fresh()], ["换轻", T.swap_light(T.fresh())["state"]], ["卸件", T.toggle(T.fresh(), T.U_LAST)["state"]],
		["移除 A", T.toggle(T.fresh(), T.U_A)["state"]]]
	var combos: Array = [["全开", true, true], ["仅关躲藏", false, true], ["仅关轻步", true, false], ["全关", false, false]]
	var lines: Array[String] = ["## 三组 × 四种开关（常驻 + 层数 = 概率）", "", "| 组 | 开关 | 常驻 | 固有层 | 轻步层 | 概率 | 达标 |", "|---|---|---|---|---|---|---|"]
	for g in groups:
		for c in combos:
			var res := _keys(c[1], c[2])
			var s: Dictionary = R.confirm(res, g[1], R.ticket(res, g[1]))["state"]
			var snap: Dictionary = s["locked"]
			lines.append("| %s | %s | %d | %d | %d | %d%% | %s |" % [g[0], c[0], int(snap["hide"]), int(snap["base_layers"]), int(snap["extra_layers"]),
				int(snap["pct"]), "是" if bool(R.met(s)["met"]) else "否"])
	lines.append_array(["", "## 换轻确认后按实例的保货结果", "", "| 实例 | 名 | 委托货 | 实重 | 格 |", "|---|---|---|---|---|"])
	var on := _keys(true, true)
	var sw: Dictionary = groups[1][1]
	var locked: Dictionary = R.confirm(on, sw, R.ticket(on, sw))["state"]
	for row in locked["locked"]["rows"]:
		lines.append("| %s | %s | %s | %d | %s |" % [row[0], row[1], "是" if row[2] else "否", int(row[3]), str(row[4])])
	lines.append_array(["", "## 逐击分解", "", "| 开局 | 事件 | 取样 | 概率 | 闪过 | 层前 | 层后 | 常驻 | 下一击 |", "|---|---|---|---|---|---|---|---|---|"])
	var runs: Array = [["换轻全开", on, [["h1", 44], ["h2", 45], ["h1", 99]]], ["换轻全开", on, [["h1", 45]]],
		["换轻仅关躲藏", _keys(false, true), [["h1", 0], ["h2", 0]]], ["换轻仅关轻步", _keys(true, false), [["h1", 0], ["h2", 0]]]]
	for run_row in runs:
		var res: Dictionary = run_row[1]
		var s: Dictionary = R.confirm(res, sw, R.ticket(res, sw))["state"]
		for ev in run_row[2]:
			var r := R.hit(s, String(ev[0]), int(ev[1]))
			s = r["state"]
			var rec: Dictionary = r["res"]
			lines.append("| %s | %s%s | %d | %d%% | %s | %d | %d | %d | %d%% |" % [run_row[0], ev[0], "（重发）" if bool(rec.get("replay", false)) else "",
				int(ev[1]), int(rec["pct"]), "是" if bool(rec["dodged"]) else "否", int(rec["layers_before"]), int(rec["layers_after"]), int(rec["hide"]),
				int(rec["next"])])
	lines.append_array(["", "## 旧单", "", "| 情形 | 结果 |", "|---|---|"])
	var tk := R.ticket(on, sw)
	var moved: Dictionary = T.swap_light(T.switch(sw, T.S_SWAPPED)["state"])["state"]
	lines.append("| A 与同名 B 换位（同重） | %s |" % String(R.confirm(on, moved, tk)["why"]))
	lines.append("| 换回重件 | %s |" % String(R.confirm(on, T.swap_light(sw)["state"], tk)["why"]))
	lines.append("| 确认前关躲藏 | %s |" % String(R.confirm(_keys(false, true), sw, tk)["why"]))
	lines.append("| 原样 | %s |" % ("通过" if bool(R.confirm(on, sw, tk)["ok"]) else "拒"))
	return "\n".join(lines)
