## MOD-48 普通逃跑与趁乱脱身选单的对照表（L2-16 演练真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_48_escape_menu.gd -- --table
## 需要 MOD-30 与 L2-13 原选单（#1856 临时配测）在场；不在时只打一行说明，退出 1。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_48/mod48_escape_menu.gd")
const K26 := preload("res://core/run/mod_26/mod26_chaos_keys.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")

const SEED := 20261748


func run() -> void:
	if not M.present():
		print("MOD-30 / L2-13 原选单不在（#1856 临时配测），不出表")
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


static func _one_cell() -> String:
	for k in P07EscapeOddsPractice.loot_keys():
		if int(P07EscapeOddsPractice.loot_row(String(k))["cells"]) == 1:
			return String(k)
	return ""


static func _open(esc: bool, chaos: bool, o: Dictionary = {}, sd: int = -1) -> Mod48EscapeMenu:
	var p := P07EscapeOddsPractice.open()
	if sd >= 0:
		p.seed_value = sd
		p.try_state = T.fresh(P07EscapeOddsPractice.ENEMY, sd)
	p.face()
	return M.over(p, M.config30({} if esc else {"action.escape": false}), K26.resolve({} if chaos else {K26.KEY: false}), o)


static func _scene(name: String, esc: bool, chaos: bool) -> Mod48EscapeMenu:
	var m := _open(esc, chaos, {"role": "other"} if name == "其他角色" else {})
	match name:
		"已偷余量 1", "已偷余量 0":
			m.p.pay_probe(1)
			m.p.steal(_one_cell())
			m.p.take()
			m.p.left = 1 if name == "已偷余量 1" else 0
		"选物中":
			m.p.pay_probe(1)
			m.p.steal(_one_cell())
		"强制战斗":
			m.p.miss()
	return m


static func _cell(r: Dictionary) -> String:
	var s := String(r["id"])
	if String(r["why"]) != "":
		s += "（%s）" % String(r["why"])
	elif int(r["pct"]) >= 0:
		s += " %d%%" % int(r["pct"])
	if int(r.get("cost", 0)) > 0:
		s += " 费 %d" % int(r["cost"])
	return s


static func _seed_for(roll: int) -> int:
	var sd := 1
	while T.roll_of(T.fresh(P07EscapeOddsPractice.ENEMY, sd), 1) != roll:
		sd += 1
	return sd


static func table() -> String:
	var lines: Array[String] = ["## 六种情形 × 两键（action.escape / encounter.chaos_escape）", "",
		"| 情形 | 逃跑键 | 趁乱键 | 选单（原因或概率、费用） | 没列 |", "|---|---|---|---|---|"]
	for name in ["未偷", "已偷余量 1", "已偷余量 0", "选物中", "强制战斗", "其他角色"]:
		for esc in [true, false]:
			for chaos in [true, false]:
				var m := _scene(name, esc, chaos)
				var cells: Array = m.rows().map(func(r): return _cell(r))
				lines.append("| %s | %s | %s | %s | %s |" % [name, "开" if esc else "关", "开" if chaos else "关", " · ".join(cells),
					str(m.hidden())])
	lines.append_array(["", "## 轻装一格带探头 85%：同一张凭据的取样分流", "", "| 种子 | 取样 | 去向 | 演练阶段 | L2-16 判定数 | 本层取样数 |", "|---|---|---|---|---|---|"])
	for roll in [84, 85]:
		var sd := _seed_for(roll)
		var m := _open(true, true, {}, sd)
		m.p.pay_probe(1)
		m.p.steal(_one_cell())
		m.p.take()
		var r := m.submit(m.ticket("chaos"))
		lines.append("| %d | %d | %s | %s | %d | %d |" % [sd, int(r["roll"]), String(r["go"]), m.p.stage,
			(m.p.try_state["tries"] as Dictionary).size(), m.draws])
	lines.append_array(["", "## 确认前变化（已偷一件后开的单）", "", "| 情形 | 溜走 | 趁乱 |", "|---|---|---|"])
	for what in ["再偷一件", "换敌", "换章", "变负重", "关本项", "原样"]:
		var outs: Array = []
		for id in ["slip", "chaos"]:
			var m := _scene("已偷余量 1", true, true)
			m.p.left = 2
			var tk := m.ticket(id)
			match what:
				"再偷一件":
					for k in P07EscapeOddsPractice.loot_keys():
						if String(k) != _one_cell():
							m.p.steal(String(k))
							break
					m.p.take()
				"换敌":
					m.enemy = 2
				"换章":
					m.chapter = 2
				"变负重":
					m.p.toggle("heavier")
				"关本项":
					if id == "slip":
						m.cfg30 = M.config30({"action.escape": false})
					else:
						m.host26.res = K26.resolve({K26.KEY: false})
			var left := m.p.left
			var r := m.submit(tk)
			outs.append(("通过 → %s" % String(r["go"])) if bool(r["ok"]) else "%s（余量 %d→%d，判定 %d）" % [String(r["why"]), left, m.p.left,
				(m.p.try_state["tries"] as Dictionary).size()])
		lines.append("| %s | %s | %s |" % [what, outs[0], outs[1]])
	lines.append_array(["", "## 同号读回与结清", "", "| 走法 | 首次 | 读回重发 | 关键后重发 | 结清 | 读回再结清 |", "|---|---|---|---|---|---|"])
	for id in ["slip", "chaos"]:
		var m := _scene("已偷余量 1", true, true)
		var tk := m.ticket(id)
		var first := m.submit(tk)
		var back := M.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), M.config30({}), K26.resolve({}))
		var again := back.submit(tk)
		var off := M.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), M.config30({"action.escape": false}), K26.resolve({K26.KEY: false}))
		var s1 := back.settle(1)
		var back2 := M.from_dict(JSON.parse_string(JSON.stringify(back.to_dict())), M.config30({}), K26.resolve({}))
		lines.append("| %s | %s | %s 余量 %d | %s | %s | %s |" % [id, String(first["go"]), "重放" if bool(again["replay"]) else "新判定", back.p.left,
			"重放" if bool(off.submit(tk)["replay"]) else "拒", String(s1["go"]), String(back2.settle(1)["why"])])
	return "\n".join(lines)
