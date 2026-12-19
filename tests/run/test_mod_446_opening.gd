extends RefCounted
## MOD-446：开战快照、开战派发与首个定时动作的次序。独立模型按入场值与开战规则次序复算，对照各阶段实际值与回放日志。

const K := preload("res://core/run/mod_446/mod446_keys.gd")
const O := preload("res://core/run/mod_446/mod446_opening.gd")
const M := preload("res://core/run/mod_446/mod446_mark.gd")
const R := preload("res://core/run/mod_446/mod446_read.gd")

const ST := "stamina"
const HP := "hp"


#region 构造
static func _rule(trig: Trigger, effects: Array, costs: Array = [], cd: float = 0.0) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trig
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	r.costs.assign(costs)
	r.effects.assign(effects)
	return r


static func _gain(amount: float, key: StringName = BattleStats.RES_STAMINA) -> ChangeResource:
	var g := ChangeResource.new()
	g.resource_key = key
	g.amount = amount
	return g


static func _under(pct: int) -> ResourceCondition:
	var c := ResourceCondition.new()
	c.resource_key = BattleStats.RES_STAMINA
	c.max_percent = pct
	return c


## 开战规则：[amount] 或 [amount, max_pct]
static func _start(step: Array) -> AbilityRule:
	var costs: Array = []
	if step.size() > 1:
		costs.append(_under(int(step[1])))
	return _rule(OnBattleStart.new(), [_gain(float(step[0]))], costs)


static func _mark(book: Array, tag: String) -> AbilityRule:
	var m := M.new()
	m.book = book
	m.tag = tag
	return _rule(m, [_gain(0.0)])


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m446_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


static func _spec(items: Array) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(100.0)
	s.baseline = StatSet.new()
	s.baseline.ensure(BattleStats.MAX_STAMINA).base = StatMath.from_float(50.0)
	for it in items:
		s.add(it)
	return s


## 一方：[[amount(, max_pct)], ..]（按登记顺序，每条一件），首尾各插一根探针；side 0 另带一个 1 秒出手的驱动，首个效果是读值探针
static func _side(book: Array, reads: Array, side: int, steps: Array) -> Array:
	var items: Array = [_item(side * 100 + 1, [_mark(book, "s%d_first" % side)])]
	for i in steps.size():
		items.append(_item(side * 100 + 10 + i, [_start(steps[i])]))
	items.append(_item(side * 100 + 99, [_mark(book, "s%d_last" % side)]))
	if side == 0:
		var r := R.new()
		r.book = reads
		items.append(_item(50, [_rule(OnSchedule.new(), [r, _gain(-1.0)], [], 1.0)]))
	return items


## 跑一场：返回 {entry, initial, marks, reads, result, ctx}
static func _run(a_steps: Array, b_steps: Array, limit: float = 1.5) -> Dictionary:
	var marks: Array = []
	var reads: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_spec(_side(marks, reads, 0, a_steps)), 0),
		CombatantRuntime.from_spec(_spec(_side(marks, reads, 1, b_steps)), 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	var entry := [O.raw(ctx.sides[0]), O.raw(ctx.sides[1])]
	var res := BattleSim.run_context(ctx, limit)
	return {"entry": entry, "marks": marks, "reads": reads, "result": res, "ctx": ctx}


static func _steps(side: int, steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		out.append({"side": side, "key": ST, "amount": StatMath.from_float(float(s[0])), "max_pct": int(s[1]) if s.size() > 1 else -1})
	return out
#endregion


static func _tag(r: Dictionary, tag: String) -> Array:
	for m in r["marks"]:
		if m["tag"] == tag:
			return m["res"]
	return []


static func _phases(r: Dictionary) -> Array:
	var out: Array = []
	for tag in ["s0_first", "s0_last", "s1_first", "s1_last"]:
		out.append([tag, _tag(r, tag)])
	for x in r["reads"]:
		out.append(["first_action", x["res"]])
	return out


static func _cur(both: Array) -> Array:
	var out: Array = []
	for d in both:
		var c := {}
		for k in d:
			c[k] = int(d[k][0])
		out.append(c)
	return out


static func _ints(both: Array) -> Array:
	var out: Array = []
	for d in both:
		var c := {}
		for k in d:
			c[StringName(k)] = [StatMath.to_int(int(d[k][0])), StatMath.to_int(int(d[k][1]))]
		out.append(c)
	return out


static func _starts(events: Array) -> int:
	var n := 0
	for e in events:
		if (e as BattleEvent).name == BattleEvent.BATTLE_START:
			n += 1
	return n


## 共用核对：模型 → 开战后各阶段、首个动作读值、回放
static func _check(t: TestCase, label: String, a: Array, b: Array, expect_first: String, limit: float = 1.5) -> Dictionary:
	var r := _run(a, b, limit)
	var res: BattleResult = r["result"]
	var steps := _steps(0, a) + _steps(1, b)
	var m := O.model(r["entry"], steps)
	var after: Array = m["after"]
	t.eq([res.initial["sides"][0]["resources"], res.initial["sides"][1]["resources"]], _ints(r["entry"]), label + "：开战前快照 = 入场值（开战效果之前取）")
	t.eq(_tag(r, "s0_first"), r["entry"], label + "：开战派发首位探针读到的仍是入场值")
	t.eq(_tag(r, "s1_last"), after, label + "：开战派发末位探针 = 模型复算后的值")
	var log_changes := O.start_changes(res.log)
	t.eq(log_changes, m["changes"].map(func(c: Array) -> Array: return [c[0], c[1], c[3]]), label + "：日志里时间 0 的资源变化与模型逐条一致（次序：我方 → 对方，各方按登记）")
	if limit > 0.0:
		t.eq([r["reads"].size(), r["reads"][0]["res"] if not r["reads"].is_empty() else []], [1, after], label + "：首个定时动作读到的 = 开战后的值")
	t.eq(O.first_change(r["entry"], _phases(r)), expect_first, label + "：首次改变发生在「%s」" % expect_first)
	var ctx: BattleContext = r["ctx"]
	t.eq([_starts(res.log), O.replay(r["entry"], res.log, [HP, ST])], [1, _cur([O.raw(ctx.sides[0]), O.raw(ctx.sides[1])])],
		label + "：日志只有一次开战；从入场值按日志重放 = 终局（开战效果不重发）")
	return {"r": r, "m": m}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-446 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var entry := [{ST: [500000, 500000]}, {ST: [500000, 500000]}]
	t.eq(O.detail(entry, _steps(0, [[-30.0]]), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(O.detail(entry, _steps(0, [[-30.0]]))["changes"], [[0, ST, 500000, 200000]], "缺键：照常出明细")


static func run_both(t: TestCase) -> void:
	t.begin("MOD-446 · 双方都有开战规则")
	var got := _check(t, "双方", [[-30.0], [10.0]], [[-20.0]], "s0_last")
	t.eq(got["m"]["changes"], [[0, ST, 500000, 200000], [0, ST, 200000, 300000], [1, ST, 500000, 300000]], "模型：我方先扣 30 再回 10，对方扣 20")
	t.eq(_tag(got["r"], "s1_first"), _tag(got["r"], "s0_last"), "我方全部结算完对方才开始（两段之间没有别的变化）")


static func run_one_side(t: TestCase) -> void:
	t.begin("MOD-446 · 只有一方有开战规则 / 双方都没有")
	_check(t, "仅对方", [], [[-20.0]], "s1_last")
	_check(t, "仅我方", [[-5.0]], [], "s0_last")
	var none := _check(t, "无规则", [], [], "")
	t.eq(O.start_changes(none["r"]["result"].log), [], "无规则：时间 0 没有资源变化")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-446 · 开战时已在上限 / 回到上限被夹住")
	var full := _check(t, "满值再加", [[10.0]], [], "")
	t.eq([full["m"]["changes"], O.start_changes(full["r"]["result"].log)], [[], []], "满值加 10：不变，也不记变化")
	var clip := _check(t, "扣后多回", [[-30.0], [40.0]], [], "")
	t.eq(clip["m"]["changes"], [[0, ST, 500000, 200000], [0, ST, 200000, 500000]], "回 40 只回到上限 50（夹住，多出的不记）")
	t.eq(O.start_changes(clip["r"]["result"].log).size(), 2, "净变化为 0：各阶段值都等于入场值，但日志里仍有 2 条变化（只比阶段值会漏看）")


static func run_condition(t: TestCase) -> void:
	t.begin("MOD-446 · 开战条件：按当时现值判，次序决定成败")
	var before := _check(t, "条件在前", [[10.0, 80], [-30.0]], [], "s0_last")
	t.eq([before["m"]["refused"], before["m"]["changes"]], [[0], [[0, ST, 500000, 200000]]], "先判条件（满值 > 80%）：不放行，只扣 30")
	var after := _check(t, "条件在后", [[-30.0], [10.0, 80]], [], "s0_last")
	t.eq([after["m"]["refused"], after["m"]["changes"]], [[], [[0, ST, 500000, 200000], [0, ST, 200000, 300000]]], "先扣 30（40% ≤ 80%）：条件放行，回 10")


static func run_zero_limit(t: TestCase) -> void:
	t.begin("MOD-446 · 时限 0：开战效果照常结算，不进入时间轮")
	var z := _check(t, "时限 0", [[-30.0], [10.0]], [[-20.0]], "s0_last", 0.0)
	var res: BattleResult = z["r"]["result"]
	t.eq([z["r"]["reads"].size(), res.duration], [0, 0], "首个定时动作没有出手，时长 0")
	t.eq([res.final["sides"][0]["resources"], res.final["sides"][1]["resources"]], _ints(z["m"]["after"]), "终局 = 开战后的值")
