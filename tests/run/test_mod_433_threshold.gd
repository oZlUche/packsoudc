extends RefCounted
## MOD-433：状态达标监听隐含的消耗。探针原样继承 OnStacksAtLeast（宿主判定照用），账本对照内部日志：
## 检查时现有层、消耗方、实付、剩余；命中没付成的单列。

const K := preload("res://core/run/mod_433/mod433_keys.gd")
const P := preload("res://core/run/mod_433/mod433_probe.gd")
const L := preload("res://core/run/mod_433/mod433_ledger.gd")


#region 构造
static func _mark() -> BuffDef:
	var d := BuffDef.new()
	d.id = &"m433_mark"
	d.stackable = true
	d.is_debuff = true
	return d


static func _rule(trig: Trigger, effects: Array, cd: float = 0.0, costs: Array = []) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trig
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	r.effects.assign(effects)
	r.costs.assign(costs)
	return r


static func _gain() -> ChangeResource:
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = 1.0
	return g


static func _give(n: int) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = _mark()
	e.stacks = n
	return e


static func _probe(book: Array, need: int, on_self: bool, consume: bool) -> Mod433Probe:
	var t := P.new()
	t.book = book
	t.buff_id = &"m433_mark"
	t.stacks = need
	t.on_self = on_self
	t.consume = consume
	return t


static func _explicit(n: int, on_self: bool) -> StatusStackCost:
	var c := StatusStackCost.new()
	c.buff_id = &"m433_mark"
	c.stacks = n
	c.on_self = on_self
	return c


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m433_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


## 我方 1 号每 [param cd] 秒给对手 [param n] 层印；[param a_more] / [param b_more] 是两边追加的监听
static func _run(n: int, a_more: Array, b_more: Array, dur: float = 3.05, cd: float = 1.0) -> BattleTrace:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	a.add(_item(1, [_rule(OnSchedule.new(), [_give(n)], cd)]))
	for it in a_more:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	for it in b_more:
		b.add(it)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, dur)
	return ctx.trace


## 每行：[事件, 检查时现有层, 命中, 结果, 实付, 剩余]（无层数消耗的实付剩余记 -）
static func _brief(tb: Dictionary, uid: int = -1) -> Array:
	var out: Array = []
	for r in tb["rows"]:
		if uid >= 0 and int(r["uid"]) != uid:
			continue
		var pays: Array = r["pays"]
		var paid: Variant = "-"
		var left: Variant = "-"
		if r["outcome"] != "none" and not pays.is_empty():
			paid = pays[0]["paid"]
			left = pays[0]["left"]
		out.append([String(r["event"]).trim_prefix("status_"), r["have"], r["hit"], r["outcome"], paid, left])
	return out


static func _clean(t: TestCase, tb: Dictionary, tag: String) -> void:
	t.eq(tb["bad"].map(func(r: Dictionary) -> Array: return [r["seq"], r["uid"], r["bad"]]), [], "%s：宿主读数 = 日志还原、命中 = 独立判定、实付 = 门槛、剩余 = 原有 − 实付" % tag)
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-433 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var trace := BattleTrace.new()
	t.eq(L.detail(trace, [], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(L.detail(trace, [])["rows"], [], "缺键：照常出表（空账本无行）")


static func _listen(need: int, consume: bool, costs: Array = [], on_self: bool = true) -> Callable:
	return func(b: Array) -> AbilityRule: return _rule(_probe(b, need, on_self, consume), [_gain()], 0.0, costs)


## 我方 1 号每秒给对手 [param n] 层；[param b_rules] 挂在对手身上（11、12……），[param a_rules] 挂在我方（2、3……）
static func _table(n: int, b_rules: Array, a_rules: Array = [], dur: float = 3.05) -> Dictionary:
	var book: Array = []
	var a_items: Array = []
	var b_items: Array = []
	for i in a_rules.size():
		a_items.append(_item(2 + i, [(a_rules[i] as Callable).call(book)]))
	for i in b_rules.size():
		b_items.append(_item(11 + i, [(b_rules[i] as Callable).call(book)]))
	return L.table(_run(n, a_items, b_items, dur), book)


static func run_cross(t: TestCase) -> void:
	t.begin("MOD-433 · 一次跨多层与扣后复查：+5 越过门槛 3，扣层自己发出的减层事件按当时现有层再查")
	var tb := _table(5, [_listen(3, true)], [], 2.05)
	_clean(t, tb, "跨多层")
	t.eq(_brief(tb), [["stacked", 5, true, "fire", 3, 2], ["unstacked", 2, false, "none", "-", "-"], ["stacked", 7, true, "fire", 3, 4],
		["unstacked", 4, true, "fire", 3, 1], ["unstacked", 1, false, "none", "-", "-"]],
		"0→5 一次跨过：扣 3 剩 2；2→7：扣 3 剩 4，这次扣层的减层事件里仍有 4 层，再扣 3 剩 1")
	t.eq([tb["unpaid"], tb["rows"][0]["pays"][0]["implied"], tb["rows"][0]["pays"][0]["payer"]], [[], true, 1], "全部付成；隐含消耗，消耗方是层的主人（对手）")


static func run_restack(t: TestCase) -> void:
	t.begin("MOD-433 · 达标后再叠：激活型（不消耗）每次增层都再命中，不是只在跨线那一下")
	var tb := _table(2, [_listen(3, false)])
	_clean(t, tb, "再叠")
	t.eq(_brief(tb), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "fire", "-", "-"], ["stacked", 6, true, "fire", "-", "-"]],
		"2 未达；4 命中；6 仍命中（不消耗，没有层数消耗行）")
	t.eq((tb["rows"] as Array).map(func(r: Dictionary) -> Array: return r["pays"]), [[], [], []], "不消耗：账上没有扣层")


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-433 · 门槛为零：按 1 层算，隐含消耗也是 1 层")
	var tb := _table(2, [_listen(0, true)], [], 1.05)
	_clean(t, tb, "门槛零")
	t.eq(_brief(tb), [["stacked", 2, true, "fire", 1, 1], ["unstacked", 1, true, "fire", 1, 0], ["unstacked", 0, false, "none", "-", "-"]],
		"+2：扣 1 剩 1；减层事件再查 1 层仍达标，扣 1 剩 0；0 层不命中")
	t.eq((tb["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["need"])), [1, 1, 1], "门槛记作 1")


static func run_consume(t: TestCase) -> void:
	t.begin("MOD-433 · consume 开关：同一节奏下开扣层、关不扣")
	var on := _table(2, [_listen(3, true)])
	var off := _table(2, [_listen(3, false)])
	_clean(t, on, "开")
	_clean(t, off, "关")
	t.eq(_brief(on), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "fire", 3, 1], ["unstacked", 1, false, "none", "-", "-"],
		["stacked", 3, true, "fire", 3, 0], ["unstacked", 0, false, "none", "-", "-"]], "开：4 扣到 1，再叠到 3 扣到 0")
	t.eq([(on["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["outcome"] == "fire").size(),
		(off["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["outcome"] == "fire").size()], [2, 2], "开关两边各发动 2 次（关的那边层越叠越多）")
	var ex := _table(2, [_listen(3, false, [_explicit(3, true)])])
	_clean(t, ex, "显式")
	t.eq(_brief(ex), _brief(on), "关 consume、显式挂 3 层消耗：逐笔与隐含消耗相同")
	t.eq(ex["rows"][1]["pays"][0]["implied"], false, "显式那条记为非隐含")


static func run_enemy(t: TestCase) -> void:
	t.begin("MOD-433 · 敌方付层：我方听对手身上的层，扣的是对手的")
	var tb := _table(2, [], [_listen(3, true, [], false)])
	_clean(t, tb, "敌方付层")
	t.eq(_brief(tb), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "fire", 3, 1], ["unstacked", 1, false, "none", "-", "-"],
		["stacked", 3, true, "fire", 3, 0], ["unstacked", 0, false, "none", "-", "-"]], "对手 4 层：扣 3 剩 1；3 层：扣完")
	var fired: Array = (tb["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["outcome"] == "fire")
	t.eq(fired.map(func(r: Dictionary) -> Array: return [r["side"], r["holder"], r["pays"][0]["payer"]]), [[0, 1, 1], [0, 1, 1]], "主人我方、层在对手、消耗方对手")


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-433 · 其他条件拒付：消耗层全过才扣，命中不等于已扣")
	var rc := ResourceCost.new()
	rc.amount = 100000.0
	var tb := _table(2, [_listen(3, true, [rc])])
	_clean(t, tb, "耐力不够")
	t.eq(_brief(tb), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "cost", 0, 4], ["stacked", 6, true, "cost", 0, 6]],
		"同一规则另挂一笔付不起的耐力：命中两次都挡在消耗，层一层没扣")
	t.eq((tb["unpaid"] as Array).map(func(r: Dictionary) -> Array: return [r["have"], r["outcome"]]), [[4, "cost"], [6, "cost"]], "命中没付成的单列，不算已扣")
	var big := _table(2, [_listen(3, false, [_explicit(5, true)])])
	_clean(t, big, "显式比门槛大")
	t.eq(_brief(big), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "cost", 0, 4], ["stacked", 6, true, "fire", 5, 1],
		["unstacked", 1, false, "none", "-", "-"]], "门槛 3、显式扣 5：4 层命中但付不起；6 层扣 5 剩 1")
	t.eq(big["unpaid"].size(), 1, "只有 4 层那次单列")


static func run_compete(t: TestCase) -> void:
	t.begin("MOD-433 · 同一事件两条规则抢同一批层：前一条扣完，后一条按扣后的层判定")
	var tb := _table(2, [_listen(3, true), _listen(3, false, [_explicit(3, true)])])
	_clean(t, tb, "隐含在前")
	t.eq(_brief(tb, 11), [["stacked", 2, false, "none", "-", "-"], ["stacked", 4, true, "fire", 3, 1], ["unstacked", 1, false, "none", "-", "-"],
		["stacked", 3, true, "fire", 3, 0], ["unstacked", 0, false, "none", "-", "-"]], "前一条（隐含）每次达标都先扣")
	t.eq(_brief(tb, 12), [["stacked", 2, false, "none", "-", "-"], ["stacked", 1, false, "none", "-", "-"], ["unstacked", 1, false, "none", "-", "-"],
		["stacked", 0, false, "none", "-", "-"], ["unstacked", 0, false, "none", "-", "-"]], "后一条（显式）同一条增层事件里看到的是扣后的 1 层和 0 层，一次不命中")
	t.eq((tb["stale"] as Array).map(func(r: Dictionary) -> Array: return [r["uid"], r["payload"], r["have"]]), [[12, 4, 1], [12, 3, 0]],
		"载荷写的是 4 / 3，后一条检查时现有层是 1 / 0：门槛按现有层，不按载荷")
	t.eq(tb["unpaid"], [], "没有命中却没扣的")
	var rev := _table(2, [_listen(3, false, [_explicit(3, true)]), _listen(3, true)])
	_clean(t, rev, "显式在前")
	t.eq([_brief(rev, 11), _brief(rev, 12)], [_brief(tb, 11), _brief(tb, 12)], "顺序对调：先挂的那条（这回是显式）扣，后挂的看不到层；两种消耗写法结果一样")
