extends SceneTree
## MOD-560：godot --headless --path . -s res://tools/mod_560_relocate_gates.gd -- --case=NAME [--seed=N] [--off]
## NAME = on_map / off_map / battle / ransom / holding / invalid / revisit（两份副本对照 step_to 与 relocate）
##      / earth_walk / retreat / teleport（真实事件入口）。打印一行 M560 {...}；坏参数退出 2。

const T := preload("res://tests/run/test_mod_560_relocate_gates.gd")
const PAIRS: Array[String] = ["on_map", "off_map", "battle", "ransom", "holding", "invalid", "revisit"]
const ENTRIES: Array[String] = ["earth_walk", "retreat", "teleport"]

var _name := ""
var _raw := {}


func _initialize() -> void:
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			_raw = {Mod560Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and (PAIRS.has(kv[1]) or ENTRIES.has(kv[1])):
			_name = kv[1]
		elif kv.size() == 2 and kv[0] == "--seed" and kv[1].is_valid_int() and int(kv[1]) > 0:
			T.seed_ = int(kv[1])
		else:
			ok = false
	if not ok or _name == "":
		print("M560 bad_arg")
		quit(2)
		return
	var out := {"case": _name, "seed": T.seed_}
	if PAIRS.has(_name):
		var r := _pair()
		out.own = r.own
		if r.own == "on":
			out.diff = r.diff
			for side in ["step", "relocate"]:
				var row: Dictionary = r[side]
				out[side] = {"verdict": Mod560Gate.verdict(row), "refused": row.refused, "leaving": row.leaving, "stepped": row.stepped,
					"moved": row.moved, "spent": row.spent, "skills": row.skills_ticked, "arrived": row.arrived,
					"after": {"at": row.after.at, "holding": row.after.holding, "battle": row.after.battle, "ransom": row.after.ransom}}
		else:
			out.step_ok = r.step_ok
			out.relocate_ok = r.relocate_ok
	else:
		out.merge(_entry())
	print("M560 ", JSON.stringify(out))
	quit(0)


func _pair() -> Dictionary:
	match _name:
		"off_map":
			return T.compare(func(s: RunState): s.phase = RunState.Phase.DEFEATED, -1, null, _raw)
		"battle":
			return T.compare(func(s: RunState): s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}, -1, null, _raw)
		"ransom":
			return T.compare(func(s: RunState): s.events.pending_ransom = {"price": 10}, -1, null, _raw)
		"holding":
			return T.compare(T._hold, -1, null, _raw)
		"invalid":
			var s := T._run()
			var here := s.travel.current_id
			s.dispose()
			return T.compare(func(_s): pass, 99999, MoveIntent.step(here, 99999, 1), _raw)
		"revisit":
			var s2 := T._run()
			var start := s2.travel.current_id
			s2.dispose()
			return T.compare(func(s: RunState): s.step_to(T._first(s)), start, null, _raw)
	return T.compare(func(s: RunState): s.skills.cooldowns["m560"] = 3, -1, null, _raw)


func _entry() -> Dictionary:
	var row := {}
	var extra := {}
	match _name:
		"earth_walk":
			var s := T._run()
			var lv := LevelModule.of(s)
			lv.god_state[EarthHeavenPerk.WALK_KEY] = 1
			s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
			var targets := EarthHeavenPerk.walk_targets(s)
			var to: int = targets[-1]
			extra = {"from": s.travel.current_id, "to": to, "targets": targets.size()}
			row = Mod560Gate.observe(s, func() -> bool: return EarthHeavenPerk.walk_to(s, to))
			s.dispose()
		"retreat":
			var s := T._run()
			var start := s.travel.current_id
			var a := T._first(s)
			s.step_to(a)
			s.events.pending_battle = {"node": a, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
			s.events.pending_ransom = {"price": 10}
			extra = {"from": a, "start": start, "reason": s.events.retreat_reason()}
			row = Mod560Gate.observe(s, func() -> bool: return s.events.retreat_pending_battle())
			s.dispose()
		"teleport":
			var c := T.EC._content()
			var far := Teleport.new()
			far.target = Teleport.Target.FARTHEST
			far.min_steps = 1
			far.action_cost = 1
			var found := T.EC._run_with(c, {&"m560_tp": T.EC._event(&"m560_tp", [["远", [far] as Array[EventOutcome]]])}, &"m560_tp")
			var s: RunState = found.run
			s.step_to(int(found.next))
			extra = {"event_node": int(found.next)}
			row = Mod560Gate.observe(s, func() -> bool: return s.events.choose(0))
			s.dispose()
	return {"entry": extra, "verdict": Mod560Gate.verdict(row), "ok": row.ok, "refused": row.refused, "leaving": row.leaving,
		"stepped": row.stepped, "moved": row.moved, "spent": row.spent,
		"after": {"at": row.after.at, "holding": row.after.holding, "battle": row.after.battle, "ransom": row.after.ransom}}
