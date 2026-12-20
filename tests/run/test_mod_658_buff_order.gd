## MOD-658 地图 buff 计时时序测试：宿主每次合并等待只走一次表，参考实现按实际行动点扣减。
## 不碰界面、不读写存档；每个场景都新开一局，结束时释放。
extends RefCounted

const H := preload("res://tests/run/test_event_layer.gd")
const EventTrace := preload("res://core/run/mod_658/event_trace.gd")
const BID: StringName = &"mod658_mark"
const SEEDS: Array[int] = [7, 3, 11]


## 场景表：start 为开局剩余步数（0 表示没有），duration 为定义时限（0 表示整局）
static func _cases() -> Array[Dictionary]:
	return [
		{"name": "grant_then_wait", "plays": [["grant", 3]], "start": 0, "duration": 3},
		{"name": "reversed", "plays": [[3, "grant"]], "start": 0, "duration": 3},
		{"name": "split_wait", "plays": [[1, "grant", 2]], "start": 0, "duration": 3},
		{"name": "cross_grant_first", "plays": [["grant", 1], [2]], "start": 0, "duration": 3},
		{"name": "cross_wait_first", "plays": [[1], ["grant", 2]], "start": 0, "duration": 3},
		{"name": "refresh_merged", "plays": [[3, "grant"]], "start": 1, "duration": 3},
		{"name": "refresh", "plays": [["grant", 1]], "start": 1, "duration": 3},
		{"name": "remove_wait_grant", "plays": [["remove", 3, "grant"]], "start": 1, "duration": 3},
		{"name": "permanent", "plays": [["grant", 3]], "start": 0, "duration": 0},
		{"name": "locked", "plays": [["grant", 3]], "start": 1, "duration": 3, "locked": true},
		{"name": "expire", "plays": [[1]], "start": 1, "duration": 3},
		{"name": "paused_then_resume", "plays": [["grant", 3], ["grant", 1]], "start": 1, "duration": 3, "pause_first": true},
		{"name": "reference_disabled", "plays": [["grant", 3]], "start": 0, "duration": 3, "disable_ref": true},
	]


static func run_order(t: TestCase) -> void:
	t.begin("mod658 buff order")
	var r: Dictionary = collect(_pick_seed())
	t.check(bool(r.get("ok", false)), "mod658 全部场景通过")
	var errs: Array = r.get("errors", []) as Array
	for e: Variant in errs:
		t.check(false, String(e))
	var rows: Array = r.get("rows", []) as Array
	t.check(rows.size() > 0, "mod658 至少产生一条 play 记录")


## 选一个能正常开局的种子
static func _pick_seed() -> int:
	var c: TestSupport.Content = H._content()
	for s: int in SEEDS:
		var run: RunState = H._start(c, s)
		if run != null:
			run.dispose()
			return s
	return SEEDS[0]


static func collect(seed_value: int) -> Dictionary:
	var errors: Array[String] = []
	var rows: Array[Dictionary] = []
	var first_diff: Dictionary = {}
	# 空指针防护：没挂上时 play 要拒绝，attach 空局 / 空 id 要失败
	var lone: EventTrace = EventTrace.new()
	var na: Dictionary = lone.play(["grant", 1])
	_chk(errors, String(na.get("error", "")) == "not_attached", "未挂载 play 应返回 not_attached")
	_chk(errors, not lone.attach(null, BID), "attach(null) 应失败")
	for c: Dictionary in _cases():
		var name: String = String(c["name"])
		var duration: int = int(c["duration"])
		var start_left: int = int(c["start"])
		var locked: bool = bool(c.get("locked", false))
		var run: RunState = _fresh(seed_value, duration, start_left)
		if run == null:
			errors.append("%s: 开局失败" % name)
			continue
		var m: BuffModule = BuffModule.of(run)
		if m == null:
			errors.append("%s: 没有 buff 模块" % name)
			run.dispose()
			continue
		var tr: EventTrace = EventTrace.new()
		_chk(errors, not tr.attach(run, &""), "%s: 空 id attach 应失败" % name)
		_chk(errors, tr.attach(run, BID), "%s: 首次 attach" % name)
		_chk(errors, tr.attach(run, BID), "%s: 重复 attach" % name)
		tr.detach()
		_chk(errors, tr.attach(run, BID), "%s: detach 后重新 attach" % name)
		if bool(c.get("disable_ref", false)):
			tr.reference.enabled = false
		# 预期状态：宿主与参考各自独立推演
		var host_cur: int = start_left
		var ref_cur: int = start_left
		var ref_on: bool = not bool(c.get("disable_ref", false))
		var host_def: int = duration if duration > 0 else -1
		var plays: Array = c["plays"] as Array
		for pi: int in plays.size():
			var ops: Array = plays[pi] as Array
			var paused: bool = bool(c.get("pause_first", false)) and pi == 0
			m.paused = paused
			var rng_before: Dictionary = run.rng.to_dict().duplicate(true)
			tr.reference.compare(m.entries, String(BID))
			_chk(errors, rng_before == run.rng.to_dict(), name + " 参考比较不消耗随机流")
			var entries_before: Array = m.entries.duplicate(true)
			var res: Dictionary = tr.play(ops, locked)
			m.paused = false
			var tag: String = "%s#%d" % [name, pi]
			# 推演预期
			var accepted: bool = not locked
			var w: int = 0
			var n_probe: int = 0
			if accepted:
				for raw: Variant in ops:
					if raw is String or raw is StringName:
						var op: String = String(raw)
						if op == "grant":
							n_probe += 1
							if not paused:
								host_cur = host_def
								if ref_on:
									ref_cur = host_def
						elif op == "remove":
							n_probe += 1
							if not paused and host_cur != 0:
								host_cur = 0
								if ref_on:
									ref_cur = 0
					elif raw is int and int(raw) > 0:
						n_probe += 1
						w += int(raw)
				if w > 0 and not paused:
					if host_cur > 0:
						host_cur -= 1
					if ref_on and ref_cur > 0:
						ref_cur = maxi(0, ref_cur - w)
			var exp_wait: int = 1 if w > 0 else 0
			var cmp: Dictionary = res.get("comparison", {}) as Dictionary
			var trace: Array = res.get("trace", []) as Array
			_chk(errors, bool(res.get("accepted", false)) == accepted, "%s: accepted" % tag)
			_chk(errors, int(cmp.get("host_left", 99)) == host_cur, "%s: 宿主剩余 %d 实得 %d" % [tag, host_cur, int(cmp.get("host_left", 99))])
			_chk(errors, int(cmp.get("ref_left", 99)) == ref_cur, "%s: 参考剩余 %d 实得 %d" % [tag, ref_cur, int(cmp.get("ref_left", 99))])
			_chk(errors, int(cmp.get("host_count", 0)) <= 1, "%s: 宿主不应重复条目" % tag)
			_chk(errors, bool(res.get("next_ok", true)) == (not paused and host_cur != 0), "%s: next_ok" % tag)
			_chk(errors, int(res.get("spent", -1)) == w, "%s: spent" % tag)
			_chk(errors, int(res.get("wait_count", -1)) == exp_wait, "%s: wait 次数" % tag)
			_chk(errors, int(res.get("step_count", -1)) == exp_wait, "%s: step 次数" % tag)
			_chk(errors, int(res.get("chosen_count", -1)) == (1 if accepted else 0), "%s: chosen 次数" % tag)
			if accepted:
				var accumulated := 0
				var index := 0
				for point: Dictionary in trace:
					if point["tag"] != "probe" or index >= ops.size():
						continue
					var op_value: Variant = ops[index]
					if op_value is int:
						accumulated += int(op_value)
					var kind: String = "pass" if op_value is int else String(op_value)
					_chk(errors, point["op"] == kind and point["wait_actions"] == accumulated, tag + " 后果顺序与累计等待")
					index += 1
				_chk(errors, _count_tag(trace, "travel_waited") == exp_wait, tag + " 旅行等待次数")
				_chk(errors, _order_ok(trace, n_probe, w > 0), "%s: 探针 → option_chosen → clock_advanced 顺序" % tag)
			else:
				_chk(errors, bool(res.get("pending_unchanged", false)), "%s: 锁定时待选不变" % tag)
				_chk(errors, m.entries == entries_before, "%s: 锁定时不改 buff" % tag)
				_chk(errors, _count_tag(trace, "probe") == 0, "%s: 锁定时没有探针" % tag)
			var row: Dictionary = {
				"case": name, "play": pi, "ops": ops.duplicate(true), "paused": paused,
				"expect": {"host_left": host_cur, "ref_left": ref_cur, "spent": w},
				"result": res,
			}
			rows.append(row)
			# 第一处已落定的分歧作为证据记录，不算错误
			if first_diff.is_empty() and bool(cmp.get("mismatch", false)):
				first_diff = {"case": name, "play": pi, "comparison": cmp.duplicate(true)}
		tr.detach()
		var after: Dictionary = tr.play([1])
		_chk(errors, String(after.get("error", "")) == "not_attached", "%s: detach 后 play 应拒绝" % name)
		run.dispose()
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"seed": seed_value,
		"rows": rows,
		"first_diff": first_diff,
	}


## 新开一局：选出生点、复制定义表并注入测试 buff、清空并按需种下剩余 1 步
static func _fresh(seed_value: int, duration: int, start_left: int) -> RunState:
	var run: RunState = H._start(H._content(), seed_value)
	if run == null:
		return null
	if run.phase == RunState.Phase.PICK_SPAWN and run.map != null and not run.map.entry_ids.is_empty():
		run.pick_spawn(int(run.map.entry_ids[0]))
	run.buff_defs = run.buff_defs.duplicate()
	var def: RunBuffDef = RunBuffDef.new()
	def.id = BID
	def.scope = RunBuffDef.Scope.MAP
	def.duration_steps = duration
	run.buff_defs[BID] = def
	var m: BuffModule = BuffModule.of(run)
	if m != null:
		m.entries.clear()
		if start_left != 0:
			m.entries.append({"id": String(BID), "left": start_left})
	return run


## 所有探针在第一个 option_chosen 之前，且有等待时 clock_advanced 在 option_chosen 之后
static func _order_ok(trace: Array, n_probe: int, has_wait: bool) -> bool:
	var last_probe: int = -1
	var first_chosen: int = -1
	var first_clock: int = -1
	var probes: int = 0
	for i: int in trace.size():
		var row: Dictionary = trace[i] as Dictionary
		var tag: String = String(row.get("tag", ""))
		if tag == "probe":
			probes += 1
			last_probe = i
		elif tag == "option_chosen" and first_chosen < 0:
			first_chosen = i
		elif tag == "clock_advanced" and first_clock < 0:
			first_clock = i
	if probes != n_probe or first_chosen < 0:
		return false
	if last_probe > first_chosen:
		return false
	if has_wait:
		return first_clock > first_chosen
	return first_clock < 0


static func _count_tag(trace: Array, tag: String) -> int:
	var n: int = 0
	for raw: Variant in trace:
		if raw is Dictionary and String((raw as Dictionary).get("tag", "")) == tag:
			n += 1
	return n


static func _chk(errors: Array[String], cond: bool, msg: String) -> void:
	if not cond:
		errors.append(msg)
