## MOD-52 借势升级到实际回耐的对照表（MOD-31 升级 + T22 third_4 样本真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_52_momentum_growth.gd -- --table
## 无 MOD-31 配套时也出表（份数恒为 0，升级行写原因），用来对照独立版。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const G := preload("res://core/run/mod_52/mod52_momentum_growth.gd")
const K := preload("res://core/run/mod_34/mod34_feint_keys.gd")
const R := preload("res://core/run/mod_34/mod34_feint_rules.gd")

const SEED := 20261752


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


static func _grow(s0: Dictionary, n: int, tag: String) -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = G.open_up(s, G.config31({}), id)["state"]
		s = G.pick(s, G.config31({}), id, G.CARD, "req:" + id)["state"]
	return s


static func _fight(s0: Dictionary, res: Dictionary, stamina: int) -> Dictionary:
	var base := P07TrialDodge.start_of("base")
	base["stamina"] = stamina
	var s: Dictionary = G.start(res, s0, G.ticket(res, s0, R.FEINT), base)["state"]
	for ev in P07TrialDodge.events_of("third_4"):
		s = G.send(s, ev)["state"]
	return s


static func table() -> String:
	var lines: Array[String] = ["配套：%s" % ("MOD-31 在场" if G.present() else "无（独立版，份数恒 0）"), "",
		"## 份数 × 起始耐力（假退开战，T22 third_4：B、D 必闪，E 概率闪）", "",
		"| 升级选借势 | 实持 | 借势键 | 起始耐力 | 闪过 | 必闪 | 概率闪 | 应回 | 实回 | 截掉 | 结束耐力 | 下一击层数 | 下一击 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for row in [[0, true, 4], [1, true, 4], [2, true, 4], [3, true, 1], [1, true, 10], [2, false, 4]]:
		var s := _grow(G.fresh("run1"), int(row[0]), "u")
		var sm := G.summary(_fight(s, K.resolve({K.LEAN_KEY: row[1]}), int(row[2])))
		lines.append("| %d | %d | %s | %d/10 | %d | %d | %d | %d | %d | %d | %d | %d | %d%% |" % [int(row[0]), G.copies(s), "开" if row[1] else "关",
			int(row[2]), int(sm["dodged"]), int(sm["sure"]), int(sm["chance"]), int(sm["want"]), int(sm["regain"]), int(sm["over"]),
			int(sm["stamina"]), int(sm["layers"]), int(sm["next"])])
	lines.append_array(["", "## 逐事件（一份，4/10）", "", "| 事件 | 判定 | 层前 | 层后 | 应回 | 实回 | 截掉 | 耐力 | 下一击 |", "|---|---|---|---|---|---|---|---|---|"])
	for rec in _fight(_grow(G.fresh("run1"), 1, "u"), K.resolve({}), 4)["rows"]:
		lines.append("| %s | %s | %d | %d | %d | %d | %d | %d | %d%% |" % [String(rec["id"]), String(rec["src"]), int(rec["layers_before"]),
			int(rec["layers_after"]), int(rec["want"]), int(rec["stamina"]), int(rec["over"]), int(rec["stamina_now"]), int(rec["next"])])
	lines.append_array(["", "## 升级与方案", "", "| 步骤 | 结果 |", "|---|---|"])
	var res := K.resolve({})
	var s1 := _grow(G.fresh("run1"), 1, "u")
	var tk := G.ticket(res, s1, R.FEINT)
	lines.append("| 一份时开的单，再升一份后开战 | %s |" % String(G.start(res, _grow(s1, 1, "x"), tk, P07TrialDodge.start_of("base"))["why"]))
	var st := G.start(res, s1, tk, P07TrialDodge.start_of("base"))
	var mid := _grow(st["state"], 2, "mid") if bool(st["ok"]) else s1
	lines.append("| 开战后再升两份 | 实持 %d，本场方案 %d 份 |" % [G.copies(mid), int((mid.get("plan", {}) as Dictionary).get("lean", 0))])
	var off := G.open_up(s1, G.config31({"card.momentum": false}), "off")
	lines.append("| 关 card.momentum 再开升级 | %s，实持 %d |" % [(("供选含借势" if (off["res"]["offer"] as Array).has(G.CARD) else "供选无借势") if bool(off["ok"]) else String(off["why"])), G.copies(off["state"])])
	var lean_off := G.open_up(s1, G.config31({}), "lo")
	lines.append("| 关 dodge.lean 再开升级 | %s |" % ((("供选含借势" if (lean_off["res"]["offer"] as Array).has(G.CARD) else "供选无借势") if bool(lean_off["ok"]) else String(lean_off["why"]))))
	var b1: Array = G.round_trip(_grow(G.fresh("run2"), 2, "u"), G.config31({}))
	var b2: Array = G.round_trip(b1[0], b1[1])
	lines.append("| 两份两轮读回 | %d → %d |" % [G.copies(b1[0]), G.copies(b2[0])])
	return "\n".join(lines)
