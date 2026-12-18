extends SceneTree
## MOD-308 入账流水：真实开局图上实走（先同层 / 回退、再往深走），中途暂停走两步再恢复，最后按种类各打一场；
## 每一笔列原数、难度系数、实际累积、历史显示、累计、等级、来源和对账结论。只读，不写存档。
##     godot --headless --path . --script res://tools/mod_308_xp_trace.gd -- <out.md>
const X := preload("res://core/run/mod_308/mod308_xp_ledger.gd")
const T := preload("res://tests/run/test_mod_308_xp_ledger.gd")

var _lines: Array[String] = []
var _bad := 0


func _row(what: String, lv: LevelModule, q: Dictionary, s: Dictionary) -> void:
	var ok := bool(s.get("ok", false))
	_bad += 0 if ok else 1
	_lines.append("| %s | %s | %s | %s | %.4f | %s | %s | %d | %d | %s | %s |" % [what, q.get("why", "") if q.get("why", "") != "" else "给",
		q.get("rings", "-"), q.get("raw", 0), float(s.get("actual", 0.0)), s.get("display"), s.get("total"), lv.level(), lv.depth_reached,
		s.get("source", ""), "对上" if ok else JSON.stringify(s.get("first"))])


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	var run := T._start()
	var lv := LevelModule.of(run)
	_lines.append_array(["# MOD-308 入账流水", "", "规则：走深每环 %d，胜场 %s；难度系数 %.2f" % [lv.rules().depth, JSON.stringify(lv.rules().battle), lv.mult()], "",
		"| 动作 | 结论 | 环数 | 原数 | 实际累积 | 历史显示 | 历史累计 | 等级 | 最深层 | 来源 | 对账 |", "|---|---|---|---|---|---|---|---|---|---|---|"])
	for w in ["same", "back", "deeper", "deeper", "same", "back", "deeper"]:
		var id := T._pick(run, w)
		if id < 0:
			continue
		var r := T._step(run, id, lv)
		_row("走（%s）→ %d 第 %d 环" % [w, id, run.map.get_node(id).tier], lv, r[0], r[1])
	run.set_module_enabled(LevelModule.ID, false)
	for _i in 2:
		var id := T._pick(run, "deeper")
		if id >= 0:
			var r := T._step(run, id, lv)
			_row("暂停中走 → %d 第 %d 环" % [id, run.map.get_node(id).tier], lv, r[0], r[1])
	var want := X.resume_depth(lv, run)
	var x0 := lv.xp
	run.set_module_enabled(LevelModule.ID, true)
	_lines.append("| 恢复 | 取历史最大层 %d（点 %d） | - | - | %.4f | - | - | %d | %d | - | %s |" % [want["depth"], want["from"], lv.xp - x0, lv.level(), lv.depth_reached,
		"对上" if lv.depth_reached == int(want["depth"]) and lv.xp == x0 else "不对"])
	var nid := T._pick(run, "deeper")
	if nid >= 0:
		var r := T._step(run, nid, lv)
		_row("恢复后走 → %d 第 %d 环" % [nid, run.map.get_node(nid).tier], lv, r[0], r[1])
	for c in [["普通胜", true, {"type": "battle"}], ["精英胜", true, {"type": "elite"}], ["猎手胜", true, {"type": "hunter"}], ["首领胜", true, {"type": "core"}],
			["失败", false, {"type": "elite"}], ["秒杀", true, {"type": "elite", "smite": true}]]:
		run.events.last_battle = (c[2] as Dictionary).duplicate()
		var q := X.battle_quote(lv, run, c[1], run.events.last_battle)
		var b := X.snap(lv)
		lv._on_battle(null, null, c[1])
		_row(c[0], lv, q, X.settle(lv, b, q))
	_lines.append("")
	_lines.append("对不上 %d 笔。" % _bad)
	var text := "\n".join(_lines) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	run.dispose()
	quit(1 if _bad > 0 else 0)
