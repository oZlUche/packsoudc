extends RefCounted
## MOD-442：连锁事件排空上限与下一轮恢复。低上限构造（探针规则链）与默认上限实战分列，不改宿主上限。

const K := preload("res://core/run/mod_442/mod442_keys.gd")
const Q := preload("res://core/run/mod_442/mod442_queue.gd")
const P := preload("res://core/run/mod_442/mod442_probe.gd")
const E := preload("res://core/run/mod_442/mod442_emit.gd")


#region 构造
static func _rule(trig: Trigger, effects: Array, cd: float = 0.0) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trig
	if cd > 0.0:
		var c := CooldownCadence.new()
		c.seconds = cd
		r.cadence = c
	else:
		r.cadence = Always.new()
	r.effects.assign(effects)
	return r


static func _emit(fan: int) -> Mod442Emit:
	var e := E.new()
	e.fan = fan
	return e


static func _probe(book: Array, depth: int) -> Mod442Probe:
	var p := P.new()
	p.book = book
	p.depth = depth
	return p


static func _item(uid: int, rules: Array) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName("m442_%d" % uid)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	return it


static func _ctx(a_items: Array, limit: int = -1) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	for it in a_items:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	if limit > 0:
		ctx.max_chain = limit
	return ctx


## 一条探针规则：每条事件深度不到 [param depth] 就追加 [param fan] 条下一层
static func _chain(book: Array, fan: int, depth: int, limit: int) -> BattleContext:
	return _ctx([_item(1, [_rule(_probe(book, depth), [_emit(fan)])])], limit)


static func _ids(book: Array) -> Array:
	return book.map(func(b: Dictionary) -> String: return b["id"])
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-442 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var book: Array = []
	var ctx := _chain(book, 1, 0, 4)
	t.eq(Q.detail(ctx, book, ["a"], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(Q.detail(ctx, book, ["a"])["order"], ["a"], "缺键：照常出明细")


static func run_exact(t: TestCase) -> void:
	t.begin("MOD-442 · 恰达上限与超一项：二叉两层共 7 条，上限 7 / 6")
	var book: Array = []
	var ctx := _chain(book, 2, 2, 7)
	var got := Q.round_of(ctx, book, ["a"])
	var m := Q.model(["a"], 2, 2, 7)
	t.eq(got["order"], m["order"], "上限 7：处理顺序与模型一致（先进先出，追加排到队尾）")
	t.eq([got["processed"], got["overflow"], m["overflow"], got["pending"], got["cascade"]], [7, [], false, 0, 0], "恰好处理 7 条：不算溢出，队列清空")
	var book2: Array = []
	var ctx2 := _chain(book2, 2, 2, 6)
	var got2 := Q.round_of(ctx2, book2, ["a"])
	var m2 := Q.model(["a"], 2, 2, 6)
	t.eq([got2["order"], got2["processed"], m2["dropped"]], [m2["order"], 6, ["a.1.1"]], "上限 6：处理 6 条，最后追加的 a.1.1 被丢弃")
	t.eq([got2["overflow"], got2["pending"], got2["cascade"]], [[6], 0, 0], "溢出标记 1 次（记上限 6），队列与连带记录都清空")
	t.eq(Q.compare(m2, got2, _ids(book2))["ran_dropped"], [], "丢弃项没有执行")
	var book3: Array = []
	var again := Q.round_of(_chain(book3, 2, 2, 6), book3, ["a"])
	t.eq([again["order"], again["overflow"], book3.map(func(b: Dictionary) -> int: return b["seq"])], [got2["order"], got2["overflow"], book2.map(func(b: Dictionary) -> int: return b["seq"])],
		"隔离重放第二轮：处理顺序、事件序号与溢出标记都相同")


static func run_append(t: TestCase) -> void:
	t.begin("MOD-442 · 派发中追加：两个根各自往下串，追加的排在队尾")
	var book: Array = []
	var ctx := _chain(book, 1, 2, 100)
	var got := Q.round_of(ctx, book, ["a", "b"])
	t.eq(got["order"], ["a", "b", "a.0", "b.0", "a.0.0", "b.0.0"], "先处理完已入队的根，追加项按追加先后排队尾")
	t.eq(got["order"], Q.model(["a", "b"], 1, 2, 100)["order"], "与模型一致")
	var wide: Array = []
	var ctx2 := _chain(wide, 1, 0, 4)
	var g2 := Q.round_of(ctx2, wide, ["r0", "r1", "r2", "r3", "r4", "r5"])
	t.eq([g2["order"], g2["overflow"], Q.model(["r0", "r1", "r2", "r3", "r4", "r5"], 1, 0, 4)["dropped"]], [["r0", "r1", "r2", "r3"], [4], ["r4", "r5"]],
		"一轮里先入队的 6 个根、上限 4：后 2 个连同未处理的一起丢弃，只记 1 次溢出")


static func run_next_round(t: TestCase) -> void:
	t.begin("MOD-442 · 溢出后的下一轮：处理数重新计，残留不带入")
	var book: Array = []
	var ctx := _chain(book, 2, 2, 6)
	var first := Q.round_of(ctx, book, ["a"])
	var second := Q.round_of(ctx, book, ["c"])
	t.eq([first["processed"], first["overflow"]], [6, [6]], "第一轮溢出")
	t.eq([second["order"], second["processed"], second["overflow"], second["pending"]], [Q.model(["c"], 2, 2, 6)["order"].slice(0, 6), 6, [6], 0],
		"第二轮同样的串：处理数从 0 重新计，照样处理 6 条后溢出，没有接着上轮的计数")
	t.eq(_ids(book).has("a.1.1"), false, "上一轮丢弃的 a.1.1 在下一轮也没有被执行")
	var small := Q.round_of(ctx, book, ["d0", "d1", "d2", "d3", "d4", "d5"], 2)
	t.eq([small["order"], small["overflow"], Q.overflows(ctx)], [["d0", "d1", "d2", "d3", "d4", "d5"], [], [6, 6]],
		"第三轮 6 个已到底层的根、恰好 6 条：不溢出；全场共 2 个溢出标记")
	var after := Q.round_of(ctx, book, ["f"])
	t.eq(after["order"].slice(0, 3), ["f", "f.0", "f.1"], "再下一轮照常从根开始")


#region 实战（默认上限）
static func _real(items_a: Array) -> BattleContext:
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(1000.0)
	for it in items_a:
		a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(1000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 2.05)
	return ctx


static func _listen(uids: Array) -> AbilityRule:
	var trig := OnItemFired.new()
	trig.same_side = true
	trig.source_uids.assign(uids)
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = 1.0
	return _rule(trig, [g])
#endregion


static func run_real(t: TestCase) -> void:
	t.begin("MOD-442 · 默认上限实战：回环靠连带拦截收住；长链到默认上限才溢出")
	var g := ChangeResource.new()
	g.resource_key = BattleStats.RES_STAMINA
	g.amount = 1.0
	var loop := _real([_item(1, [_rule(OnSchedule.new(), [g], 1.0)]), _item(2, [_listen([1, 3])]), _item(3, [_listen([2])])])
	t.eq([loop.max_chain, Q.overflows(loop), loop.loops.size()], [256, [], 2], "驱动 → 甲 → 乙 → 甲 的回环每次出手拦一次（2 秒 2 次），从未碰到排空上限")
	var book: Array = []
	var long := _real([_item(1, [_rule(OnSchedule.new(), [_emit(1)], 1.0)]), _item(4, [_rule(_probe(book, 9), [_emit(2)])])])
	var per: Array = []
	for b in book:
		if per.is_empty() or per.back()[0] != b["t"]:
			per.append([b["t"], 0])
		per.back()[1] += 1
	t.eq(per.map(func(x: Array) -> Array: return [StatMath.to_float(int(x[0])), x[1]]), [[1.0, 256], [2.0, 256]],
		"驱动发出的根在第 1 层、二叉到第 9 层（应有 511 条）：每次出手都恰好处理到默认上限 256 条")
	t.eq(Q.overflows(long), [256, 256], "每次各记一次溢出（上限 256）")
	var short: Array = []
	var fit := _real([_item(1, [_rule(OnSchedule.new(), [_emit(1)], 1.0)]), _item(4, [_rule(_probe(short, 8), [_emit(2)])])])
	t.eq([short.size(), Q.overflows(fit)], [510, []], "二叉到第 8 层（每次 255 条，差 1 条到上限）：两次共 510 条，不溢出")
