## MOD-55 轻步实持与假退共用背包开场的对照表（MOD-46 背包与账本 + MOD-49 开场真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_55_pack_feint.gd -- --table
## 需要 MOD-31 / 34 / 49 临时配测；不在时只打一行说明，退出 1。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const P := preload("res://core/run/mod_55/mod55_pack_feint.gd")
const G := preload("res://core/run/mod_46/mod46_light_growth.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const SEED := 20261755
const BASE := {"stamina": 4, "stamina_max": 10}


func run() -> void:
	if not (P.has49() and G.present() and ResourceLoader.exists("res://core/run/mod_34/mod34_feint_rules.gd")):
		print("MOD-31 / 34 / 49 临时配测不在，不出表")
		finish(1)
		return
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


static func _grow(s0: Dictionary, n: int, tag: String) -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = P.open_up(s, G.config31({}), id)["state"]
		s = P.pick(s, G.config31({}), id, G.CARD, "req:" + id)["state"]
	return s


static func _swapped(n: int) -> Dictionary:
	return _grow(P.swap_light(P.fresh("sv1", "run1", "trip-a", true, BASE))["state"], n, "u")


static func _events(e_roll: int) -> Array:
	return [{"id": "T22-A", "kind": D.F_DOT, "segments": 1, "loss": 2}, {"id": "T22-B", "kind": D.F_HIT, "segments": 3, "loss": 9, "roll": 99},
		{"id": "T22-C", "kind": D.F_UNDODGEABLE, "segments": 1, "loss": 4}, {"id": "T22-D", "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": 99},
		{"id": "T22-E", "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": e_roll}]


static func _fix(s0: Dictionary, cfg: Variant, choice: String) -> Dictionary:
	var s: Dictionary = P.choose(s0, cfg, choice)["state"]
	return P.fix(s, cfg, P.ticket(s, cfg))


static func table() -> String:
	var lines: Array[String] = ["## 开场（T24 换轻、持躲藏，背包里选方案）", "", "| 轻步实持 | 开关 | 常驻 | 固有层 | 额外层 | 合计层 | 开场 | 路径 |", "|---|---|---|---|---|---|---|---|"]
	for row in [[3, {}, "全开"], [4, {}, "全开"], [4, {G.K.HIDE_KEY: false}, "只关躲藏"], [4, {G.K.LIGHT_KEY: false}, "只关轻步"], [7, {}, "全开"]]:
		var sv := P.start_of(_swapped(int(row[0])), P.config(row[1]))
		lines.append("| %d | %s | %d | %d | %d | %d | %d%% | 49 |" % [int(row[0]), row[2], int(sv["hide"]), int(sv["base_layers"]), int(sv["extra_layers"]),
			int(sv["layers"]), int(sv["pct"])])
	lines.append_array(["", "## 假退开战（四份）逐事件", "", "| E 取样 | 事件 | 判定 | 层前 | 层后 | 概率 | 实损 | 下一击 |", "|---|---|---|---|---|---|---|---|"])
	var cfg: Variant = P.config({})
	for roll in [44, 45]:
		var s: Dictionary = _fix(_swapped(4), cfg, P.FEINT)["state"]
		for ev in _events(roll):
			var r := P.send(s, ev)
			s = r["state"]
			var rec: Dictionary = r["res"]
			lines.append("| %d | %s | %s | %d | %d | %d | %d | %d%% |" % [roll, String(ev["id"]), String(rec["src"]), int(rec["layers_before"]),
				int(rec["layers_after"]), int(rec["pct"]), int(rec["loss"]), int(rec["next"])])
	lines.append_array(["", "## 开战后（假退锁定）", "", "| 操作 | 结果 |", "|---|---|"])
	var st: Dictionary = _fix(P.open_up(_swapped(3), G.config31({}), "open1")["state"], cfg, P.FEINT)["state"]
	for row in [["开升级", P.open_up(st, G.config31({}), "x")], ["选牌", P.pick(st, G.config31({}), "open1", G.CARD, "r")], ["跳过", P.skip(st, "open1")],
			["换包（卸 B）", P.toggle(st, T.U_B)], ["换轻", P.swap_light(st)], ["换趟", P.new_trip(st, "trip-b")], ["改方案", P.choose(st, cfg, P.PLAIN)]]:
		lines.append("| %s | %s |" % [row[0], String(row[1]["why"])])
	var o1: Dictionary = P.offer(st, "late1")["state"]
	var o2 := P.offer(o1, "late1")
	lines.append("| 新到升级 late1 两次 | 记下 %d 个，第二次 %s |" % [(o2["state"]["pending"] as Array).size(), "新增" if bool(o2["res"]["kept"]) else "不重复"])
	var back := P.end_fight(o2["state"])
	lines.append("| 回背包 | 可开 %s，第 %d 场 |" % [str(back["res"]["ready"]), int(back["state"]["scene"])])
	lines.append_array(["", "## 旧单（三份、假退时开的单）", "", "| 变化 | 结果 |", "|---|---|"])
	var s3: Dictionary = P.choose(_swapped(3), cfg, P.FEINT)["state"]
	var tk := P.ticket(s3, cfg)
	for row in [["同重换件（A、B 换位）", P.swap_light(P.switch(s3, T.S_SWAPPED)["state"])["state"], cfg], ["关躲藏", s3, P.config({G.K.HIDE_KEY: false})],
			["换趟", P.new_trip(s3, "trip-b")["state"], cfg], ["再拿一份轻步", _grow(s3, 1, "z"), cfg],
			["只关轻步供选", P.open_up(s3, G.config31({"card.light_step": false}), "y")["state"], cfg], ["原样", s3, cfg]]:
		var r := P.fix(row[1], row[2], tk)
		lines.append("| %s | %s |" % [row[0], "通过" if bool(r["ok"]) else String(r["why"])])
	lines.append_array(["", "## 没有 MOD-34", "", "| 步骤 | 结果 |", "|---|---|"])
	var c: Variant = P.config({})
	c.ready34 = false
	c.res34 = {}
	var n4 := _swapped(4)
	lines.append("| 可选 | %s |" % str(P.options(n4, c)))
	lines.append("| 选假退 | %s |" % String(P.choose(n4, c, P.FEINT)["why"]))
	var pl := _fix(n4, c, P.PLAIN)
	lines.append("| 普通开战 | 路径 %s，开场 %d%% |" % [String(pl["state"]["path"]), int(pl["res"]["pct"])])
	lines.append_array(["", "## 趟号", "", "| 原始 | 整数 |", "|---|---|"])
	var trs: Dictionary = P.new_trip(P.new_trip(_swapped(0), "trip-b")["state"], "east")["state"]
	for k in trs["trips"]:
		lines.append("| %s | %d |" % [String(k), int(trs["trips"][k])])
	return "\n".join(lines)
