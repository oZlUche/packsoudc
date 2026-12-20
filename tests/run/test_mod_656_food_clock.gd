## MOD-656：用固定种子 656 审计食物逐份倒计时。事件是真实注入的：先 NodeEvents.set_pending，再 choose 一个 PassTime 选项。
## 宿主的已知差异（按 stepped 次数扣，而不是按行动点扣）只记作观察；搭建失败或无法解释的偏差才判为失败。
extends RefCounted

const Food458 := preload("res://tests/run/test_food_eat_458.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Clock := preload("res://core/run/mod_656/food_clock.gd")
const PREFIX := "mod_656"
const SEED := 656
const N := 3


static func run_food_clock(t: TestCase) -> void:
	t.begin("MOD-656 食物按行动点逐份倒计时：参考实现 vs 宿主 FoodModule 审计")
	var rep := collect()
	t.check(bool(rep.get("setup_ok", false)), "搭建成功：%s" % str(rep.get("errors", [])))
	if not bool(rep.get("setup_ok", false)):
		return
	t.check(bool(rep["ok"]), "两轮同种子且全部采集检查通过")
	var audit: Dictionary = rep["audit"]
	var ops: Array = audit["ops"]
	t.eq(int(audit["unexplained"]), 0, "宿主每一步要么符合参考，要么符合已知的 stepped 契约")
	var first_name := ""
	for raw in ops:
		var op: Dictionary = raw
		var name := String(op["op"])
		if first_name == "" and bool(op.get("mismatch", false)):
			first_name = name
		if name.contains("pass") and String(op.get("kind", "")) != Clock.KIND_MISSING:
			t.check(bool(op["action_ok"]), "%s：注入事件 choose 成功" % name)
			t.check(int(op["stepped"]) >= 1, "%s：注入事件确实触发了 stepped" % name)
			t.eq(int(op["meal_before"]), int(op["meal_after"]), "%s：饱腹度不随食物时钟走" % name)
			if not bool(op["frozen"]):
				t.check(bool(op["compiled_matches_host"]), "%s：编译出的体力变化与宿主的各份一致" % name)
	var fmm: Dictionary = audit["first_mismatch"]
	if int(audit["mismatches"]) > 0:
		t.eq(String(fmm.get("op", "")), first_name, "保留的是第一处不一致")
	var nv: Dictionary = rep["n_vs_1"]
	t.eq(int(nv["delta_n"]), N, "PassTime(%d) 实际花费 %d 个行动点" % [N, N])
	t.check(bool(nv["ref_equal"]), "参考实现：一次扣 N 与 N 次扣 1 结果相同")
	var ex: Dictionary = rep["expiry"]
	t.check(_has_expiry(ex["exact"], true), "参考实现：恰好到点即过期")
	t.check(_has_expiry(ex["overshoot"], false), "参考实现：超出部分有记录（overshoot ≥ 1）")
	var mv: Dictionary = rep["moves"]
	t.check(bool(mv["rejected_clean"]), "被拒绝的移动：0 行动点、0 次 stepped、各份不变")
	var dis: Dictionary = rep["disable"]
	t.check(bool(dis["no_backcharge"]), "停用期间不扣，重新启用后也不补扣")
	t.check(bool(dis["single_tick"]), "重新启用后一步只扣 1（没有重复监听）")
	if bool(dis["same_instance"]):
		t.eq(int(dis["listeners"]), 1, "stepped 上只挂了一个食物监听")
	var cr: Dictionary = rep["cross"]
	t.check(bool(cr["food_ticks_with_meal_off"]), "停用饱腹模块后食物照常倒计时")
	t.check(bool(cr["meal_still_with_food_off"]), "停用食物模块后饱腹度不动")
	var miss: Dictionary = rep["missing"]
	t.eq(String(miss["kind"]), Clock.KIND_MISSING, "缺少服务时审计不崩，并给出标注")
	t.eq(int(miss["portions"]), 0, "缺少服务时没有任何份")
	var rp: Dictionary = rep["replay"]
	if bool(rp["same_seed"]):
		t.check(bool(rp["equal"]), "重放两次，审计结果逐字相同")
	t.check(bool((rep["rng"] as Dictionary)["invariant"]), "重复审计结果一致且不改输入，独立工具另查全局 RNG")


## 可调用的报告收集器：完整跑两遍（用于重放比对），把结果交给 [param sink]
static func collect(sink: Callable = Callable()) -> Dictionary:
	var a := _scenario(PREFIX + "_a", sink.is_valid())
	var b := _scenario(PREFIX + "_b", sink.is_valid())
	var rep: Dictionary = a
	var same_seed := int(a.get("run_seed", -1)) == int(b.get("run_seed", -2))
	var ja := JSON.stringify(a.get("audit", {}))
	var jb := JSON.stringify(b.get("audit", {}))
	rep["replay"] = {"same_seed": same_seed, "equal": ja == jb}
	var audit_a: Dictionary = a.get("audit", {})
	var rng: Dictionary = a.get("rng", {})
	rep["ok"] = bool(a.get("setup_ok", false)) and bool(b.get("setup_ok", false)) \
		and int(audit_a.get("unexplained", 1)) == 0 and bool(rng.get("invariant", false)) and same_seed and ja == jb
	if sink.is_valid():
		sink.call(rep)
	return rep


static func _scenario(prefix: String, isolated: bool) -> Dictionary:
	var errors: Array = []
	var rep := {"setup_ok": false, "errors": errors, "seed": SEED, "run_seed": -1}
	var c: Variant = NodeScreens._content()
	var f: GameFlow = Support.flow(c, prefix)
	var run: RunState = f.begin(c.chapter, NodeScreens._kit(c), SEED)
	if run == null:
		errors.append("begin")
		Support.cleanup(prefix)
		return rep
	rep["run_seed"] = run.run_seed
	f.pick_spawn(run.map.entry_ids[0])
	Support.skip_opening_pick(null, run)
	Support.settle(f)
	run.set_module_enabled(&"hunters", false)
	var meal := MealModule.of(run)
	if meal == null:
		errors.append("meal_missing")
		Support.cleanup(prefix)
		return rep
	meal.restore({"meal": {"count": 1, "satiety": 9}, "satiety": 9})
	rep["meal_fixture"] = "constructed camp meal, satiety 9, no stats"
	var fm := FoodModule.of(run)
	if fm == null:
		errors.append("food_module_missing")
		Support.cleanup(prefix)
		return rep
	# 先把开局自带的食物都拿掉，并清空已有的份（准备一个干净的起点）
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and inst.def.tags.has(FoodModule.TAG):
			run.board.remove(inst.uid)
	fm.restore({})
	var hits := {"n": 0}
	var counter := func(_id: int, _why: StringName) -> void:
		hits["n"] = int(hits["n"]) + 1
	run.stepped.connect(counter)
	var clock := Clock.new()
	var ctx := {"run": run, "f": f, "fm": fm, "clock": clock, "hits": hits, "errors": errors}

	# 构造夹具：吃两份口粮，中间隔一次真实的 PassTime(1)，让两份错开
	var i1: ItemInstance = Food458._add(run, &"ration")
	var eat1 := not fm.eat(i1).is_empty()
	var stag := _pass(run, f, 1)
	var i2: ItemInstance = Food458._add(run, &"ration")
	var eat2 := not fm.eat(i2).is_empty()
	if not (eat1 and stag and eat2 and fm.count() == 2):
		errors.append("staggered_setup eat1=%s pass=%s eat2=%s count=%d" % [eat1, stag, eat2, fm.count()])
		_finish(run, counter, prefix)
		return rep
	var snap := fm.to_dict()
	rep["rolled"] = snap.duplicate(true)
	# 固定边界，使两份同名口粮在扣 3 和扣 4 后均只移除第一份。
	snap["entries"][0]["left"] = N
	snap["entries"][1]["left"] = N + 2
	rep["fixture"] = {"label": "constructed: 2 rations, staggered by one real PassTime(1), constructed left=[3,5], restored per case", "entries": snap.get("entries", [])}
	var base := Clock.from_entries(snap.get("entries", []))

	# 对比：一次 PassTime(N) 与 N 次 PassTime(1)，从同一份快照出发
	fm.restore(snap)
	var a := _measure(ctx, "pass_n%d" % N, "injected PassTime(%d)" % N, func() -> bool: return _pass(run, f, N))
	fm.restore(snap)
	var host_1: Array = []
	for i in N:
		var r := _measure(ctx, "pass_1x_%d" % i, "injected PassTime(1)", func() -> bool: return _pass(run, f, 1))
		host_1 = _ints(r.get("host_after", []))
	var ref_n: Array[Dictionary] = Clock.advance(base, N)["after"]
	var cur: Array[Dictionary] = base
	for i in N:
		cur = Clock.advance(cur, 1)["after"]
	rep["n_vs_1"] = {"n": N, "delta_n": int(a.get("delta", -1)), "ref_n": _ints(Clock.alive_lefts(ref_n)),
		"ref_1xn": _ints(Clock.alive_lefts(cur)), "ref_equal": _ints(Clock.alive_lefts(ref_n)) == _ints(Clock.alive_lefts(cur)),
		"host_n": _ints(a.get("host_after", [])), "host_1xn": host_1, "host_equal": _ints(a.get("host_after", [])) == host_1}

	# 恰好到点与超出
	var lo := int(Clock.alive_lefts(base).min())
	fm.restore(snap)
	var e := _measure(ctx, "pass_exact", "injected PassTime(min_left=%d)" % lo, func() -> bool: return _pass(run, f, lo))
	fm.restore(snap)
	var o := _measure(ctx, "pass_overshoot", "injected PassTime(min_left+1=%d)" % (lo + 1), func() -> bool: return _pass(run, f, lo + 1))
	rep["expiry"] = {"exact": e.get("expired", []), "overshoot": o.get("expired", [])}

	# 停用后再启用：既不补扣，也没有重复监听
	fm.restore(snap)
	var before_dis := _ints(Clock.alive_lefts(Clock.host_portions(fm)))
	var off := run.set_module_enabled(FoodModule.ID, false)
	var d := _measure(ctx, "pass_disabled", "food disabled, injected PassTime(2)", func() -> bool: return _pass(run, f, 2))
	var on := run.set_module_enabled(FoodModule.ID, true)
	var fm2 := FoodModule.of(run)
	if fm2 == null:
		errors.append("reenable_missing_food")
		fm2 = fm
	ctx["fm"] = fm2
	var after_on := _ints(Clock.alive_lefts(Clock.host_portions(fm2)))
	var listeners := _listeners(run)
	var re := _measure(ctx, "pass_reenabled", "food re-enabled, injected PassTime(1)", func() -> bool: return _pass(run, f, 1))
	var expect: Array = []
	for l in after_on:
		if int(l) - 1 > 0:
			expect.append(int(l) - 1)
	rep["disable"] = {"toggled_off": off, "toggled_on": on, "frozen_seen": bool(d.get("frozen", false)), "same_instance": fm2 == fm,
		"before": before_dis, "after_reenable": after_on, "no_backcharge": after_on == before_dis, "listeners": listeners,
		"single_tick": _ints(re.get("host_after", [])) == expect}

	# 交叉停用：停饱腹时食物照常走；停食物时饱腹不动
	fm2.restore(snap)
	var moff := run.set_module_enabled(MealModule.ID, false)
	var x := _measure(ctx, "pass_meal_off", "meal disabled, injected PassTime(1)", func() -> bool: return _pass(run, f, 1))
	var mon := run.set_module_enabled(MealModule.ID, true)
	var foff := run.set_module_enabled(FoodModule.ID, false)
	var y := _measure(ctx, "pass_food_off", "food disabled, injected PassTime(1)", func() -> bool: return _pass(run, f, 1))
	var fon := run.set_module_enabled(FoodModule.ID, true)
	var fm3 := FoodModule.of(run)
	if fm3 != null:
		ctx["fm"] = fm3
	rep["cross"] = {"meal_off": moff, "meal_on": mon, "food_off": foff, "food_on": fon,
		"food_ticks_with_meal_off": _ints(x.get("host_after", [])) != _ints(x.get("host_before", [])),
		"meal_still_with_food_off": int(y.get("meal_before", 0)) == int(y.get("meal_after", 1))}

	# 移动：普通移动走真实 API；免费、负重两种是构造的夹具；还有一次被拒绝的移动
	fm.restore(snap)
	_measure(ctx, "move_normal", "real GameFlow.step_to", func() -> bool: return _step(f, _visited_move(run)), false, true)
	var saved_every := run.travel.free_step_every
	fm.restore(snap)
	run.travel.free_step_every = 1
	run.travel.paid_steps = 1
	_measure(ctx, "move_free", "constructed fixture: free_step_every=1 paid_steps=1", func() -> bool: return _step(f, _visited_move(run)), false, true)
	run.travel.free_step_every = saved_every
	run.refresh_encumbrance()
	fm.restore(snap)
	run.travel.action_cost_mult = 2
	_measure(ctx, "move_heavy", "constructed fixture: action_cost_mult=2", func() -> bool: return _step(f, _visited_move(run)), false, true)
	run.refresh_encumbrance()
	var rj := _measure(ctx, "move_rejected", "real RunState.step_to(non-adjacent)", func() -> bool: return not run.step_to(_far(run)))
	rep["moves"] = {"rejected_clean": int(rj.get("delta", -1)) == 0 and int(rj.get("stepped", -1)) == 0 \
		and _ints(rj.get("host_after", [])) == _ints(rj.get("host_before", []))}

	# 缺少服务：构造一个空的 FoodModule 场景
	var miss := clock.audit("missing_service", null, 1, 1, false, [] as Array[Dictionary], 0.0, "constructed: null FoodModule")
	rep["missing"] = {"kind": String(miss["kind"]), "portions": Clock.host_portions(null).size(), "stamina": Clock.stamina_of(null, base)}

	# RNG 不变性：审计不应改变全局随机流，结果也不应随种子变化
	var fmr: FoodModule = ctx["fm"]
	var probe_before := Clock.host_portions(fmr)
	# 只有独立工具进程允许改全局种子。公共测试只比较重复审计与输入快照。
	var original := probe_before.duplicate(true)
	var r0 := 0
	var r1 := 0
	if isolated:
		seed(SEED)
		r0 = randi()
		seed(SEED)
	var j1 := JSON.stringify(Clock.new().audit("rng_probe", fmr, N, 0, false, probe_before, 0.0))
	if isolated:
		r1 = randi()
		seed(SEED * 7 + 1)
	var j2 := JSON.stringify(Clock.new().audit("rng_probe", fmr, N, 0, false, probe_before, 0.0))
	rep["rng"] = {"global_checked": isolated, "same_result": j1 == j2,
		"invariant": r0 == r1 and j1 == j2 and original == probe_before}
	rep["audit"] = clock.report()
	var costs := {"move_normal": 1, "move_free": 0, "move_heavy": 2, "move_rejected": 0,
		"pass_n3": N, "pass_exact": N, "pass_overshoot": N + 1, "pass_disabled": 2}
	for row in clock.ops:
		var label := String(row["op"])
		if label == "missing_service":
			continue
		if int(row["delta"]) != int(costs.get(label, 1)):
			errors.append("unexpected_cost:" + label)
		if label.begins_with("pass") and (row["meal_before"] != row["meal_after"] or int(row["stepped"]) < 1):
			errors.append("event_or_meal:" + label)
		if label in ["pass_exact", "pass_overshoot"] and row["ref_after"] != [5 - int(row["delta"])]:
			errors.append("wrong_survivor:" + label)
	if not (off and on and moff and mon and foff and fon and listeners == 1 and fm2 == fm
			and rep["disable"]["no_backcharge"] and rep["disable"]["single_tick"] and d["frozen"]
			and rep["cross"]["food_ticks_with_meal_off"] and rep["cross"]["meal_still_with_food_off"]
			and rep["moves"]["rejected_clean"] and rep["n_vs_1"]["ref_equal"]):
		errors.append("switch_or_reference_check")
	rep["setup_ok"] = errors.is_empty()
	_finish(run, counter, prefix)
	return rep


## 量一次操作：行动点差额、stepped 次数、宿主前后的各份、编译出的体力差、饱腹度前后
static func _measure(ctx: Dictionary, op: String, fixture: String, action: Callable, controlled: bool = true, required: bool = true) -> Dictionary:
	var run: RunState = ctx["run"]
	var fm: FoodModule = ctx["fm"]
	var clock: Clock = ctx["clock"]
	var hits: Dictionary = ctx["hits"]
	var meal := MealModule.of(run)
	var before := Clock.host_portions(fm)
	var t0 := run.travel.clock.total
	var n0 := int(hits["n"])
	var s0: float = Food458._stamina(run)
	var m0 := meal.satiety if meal != null else -1
	var frozen := run.module_paused(FoodModule.ID) or fm.paused
	var ok := bool(action.call())
	var s1: float = Food458._stamina(run)
	var extra := {"action_ok": ok, "meal_present": meal != null, "meal_before": m0, "meal_after": meal.satiety if meal != null else -1}
	var rec := clock.audit(op, fm, run.travel.clock.total - t0, int(hits["n"]) - n0, frozen, before, s1 - s0, fixture, controlled, extra)
	if required and not ok:
		(ctx["errors"] as Array).append("action_failed:" + op)
	return rec


## 真实注入：在当前点 set_pending 一个只含 PassTime(n) 的构造事件，然后 choose(0)
static func _pass(run: RunState, f: GameFlow, n: int) -> bool:
	Support.settle(f)
	var node := run.current_node()
	if node == null or run.events == null or run.is_over():
		return false
	var def := EventDef.new()
	def.id = StringName("mod656_pass_%d" % n)
	def.title = "MOD-656 构造事件"
	var opt := EventOption.new()
	opt.label = "PassTime %d" % n
	var pt := PassTime.new()
	pt.actions = n
	opt.outcomes.append(pt)
	def.options.append(opt)
	run.events.extra_defs[def.id] = def
	run.events.set_pending(node, def, &"mod656")
	var ok := run.events.choose(0)
	run.events.extra_defs.erase(def.id)
	Support.settle(f)
	return ok


static func _step(f: GameFlow, to: int) -> bool:
	if to < 0:
		return false
	var ok := f.step_to(to)
	Support.settle(f)
	return ok


## 优先选已经走过的相邻点（避免触发新事件）
static func _visited_move(run: RunState) -> int:
	var moves := run.travel.available_moves()
	for id in moves:
		if run.map.get_node(id).is_visited():
			return id
	return moves[0] if not moves.is_empty() else -1


static func _far(run: RunState) -> int:
	var moves := run.travel.available_moves()
	for id in run.map.node_ids():
		if id != run.travel.current_id and not moves.has(id):
			return id
	return -1


static func _listeners(run: RunState) -> int:
	var n := 0
	for con in run.stepped.get_connections():
		var cb: Callable = (con as Dictionary).get("callable", Callable())
		if cb.get_object() is FoodModule and cb.get_method() == &"_on_stepped":
			n += 1
	return n


static func _ints(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for x in (v as Array):
			out.append(int(x))
	return out


static func _has_expiry(v: Variant, exact: bool) -> bool:
	if not (v is Array):
		return false
	for raw in (v as Array):
		var e: Dictionary = raw
		if exact and bool(e.get("exact", false)):
			return true
		if not exact and int(e.get("overshoot", 0)) >= 1:
			return true
	return false


## 收尾：断开计数器，删除测试存档
static func _finish(run: RunState, counter: Callable, prefix: String) -> void:
	if run != null and run.stepped.is_connected(counter):
		run.stepped.disconnect(counter)
	Support.cleanup(prefix)
