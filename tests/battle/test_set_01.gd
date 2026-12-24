## SET-01：三套旧行头 —— 凑齐就有两个效果，怎么摆都行；差一件、不参战没有效果；带着一件时另外两件更容易出现
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const S := StatMath.ONE
const PREFIX := "user://set_01"
const Formal := preload("res://tests/run/p04_formal.gd")
## 套 → 两种随便的摆法（挤着、散着），每件 [id, 位置, 转几下]
const LAYOUTS := {
	&"mourner": [
		[[Outfits.SPADE, Vector2i(2, 0), 0], [Outfits.COAT, Vector2i(0, 0), 0], [Outfits.BELL, Vector2i(3, 0), 0]],
		[[Outfits.SPADE, Vector2i(2, 1), 0], [Outfits.COAT, Vector2i(0, 1), 0], [Outfits.BELL, Vector2i(0, 0), 0]]],
	&"juggler": [
		[[Outfits.KNIVES, Vector2i(2, 0), 0], [Outfits.BALL, Vector2i(0, 1), 0], [Outfits.SHOES, Vector2i(0, 0), 0]],
		[[Outfits.KNIVES, Vector2i(0, 0), 0], [Outfits.BALL, Vector2i(3, 2), 0], [Outfits.SHOES, Vector2i(4, 5), 0]]],
	&"wellkeeper": [
		[[Outfits.HOOK, Vector2i(0, 0), 1], [Outfits.BUCKET, Vector2i(0, 2), 0], [Outfits.ROPE, Vector2i(0, 1), 1]],
		[[Outfits.HOOK, Vector2i(0, 0), 1], [Outfits.BUCKET, Vector2i(4, 4), 0], [Outfits.ROPE, Vector2i(0, 1), 0]]],
}


static func _board(db: ItemDatabase, rows: Array, size: Vector2i = Vector2i(6, 6)) -> GridInventory:
	var g := GridInventory.new(size, 1, false)
	for r: Array in rows:
		if not g.place(ItemInstance.create(db.get_def(r[0])), r[1], r[2]):
			push_error("摆不下 %s" % r[0])
	return g


## 进一局，背包换成四只皮包（6×6 都能放）
static func _in_run() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	var why := NodeTrial.enter(f, {"kind": "event", "items": "standard"})
	if why != "":
		push_error(why)
	f.run.board.clear()
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		f.run.board.place(ItemInstance.create(f.items.get_def(&"bag_leather")), at, 0)
	return f


static func _on(g: GridInventory, key: StringName) -> bool:
	return not Outfits.pieces(g, key).has(null)


static func _uid(g: GridInventory, id: StringName) -> int:
	for it: ItemInstance in g.items():
		if it.def.id == id:
			return it.uid
	return 0


static func _run(g: GridInventory, foe: CombatantSpec, seconds: float, s: int = 7, hp: float = 400.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var me := CombatantRuntime.from_spec(U1._spec(g, hp, 400.0, 100.0), 0)
	var other := CombatantRuntime.from_spec(foe, 1)
	var ctx := BattleContext.create(me, other, rng)
	return [BattleSim.run_context(ctx, seconds), me, other]


## 对手：一把出手很勤的武器
static func _foe(db: ItemDatabase, id: StringName = &"short_knife", hp: float = 4000.0) -> CombatantSpec:
	return U1._spec(_board(db, [[id, Vector2i(0, 0), 0]]), hp, 9999.0, 999.0)


static func _events(r: BattleResult, effect: String) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == effect)


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("SET-01 · 九件都是稀有、说明留空，搜索和商店都出得来；固定种子的路线先拿掉")
	var db := U1._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	for key: StringName in Outfits.SETS:
		t.eq((Outfits.SETS[key] as Array).size(), 3, "%s 三件" % key)
		for id: StringName in Outfits.SETS[key]:
			var d := db.get_def(id)
			t.check(d != null and d.rarity == 2 and d.description == "" and cands.has(id), "%s 稀有、说明空、搜得到" % id)
			t.check(Formal.LATER.has(id), "%s 不进固定种子的随机池" % id)


static func run_find_more(t: TestCase) -> void:
	t.begin("SET-01 · 带着一件：同套另外两件的机会加倍，同一档的总机会不变；凑齐、没带都不加；带三件里的两件只加剩下那件")
	var db := U1._db()
	t.eq(Outfits.wanted(_board(db, [])), {}, "没带")
	t.eq(Outfits.wanted(_board(db, [LAYOUTS[&"mourner"][0][0]])), {Outfits.COAT: 2.0, Outfits.BELL: 2.0}, "带着锹")
	t.eq(Outfits.wanted(_board(db, LAYOUTS[&"mourner"][0].slice(0, 2))), {Outfits.BELL: 2.0}, "带着两件")
	t.eq(Outfits.wanted(_board(db, LAYOUTS[&"mourner"][0])), {}, "齐了")
	var ids: Array[StringName] = [Outfits.SPADE, Outfits.COAT, Outfits.BELL, &"halberd"]
	var rules := SearchRules.new()
	var plain := SearchSession.item_weights(ids, rules, db, 0.0, 0, {})
	db.set_favored(Outfits.wanted(_board(db, [LAYOUTS[&"mourner"][0][0]])))
	var more := SearchSession.item_weights(ids, rules, db, 0.0, 0, {})
	db.set_favored({})
	t.check(is_equal_approx(more[1] / more[0], 2.0 * plain[1] / plain[0]) and is_equal_approx(more[2] / more[3], 2.0 * plain[2] / plain[3]), "两件各翻一倍")
	var sum := func(a: Array[float]) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0)
	t.check(is_equal_approx(sum.call(more), sum.call(plain)), "这一档合起来没变")


static func run_find_more_in_run(t: TestCase) -> void:
	t.begin("SET-01 · 局里拿起、丢下当场变；回营地清掉")
	var f := _in_run()
	var bell := ItemInstance.create(f.run.items.get_def(Outfits.BELL))
	t.eq(f.run.items.favor_of(Outfits.SPADE), 1.0, "一开始没有")
	t.check(f.run.board.try_add(bell, true), "放进背包")
	t.eq([f.run.items.favor_of(Outfits.SPADE), f.run.items.favor_of(Outfits.BELL), f.run.items.favor_of(Outfits.HOOK)], [2.0, 1.0, 1.0], "带着铃：锹加倍，铃自己和别套不变")
	f.run.board.remove(bell.uid)
	t.eq(f.run.items.favor_of(Outfits.SPADE), 1.0, "丢下就没了")
	f.run.board.try_add(bell, true)
	f._reset_run()
	t.eq(f.items.favor_of(Outfits.SPADE), 1.0, "离开这一局清掉")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


#region 凑齐
static func run_complete(t: TestCase) -> void:
	t.begin("SET-01 · 凑齐就算，挤着、散着战斗里都一样；拿掉任何一件都不算")
	var db := U1._db()
	for key: StringName in LAYOUTS:
		for rows: Array in LAYOUTS[key]:
			var full := _board(db, rows)
			t.check(_on(full, key), "%s 凑齐" % key)
			t.eq(U1._spec(full).breakers.get(Outfits.KEY), {String(key): true}, "战斗读得到")
			for skip in 3:
				var two := rows.duplicate()
				two.remove_at(skip)
				var g := _board(db, two)
				t.check(not _on(g, key) and not U1._spec(g).breakers.has(Outfits.KEY), "%s 少了 %s" % [key, rows[skip][0]])


static func run_benched_and_twins(t: TestCase) -> void:
	t.begin("SET-01 · 不参战的不算；同名带两件，品质高的那件生效，一套只算一次")
	var db := U1._db()
	var g := _board(db, (LAYOUTS[&"mourner"][0] as Array) + [[Outfits.SPADE, Vector2i(5, 0), 0]])
	var spades := g.items().filter(func(it: ItemInstance) -> bool: return it.def.id == Outfits.SPADE)
	t.eq(U1._spec(g).breakers[Outfits.LOW], {spades[0].uid: Outfits.LOW_PCT}, "一样的认先拿到的")
	spades[1].state["quality"] = 1
	t.eq(U1._spec(g).breakers[Outfits.LOW], {spades[1].uid: Outfits.LOW_PCT}, "品质高的优先")
	spades[1].set_benched(true)
	t.eq(U1._spec(g).breakers[Outfits.LOW], {spades[0].uid: Outfits.LOW_PCT}, "它不参战就换另一把")
	spades[0].set_benched(true)
	t.check(not _on(g, &"mourner") and not U1._spec(g).breakers.has(Outfits.KEY), "两把都不参战：没有")
#endregion


#region 战斗
static func run_mourner(t: TestCase) -> void:
	t.begin("SET-01 · 送葬人：对手低于一半生命时锹打得更狠；自己第一次低于一半生命补一回护甲")
	var db := U1._db()
	var g := _board(db, LAYOUTS[&"mourner"][0])
	var got := _run(g, _foe(db, &"warding_charm", 500.0), 60.0)
	var hits: Array = (got[0] as BattleResult).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == _uid(g, Outfits.SPADE))
	var raws := {}
	var left := 500 * S
	for e: BattleEvent in hits:
		var low := left * 2 < 500 * S
		if not e.get_bool(&"crit"):
			raws[low] = e.get_int(&"raw")
		left -= e.get_int(&"amount")
	var ok := raws.has(true) and raws.has(false)
	t.check(ok, "两段都打到了")
	if ok:
		t.eq(StatMath.to_float(int(raws[true])) / StatMath.to_float(int(raws[false])), 1.0 + Outfits.LOW_PCT / 100.0, "低于一半以后的倍数")
	var coat := _board(db, LAYOUTS[&"mourner"][1])
	var r: BattleResult = _run(coat, _foe(db, &"greatsword"), 60.0, 7, 260.0)[0]
	var gains := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and e.get_name(&"key") == BattleStats.RES_ARMOR and e.get_int(&"amount") == Outfits.COAT_ARMOR * S)
	t.eq(gains.size(), 1, "补了一回，只有一回")
	var two: BattleResult = _run(_board(db, (LAYOUTS[&"mourner"][1] as Array).slice(0, 2)), _foe(db, &"greatsword"), 60.0, 7, 260.0)[0]
	t.check(two.log.all(func(e: BattleEvent) -> bool: return e.name != BattleEvent.EFFECT_RESOLVED or e.get_int(&"amount") != Outfits.COAT_ARMOR * S), "少一只铃不补")


static func run_juggler_three(t: TestCase) -> void:
	t.begin("SET-01 · 杂耍艺人：飞刀每第 3 次自己出手连扔三把；少一件没有")
	var db := U1._db()
	for n: int in [3, 2]:
		var g := _board(db, (LAYOUTS[&"juggler"][1] as Array).slice(0, n))
		var uid := _uid(g, Outfits.KNIVES)
		var r: BattleResult = _run(g, _foe(db, &"warding_charm"), 20.0)[0]
		var auto := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO)).size()
		var hits := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid).size()
		@warning_ignore("integer_division")
		var extra := auto / Outfits.THROW_EVERY * Outfits.THROW_MORE if n == 3 else 0
		t.check(auto >= 6, "自己出手 %d 次" % auto)
		t.eq(hits, auto + extra, "带 %d 件：打中 %d 下" % [n, hits])


static func run_juggler_dodge(t: TestCase) -> void:
	t.begin("SET-01 · 杂耍艺人：闪一次，飞刀马上出手一次；闪过的那一下不掉血；没鞋就不闪")
	var db := U1._db()
	var g := _board(db, LAYOUTS[&"juggler"][1])
	var dodged := 0
	var swings := 0
	for s in 12:
		var r: BattleResult = _run(g, _foe(db), 30.0, 100 + s, 4000.0)[0]
		var n := _events(r, Outfits.EFFECT_DODGE).size()
		dodged += n
		t.eq(_events(r, Outfits.EFFECT_FIRE).size(), n, "第 %d 场：闪 %d 次，飞刀马上出手 %d 次" % [s, n, n])
		var into := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"source_side") == 1)
		swings += into.size()
		t.eq(into.filter(func(e: BattleEvent) -> bool: return e.get_bool(&"cancelled") and e.get_int(&"amount") == 0).size(), n, "闪过的都没掉血")
	var share := 100.0 * dodged / swings
	t.check(absf(share - Outfits.DODGE[Outfits.SHOES]) < 6.0, "闪过 %.1f%%（%d / %d）" % [share, dodged, swings])
	var bare: BattleResult = _run(_board(db, [LAYOUTS[&"juggler"][1][0]]), _foe(db), 30.0)[0]
	t.eq(_events(bare, Outfits.EFFECT_DODGE).size(), 0, "没穿鞋不闪")


static func run_dodge_once_per_swing(t: TestCase) -> void:
	t.begin("SET-01 · 对手一次出手打几段：只掷一次，要闪一起闪")
	var db := U1._db()
	var me := CombatantRuntime.from_spec(U1._spec(_board(db, [[Outfits.SHOES, Vector2i(0, 0), 0]])), 0)
	me.breakers[Outfits.DODGE_PCT] = 50
	var foe := CombatantRuntime.from_spec(_foe(db), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(me, foe, rng)
	var both := {}
	for fire in range(1, 41):
		ctx.push_cause(fire, fire)
		var seen: Array = []
		for _k in 3:
			seen.append(Outfits.dodges(ctx, DamagePacket.create(DamageTypes.PHYSICAL, S, me, 1, 5, DamagePacket.Route.ATTACK)))
		ctx.pop_cause()
		t.check(seen[0] == seen[1] and seen[1] == seen[2], "第 %d 次出手三段一样" % fire)
		both[seen[0]] = true
	t.eq(both.size(), 2, "有闪过的，也有没闪过的")
	t.check(not Outfits.dodges(ctx, DamagePacket.create(DamageTypes.PHYSICAL, S, me, 1, 0, DamagePacket.Route.DOT)), "持续伤害躲不开")


static func run_wellkeeper(t: TestCase) -> void:
	t.begin("SET-01 · 守井人：每格挡 4 次钩马上出手一次；桶的格挡更高")
	var db := U1._db()
	var g := _board(db, LAYOUTS[&"wellkeeper"][0])
	var r: BattleResult = _run(g, _foe(db), 30.0, 7, 4000.0)[0]
	var blocks := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") > 0).size()
	@warning_ignore("integer_division")
	var want := blocks / Outfits.BLOCKS
	t.check(blocks >= 8, "格挡了 %d 次" % blocks)
	t.eq(_events(r, Outfits.EFFECT_FIRE).size(), want, "钩多出手 %d 次" % want)
	var two := _board(db, (LAYOUTS[&"wellkeeper"][0] as Array).slice(0, 2))
	var block := func(board: GridInventory) -> float:
		return StatMath.to_float(U1._spec(board).stats_of(_uid(board, Outfits.BUCKET)).total_of(BattleStats.BLOCK))
	t.eq(block.call(g) - block.call(two), float(Outfits.BUCKET_BLOCK), "格挡多几点")


static func run_codec(t: TestCase) -> void:
	t.begin("SET-01 · 战斗输入写出再读回，套装的效果还在")
	var db := U1._db()
	for key: StringName in LAYOUTS:
		var spec := U1._spec(_board(db, LAYOUTS[key][0]))
		var rules: Array[AbilityRule] = []
		var back := BattleInputCodec.decode(BattleInputCodec.encode(spec, rules, {}), rules)
		t.eq(back.breakers, spec.breakers, String(key))
		t.eq(back.items.map(func(i: CompiledItem) -> int: return i.rules.size()), spec.items.map(func(i: CompiledItem) -> int: return i.rules.size()), "规则条数一样")
#endregion


#region 文字
static func run_tip(t: TestCase) -> void:
	t.begin("SET-01 · 提示：三件里有的亮着、缺的暗着，凑齐了两个效果都亮；不是这几件的没有")
	var db := U1._db()
	var f := _in_run()
	var bell := ItemInstance.create(f.run.items.get_def(Outfits.BELL))
	# [亮着几件, 亮着几个效果]
	var lit := func() -> Array:
		var lines := Outfits.tip_lines(bell, f.run.board)
		return [lines[0].count("@grant"), lines.slice(1).filter(func(s: String) -> bool: return s.contains("@grant")).size()]
	t.eq(lit.call(), [0, 0], "还没放进背包：都不亮")
	for r: Array in LAYOUTS[&"mourner"][1]:
		f.run.board.place(bell if r[0] == Outfits.BELL else ItemInstance.create(f.run.items.get_def(r[0])), r[1], r[2])
	t.eq(lit.call(), [3, 2], "凑齐了全亮")
	f.run.board.remove(_uid(f.run.board, Outfits.COAT))
	t.eq(lit.call(), [2, 0], "少了外套：剩两件亮着，效果灭了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	t.eq(Outfits.tip_lines(ItemInstance.create(db.get_def(&"halberd")), null), [] as Array[String], "戟没有")
	for key: StringName in Outfits.SETS:
		for n: int in [1, 2]:
			t.check(not Outfits.says(key, n).contains("%d"), Outfits.says(key, n))
#endregion
