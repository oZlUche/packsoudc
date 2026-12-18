## MOD-157：搜索额外背包与新词条各自投放对照（真实 free_mode 构筑小样开局；原入口 = _open_search / open_chest / open_dig）。
##
##     godot --headless --path . --script res://tools/mod_157_search_roll.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_157_roll.gd")


func _row(out: Array[String], name: String, way: String, m: Mod157Run, node: MapNode, ss: SearchSession) -> void:
	if ss == null:
		out.append("| %s | %s | 没开 | — | — | — | — | — |" % [name, way])
		return
	var el := Mod157Roll.eligibility(m.run, node, ss)
	var rec: Dictionary = m.book[m.order[m.order.size() - 1]] if not m.order.is_empty() else {}
	var srcs := {}
	for s in T._sources(m.run, ss):
		srcs[s if s != "" else "无"] = true
	out.append("| %s | %s | %d | %d | %s | %s | %s | %s |" % [name, way, ss.last_new.size(), T._affixed(ss),
		",".join(Array(ss.extra_ids).map(func(x): return String(x))) if not ss.extra_ids.is_empty() else "—（%s）" % String((el["extra_bags"] as Dictionary)["why"]),
		"开" if bool((el["resume_rng"] as Dictionary)["on"]) else "关", ",".join(srcs.keys()), "通过" if bool(rec.get("ok", false)) else String(rec.get("why", "—"))])


func _init() -> void:
	var out: Array[String] = ["# MOD-157 搜索额外背包与新词条各自投放（free_mode 构筑小样；同一颗种子）", "", "## 调用点", ""]
	for k in Mod157Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod157Run.HOST_POINTS[k]])
	out.append_array(["", "## 交叉关 × 途径", "", "| 开关 | 途径 | 新件 | 带词条 | 额外包候选 | 续抽 | 来源 | 本层核对 |", "|---|---|---|---|---|---|---|---|"])
	var c := T.CS._content()
	for name in T.CFGS:
		var m := T._run(c, T.CFGS[name])
		var node := T._node(m.run)
		m.run.events._open_search(node, true)
		var ss := m.run.events.current_search
		_row(out, name, "普通搜索 1", m, node, ss)
		if ss != null and ss.can_search():
			ss.search()
			_row(out, name, "普通搜索 2", m, node, ss)
		if ss != null:
			ss.leave()
		var sn := T._scripted(m.run)
		m.run.events._open_search(sn, true)
		var sc := m.run.events.current_search
		_row(out, name, "剧本点（同名两件）1", m, sn, sc)
		if sc != null and sc.can_search():
			sc.search()
			_row(out, name, "剧本点（同名两件）2", m, sn, sc)
		if sc != null:
			sc.leave()
		var res := T._node(m.run, 0, true)
		if res != null:
			m.run.events._open_search(res, true)
			var rs := m.run.events.current_search
			_row(out, name, "资源点", m, res, rs)
			if rs != null:
				rs.leave()
		var chest := T._node(m.run, 1)
		chest.type = &"chest"
		m.run.events.open_chest(chest)
		var cs := m.run.events.current_search
		_row(out, name, "宝箱", m, chest, cs)
		if cs != null:
			cs.leave()
		var dig_at := T._node(m.run, 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		_row(out, name, "发掘", m, dig_at, m.run.events.open_dig(dig_at, [], rng))
		m.detach()
		m.run.dispose()
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	else:
		print(text)
	quit()
