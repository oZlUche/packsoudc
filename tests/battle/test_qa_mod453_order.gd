extends RefCounted
## QA-Entrust-Coverage #main453-459 MOD-453（接 MOD-335）：同刻触发的次序键。
## 挂 X、Y 后移除 X 再挂 Z，Z 不得复用 Y 仍在用的键；同刻先后只看登记先后，不看入堆历史。
## 资源竞争样本（检验线 fight.txt）：耐力 10，X / Y / Z 各花 10，只够一条出手；Y 打 12，Z 打 24，敌 20 血。
## Y 先出手剩 8 血，Z 先出手打死。

const F := preload("res://tests/battle/test_effect_system.gd")


static func _buff(id: String, cd: float, dmg: float) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	var cost := ResourceCost.new()
	cost.amount = 10
	b.rules.append(F._rule(OnSchedule.new(), F._cooldown(cd), [F._damage(dmg)], [cost]))
	return b


static func _ctx() -> BattleContext:
	return F._battle(F._spec(100, [F._compiled(1, "kit", {"max_stamina": 10})]), F._spec(20, []), 7)


static func _rt_of(c: CombatantRuntime, id: String) -> RuleRuntime:
	for rt in c.rules:
		if rt.buff != null and String(rt.buff.def.id) == id:
			return rt
	return null


## 按 [param mode] 重建时间轮：natural 不动；YZ / ZY 按 buff 名正 / 反序重新入堆（人为改入堆历史）
static func _rebuild(ctx: BattleContext, mode: String) -> void:
	if mode == "natural":
		return
	var entries: Array = ctx.schedule._items.duplicate()
	entries.sort_custom(func(a: Array, b: Array) -> bool: return str(a[2].buff.def.id) < str(b[2].buff.def.id))
	if mode == "ZY":
		entries.reverse()
	ctx.schedule = ScheduleHeap.new()
	for e in entries:
		ctx.schedule.push(e[0], e[2])


## 弹出顺序（不动原堆）：[[id, 时刻], ...]
static func _pops(ctx: BattleContext) -> Array:
	var h := ScheduleHeap.new()
	h._items = ctx.schedule._items.duplicate()
	var out: Array = []
	while h.size() > 0:
		var a: Array = h.pop()
		out.append([String(a[2].buff.def.id), a[0]])
	return out


static func _hp(c: CombatantRuntime) -> float:
	return StatMath.to_float(c.resources.current(BattleStats.RES_HP))


## 一局：挂 X、Y、[第三个]；remove 时在挂第三个前移除 X；third 默认 Z，也可是重挂的 X
static func _game(remove: bool, mode: String, third: String = "Z") -> Dictionary:
	var ctx := _ctx()
	var me: CombatantRuntime = ctx.sides[0]
	me.apply_buff(_buff("X", 5, 24), 1, ctx.now)
	me.apply_buff(_buff("Y", 1, 12), 1, ctx.now)
	var x_rt := _rt_of(me, "X")
	if remove:
		me.remove_buff_stacks(&"X", 1)
	me.apply_buff(_buff(third, 1, 24), 1, ctx.now)
	_rebuild(ctx, mode)
	var pops := _pops(ctx)
	var y := _rt_of(me, "Y")
	var z := _rt_of(me, third)
	F._advance_to(ctx, 1.1)
	return {"pops": pops, "foe": _hp(ctx.sides[1]), "y": y.order, "z": z.order, "x_rt": x_rt, "me": me}


static func _first_of(pops: Array, a: String, b: String) -> String:
	for p in pops:
		if p[0] == a or p[0] == b:
			return p[0]
	return ""


static func run_fight(t: TestCase) -> void:
	t.begin("MOD-453 移除 X 再挂 Z：Y 先于 Z，两种入堆顺序都剩 8 血")
	for remove in [false, true]:
		for mode in ["natural", "YZ", "ZY"]:
			var g := _game(remove, mode)
			var tag := "移除 X=%s 入堆 %s" % [remove, mode]
			t.check(int(g["z"]) != int(g["y"]), tag + "：Y、Z 次序键不同")
			t.check(int(g["y"]) < int(g["z"]), tag + "：Y 键小于 Z")
			t.eq(_first_of(g["pops"], "Y", "Z"), "Y", tag + "：同刻 Y 先弹出")
			t.eq(g["foe"], 8.0, tag + "：只够一条出手，Y 出手后敌剩 8 血")


static func run_lazy_and_cooldown(t: TestCase) -> void:
	t.begin("MOD-453 惰性丢弃与冷却时刻不变")
	var base := _game(false, "natural")
	var cut := _game(true, "natural")
	var times := func(pops: Array) -> Dictionary:
		var d := {}
		for p in pops:
			d[p[0]] = p[1]
		return d
	var tb: Dictionary = times.call(base["pops"])
	var tc: Dictionary = times.call(cut["pops"])
	t.eq(tc.get("Y"), tb.get("Y"), "Y 排定时刻同不移除组")
	t.eq(tc.get("Z"), tb.get("Z"), "Z 排定时刻同不移除组")
	t.eq(tc.get("X"), tb.get("X"), "被移除的 X 条目仍留在堆里（惰性丢弃，不从堆里摘）")
	t.check(not (cut["me"] as CombatantRuntime).owns_rule(cut["x_rt"]), "X 的规则已不在规则表，弹出时丢弃")


static func run_same_id(t: TestCase) -> void:
	t.begin("MOD-453 同 ID 重挂：重挂的 X 按新登记排在 Y 后")
	for mode in ["natural", "YZ", "ZY"]:
		var g := _game(true, mode, "X")
		t.check(int(g["y"]) < int(g["z"]), "入堆 %s：重挂 X 的键大于 Y" % mode)
		t.eq(_first_of(g["pops"], "Y", "X"), "Y", "入堆 %s：同刻 Y 先于重挂 X" % mode)
		t.eq(g["foe"], 8.0, "入堆 %s：敌剩 8 血" % mode)


static func run_churn(t: TestCase) -> void:
	t.begin("MOD-453 连续增删：在场规则的键互不相同且按登记先后递增")
	var ctx := _ctx()
	var me: CombatantRuntime = ctx.sides[0]
	me.apply_buff(_buff("Y", 1, 12), 1, ctx.now)
	var seen: Array = []
	for i in 6:
		var id := "T%d" % i
		me.apply_buff(_buff(id, 1, 1), 1, ctx.now)
		seen.append(_rt_of(me, id).order)
		if i % 2 == 0:
			me.remove_buff_stacks(StringName(id), 1)
	me.apply_buff(_buff("Z", 1, 24), 1, ctx.now)
	var keys: Array = []
	for rt in me.rules:
		keys.append(rt.order)
	var uniq := {}
	for k in keys:
		uniq[k] = true
	t.eq(uniq.size(), keys.size(), "在场规则键无重复")
	var sorted := keys.duplicate()
	sorted.sort()
	t.eq(keys, sorted, "规则表顺序即键的升序（登记先后）")
	var all := seen.duplicate()
	all.append(_rt_of(me, "Z").order)
	var rising := true
	for i in range(1, all.size()):
		rising = rising and int(all[i]) > int(all[i - 1])
	t.check(rising, "增删过程中每次新登记的键都严格大于之前的，移除的不归还 %s" % [all])
	t.check(_rt_of(me, "Y").order < _rt_of(me, "Z").order, "最后挂的 Z 仍排在 Y 后")


static func run_sides(t: TestCase) -> void:
	t.begin("MOD-453 双方同刻与侧别边界")
	var ctx := _ctx()
	var me: CombatantRuntime = ctx.sides[0]
	var foe: CombatantRuntime = ctx.sides[1]
	foe.apply_buff(_buff("F", 1, 1), 1, ctx.now)
	me.apply_buff(_buff("Y", 1, 12), 1, ctx.now)
	t.eq(_first_of(_pops(ctx), "Y", "F"), "Y", "同刻 side 0 先于 side 1（后挂也一样）")
	t.check(_rt_of(foe, "F").order >= RuleRuntime.SIDE_STRIDE, "side 1 的键不小于侧别步长")
	# 侧别边界：side 0 登记很多次后仍在 side 1 之前
	me._order_seq = 200000
	me.apply_buff(_buff("Z", 1, 24), 1, ctx.now)
	var z := _rt_of(me, "Z").order
	t.check(z > 100000, "side 0 登记序号越过旧步长 100000")
	t.check(z < _rt_of(foe, "F").order, "仍小于 side 1 的键：跨侧顺序不变")
	# 开局登记的键与原来一致（没有增删的对局不受影响）
	var spec := F._spec(100.0, [
		F._compiled(1, "a", {}, [F._rule(OnSchedule.new(), F._cooldown(1.0), [F._damage(1.0)])]),
		F._compiled(2, "b", {}, [F._rule(OnSchedule.new(), F._cooldown(1.0), [F._damage(1.0)])]),
	])
	var s0 := CombatantRuntime.from_spec(spec, 0)
	var s1 := CombatantRuntime.from_spec(spec, 1)
	t.eq([s0.rules[0].order, s0.rules[1].order], [0, 1], "side 0 开局键 0、1")
	t.eq([s1.rules[0].order - RuleRuntime.SIDE_STRIDE, s1.rules[1].order - RuleRuntime.SIDE_STRIDE], [0, 1], "side 1 开局内部序号 0、1")


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-453 同种子重放")
	for mode in ["natural", "YZ", "ZY"]:
		var a := _game(true, mode)
		var b := _game(true, mode)
		t.eq(a["pops"], b["pops"], "入堆 %s：两次弹出次序相同" % mode)
		t.eq(a["foe"], b["foe"], "入堆 %s：两次战果相同" % mode)
	var n := _game(true, "natural")
	t.eq(_game(true, "ZY")["foe"], n["foe"], "不同入堆历史同战果")
