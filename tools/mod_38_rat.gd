## MOD-38 游走补层开关的时间线回执表（T25 样本真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_38_rat.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_38/mod38_rat_keys.gd")
const R := preload("res://core/run/mod_38/mod38_rat_rules.gd")
const TR := preload("res://core/run/faith/p07_trial_restack.gd")

const SEED := 20261738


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


static func _events(route: String, v: String = "paid") -> Array:
	var ev := TR.first_wave()
	ev.append_array(TR.wave(route, v))
	ev.append(TR._foe("f51", TR.LAST_T, 20))
	return ev


static func table() -> String:
	var on := K.resolve({})
	var off := K.resolve({K.KEY: false})
	var lines: Array[String] = ["## 时间线回执（十分之一秒；末次取 20）", "",
		"| 路线 | 事件 | 时刻 | 计数 | 触发号 | 冷却到 | 层前→层后 | 判定 | 概率 | 取样 | 实损 | 下一击 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var sums: Array[String] = ["", "## 合计", "", "| 路线 | 触发次数 | 实损 | 末层 |", "|---|---|---|---|"]
	var routes: Array = [["三份 · 立刻打（39）", on, 3, _events(TR.ROUTE_NOW)], ["三份 · 等 0.1 秒（40）", on, 3, _events(TR.ROUTE_WAIT)],
		["关 · 立刻打", off, 3, _events(TR.ROUTE_NOW)], ["关 · 等 0.1 秒", off, 3, _events(TR.ROUTE_WAIT)],
		["一份 · 等 0.1 秒", on, 1, _events(TR.ROUTE_WAIT)], ["无牌 · 等 0.1 秒", on, 0, _events(TR.ROUTE_WAIT)],
		["三份 · 40 为未付", on, 3, _events(TR.ROUTE_WAIT, "unpaid")], ["三份 · 40 为反击", on, 3, _events(TR.ROUTE_WAIT, "counter")]]
	for rt in routes:
		var out := R.run(rt[1], {"rat": int(rt[2])}, rt[3])
		var evs: Array = rt[3]
		for i in out["rows"].size():
			var rec: Dictionary = out["rows"][i]
			var ev: Dictionary = evs[i]
			var foe := String(ev["side"]) == "foe"
			lines.append("| %s | %s | %d | %s | %s | %d | %d→%d | %s | %s | %s | %s | %d%% |" % [rt[0], String(ev["name"]), int(ev["t"]),
				"—" if foe else ("%d（计）" % int(rec["count"]) if bool(rec["counted"]) else "%d" % int(rec["count"])),
				"—" if int(rec["trigger"]) == 0 else str(int(rec["trigger"])), int(rec["cool"]), int(rec["layers_before"]), int(rec["layers_after"]),
				String(rec["src"]) if foe else String(ev["kind"]), ("%d%%" % int(rec["pct"])) if foe and int(rec["pct"]) >= 0 else "—",
				str(int(rec["roll"])) if foe and int(rec["roll"]) >= 0 else "—", str(int(rec["loss"])) if foe else "—", int(rec["next"])])
		sums.append("| %s | %d | %d | %d |" % [rt[0], int(out["triggers"]), int(out["loss"]), int(out["layers"])])
	lines.append_array(sums)
	return "\n".join(lines)
