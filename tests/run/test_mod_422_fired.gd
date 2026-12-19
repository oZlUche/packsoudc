extends RefCounted
## MOD-422：出手事件的监听范围与实际响应者。构造项（手写连结与标签）与通用棋盘换位复战分列；
## 每条出手事件 × 每条订阅：独立判定、宿主 matches、内部日志里的实际出手三方对照。不调用邻件，不新建循环。

const K := preload("res://core/run/mod_422/mod422_keys.gd")
const F := preload("res://core/run/mod_422/mod422_fired.gd")


#region 构造
static func _listen(same_side: bool = true, source: OnItemFired.Source = OnItemFired.Source.ANY, uids: Array = [], tags: Array = [],
		include_self: bool = false, self_only: bool = false) -> AbilityRule:
	var trig := OnItemFired.new()
	trig.same_side = same_side
	trig.source = source
	trig.source_uids.assign(uids)
	trig.source_tags.assign(tags)
	trig.include_self = include_self
	trig.self_only = self_only
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = 1.0
	r.effects.assign([e])
	return r


static func _item(uid: int, id: String, rules: Array = [], tags: Array = [], links: Array = []) -> CompiledItem:
	var it := CompiledItem.new()
	it.source_uid = uid
	it.def_id = StringName(id)
	it.stats = StatSet.new()
	it.rules.assign(rules)
	it.tags.assign(tags)
	it.linked_uids.assign(links)
	return it


static func _spec(items: Array, set_rules: Array = []) -> CombatantSpec:
	var s := CombatantSpec.new()
	s.max_hp = StatMath.from_float(1000.0)
	for it in items:
		s.add(it)
	s.set_rules.assign(set_rules)
	return s


static func _fire(a: CombatantSpec, b: CombatantSpec, shots: Array) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.trace = BattleTrace.new()
	for s in shots:
		ctx.emit(BattleEvent.ITEM_FIRED, int(s[0]), {"uid": int(s[1])})
		ctx.drain()
	return ctx


static func _why(t: Dictionary, seq: int, side: int, uid: int) -> String:
	for r in t["rows"]:
		if int(r["seq"]) == seq and int(r["side"]) == side and int(r["uid"]) == uid:
			return String(r["why"])
	return "-"


## 第 n 条外部发出的事件的序号（外部的不带 kind）
static func _seq_of_shot(ctx: BattleContext, n: int) -> int:
	var i := 0
	for ev in F.fired_events(ctx.trace):
		if not ev.payload.has("kind"):
			if i == n:
				return ev.seq
			i += 1
	return -1
#endregion


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-422 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "1"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var ctx := _fire(_spec([_item(1, "a")]), _spec([]), [[0, 1]])
	t.eq(F.detail(ctx, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(F.detail(ctx)["on"], "缺键：照常出表")


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-422 · 同名两件：一件连着、一件没连，只有连着的那件响应")
	var a := _spec([_item(1, "src", [], [&"weapon"], [2]), _item(2, "twin", [_listen(true, OnItemFired.Source.LINKED)], [], [1]),
		_item(3, "twin", [_listen(true, OnItemFired.Source.LINKED)])])
	var ctx := _fire(a, _spec([]), [[0, 1]])
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "独立判定、宿主、实际出手三方一致")
	var s0 := _seq_of_shot(ctx, 0)
	t.eq(F.acted_on(tb, s0), [[0, 2]], "1 出手：同名的 2 连着 → 响应，3 没连 → 不响应")
	t.eq(_why(tb, s0, 0, 3), "not_linked", "3 挡在「没连结」")


static func run_other_side(t: TestCase) -> void:
	t.begin("MOD-422 · 对侧同 uid：宿主只比 uid，把对手那件当成自己挡下（只记）")
	var a := _spec([_item(1, "ear", [_listen(false)]), _item(2, "ear2", [_listen(false, OnItemFired.Source.LINKED)], [], [1])])
	var b := _spec([_item(1, "foe")])
	var ctx := _fire(a, b, [[1, 1]])
	var tb := F.table(ctx)
	var s0 := _seq_of_shot(ctx, 0)
	t.eq(tb["bad"].map(func(r: Dictionary) -> Array: return [r["uid"], r["why"], r["expect"], r["host"]]), [[1, "self_other_side", true, false]],
		"唯一不一致：本方 1 听对手出手，对手那件也是 uid 1，宿主当成自己挡下")
	t.eq(_why(tb, s0, 0, 2), "linked_other_side", "听连结的不听对手（对手的连结本方看不到）")
	var b2 := _spec([_item(9, "foe")])
	var tb2 := F.table(_fire(a, b2, [[1, 9]]))
	t.eq([tb2["bad"], F.acted_on(tb2, 0)], [[], [[0, 1]]], "uid 不撞时照常响应")


static func run_self(t: TestCase) -> void:
	t.begin("MOD-422 · 自身优先与排除自身")
	var a := _spec([_item(4, "own", [_listen(true, OnItemFired.Source.ANY, [9], [&"ranged"], false, true)]),
		_item(5, "incl", [_listen(true, OnItemFired.Source.ANY, [5], [], true)]),
		_item(6, "excl", [_listen(true, OnItemFired.Source.ANY, [6])])])
	var ctx := _fire(a, _spec([]), [[0, 4], [0, 5], [0, 6]])
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "三方一致")
	t.eq(F.acted_on(tb, _seq_of_shot(ctx, 0)), [[0, 4]], "只听自己：来源清单 [9] 与标签都不看，自己出手照响应")
	t.eq(F.acted_on(tb, _seq_of_shot(ctx, 1)), [[0, 5]], "算自己：自己出手响应")
	t.eq(_why(tb, _seq_of_shot(ctx, 2), 0, 6), "self", "默认排除自己：6 出手 6 不响应")
	t.eq(_why(tb, _seq_of_shot(ctx, 1), 0, 4), "not_self", "只听自己的 4 不听 5")


static func run_no_owner(t: TestCase) -> void:
	t.begin("MOD-422 · 无主人 uid 的规则（套装／状态）：听连结的永远不响应，听全场的照常")
	var a := _spec([_item(1, "src")], [_listen(true, OnItemFired.Source.LINKED), _listen(true), _listen(true, OnItemFired.Source.ANY, [], [], false, true)])
	var ctx := _fire(a, _spec([]), [[0, 1]])
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "三方一致")
	var s0 := _seq_of_shot(ctx, 0)
	var whys: Array = []
	for r in tb["rows"]:
		if int(r["seq"]) == s0 and int(r["uid"]) == 0:
			whys.append(r["why"])
	whys.sort()
	t.eq(whys, ["linked_no_owner", "not_self", "ok"], "uid 0：连结挡下、只听自己挡下、全场命中")


static func run_list_tags(t: TestCase) -> void:
	t.begin("MOD-422 · 来源清单与标签叠加：两条都要过")
	var a := _spec([_item(1, "blade", [], [&"weapon"]), _item(2, "bow", [], [&"ranged"]), _item(3, "sling", [], [&"ranged"]),
		_item(7, "both", [_listen(true, OnItemFired.Source.ANY, [1, 2], [&"ranged"])])])
	var ctx := _fire(a, _spec([]), [[0, 1], [0, 2], [0, 3]])
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "三方一致")
	t.eq([_why(tb, _seq_of_shot(ctx, 0), 0, 7), _why(tb, _seq_of_shot(ctx, 1), 0, 7), _why(tb, _seq_of_shot(ctx, 2), 0, 7)],
		["tag", "ok", "uid_list"], "1 在清单里但标签不对；2 两条都过；3 标签对但不在清单")


#region 棋盘
static func _bdef(id: StringName, rules: Array, tags: Array, grant_right: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags.assign(tags)
	var prof := CombatProfile.new()
	prof.rules.assign(rules)
	def.combat = prof
	if grant_right:
		var adj := AdjacencyProfile.new()
		adj.grant_cells.assign([Vector2i(1, 0)])
		adj.grant_mods.assign([StatModifier.make(&"damage", StatModifier.Mode.ADD, 0.0)])
		def.adjacency = adj
	return def


static func _driver() -> ItemDef:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = 1.0
	r.cadence = c
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = 1.0
	r.effects.assign([e])
	return _bdef(&"m422_driver", [r], [&"weapon"], true)


## 一行棋盘按 order 摆：D 驱动（向右给增益）、L 听连结、X 听 ranged 标签。返回 {ctx, uid: {D, L, X}}
static func _board(order: String) -> Dictionary:
	var defs := {"D": _driver(), "L": _bdef(&"m422_linked", [_listen(true, OnItemFired.Source.LINKED)], [&"tool"]),
		"X": _bdef(&"m422_tagged", [_listen(true, OnItemFired.Source.ANY, [], [&"ranged"])], [&"tool"])}
	var board := GridInventory.new(Vector2i(order.length(), 1), 0, false)
	var uid := {}
	for i in order.length():
		var inst := ItemInstance.create(defs[order[i]] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uid[order[i]] = inst.uid
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": 1000.0, "max_stamina": 20.0, "regen_stamina": 0.0}
	var inp := CompileInput.new()
	inp.baseline = base
	var foe_in := CompileInput.new()
	foe_in.baseline = base
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ctx := BattleContext.create(CombatantRuntime.from_spec(BattleCompiler.compile(board, inp), 0),
		CombatantRuntime.from_spec(BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_in), 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 3.05)
	return {"ctx": ctx, "uid": uid}


## 出手序列换成件名：[[seq, 名], ...]
static func _named(r: Dictionary) -> Array:
	var name_of := {}
	for k in r["uid"]:
		name_of[int(r["uid"][k])] = k
	var out: Array = []
	for ev in F.fired_events((r["ctx"] as BattleContext).trace):
		out.append([ev.seq, name_of.get(int(ev.payload.get("uid", 0)), "?")])
	return out
#endregion


static func run_board_swap(t: TestCase) -> void:
	t.begin("MOD-422 · 通用棋盘换位复战：连结随位置变，响应者跟着变；事件序号与次数逐条比")
	var dlx := _board("DLX")
	var dxl := _board("DXL")
	var ldx := _board("LDX")
	for pair in [["DLX", dlx], ["DXL", dxl], ["LDX", ldx]]:
		t.eq(F.table(pair[1]["ctx"])["bad"], [], "%s：三方一致" % pair[0])
	var a := _named(dlx)
	var b := _named(dxl)
	var c := _named(ldx)
	t.eq(a.map(func(x: Array) -> String: return x[1]), ["D", "L", "D", "L", "D", "L"], "D L X：L 在 D 的增益格上 → D 每出手一次 L 跟一次")
	t.eq([b.map(func(x: Array) -> String: return x[1]), c.map(func(x: Array) -> String: return x[1])], [["D", "D", "D"], ["D", "D", "D"]],
		"D X L：L 不挨着；L D X：L 挨着 D 但在增益格反面，不连结 → 都不响应")
	t.eq(b.map(func(x: Array) -> int: return x[0]), c.map(func(x: Array) -> int: return x[0]), "两种不响应的摆法事件序号逐条相同")
	var tb := F.table(ldx["ctx"])
	var lu := int(ldx["uid"]["L"])
	var why_l: Array = []
	for r in tb["rows"]:
		if int(r["uid"]) == lu:
			why_l.append(r["why"])
	t.eq(why_l, ["not_linked", "not_linked", "not_linked"], "L D X：挨着但没连结，每次都挡在「没连结」")
	var xu := int(dlx["uid"]["X"])
	var why_x := {}
	for r in F.table(dlx["ctx"])["rows"]:
		if int(r["uid"]) == xu:
			why_x[r["why"]] = int(why_x.get(r["why"], 0)) + 1
	t.eq(why_x, {"tag": 6}, "X 只听 ranged：D、L 都是别的标签，6 次全挡在标签")
	var again := _board("DLX")
	t.eq(_named(again).map(func(x: Array) -> int: return x[0]), a.map(func(x: Array) -> int: return x[0]), "同摆法复跑：事件序号逐条相同")


static func run_blocked(t: TestCase) -> void:
	t.begin("MOD-422 · 实战冷却与消耗阻断：命中却没出手，按日志认出是冷却还是消耗挡下")
	var drv := AbilityRule.new()
	drv.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	drv.cadence = cd
	var hit := DealDamage.new()
	hit.damage_stat = &""
	hit.amount = 1.0
	drv.effects.assign([hit])
	var slow := _listen(true, OnItemFired.Source.ANY, [1])
	var slow_cd := CooldownCadence.new()
	slow_cd.seconds = 1.5
	slow.cadence = slow_cd
	var pricey := _listen(true, OnItemFired.Source.ANY, [1])
	var cost := ResourceCost.new()
	cost.amount = 6.0
	pricey.costs.assign([cost])
	var a := _spec([_item(1, "drv", [drv]), _item(2, "slow", [slow]), _item(3, "pricey", [pricey])])
	a.baseline = StatSet.new()
	a.baseline.set_base(BattleStats.MAX_STAMINA, StatMath.from_float(10.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(_spec([]), 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 4.05)
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "三方一致（被挡下的单列，不算不一致）")
	var by := {}
	for r in tb["rows"]:
		if int(r["from_uid"]) == 1 and r["host"]:
			var k := "%d:%s" % [int(r["uid"]), "acted" if r["acted"] else String(r["blocked"])]
			by[k] = int(by.get(k, 0)) + 1
	t.eq([by.get("2:acted", 0) + by.get("2:cadence", 0), by.get("3:acted", 0) + by.get("3:cost", 0)], [4, 4], "驱动出手 4 次：两条监听每次都命中")
	t.eq([by.get("2:acted", 0), by.get("2:cadence", 0), by.get("3:acted", 0), by.get("3:cost", 0)], [1, 3, 1, 3],
		"冷却 1.5 秒的：出手 1、挡在冷却 3；每下 6 耐力（上限 10、不回）：出手 1、挡在消耗 3")
	t.eq(tb["cadence_unclaimed"], 0, "冷却跳过记录全部认领到出手事件上")


static func run_shared(t: TestCase) -> void:
	t.begin("MOD-422 · 同一刻多条出手撞上同一条规则的冷却：不能唯一归因时只记合计")
	var drivers: Array = []
	for uid in [1, 4, 5]:
		var drv := AbilityRule.new()
		drv.trigger = OnSchedule.new()
		var cd := CooldownCadence.new()
		cd.seconds = 1.0
		drv.cadence = cd
		var hit := DealDamage.new()
		hit.damage_stat = &""
		hit.amount = 1.0
		drv.effects.assign([hit])
		drivers.append(_item(uid, "drv%d" % uid, [drv]))
	var slow := _listen(true, OnItemFired.Source.ANY, [1, 4, 5])
	var slow_cd := CooldownCadence.new()
	slow_cd.seconds = 1.5
	slow.cadence = slow_cd
	var a := _spec(drivers + [_item(2, "slow", [slow])])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(_spec([]), 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, 4.05)
	var tb := F.table(ctx)
	t.eq(tb["bad"], [], "三方一致，被挡下的不算不一致")
	var mine: Array = (tb["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == 2 and r["host"])
	var by := {}
	for r in mine:
		var k := "acted" if r["acted"] else String(r["blocked"])
		by[k] = int(by.get(k, 0)) + 1
	t.eq(by, {"acted": 1, "cadence_shared": 11}, "三件同刻出手 4 轮共 12 次命中：冷却 1.5 秒只在 3 秒那刻出手 1 次，其余 11 次挡在冷却但只能整体认领")
	t.eq((tb["cadence_totals"] as Array).map(func(x: Dictionary) -> Array: return [StatMath.to_float(int(x["t"])), x["rows"], x["skips"]]),
		[[1.0, 3, 3], [2.0, 3, 3], [3.0, 2, 2], [4.0, 3, 3]], "每刻只记合计：待认领行数与冷却跳过条数")
	t.eq([tb["blocked"].get("cadence", 0), tb["cadence_unclaimed"]], [0, 0], "没有一行被单独记成冷却；跳过记录全部算进合计")
