extends RefCounted
## MOD-427：状态增层与清空事件的监听边界。构造项（手写载荷，独立对宿主）与实战（内部日志状态流，独立 / 宿主 / 实际三方）分列。

const K := preload("res://core/run/mod_427/mod427_keys.gd")
const S := preload("res://core/run/mod_427/mod427_status.gd")


#region 构造
static func _buff(id: String, stackable: bool, dur: float = 0.0) -> BuffDef:
	var d := BuffDef.new()
	d.id = StringName(id)
	d.stackable = stackable
	d.duration_sec = dur
	d.is_debuff = true
	return d


static func _rule(trig: Trigger, effects: Array = [], cd: float = 0.0) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trig
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	if effects.is_empty():
		var g := ChangeResource.new()
		g.resource_key = BattleStats.RES_STAMINA
		g.amount = 1.0
		effects = [g]
	r.effects.assign(effects)
	return r


static func _applied(id: String, on_self: bool, by_self: bool) -> AbilityRule:
	var t := OnStatusApplied.new()
	t.buff_id = StringName(id)
	t.on_self = on_self
	t.by_self = by_self
	return _rule(t)


static func _removed(id: String, on_self: bool) -> AbilityRule:
	var t := OnStatusRemoved.new()
	t.buff_id = StringName(id)
	t.on_self = on_self
	return _rule(t)


static func _give(def: BuffDef, n: int = 1) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = def
	e.stacks = n
	return e


static func _take(id: String, n: int) -> RemoveStatus:
	var e := RemoveStatus.new()
	e.target = CombatEffect.Target.OPPONENT
	e.buff_id = StringName(id)
	e.stacks = n
	return e


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m427_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


static func _ctx(a_items: Array = [], b_items: Array = []) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	for it in a_items:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	for it in b_items:
		b.add(it)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)


static func _ev(applied: bool, victim: int, payload: Dictionary) -> BattleEvent:
	return BattleEvent.make(BattleEvent.STATUS_APPLIED if applied else BattleEvent.STATUS_UNSTACKED, 0, victim, payload)


static func _whys(t: TestCase, ev: BattleEvent, rules: Array, tag: String) -> Array:
	var rows := S.judge(_ctx(), ev, rules)
	t.eq(rows.filter(func(r: Dictionary) -> bool: return r["expect"] != r["host"]), [], "%s：独立判定与宿主一致" % tag)
	return rows.map(func(r: Dictionary) -> String: return r["why"])
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-427 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var ctx := _ctx()
	ctx.trace = BattleTrace.new()
	t.eq(S.detail(ctx, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(S.detail(ctx)["rows"], [], "缺键：照常出表（空战斗无行）")


static func run_built(t: TestCase) -> void:
	t.begin("MOD-427 · 构造项：空状态过滤、来源缺失、仅自身施加、增量为 0、剩余层缺失")
	var any_mine := _applied("", false, true)
	var ev := _ev(true, 1, {"buff": "m427_mark", "delta": 1, "stacks": 1, "source_side": 0})
	t.eq(_whys(t, ev, [[0, any_mine], [0, _applied("m427_other", false, true)], [1, _applied("m427_mark", true, true)],
		[1, _applied("m427_mark", true, false)], [0, _removed("m427_mark", false)]], "施加"),
		["ok", "buff", "by_self", "ok", "not_subscribed"], "空 id 的施加 = 任何状态；别的状态挡；承受方只认自己施加的挡；不限施加方命中")
	var lost := _ev(true, 1, {"buff": "m427_mark", "delta": 1, "stacks": 1})
	t.eq(_whys(t, lost, [[0, any_mine], [1, _applied("m427_mark", true, false)]], "来源缺失"), ["no_source", "ok"], "没有施加方：只认自己施加的挡，不限的照认")
	var zero := _ev(true, 1, {"buff": "m427_mark", "delta": 0, "stacks": 3, "source_side": 0})
	t.eq(_whys(t, zero, [[0, any_mine]], "增量 0"), ["delta"], "增量 0 不算施加")
	var gone := _ev(false, 1, {"buff": "m427_mark", "delta": -2, "stacks": 0})
	t.eq(_whys(t, gone, [[1, _removed("m427_mark", true)], [1, _removed("", true)], [0, _removed("m427_mark", true)], [0, _removed("m427_mark", false)]], "清空"),
		["ok", "empty_filter", "side", "ok"], "清空：自己身上的命中；空 id 的清空监听永远不响应；敌我方向各自认")
	var part := _ev(false, 1, {"buff": "m427_mark", "delta": -1, "stacks": 2})
	var bare := _ev(false, 1, {"buff": "m427_mark", "delta": -1})
	t.eq([_whys(t, part, [[1, _removed("m427_mark", true)]], "部分"), _whys(t, bare, [[1, _removed("m427_mark", true)]], "无剩余层")],
		[["left"], ["no_stacks"]], "还剩层不算清空；载荷缺剩余层按 1 算，不响应")
	t.eq([S.facts(bare)["reason"], S.facts(_ev(false, 1, {"buff": "m427_mark", "delta": -1, "stacks": 0, "reason": "expired"}))["reason"]], ["unknown", "expired"],
		"缺原因记未知，不猜是移除还是到期；带原因的照记。判定不看原因，语义不变")


#region 实战
## 我方：1 每秒给对手 2 层印、挂一次护（不可叠，1 秒）；2 每 0.5 秒再挂护（满层只刷新）；3 每 1.5 秒扣对手 1 层印；4 每 2.5 秒清掉对手全部印。
## 对手：16 每 2 秒给我方 1 层同名印（敌我同名）。监听分两边各若干
static func _battle() -> Dictionary:
	var mark := _buff("m427_mark", true)
	var ward := _buff("m427_ward", false, 1.0)
	var a := [_item(1, [_rule(OnSchedule.new(), [_give(mark, 2), _give(ward)], 1.0)]), _item(2, [_rule(OnSchedule.new(), [_give(ward)], 0.5)]),
		_item(3, [_rule(OnSchedule.new(), [_take("m427_mark", 1)], 1.5)]), _item(4, [_rule(OnSchedule.new(), [_take("m427_mark", 0)], 2.5)]),
		_item(5, [_applied("m427_mark", false, true)]), _item(6, [_applied("", false, true)]), _item(7, [_removed("m427_mark", false)])]
	var b := [_item(11, [_applied("m427_mark", true, true)]), _item(12, [_applied("m427_mark", true, false)]), _item(13, [_removed("m427_mark", true)]),
		_item(14, [_removed("m427_ward", true)]), _item(15, [_removed("", true)]), _item(16, [_rule(OnSchedule.new(), [_give(mark)], 2.0)])]
	var ctx := _ctx(a, b)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 3.05)
	return {"ctx": ctx}


static func _acted(tb: Dictionary) -> Dictionary:
	var out := {}
	for r in tb["rows"]:
		if r["acted"]:
			out[r["uid"]] = int(out.get(r["uid"], 0)) + 1
	return out


static func _whys_of(tb: Dictionary, uid: int) -> Dictionary:
	var out := {}
	for r in tb["rows"]:
		if int(r["uid"]) == uid:
			out[r["why"]] = int(out.get(r["why"], 0)) + 1
	return out
#endregion


static func run_real(t: TestCase) -> void:
	t.begin("MOD-427 · 实战状态流：连续叠加、满层不增、部分消耗、最后一层清除、自然到期、同刻重挂；三方一致、不重复计入")
	var ctx: BattleContext = _battle()["ctx"]
	var tb := S.table(ctx)
	t.eq(tb["bad"], [], "独立判定、宿主、实际发动三方一致")
	t.eq(tb["dup"], [], "一条通知每条规则最多发动一次")
	var mark_b := S.flow(ctx, "m427_mark").filter(func(x: Array) -> bool: return int(x[2]) == 1 and x[1] != "status_stacked")
	t.eq(mark_b.map(func(x: Array) -> Array: return [x[1], x[4], x[5], x[6]]), [
		["status_applied", 2, 2, "unknown"], ["status_unstacked", -1, 1, "removed"], ["status_applied", 2, 3, "unknown"],
		["status_unstacked", -3, 0, "removed"], ["status_applied", 2, 2, "unknown"], ["status_unstacked", -1, 1, "removed"]],
		"对手身上的印：+2 → 扣 1 剩 1 → +2 到 3 → 清空 → +2 → 同刻扣 1 剩 1")
	var ward := S.flow(ctx, "m427_ward")
	var refresh := ward.filter(func(x: Array) -> bool: return x[1] == "status_stacked" and int(x[4]) == 0)
	var expired := ward.filter(func(x: Array) -> bool: return x[1] == "status_unstacked")
	var applied := ward.filter(func(x: Array) -> bool: return x[1] == "status_applied")
	t.check(refresh.size() >= 2 and applied.size() >= 1, "护：满层只刷新（delta 0 的 status_stacked %d 条，不发施加），施加 %d 次" % [refresh.size(), applied.size()])
	t.eq(expired.map(func(x: Array) -> Array: return [x[4], x[5], x[6]]), [], "护每 0.5 秒刷新一次，从未自然到期（只记）")
	var acted := _acted(tb)
	t.eq([acted.get(5, 0), acted.get(11, 0), acted.get(12, 0), acted.get(13, 0), acted.get(7, 0), acted.get(15, 0)], [3, 0, 3, 1, 1, 0],
		"我方听对手印 3；对手「自己施加」0；对手不限施加方 3；对手清空只在清到 0 那次 1；我方听对手清空 1；空 id 清空 0")
	t.eq(_whys_of(tb, 11)["by_self"], 3, "对手「只认自己施加」：3 次挡在施加方")
	t.eq(_whys_of(tb, 13).get("left", 0), 2, "对手清空监听：两次部分扣层挡在「还剩层」")
	t.check(int(_whys_of(tb, 5).get("side", 0)) >= 1, "敌我同名：对手给我方挂的印，我方「听对手身上」的挡在方向（%s）" % str(_whys_of(tb, 5)))
	t.eq(int(acted.get(6, 0)), 3 + applied.size(), "我方听任何状态：印 3 + 护施加 %d" % applied.size())


static func run_expire(t: TestCase) -> void:
	t.begin("MOD-427 · 自然到期与同刻重挂：护 1 秒、每 1 秒挂一次")
	var ward := _buff("m427_ward", false, 1.0)
	var ctx := _ctx([_item(1, [_rule(OnSchedule.new(), [_give(ward)], 1.0)])], [_item(14, [_removed("m427_ward", true)]), _item(12, [_applied("m427_ward", true, false)])])
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 3.05)
	var tb := S.table(ctx)
	t.eq([tb["bad"], tb["dup"]], [[], []], "三方一致、无重复")
	var f := S.flow(ctx, "m427_ward").filter(func(x: Array) -> bool: return x[1] != "status_stacked")
	t.eq(f.map(func(x: Array) -> Array: return [x[1], x[4], x[5], x[6]]), [
		["status_applied", 1, 1, "unknown"], ["status_unstacked", -1, 0, "expired"], ["status_applied", 1, 1, "unknown"],
		["status_unstacked", -1, 0, "expired"], ["status_applied", 1, 1, "unknown"]],
		"1 秒挂、2 秒同一刻先到期再重挂、3 秒同样")
	var acted := _acted(tb)
	t.eq([acted.get(14, 0), acted.get(12, 0)], [2, 3], "到期监听 2 次，施加监听 3 次（重挂算新施加）")
