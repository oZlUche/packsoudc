## STAR-LINES-01 九条星轨进正式战斗（docs/plans/2026-12-24-star-lines.md）：每条各打一场，额外元素各测一次；「第一次」每场只有一次；
## 接力追加的一下不再引出星轨；一条线满足两种取最长；停用、读档、诊断包都一样；没有星轨的背包逐种子不变
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Bags := preload("res://tests/run/test_star_opening.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
const ONE := StatMath.ONE
const OF := {"A": &"whetstone", "B": &"bandage", "C": &"steam_vent", "D": &"knife"}


#region 搭一场
## 三把真武器：[阔剑, 短剑, 匕首]，打一个只挨打的靶子
static func _me(lines: Array = [], ids: Array = [&"longsword", &"shortsword", &"knife"]) -> CombatantSpec:
	var c := TestSupport.load_content()
	var grid := GridInventory.new(Vector2i(8, 6), 1, false)
	for i in ids.size():
		var it := ItemInstance.create_preview(c.items.get_def(ids[i]), 0, i + 1)
		grid.place(it, Vector2i(i * 2, 0), 0)
	var spec := BattleCompiler.compile_board(grid, CombatantBaseline.with_hp(100.0))
	for l: Array in lines:
		if spec.stars == null:
			spec.stars = StarLines.new()
		spec.stars.add(l[0], l[1], [1, 2])
	return spec


static func _foe(hp := 3000.0) -> CombatantSpec:
	return BattleCompiler.compile_board(null, CombatantBaseline.with_hp(hp))


static func _fight(spec: CombatantSpec, seconds := 12.0, foe: CombatantSpec = null) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(spec, foe if foe != null else _foe(), rng, seconds)


static func _lit(res: BattleResult, id: String) -> Array:
	return res.log.filter(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == StarLines.EFFECT and e.payload["line"] == id)


## 对手挨的每一下：[时刻, uid, 原值]
static func _hits(res: BattleResult) -> Array:
	return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1) \
		.map(func(e: BattleEvent) -> Array: return [e.time, e.get_int(&"uid"), e.get_int(&"raw")])


static func _fires(res: BattleResult) -> Array:
	return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0)


static func _up(raw: int, percent: int) -> int:
	return StatMath.mul(raw, ONE + StatMath.from_percent(percent))
#endregion


static func run_numbers(t: TestCase) -> void:
	t.begin("数字：每条的底数，和每多一枚加多少")
	var want := {"BB": [3, 0, "B", 5, 0], "CC": [20, 0, "C", 30, 0], "DD": [1, 0, "D", 2, 0], "BAB": [15, 0, "B", 20, 0],
		"CDC": [30, 1, "C", 45, 1], "DCD": [25, 0, "D", 35, 0], "ADBD": [4, 1, "D", 3, 1], "ABCDA": [15, 0, "D", 20, 0], "ADCBA": [65, 0, "C", 85, 0]}
	for id: String in StarLines.IDS:
		var w: Array = want[id]
		var more := {w[2]: 1}
		t.eq([Numbers.main(id), Numbers.side(id), Numbers.main(id, more), Numbers.side(id, more)], [w[0], w[1], w[3], w[4]], id)
	t.eq([Numbers.side("BAB", {"A": 1}), Numbers.side("CDC", {"D": 1}), Numbers.side("DCD", {"C": 1})], [10, 2, 15], "另一种元素")
	t.eq([Numbers.main("ADBD", {"D": 5}), Numbers.side("ADBD", {"D": 5})], [1, 3], "游走：间隔到 1 次为止，再多的风改成多给层")


static func run_read(t: TestCase) -> void:
	t.begin("占星师自己的星轨仪：九条都摆得出来，编进这一场，同一条线只取最长的")
	var r := Astro._start(t, [StarColumns.BORROW])
	for order: String in StarLines.IDS:
		_lay(t, r, order)
		var spec := r.compile_player(true)
		t.eq(spec.stars.lines.map(func(l: Dictionary) -> String: return l["id"]) if spec.stars != null else [], [order], order)
		t.check(spec.passives.any(func(n: PassiveNote) -> bool: return n.id == StringName("star:" + order) and n.note != ""), "%s 在增益栏里" % order)
	for row: Array in [["BABB", "BAB"], ["CDCC", "CDC"], ["ADBDD", "ADBD"], ["BBCDC", "CDC"], ["BBCC", "BB"]]:
		_lay(t, r, row[0])
		t.eq(r.compile_player(true).stars.lines.map(func(l: Dictionary) -> String: return l["id"]), [row[1]], "%s → %s" % row)
	_lay(t, r, "ABCDA")
	LevelModule.of(r).taken.erase(String(StarColumns.BORROW))
	t.check(r.compile_player(true).stars == null, "没有借星，四格的盘摆不出五枚")
	Astro._end(r)


static func _lay(t: TestCase, r: RunState, order: String) -> void:
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag and it.origin.y == 0 and it.origin.x < 5:
			r.board.remove(it.uid)
	for x in order.length():
		Astro._put(t, r, OF[order[x]], Vector2i(x, 0))


static func run_kindling(t: TestCase) -> void:
	t.begin("蓄燃：每场第一次武器直接伤害 +20%，多一枚火 +30%；只有第一次")
	var plain := _hits(_fight(_me()))
	for row: Array in [[{}, 20], [{"C": 1}, 30]]:
		var res := _fight(_me([["CC", row[0]]]))
		var got := _hits(res)
		t.eq(got[0][2], _up(plain[0][2], row[1]), "第一下 +%d%%" % row[1])
		t.eq(got.slice(1), plain.slice(1), "后面的不变")
		t.eq(_lit(res, "CC").size(), 1, "亮一次")


static func run_flame(t: TestCase) -> void:
	t.begin("引火：第一把打中以后，下一件不同武器的第一次命中 +30%；多一枚风多管一件")
	var plain := _hits(_fight(_me()))
	var first: int = plain[0][1]
	for row: Array in [[{}, 30, 1], [{"C": 1}, 45, 1], [{"D": 1}, 30, 2]]:
		var got := _hits(_fight(_me([["CDC", row[0]]])))
		var fed := {}
		for i in plain.size():
			var uid: int = plain[i][1]
			var louder: bool = uid != first and not fed.has(uid) and fed.size() < row[2]
			if louder:
				fed[uid] = true
			t.eq(got[i][2], _up(plain[i][2], row[1]) if louder else plain[i][2], "%s 第 %d 下" % [row[0], i + 1])
		t.eq(fed.size(), row[2], "管 %d 件" % row[2])


static func run_draft(t: TestCase) -> void:
	t.begin("热流：第一次命中，等得最久的另一件少等 25%；多一枚火，它下一次命中 +15%；只有一把就缩短自己下一轮")
	var plain := _fight(_me())
	for row: Array in [[{}, 25, 0], [{"D": 1}, 35, 0], [{"C": 1}, 25, 15]]:
		var res := _fight(_me([["DCD", row[0]]]))
		var lit := _lit(res, "DCD")
		t.eq(lit.size(), 1, "亮一次")
		var e: BattleEvent = lit[0]
		var who := e.get_int(&"target")
		var next: Callable = func(r: BattleResult) -> Array: return _hits(r).filter(func(h: Array) -> bool: return h[1] == who and h[0] > e.time)[0]
		var was: Array = next.call(plain)
		var now: Array = next.call(res)
		t.eq(now[0], was[0] - StatMath.mul(was[0] - e.time, StatMath.from_percent(row[1])), "%s 提前 %d%%" % [row[0], row[1]])
		t.eq(now[2], _up(was[2], row[2]) if row[2] > 0 else was[2], "下一次命中 +%d%%" % row[2])
	var alone := _hits(_fight(_me([], [&"longsword"])))
	var one := _hits(_fight(_me([["DCD", {}]], [&"longsword"])))
	t.eq(one[1][0], alone[1][0] - StatMath.mul(alone[1][0] - alone[0][0], StatMath.from_percent(25)), "只有一把：自己下一轮提前")
	t.eq(one[2][0] - one[1][0], alone[2][0] - alone[1][0], "再下一轮照旧")


static func run_refund(t: TestCase) -> void:
	t.begin("顺风：第一次付费出手返 1 点；整队：换武器才返，按实付的 15%；两样加起来不超过付的")
	var plain := _fight(_me())
	var paid := {}
	for item in _me().items:
		for cost in item.rules[0].effective_costs():
			if cost is ResourceCost:
				paid[item.source_uid] = StatMath.from_float((cost as ResourceCost).amount)
	t.eq(paid.size(), 3, "三把都花耐力")
	for row: Array in [[{}, 1], [{"D": 1}, 2]]:
		var got := _lit(_fight(_me([["DD", row[0]]])), "DD").map(func(e: BattleEvent) -> int: return e.get_int(&"amount"))
		t.eq(got, [mini(row[1] * ONE, paid[_fires(plain)[0].get_int(&"uid")])], "顺风 %s" % row[0])
	for row: Array in [[{}, 15], [{"D": 1}, 20]]:
		var res := _fight(_me([["ABCDA", row[0]]]))
		var want: Array = []
		var last := 0
		for e: BattleEvent in _fires(res):
			var uid := e.get_int(&"uid")
			if last != 0 and last != uid:
				want.append(StatMath.mul(paid[uid], StatMath.from_percent(row[1])))
			last = uid
		var got := _lit(res, "ABCDA").map(func(e: BattleEvent) -> int: return e.get_int(&"amount"))
		t.check(want.size() > 2, "换过几次")
		t.eq(got, want, "整队 %s" % row[0])


static func run_rat(t: TestCase) -> void:
	t.begin("游走：每 4 次付费出手恢复 1 层闪避，多一枚风每 3 次；层数记进闪避的账，封顶 8 层")
	for row: Array in [[{}, 4], [{"D": 1}, 3]]:
		var spec := _me([["ADBD", row[0]]])
		spec.set_rules.append(P07AndreusTenDodge.rule_for({"start": 0, "star": true, "seed": 1}))
		var me := CombatantRuntime.from_spec(spec, 0)
		var ctx := BattleContext.create(me, CombatantRuntime.from_spec(_foe(), 1), RandomNumberGenerator.new())
		var res := BattleSim.run_context(ctx, 60.0)
		var want := floori(_fires(res).size() / float(row[1]))
		t.eq(_lit(res, "ADBD").size(), want, "%d 次出手" % _fires(res).size())
		t.eq(int(P07AndreusTenDodge.state_of(me)["layers"]), mini(8, want), "闪避层")
	t.begin("游走：对手的武器打过来真的会闪")
	var c := TestSupport.load_content()
	var armed := GridInventory.new(Vector2i(8, 6), 2, false)
	armed.place(ItemInstance.create_preview(c.items.get_def(&"knife"), 0, 11), Vector2i.ZERO, 0)
	var foe := BattleCompiler.compile_board(armed, CombatantBaseline.with_hp(3000))
	var mine := _me([["ADBD", {"D": 5}]])
	mine.max_hp = 5000 * ONE
	mine.set_rules.append(P07AndreusTenDodge.rule_for({"start": 0, "star": true, "seed": 3}))
	var missed := _fight(mine, 60.0, foe).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.payload.has("cancelled"))
	t.check(missed.size() > 0, "闪过 %d 下" % missed.size())


static func run_relay(t: TestCase) -> void:
	t.begin("接力：连着三件不同的武器，第一件再来一次，65% 伤害，不花耐力；多一枚火 85%；追加的一下不引出别的星轨")
	for row: Array in [[{}, 0.65], [{"C": 1}, 0.85]]:
		var res := _fight(_me([["ADCBA", row[0]]]), 30.0)
		var hands: Array = []
		var want: Array = []
		var got: Array = []
		for e: BattleEvent in _fires(res):
			if String(e.payload["kind"]) == String(RuleEngine.KIND_EXTRA):
				got.append(e.get_int(&"uid"))
				continue
			hands.append(e.get_int(&"uid"))
			var three := hands.slice(-3)
			if three.size() == 3 and three[0] != three[1] and three[1] != three[2] and three[0] != three[2]:
				want.append(three[0])
				hands.clear()
		t.check(got.size() > 0, "追加过 %d 次" % got.size())
		t.eq(got, want, "追加的正是第一件")
		var e: BattleEvent = _lit(res, "ADCBA")[0]
		var uid := e.get_int(&"target")
		var usual: int = _me().item_of(uid).stats.total_of(BattleStats.DAMAGE)
		var extra := _hits(res).filter(func(h: Array) -> bool: return h[0] == e.time and h[1] == uid)
		t.eq(extra[0][2], roundi(usual * row[1]), "伤害")
	var both := _fight(_me([["ADCBA", {}], ["ADBD", {}], ["ABCDA", {}]]), 30.0)
	var own := _fires(both).filter(func(e: BattleEvent) -> bool: return String(e.payload["kind"]) == String(RuleEngine.KIND_AUTO))
	t.check(own.size() < _fires(both).size(), "有追加")
	t.eq(_lit(both, "ADBD").size(), floori(own.size() / 4.0), "追加的不算进游走的次数")
	var last := 0
	var switched := 0
	for e: BattleEvent in own:
		switched += 1 if last != 0 and last != e.get_int(&"uid") else 0
		last = e.get_int(&"uid")
	t.eq(_lit(both, "ABCDA").size(), switched, "追加的不算换武器")


static func run_heal(t: TestCase) -> void:
	t.begin("细流：第一次有效治疗多回 3 点，多一枚水 5 点；满血不算，溢出不给")
	for row: Array in [[{}, 3], [{"B": 1}, 5]]:
		var me := CombatantRuntime.from_spec(_me([["BB", row[0]]]), 0)
		t.eq(me.heal(null, ONE), 0, "满血")
		me.resources.change(BattleStats.RES_HP, -50 * ONE, &"fixture")
		t.eq(me.heal(null, 10 * ONE), (10 + row[1]) * ONE, "第一次")
		t.eq(me.heal(null, 10 * ONE), 10 * ONE, "第二次")
	var near := CombatantRuntime.from_spec(_me([["BB", {}]]), 0)
	near.resources.change(BattleStats.RES_HP, -2 * ONE, &"fixture")
	t.eq(near.heal(null, ONE), 2 * ONE, "只回到满")


static func run_tough(t: TestCase) -> void:
	t.begin("硬撑：第一次被对手打到四成以下，回已损生命的 15%；多一枚水 20%；多一枚地另得回复量一成的护甲；每场一次")
	for row: Array in [[{}, 15, 0], [{"B": 1}, 20, 0], [{"A": 1}, 15, 10]]:
		var spec := _me([["BAB", row[0]], ["BB", {}]])
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(_foe(), 1), RandomNumberGenerator.new())
		var me := ctx.sides[0]
		var hp := func() -> int: return me.resources.current(BattleStats.RES_HP)
		DamageResolver.deal(ctx, me, 60 * ONE, DamageTypes.PHYSICAL, 1, 9, DamagePacket.Route.ATTACK)
		t.eq(hp.call(), 40 * ONE, "正好四成不算")
		DamageResolver.deal(ctx, me, 10 * ONE, DamageTypes.PHYSICAL, 1, 9, DamagePacket.Route.ATTACK)
		var back := StatMath.mul(70 * ONE, StatMath.from_percent(row[1]))
		t.eq(hp.call(), 30 * ONE + back, "回 %d%%" % row[1])
		t.eq(me.resources.current(BattleStats.RES_ARMOR) if me.resources.has(BattleStats.RES_ARMOR) else 0, StatMath.mul(back, StatMath.from_percent(row[2])), "护甲")
		var before: int = hp.call()
		DamageResolver.deal(ctx, me, 20 * ONE, DamageTypes.PHYSICAL, 1, 9, DamagePacket.Route.EFFECT)
		t.check(hp.call() < before, "第二次不再回")
		t.eq(me.heal(ctx, ONE), 4 * ONE, "星轨自己回的不用掉细流")
	t.begin("硬撑：自己伤自己不算；一下打死救不回来")
	var ctx2 := BattleContext.create(CombatantRuntime.from_spec(_me([["BAB", {}]]), 0), CombatantRuntime.from_spec(_foe(), 1), RandomNumberGenerator.new())
	DamageResolver.deal(ctx2, ctx2.sides[0], 70 * ONE, DamageTypes.PHYSICAL, 0, 1)
	t.eq(ctx2.sides[0].resources.current(BattleStats.RES_HP), 30 * ONE, "自伤")
	DamageResolver.deal(ctx2, ctx2.sides[0], 90 * ONE, DamageTypes.PHYSICAL, 1, 9, DamagePacket.Route.ATTACK)
	t.check(not ctx2.sides[0].is_alive(), "倒下")


static func run_own_hand(t: TestCase) -> void:
	t.begin("角色自己就有的同一手：只算强的一份")
	var marcus := MarcusBattle.new()
	marcus.team = {"formation": true, "relay": true}
	var brutus := BrutusBattle.new()
	brutus.harden = true
	var r := Astro._start(t, [])
	for row: Array in [[marcus, "ABCDA"], [marcus, "ADCBA"], [brutus, "BAB"]]:
		var spec := _me([[row[1], {}], ["CC", {}]])
		spec.role = row[0]
		StarLinesFill.finish(r, spec)
		t.eq(spec.stars.lines.map(func(l: Dictionary) -> String: return l["id"]), ["CC"], row[1])
	var spec2 := _me([["ABCDA", {}]])
	spec2.role = MarcusBattle.new()
	StarLinesFill.finish(r, spec2)
	t.check(spec2.stars != null, "没拿那张牌就照用")
	for row: Array in [[0, true], [1, false]]:
		var quick := _me([["ADBD", {}]])
		StarLinesFill.finish(r, quick)
		var setup := {"rat": row[0]}
		StarLinesFill.join_dodge(quick, setup)
		t.eq([quick.stars.has("ADBD"), setup.has("star"), quick.set_rules.size()], [row[1], row[1], 0], "已有闪避的账：游走 %d 张" % row[0])
	Astro._end(r)


static func run_same_everywhere(t: TestCase) -> void:
	t.begin("诊断包走一圈，打出来逐条一样；一条都没有时包里不多写")
	var all := StarLines.IDS.map(func(id: String) -> Array: return [id, {"A": 1, "B": 1, "C": 1, "D": 1}])
	var spec := _me(all)
	var rules: Array[AbilityRule] = []
	var packed: Dictionary = JSON.parse_string(JSON.stringify(spec.stars.data()))
	var back := _me()
	back.stars = StarLines.from_data(packed)
	var text := func(res: BattleResult) -> Array: return res.log.map(func(e: BattleEvent) -> Array: return [e.time, e.name, e.side, e.payload])
	t.eq(text.call(_fight(back, 30.0)), text.call(_fight(spec, 30.0)), "同一场")
	t.eq(text.call(_fight(spec, 30.0)), text.call(_fight(spec, 30.0)), "再打一遍")
	t.check(not BattleInputCodec.encode(_me(), rules, {}).has("stars"), "没有星轨不写键")


static func run_switch(t: TestCase) -> void:
	t.begin("停用最长的，退回短的；读档照旧；借来的经尺同样九条都认，旧档只认原来两条")
	var r := Astro._start(t, [])
	_lay(t, r, "BABB")
	t.eq(StarLinesFill.laid_out(r), ["BAB"] as Array[String], "开关只出摆成的那条")
	r.star_core.set_enabled("BAB", false)
	var ids := func(run_: RunState) -> Array: return run_.compile_player(true).stars.lines.map(func(l: Dictionary) -> String: return l["id"])
	t.eq(ids.call(r), ["BB"], "退回细流")
	t.eq(StarLinesFill.laid_out(r), ["BAB", "BB"] as Array[String], "停用的还找得到")
	var again := preload("res://core/run/star_core_state.gd").new()
	again.restore(JSON.parse_string(JSON.stringify(r.star_core.to_dict())))
	t.eq(again.disabled, r.star_core.disabled, "读档")
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag:
			r.board.remove(it.uid)
	var loan := ItemInstance.create(r.items.get_def(&"bag_star_ruler"))
	loan.state["star_loan"] = true
	for bag: ItemInstance in r.board.bags():
		if bag.origin == Vector2i(4, 0):
			r.board.remove(bag.uid)
	t.check(r.board.place(loan, Vector2i(4, 0)), "经尺")
	loan.set_pinned(true, true)
	r.star_core.borrow(loan.uid)
	for order: String in ["CC", "DD", "CDC", "DCD", "ADBD"]:
		for it: ItemInstance in r.board.items():
			if not it.def.is_bag:
				r.board.remove(it.uid)
		for x in order.length():
			Astro._put(t, r, OF[order[x]], Vector2i(4 + x, 0))
		r.star_core.distance = preload("res://core/inventory/star_distance.gd").new()
		t.eq(ids.call(r), [order], "经尺 " + order)
	var old := r.star_core.to_dict()
	old["known"] = ["AA", "ABA"]
	old["borrowed_uid"] = loan.uid
	old["active_uid"] = loan.uid
	r.star_core.restore(old)
	t.check(r.compile_player(true).stars == null, "旧档的经尺还是原来两条")
	Astro._end(r)


static func run_view(t: TestCase) -> void:
	t.begin("每条都有名字、说明和战记的一行，中英都没有漏填")
	for lang: String in ["zh", "en"]:
		var was := UiText.lang
		UiText.lang = lang
		for id: String in Numbers.IDS:
			t.check(StarLines.name_of(id) != "" and not StarLines.name_of(id).contains("star_rule"), id)
			t.check(not StarLines.describe(id, {"A": 1, "B": 1, "C": 1, "D": 1}).contains("%d"), "%s 说明" % id)
		for id: String in StarLines.IDS:
			var e := BattleEvent.make(BattleEvent.EFFECT_RESOLVED, 0, 0, {"effect": StarLines.EFFECT, "line": id, "amount": 30000, "target": 1, "layers": 1})
			var line := StarLines.told(e, "我", func(_uid: int) -> String: return "剑")
			t.check(line.contains(StarLines.name_of(id)) and not line.contains("%"+"d") and not line.contains("star."), line)
		UiText.lang = was
