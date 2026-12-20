## 657：饱食明细只读快照的集成测试（实吃与人工样例分列），只读副本不改变宿主
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const T458 := preload("res://tests/run/test_food_eat_458.gd")
const Details := preload("res://core/run/mod_657/food_details.gd")
const PREFIX := "mod_657"


static func run_details(t: TestCase) -> void:
	t.begin("657 饱食明细：真实吃 / 夹具排序 / 倒数折叠 / 重吃新代号 / 状态 / 无副作用")
	var r: Dictionary = collect(657)
	t.check(bool(r["ok"]), "全部通过（首个错误：%s）" % String(r["first"]))
	for e: Variant in r["errors"]:
		t.check(false, String(e))
	var frames: Array = r["frames"]
	t.check(frames.size() == 9, "帧数足够（%d）" % frames.size())
	var js: Variant = JSON.parse_string(JSON.stringify(frames))
	t.check(js is Array and (js as Array).size() == frames.size(), "帧报告可 JSON 往返")


static func collect(seed_value: int) -> Dictionary:
	var errs: Array = []
	var frames: Array = []
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	var run := f.begin(c.chapter, NodeScreens._kit(c), seed_value)
	if run == null:
		Support.cleanup(PREFIX)
		return {"ok": false, "seed": seed_value, "errors": ["begin_failed"], "first": "begin_failed", "frames": []}
	_need(errs, run.run_seed == seed_value, "wrong_seed")
	if run.phase == RunState.Phase.PICK_SPAWN:
		_need(errs, f.pick_spawn(run.map.entry_ids[0]), "spawn_failed")
	var fm := FoodModule.of(run)
	var det: Details = Details.new()
	var seen: Dictionary = {}
	_need(errs, fm != null, "no_food_module")
	if fm != null:
		# 清掉开局食物
		for raw: Variant in run.board.items():
			var inst := raw as ItemInstance
			if inst.def != null and inst.def.tags.has(FoodModule.TAG):
				run.board.remove(inst.uid)
		fm.restore({})
		_frame("zero", run, fm, det, seen, errs, frames, "empty")
		# 缺模块 / 副本关闭 / 重新开启
		_need(errs, String(det.snapshot(null)["status"]) == "missing", "missing_status")
		det.enabled = false
		_need(errs, String(det.snapshot(fm)["status"]) == "disabled", "disabled_status")
		det.enabled = true
		_need(errs, String(det.snapshot(fm)["status"]) == "empty", "reenabled_status")
		# 真实吃：先记录真实步数
		var rolls: Array = []
		for id: StringName in [&"ration", &"ale", &"ration", &"wild_berry", &"honey_pomelo"]:
			var got: Dictionary = fm.eat(T458._add(run, id))
			_need(errs, not got.is_empty(), "eat_failed:%s" % id)
			rolls.append({"id": String(id), "steps": int(got.get("steps", 0))})
		if fm.entries.size() != 5:
			run.dispose()
			Support.cleanup(PREFIX)
			errs.append("incomplete_meal")
			return {"ok": false, "seed": seed_value, "errors": errs, "first": errs[0], "frames": frames}
		var real: Dictionary = _frame("real", run, fm, det, seen, errs, frames, "ok")
		real["rolls"] = rolls
		var rr: Dictionary = _rows_by_id(real)
		_need(errs, rr.has("ration") and int(rr["ration"]["count"]) == 2, "real_two_rations")
		_need(errs, rr.has("ration") and float((rr["ration"]["stats"] as Dictionary).get(String(BattleStats.MAX_STAMINA), 0.0)) > 0.0, "stats_zero")
		_need(errs, rr.has("ale") and not (rr["ale"]["axes"] as Dictionary).is_empty(), "axes_zero")
		_need(errs, rr.has("wild_berry") and float((rr["wild_berry"]["regen"] as Array)[0]) > 0.0, "regen_flat_zero")
		_need(errs, rr.has("honey_pomelo") and float((rr["honey_pomelo"]["regen"] as Array)[1]) > 0.0, "regen_pct_zero")
		# 宿主暂停 / 交叉关闭
		run.set_module_enabled(FoodModule.ID, false)
		_need(errs, fm.paused, "host_not_paused")
		_frame("host_paused", run, fm, det, seen, errs, frames, "paused")
		det.enabled = false
		_need(errs, String(det.snapshot(fm)["status"]) == "disabled", "cross_disabled")
		det.enabled = true
		run.set_module_enabled(FoodModule.ID, true)
		_need(errs, not fm.paused, "host_not_resumed")
		# 人工夹具（标注）：倍率 1 vs 1.25，剩余步数并列
		_frame("resumed", run, fm, det, seen, errs, frames, "ok")
		var base: Dictionary = {}
		for e: Dictionary in fm.entries:
			base[String(e["id"])] = e.duplicate(true)
		var fx: Array[Dictionary] = [_fx(base, "ration", 3, 1.0), _fx(base, "ale", 5, 1.0), _fx(base, "ration", 3, 1.25), _fx(base, "wild_berry", 5, 1.0), _fx(base, "honey_pomelo", 5, 1.0)]
		fm.entries = fx
		_frame("fixture_tied", run, fm, det, seen, errs, frames, "ok")
		# 夹具：换顺序，口粮错开 1 / 2，其他更长
		var fx2: Array[Dictionary] = [_fx(base, "honey_pomelo", 5, 1.0), _fx(base, "ration", 1, 1.0), _fx(base, "ale", 5, 1.0), _fx(base, "ration", 2, 1.25), _fx(base, "wild_berry", 5, 1.0)]
		fm.entries = fx2
		var fr: Dictionary = _rows_by_id(_frame("fixture_reorder", run, fm, det, seen, errs, frames, "ok"))
		_need(errs, fr.has("ration") and int(fr["ration"]["left"]) == 1, "reorder_min_left")
		fm.tick()
		var t1: Dictionary = _rows_by_id(_frame("tick_one", run, fm, det, seen, errs, frames, "ok"))
		var sv: Array = t1["ration"]["details"] if t1.has("ration") else []
		_need(errs, sv.size() == 1 and int(sv[0]["index"]) == 2 and is_equal_approx(float((sv[0] as Dictionary)["mult"]), 1.25) and int((sv[0] as Dictionary)["left"]) == 1, "survivor_1_25")
		fm.tick()
		_need(errs, not _rows_by_id(_frame("tick_group", run, fm, det, seen, errs, frames, "ok")).has("ration"), "ration_group_not_removed")
		# 同 ID 重吃：新代号、新下标
		_need(errs, not fm.eat(T458._add(run, &"ration")).is_empty(), "reeat_failed")
		var re: Dictionary = _rows_by_id(_frame("reeat", run, fm, det, seen, errs, frames, "ok"))
		var nd: Array = re["ration"]["details"] if re.has("ration") else []
		_need(errs, nd.size() == 1 and int((nd[0] as Dictionary)["index"]) == fm.entries.size() - 1, "reeat_new_entry")
	run.dispose()
	Support.cleanup(PREFIX)
	return {"ok": errs.is_empty(), "seed": seed_value, "errors": errs, "first": String(errs[0]) if not errs.is_empty() else "", "frames": frames}


## 抓一帧：快照前后编译结果、随机数状态都不能变；独立算出期望顺序逐条核对
static func _frame(name: String, run: RunState, fm: FoodModule, det: Details, seen: Dictionary, errs: Array, frames: Array, want: String) -> Dictionary:
	var src: Array = []
	for e: Dictionary in fm.entries:
		src.append({"id": String(e.get("id", "")), "left": int(e.get("left", 0)), "steps": int(e.get("steps", 0)), "mult": float(e.get("mult", 1.0)), "fruit": bool(e.get("fruit", false))})
	var before: Array[Dictionary] = fm.entries.duplicate(true)
	var c0: Dictionary = _compiled(run)
	var rng0: Dictionary = run.rng.to_dict()
	var ex: Dictionary = det.snapshot(fm, true)
	_need(errs, fm.entries == before, name + ":expand_entries_changed")
	_need(errs, run.rng.to_dict() == rng0, name + ":expand_rng_changed")
	var c1: Dictionary = _compiled(run)
	var co: Dictionary = det.snapshot(fm, false)
	var c2: Dictionary = _compiled(run)
	_need(errs, fm.entries == before, name + ":entries_mutated")
	_need(errs, c1 == c0 and c2 == c0, name + ":compiled_mutated")
	_need(errs, run.rng.to_dict() == rng0, name + ":rng_mutated")
	_need(errs, String(ex["status"]) == want, name + ":status:" + String(ex["status"]))
	# 独立期望顺序：id 排序，组内按源下标
	var order: Dictionary = {}
	for i: int in range(src.size()):
		var id: String = String(src[i]["id"])
		if not order.has(id):
			order[id] = []
		(order[id] as Array).append(i)
	var ids: Array = order.keys()
	ids.sort()
	var rows: Array = ex["rows"]
	var crow: Array = co["rows"]
	var folded := rows.duplicate(true)
	for summary: Dictionary in folded:
		summary["details"] = []
	_need(errs, co["status"] == want and co["errors"].is_empty() and folded == crow, name + ":collapse_changed")
	if want == "ok":
		_need(errs, rows.size() == ids.size() and crow.size() == ids.size(), name + ":row_count")
		for r: int in range(mini(rows.size(), ids.size())):
			var row: Dictionary = rows[r]
			var wid: String = String(ids[r])
			var wl: Array = order[wid]
			var dl: Array = row["details"]
			_need(errs, String(row["id"]) == wid and int(row["count"]) == wl.size() and dl.size() == wl.size(), name + ":row:" + wid)
			if r < crow.size():
				_need(errs, String((crow[r] as Dictionary)["id"]) == wid and ((crow[r] as Dictionary)["details"] as Array).is_empty(), name + ":collapse:" + wid)
			for j: int in range(mini(dl.size(), wl.size())):
				var d: Dictionary = dl[j]
				var s: Dictionary = src[int(wl[j])]
				_need(errs, int(d["index"]) == int(wl[j]) and String(d["id"]) == String(s["id"]) and int(d["left"]) == int(s["left"]) and is_equal_approx(float(d["mult"]), float(s["mult"])), name + ":detail:%s:%d" % [wid, j])
				var entry: Dictionary = before[int(wl[j])]
				var regen := fm.fruit_regen_of(entry)
				_need(errs, d["regen"] == [regen.x, regen.y], name + ":detail_regen:" + wid)
				var stats := fm.stats_of(entry)
				var axes := fm.axes_of(entry)
				_need(errs, d["stats"].size() == stats.size() and d["axes"].size() == axes.size(), name + ":detail_shape:" + wid)
				for k in stats:
					_need(errs, d["stats"].get(String(k)) == stats[k], name + ":detail_stat:" + String(k))
				for k in axes:
					_need(errs, d["axes"].get(String(k)) == axes[k], name + ":detail_axis:" + String(k))
				var key: String = String(d["key"])
				_need(errs, not seen.has(key) and key.begins_with("%d:" % int(ex["generation"])), name + ":stale_key:" + key)
				seen[key] = true
	else:
		_need(errs, rows.is_empty(), name + ":rows_not_empty")
	var table: Array = []
	for id: Variant in ids:
		table.append([String(id), order[id]])
	var exe: Array = ex["errors"]
	var rep: Dictionary = {"name": name, "status": String(ex["status"]), "collapsed": String(co["status"]), "generation": int(ex["generation"]),
		"sources": src, "order": table, "rows": rows, "compiled": c0, "expanded_compile": c1, "collapsed_compile": c2,
		"entries_unchanged": before == fm.entries, "rng_unchanged": run.rng.to_dict() == rng0, "first_error": String(exe[0]) if not exe.is_empty() else ""}
	_need(errs, exe.is_empty(), name + ":snapshot_error:" + String(rep["first_error"]))
	frames.append(rep)
	return rep


## 编译结果转纯字典：基线 {属性: 总量}、轴 {轴: 层}
static func _compiled(run: RunState) -> Dictionary:
	var spec := run.compile_player()
	var base: Dictionary = {}
	for k: Variant in spec.baseline.keys():
		base[String(k)] = StatMath.to_float(spec.baseline.total_of(StringName(String(k))))
	var axes: Dictionary = {}
	for a: Variant in spec.axes:
		axes[String(a)] = int(spec.axes[a])
	return {"baseline": base, "axes": axes}


## 夹具条目（标注 fixture），沿用真实条目的 fruit/steps
static func _fx(base: Dictionary, id: String, left: int, mult: float) -> Dictionary:
	var e: Dictionary = (base.get(id, {"id": id, "steps": left, "fruit": false}) as Dictionary).duplicate(true)
	e["left"] = left
	e["mult"] = mult
	e["fixture"] = true
	return e


static func _rows_by_id(frame: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for row: Variant in frame.get("rows", []):
		out[String((row as Dictionary)["id"])] = row
	return out


static func _need(errs: Array, cond: bool, msg: String) -> void:
	if not cond:
		errs.append(msg)
