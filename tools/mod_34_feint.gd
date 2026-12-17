## MOD-34 假退与借势两键的逐事件回执表（T22 样本真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_34_feint.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_34/mod34_feint_keys.gd")
const R := preload("res://core/run/mod_34/mod34_feint_rules.gd")

const SEED := 20261734
const HELD := {"feint": true, "lean": 1}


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


static func _keys(f: bool, l: bool) -> Dictionary:
	return K.resolve({K.FEINT_KEY: f, K.LEAN_KEY: l})


static func table() -> String:
	var lines: Array[String] = ["## 战前方案", "", "| 开关 | 可选 | 交旧的假退单 | 交普通开战 | 借势份数 |", "|---|---|---|---|---|"]
	var old := R.ticket(_keys(true, true), HELD, R.FEINT)
	for c in [["全开", true, true], ["关假退", false, true], ["关借势", true, false], ["全关", false, false]]:
		var res := _keys(c[1], c[2])
		var a := R.fix(res, HELD, old, P07TrialDodge.start_of("base"))
		var p := R.fix(res, HELD, R.ticket(res, HELD, R.PLAIN), P07TrialDodge.start_of("base"))
		var f := R.fix(res, HELD, R.ticket(res, HELD, R.FEINT), P07TrialDodge.start_of("base"))
		lines.append("| %s | %s | %s | %s | %s |" % [c[0], ", ".join(PackedStringArray(R.options(res, HELD))), "通过" if bool(a["ok"]) else String(a["why"]),
			"通过" if bool(p["ok"]) else String(p["why"]), str(f["plan"].get("lean", "—")) if bool(f["ok"]) else "—"])
	lines.append_array(["", "## 逐事件回执", "", "| 路线 | 事件 | 种类 | 判定来源 | 概率 | 取样 | 取样次数 | 层前→层后 | 必闪剩 | 实损 | 实回 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"])
	var routes: Array = [["全开 · 假退", _keys(true, true), R.FEINT, "base", {}], ["关借势 · 假退", _keys(true, false), R.FEINT, "base", {}],
		["普通开战", _keys(true, true), R.PLAIN, "base", {}], ["拆成三击 · 假退", _keys(true, true), R.FEINT, "split_b", {}],
		["起始 6/10 · 假退", _keys(true, true), R.FEINT, "low_stamina", {}],
		["满耐 · 假退", _keys(true, true), R.FEINT, "base", {"lean": 1, "stamina": 10, "stamina_max": 10}],
		["追加 5% 取 4", _keys(true, true), R.FEINT, "third_4", {}], ["追加 5% 取 5", _keys(true, true), R.FEINT, "third_5", {}]]
	var sums: Array[String] = ["", "## 合计", "", "| 路线 | 实损 | 实回 | 余层 | 取样次数 | 终耐 |", "|---|---|---|---|---|---|"]
	for rt in routes:
		var res: Dictionary = rt[1]
		var base: Dictionary = rt[4] if not (rt[4] as Dictionary).is_empty() else P07TrialDodge.start_of(String(rt[3]))
		var plan: Dictionary = R.fix(res, HELD, R.ticket(res, HELD, String(rt[2])), base)["plan"]
		var out := R.run(plan, P07TrialDodge.events_of(String(rt[3])))
		for r in out["rows"]:
			var rec: Dictionary = r
			lines.append("| %s | %s | %s | %s | %s | %s | %d | %d→%d | %d | %d | %d |" % [rt[0], String(rec["id"]), String(rec["kind"]), String(rec["src"]),
				"—" if int(rec["pct"]) < 0 else "%d%%" % int(rec["pct"]), "—" if int(rec["roll"]) < 0 else str(int(rec["roll"])), int(rec["draws"]),
				int(rec["layers_before"]), int(rec["layers_after"]), int(rec["sure_after"]), int(rec["loss"]), int(rec["stamina"])])
		sums.append("| %s | %d | %d | %d | %d | %d |" % [rt[0], int(out["loss"]), int(out["regain"]), int(out["layers"]), int(out["draws"]), int(out["stamina"])])
		if rt[0] == "全开 · 假退":
			var again := R.send(out["state"], P07TrialDodge.events_of("base")[3])
			var rec2: Dictionary = again["res"]
			lines.append("| %s | %s（重发） | %s | %s | — | — | %d | %d→%d | %d | %d | %d |" % [rt[0], String(rec2["id"]), String(rec2["kind"]), String(rec2["src"]),
				int(rec2["draws"]), int(rec2["layers_before"]), int(rec2["layers_after"]), int(rec2["sure_after"]), int(rec2["loss"]), int(rec2["stamina"])])
	lines.append_array(sums)
	return "\n".join(lines)
