extends RefCounted
## MOD-437：状态规则增删与当次事件订阅者。探针记派发时的起始名单与实际求值，账本对照独立展开。

const K := preload("res://core/run/mod_437/mod437_keys.gd")
const P := preload("res://core/run/mod_437/mod437_probe.gd")
const R := preload("res://core/run/mod_437/mod437_roster.gd")


#region 构造
static func _probe(book: Dictionary, tag: String, on: StringName = BattleEvent.ITEM_FIRED, only_uid: int = 1, sentinel: bool = false) -> Mod437Probe:
	var p := P.new()
	p.book = book
	p.tag = tag
	p.on = on
	p.only_uid = only_uid
	p.sentinel = sentinel
	return p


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


## 带规则的状态：不可叠，[param dur] 秒（0 = 常驻），规则是 [param rules]
static func _carrier(rules: Array, dur: float = 0.0) -> BuffDef:
	var d := BuffDef.new()
	d.id = &"m437_carrier"
	d.stackable = false
	d.duration_sec = dur
	d.rules.assign(rules)
	return d


static func _give(def: BuffDef, to_self: bool) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = def
	e.stacks = 1
	if to_self:
		e.target = CombatEffect.Target.SELF
	return e


static func _strip(to_self: bool) -> RemoveStatus:
	var e := RemoveStatus.new()
	e.buff_id = &"m437_carrier"
	e.stacks = 0
	e.target = CombatEffect.Target.SELF if to_self else CombatEffect.Target.OPPONENT
	return e


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m437_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


## 我方先放哨兵（出手与增层各一条，只记不中），再放 1 号每秒出手一次（效果 [param drive]）
static func _run(book: Dictionary, drive: Array, a_more: Array, b_more: Array, mask: bool = true, dur: float = 3.05) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	a.add(_item(9, [_rule(_probe(book, "s", BattleEvent.ITEM_FIRED, 0, true)), _rule(_probe(book, "s2", BattleEvent.STATUS_STACKED, 0, true))]))
	a.add(_item(1, [_rule(OnSchedule.new(), drive, 1.0)]))
	for it in a_more:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	for it in b_more:
		b.add(it)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.mask_enabled = mask
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, dur)
	return ctx


static func _gain() -> Array:
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = 1.0
	return [g]


## 1 号出手那几条：[秒, 起始名单, 实际]
static func _fires(tb: Dictionary, name: String = "item_fired", uid: int = 1) -> Array:
	return (tb["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["name"] == name and (uid < 0 or int(r["uid"]) == uid)).map(
		func(r: Dictionary) -> Array: return [StatMath.to_float(int(r["t"])), r["roster"], r["actual"]])


static func _clean(t: TestCase, tb: Dictionary, tag: String) -> void:
	t.eq([tb["bad"].map(func(r: Dictionary) -> Array: return [r["seq"], r["bad"]]), tb["dup"]], [[], []], "%s：宿主索引 = 独立展开、实际 = 预期（次序与出生过滤）、同一事件无重复" % tag)
#endregion


static func _alone(book: Dictionary, mask: bool = true) -> BattleContext:
	return _run(book, _gain(), [], [_item(11, [_rule(_probe(book, "b_hear"))])], mask)


static func _add(book: Dictionary, mask: bool = true) -> BattleContext:
	var car := _carrier([_rule(_probe(book, "c"))])
	return _run(book, _gain(), [_item(3, [_rule(_probe(book, "add"), [_give(car, true)])])], [], mask)


static func _remove(book: Dictionary, mask: bool = true) -> BattleContext:
	var car := _carrier([_rule(_probe(book, "c"))])
	return _run(book, _gain(), [_item(3, [_rule(_probe(book, "rm"), [_strip(true)])])], [_item(11, [_rule(_probe(book, "give"), [_give(car, false)])])], mask)


static func _born(book: Dictionary, dur: float, mask: bool = true) -> BattleContext:
	var car := _carrier([_rule(_probe(book, "c")), _rule(_probe(book, "c2", BattleEvent.STATUS_STACKED, 0))], dur)
	return _run(book, [_give(car, true)], [], [], mask)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-437 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(R.detail({}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(R.detail({})["rows"], [], "缺键：照常出表（空账本无行）")


static func run_alone(t: TestCase) -> void:
	t.begin("MOD-437 · 对方单独监听：我方出手只有对方的规则在听")
	var book := {}
	_alone(book)
	var tb := R.table(book)
	_clean(t, tb, "单独监听")
	t.eq(_fires(tb), [[1.0, ["s", "b_hear"], ["s", "b_hear"]], [2.0, ["s", "b_hear"], ["s", "b_hear"]], [3.0, ["s", "b_hear"], ["s", "b_hear"]]],
		"每次出手名单都是哨兵 + 对方，对方每次响应一次")
	t.eq(tb["ghosts"], [], "无已移除仍被求值")


static func run_add(t: TestCase) -> void:
	t.begin("MOD-437 · 同一事件中增加带规则的状态、重复刷新")
	var book := {}
	_add(book)
	var tb := R.table(book)
	_clean(t, tb, "增加")
	t.eq(_fires(tb), [[1.0, ["s", "add"], ["s", "add"]], [2.0, ["s", "add", "c"], ["s", "add", "c"]], [3.0, ["s", "add", "c"], ["s", "add", "c"]]],
		"1 秒：起始名单里还没有状态规则，这一轮加上也不听；2、3 秒名单里有它并响应")
	t.eq(_fires(tb, "item_fired", 3)[0], [1.0, ["s", "add", "c"], ["s", "add"]], "同一刻「加状态」那件自己的出手事件在加之前入队：名单已含新规则，出生过滤挡掉")
	var c_count: Array = (tb["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["name"] == "item_fired").map(
		func(r: Dictionary) -> int: return (r["roster"] as Array).count("c"))
	t.eq(c_count.max(), 1, "每秒重挂只刷新，名单里状态规则始终只有一条")


static func run_remove(t: TestCase) -> void:
	t.begin("MOD-437 · 同一事件中先删后加：已删的规则本轮仍被求值，新加的本轮不听")
	var book := {}
	_remove(book)
	var tb := R.table(book)
	_clean(t, tb, "先删后加")
	t.eq(_fires(tb), [[1.0, ["s", "rm", "give"], ["s", "rm", "give"]], [2.0, ["s", "rm", "c", "give"], ["s", "rm", "c", "give"]],
		[3.0, ["s", "rm", "c", "give"], ["s", "rm", "c", "give"]]], "2、3 秒：我方先删掉状态，名单里排在后面的状态规则照样被求值；对方随后再挂上")
	t.eq(tb["ghosts"].size(), 2, "已删仍被求值 2 次（2 秒、3 秒各一次），单列")
	var after: Array = (tb["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["name"] == "item_fired" and int(r["uid"]) == 3).map(
		func(r: Dictionary) -> Array: return [r["roster"], r["actual"]])
	t.eq(after, [[["s", "rm", "c", "give"], ["s", "rm", "give"]], [["s", "rm", "c", "give"], ["s", "rm", "give"]], [["s", "rm", "c", "give"], ["s", "rm", "give"]]],
		"下一条事件（删的那件自己出手）名单换成新挂的规则，它出生在后不听")


static func run_born(t: TestCase) -> void:
	t.begin("MOD-437 · 事件入队后才出生、到期重挂")
	var book := {}
	_born(book, 0.0)
	var tb := R.table(book)
	_clean(t, tb, "入队后出生")
	t.eq(_fires(tb), [[1.0, ["s", "c"], ["s"]], [2.0, ["s", "c"], ["s", "c"]], [3.0, ["s", "c"], ["s", "c"]]],
		"1 秒：出手事件先入队、效果再挂状态，状态规则在名单里但出生在后，不听；之后照听")
	t.eq(_fires(tb, "status_stacked", -1)[0], [1.0, ["s2", "c2"], ["s2", "c2"]], "挂上时的增层事件在规则出生之后发出：新规则听得到")
	var ex := {}
	_born(ex, 1.0)
	var te := R.table(ex)
	_clean(t, te, "到期重挂")
	t.eq(_fires(te), [[1.0, ["s", "c"], ["s"]], [2.0, ["s", "c"], ["s"]], [3.0, ["s", "c"], ["s"]]],
		"状态 1 秒、每秒重挂：旧规则在出手前到期，新规则在出手之后出生，出手一次也没听到")
	t.eq(_fires(te, "status_stacked", -1).map(func(r: Array) -> Array: return r[2]), [["s2", "c2"], ["s2", "c2"], ["s2", "c2"]], "每次重挂的增层事件都被新规则听到")


static func _calls(book: Dictionary) -> Array:
	return (book.get("calls", []) as Array).map(func(c: Dictionary) -> Array: return [c["seq"], c["tag"], c["side"], c["order"], c["born"], c["ghost"]])


static func _view(ctx: BattleContext) -> Array:
	return ctx.log.map(func(e: BattleEvent) -> Array: return [e.seq, String(e.name), e.time, e.side])


static func run_mask(t: TestCase) -> void:
	t.begin("MOD-437 · 事件掩码开关：求值、名单与可见结果一致")
	for k in ["alone", "add", "remove", "born", "expire"]:
		var on := {}
		var off := {}
		var c_on: BattleContext
		var c_off: BattleContext
		match k:
			"alone":
				c_on = _alone(on)
				c_off = _alone(off, false)
			"add":
				c_on = _add(on)
				c_off = _add(off, false)
			"remove":
				c_on = _remove(on)
				c_off = _remove(off, false)
			"born":
				c_on = _born(on, 0.0)
				c_off = _born(off, 0.0, false)
			_:
				c_on = _born(on, 1.0)
				c_off = _born(off, 1.0, false)
		t.eq([_calls(off), R.table(off)["rows"]], [_calls(on), R.table(on)["rows"]], "%s：关掩码后逐笔求值与起始名单相同" % k)
		t.eq(_view(c_off), _view(c_on), "%s：可见事件（序号、名字、时刻、方）相同" % k)
