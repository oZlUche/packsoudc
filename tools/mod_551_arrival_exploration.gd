extends SceneTree
## MOD-551 独立对照：godot --headless --path . -s res://tools/mod_551_arrival_exploration.gd -- --case=NAME [--seed=N] [--off]
## NAME = loop（出生点闭环）/ teleport（传送到新点再步行返回）/ through（带途经点）/ delayed（事件先不标用过）/
## hold_finish / hold_cancel（挂起后完成或取消并被驱逐退回）/ preview（预览副本 + 等待 + 过期意图）。
## 真实开局（自由模式、无进阶、无角色），节点事件隔离；打印一行 M551 {...}：逐步首访、新点、探索增量、扣时与对照差异；坏参数退出 2。

const T := preload("res://tests/run/test_mod_551_arrival_exploration.gd")
const NAMES: Array[String] = ["loop", "teleport", "through", "delayed", "hold_finish", "hold_cancel", "preview"]


func _init() -> void:
	var name := ""
	var seed_ := 7
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod551Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and NAMES.has(kv[1]):
			name = kv[1]
		elif kv.size() == 2 and kv[0] == "--seed" and kv[1].is_valid_int() and int(kv[1]) > 0:
			seed_ = int(kv[1])
		else:
			ok = false
	if not ok or name == "":
		print("M551 bad_arg")
		quit(2)
		return
	var s := T._run(seed_)
	var l := Mod551Ledger.watch(s.travel, raw)
	var start := s.travel.current_id
	var extra := {}
	match name:
		"loop":
			T._loop(s, l)
		"teleport", "through":
			var far: Array = s.map.node_ids().filter(func(x): return x != start and not s.travel.available_moves().has(x))
			var jump := MoveIntent.teleport(start, int(far[0]), 2)
			if name == "through":
				jump.passes_through.append(s.travel.available_moves()[0])
			l.go(jump)
			var nb: int = s.travel.available_moves()[0]
			l.go(T._step(s, nb))
			l.go(T._step(s, int(far[0])))
		"delayed":
			s.travel.on_node_event = func(_n: MapNode) -> void: pass
			var a: int = s.travel.available_moves()[0]
			l.go(T._step(s, a))
			l.go(T._step(s, start))
			l.go(T._step(s, a))
			s.travel.mark_visited(a)
			l.go(T._step(s, start))
			l.go(T._step(s, a))
		"hold_finish", "hold_cancel":
			var a: int = s.travel.available_moves()[0]
			s.travel.arrival_gate = func(_i, _f): return true
			l.go(T._step(s, a))
			l.go(T._step(s, start))
			s.travel.arrival_gate = Callable()
			if name == "hold_finish":
				l.finish()
			else:
				l.cancel()
				var h := HunterSystem.new()
				h.run = s
				h.expel_player()
				l.after_back()
			l.finish()
		"preview":
			var a: int = s.travel.available_moves()[0]
			extra.preview = l.preview(T._step(s, a))
			l.wait(2)
			l.go(MoveIntent.step(a, s.travel.current_id, 1))
			l.go(T._step(s, a))
	var rows: Array = l.rows.map(func(r): return {"op": r.op, "to": r.get("to", -1), "ok": r.ok, "refused": r.get("refused", ""), "held": r.get("held", false),
		"first": r.get("first", false), "new": r.get("new_place", false), "add": r.get("explore_add", 0), "spent": r.get("spent", 0),
		"state": r.state, "diffs": r.diffs})
	var out := {"case": name, "seed": seed_, "own": "on" if l.on else "off", "start": start, "rows": rows, "travel": s.travel.to_dict()}
	out.merge(extra)
	l.unbind()
	s.travel.arrival_gate = Callable()
	s.travel.on_node_event = Callable()
	print("M551 ", JSON.stringify(out))
	quit(0)
