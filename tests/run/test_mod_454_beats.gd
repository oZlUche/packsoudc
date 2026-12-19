extends RefCounted
## MOD-454：战斗节拍快照的记录时刻、内部状态时刻与最近已结算状态。独立重建只读回放日志，不补跑效果、不结算回复。

const K := preload("res://core/run/mod_454/mod454_keys.gd")
const B := preload("res://core/run/mod_454/mod454_beats.gd")

const ST := "stamina"
const HP := "hp"
const S5 := BattleTrace.SNAPSHOT_EVERY


static func _fp(sec: float) -> int:
	return StatMath.from_float(sec)


static func _act(uid: int, cd: float, fx: Array) -> CompiledItem:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cd
	r.cadence = c
	r.effects.assign(fx)
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m454_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign([r])
	return it


static func _cost(amount: float) -> ChangeResource:
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = -amount
	g.target = CombatEffect.Target.SELF
	return g


static func _hit(amount: float) -> ChangeResource:
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_HP
	g.amount = -amount
	g.target = CombatEffect.Target.OPPONENT
	return g


static func _spec(items: Array, regen: float = 0.0) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = _fp(100.0)
	s.baseline = StatSet.new()
	s.baseline.ensure(BattleStats.MAX_STAMINA).base = _fp(50.0)
	if regen > 0.0:
		s.baseline.ensure(BattleStats.REGEN_STAMINA).base = _fp(regen)
	for it in items:
		s.add(it)
	return s


## 跑一场：返回 {entry, result, trace, ctx}
static func _run(a: Array, b: Array, limit: float, regen: float = 0.0, traced: bool = true) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_spec(a, regen), 0), CombatantRuntime.from_spec(_spec(b, regen), 1), rng)
	var bt: BattleTrace = BattleTrace.new() if traced else null
	ctx.trace = bt
	var entry := [B.raw(ctx.sides[0]), B.raw(ctx.sides[1])]
	var res := BattleSim.run_context(ctx, limit)
	return {"entry": entry, "result": res, "trace": bt, "ctx": ctx}


static func _tab(r: Dictionary) -> Dictionary:
	return B.table(r["entry"], (r["result"] as BattleResult).log, r["trace"])


static func _beat(r: Dictionary, sec: float) -> Dictionary:
	for b in B.beats(r["trace"]):
		if b["t"] == _fp(sec):
			return b
	return {}


## 共用核对：每拍状态 = 独立重建；节拍时刻 = 应有的时刻
static func _ok(t: TestCase, label: String, r: Dictionary) -> Dictionary:
	var tab := _tab(r)
	t.eq([tab["first_diff"], tab["rows"].filter(func(x: Dictionary) -> bool: return not x["ok"])], ["", []], label + "：每拍的状态时刻与资源 = 只用早于该拍的已结算变化重建，节拍时刻与应有的一致")
	return tab


static func _times(tab: Dictionary, key: String) -> Array:
	return tab["rows"].map(func(x: Dictionary) -> float: return StatMath.to_float(int(x[key])))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-454 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var r := _run([_act(1, 5.0, [_cost(5.0)])], [], 12.0)
	t.eq(B.detail(r["entry"], r["result"].log, r["trace"], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(B.detail(r["entry"], r["result"].log, r["trace"])["first_diff"], "", "缺键：照常出明细")


static func run_long_gap(t: TestCase) -> void:
	t.begin("MOD-454 · 长空档：一次推进跨过多个节拍")
	var r := _run([_act(1, 12.0, [_cost(5.0)])], [], 30.0, 0.5)
	var tab := _ok(t, "长空档", r)
	t.eq([_times(tab, "t"), _times(tab, "time"), _times(tab, "gap")], [[5.0, 10.0, 15.0, 20.0], [0.0, 0.0, 12.0, 12.0], [5.0, 10.0, 3.0, 8.0]],
		"12 秒一动：5、10 两拍在推进到 12 时补记，状态停在 0；15、20 在推进到 24 时补记，状态停在 12（时间差 = 距上次结算）")
	t.eq(_beat(r, 20.0)["res"][0][ST], [45, 50], "第 20 拍耐力仍是 45：每秒回 0.5 的回复没结算，不写回")
	var res: BattleResult = r["result"]
	t.eq([StatMath.to_float(res.duration), _beat(r, 25.0)], [24.0, {}], "下一动在 36 秒、超过时限 30：推进停在 24，收尾也在 24，25 秒那拍不记")


static func run_on_beat(t: TestCase) -> void:
	t.begin("MOD-454 · 恰在节拍、节拍前、节拍后行动")
	var at := _run([_act(1, 5.0, [_cost(5.0)])], [], 12.0)
	var tab := _ok(t, "恰在节拍", at)
	t.eq([_times(tab, "t"), _times(tab, "time")], [[5.0, 10.0], [0.0, 5.0]], "5 秒一动：节拍在同刻行动之前记，第 5 拍状态停在 0、第 10 拍停在 5")
	t.eq([_beat(at, 5.0)["res"][0][ST], _beat(at, 10.0)["res"][0][ST]], [[50, 50], [45, 50]], "第 5 拍不含 5 秒那一动，第 10 拍只含 5 秒那一动")
	var pre := _run([_act(1, 4.9, [_cost(5.0)])], [], 10.0)
	_ok(t, "节拍前", pre)
	t.eq([_beat(pre, 5.0)["time"], _beat(pre, 5.0)["res"][0][ST]], [_fp(4.9), [45, 50]], "4.9 秒一动、时限 10：第 5 拍在推进到 9.8 时补记，含 4.9 那一动，状态时刻 4.9")
	var lone := _run([_act(1, 4.9, [_cost(5.0)])], [], 7.0)
	_ok(t, "节拍前且下一动超时", lone)
	t.eq([B.beats(lone["trace"]), StatMath.to_float((lone["result"] as BattleResult).duration)], [[], 4.9], "时限 7：下一动 9.8 超时、不再推进，第 5 拍根本不记，收尾在 4.9")
	var post := _run([_act(1, 5.1, [_cost(5.0)])], [], 7.0)
	_ok(t, "节拍后", post)
	t.eq([_beat(post, 5.0)["time"], _beat(post, 5.0)["res"][0][ST]], [0, [50, 50]], "5.1 秒一动：第 5 拍在推进到 5.1 时补记，不含这一动")


static func run_same_moment(t: TestCase) -> void:
	t.begin("MOD-454 · 同刻多次行动")
	var r := _run([_act(1, 5.0, [_cost(5.0)]), _act(2, 5.0, [_cost(3.0)])], [_act(101, 5.0, [_cost(7.0)])], 11.0)
	_ok(t, "同刻", r)
	t.eq([_beat(r, 5.0)["res"][0][ST], _beat(r, 5.0)["res"][1][ST]], [[50, 50], [50, 50]], "第 5 拍：同刻三动都在拍后，一个也不含")
	t.eq([_beat(r, 10.0)["time"], _beat(r, 10.0)["res"][0][ST], _beat(r, 10.0)["res"][1][ST]], [_fp(5.0), [42, 50], [43, 50]], "第 10 拍：5 秒三动全含（我方 -5 -3，对方 -7），10 秒三动全不含")


static func run_limit(t: TestCase) -> void:
	t.begin("MOD-454 · 时限先到")
	var r := _run([_act(1, 3.0, [_cost(5.0)])], [], 7.0)
	var tab := _ok(t, "时限先到", r)
	t.eq([_times(tab, "t"), _times(tab, "time"), StatMath.to_float((r["result"] as BattleResult).duration)], [[5.0], [3.0], 6.0], "3 秒一动、时限 7：只记第 5 拍（状态 3），9 秒超时不推进，收尾在 6")
	var edge := _run([_act(1, 3.5, [_cost(5.0)])], [], 7.0)
	var tab2 := _ok(t, "恰在时限", edge)
	t.eq([_times(tab2, "t"), _times(tab2, "time"), StatMath.to_float((edge["result"] as BattleResult).duration)], [[5.0], [3.5], 7.0], "3.5 秒一动：7 秒恰在时限照常行动，收尾在 7")


static func run_knockout(t: TestCase) -> void:
	t.begin("MOD-454 · 提前击倒")
	var r := _run([_act(1, 6.0, [_hit(60.0)])], [], 30.0)
	var tab := _ok(t, "击倒", r)
	t.eq([_times(tab, "t"), _times(tab, "time")], [[5.0, 10.0], [0.0, 6.0]], "6 秒一击：第 5 拍停在 0，第 10 拍停在 6")
	t.eq(_beat(r, 10.0)["res"][1][HP], [40, 100], "第 10 拍对方生命 40（12 秒那一击还没结算）")
	var res: BattleResult = r["result"]
	t.eq([res.winner, StatMath.to_float(res.duration), _beat(r, 15.0)], [0, 12.0, {}], "12 秒击倒即收尾，之后不再记节拍")


static func run_isolation(t: TestCase) -> void:
	t.begin("MOD-454 · 两轮隔离重放；不记内部日志不改结果")
	var a := _run([_act(1, 4.9, [_cost(5.0)]), _act(2, 6.0, [_hit(9.0)])], [_act(101, 5.0, [_cost(7.0)])], 21.0, 0.5)
	var b := _run([_act(1, 4.9, [_cost(5.0)]), _act(2, 6.0, [_hit(9.0)])], [_act(101, 5.0, [_cost(7.0)])], 21.0, 0.5)
	_ok(t, "混合", a)
	t.eq(B.snaps(a["trace"]), B.snaps(b["trace"]), "两轮快照逐条相同")
	var off := _run([_act(1, 4.9, [_cost(5.0)]), _act(2, 6.0, [_hit(9.0)])], [_act(101, 5.0, [_cost(7.0)])], 21.0, 0.5, false)
	var ra: BattleResult = a["result"]
	var ro: BattleResult = off["result"]
	t.eq([ro.final, ro.duration, ro.log.size(), (off["ctx"] as BattleContext).rng.state], [ra.final, ra.duration, ra.log.size(), (a["ctx"] as BattleContext).rng.state],
		"不记内部日志：终局、时长、回放日志条数与随机状态都相同")

