## SET-01：三套旧行头 —— 六种图样各打一场，差一件、摆错没有效果，转了照认，两种都满足取靠前的；带着一件时另外两件更容易出现
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const S := StatMath.ONE
const PREFIX := "user://set_01"
const Formal := preload("res://tests/run/p04_formal.gd")
## 套 → [第一种摆法, 第二种摆法]，每件 [id, 位置, 转几下]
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


static func _on(g: GridInventory, key: StringName) -> int:
	return int(Outfits.worn(g, key).get("on", 0))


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


#region 摆法
static func run_shapes(t: TestCase) -> void:
	t.begin("SET-01 · 六种图样都认得；拿掉任何一件都不算；提示里画的样子自己也摆得成")
	var db := U1._db()
	for key: StringName in LAYOUTS:
		for on: int in [1, 2]:
			var rows: Array = LAYOUTS[key][on - 1]
			t.eq(_on(_board(db, rows), key), on, "%s 第 %d 种" % [key, on])
			for skip in 3:
				var two := rows.duplicate()
				two.remove_at(skip)
				var g := _board(db, two)
				t.eq(_on(g, key), 0, "%s 第 %d 种少了 %s" % [key, on, rows[skip][0]])
				t.check(not U1._spec(g).breakers.has(Outfits.KEY), "没有额外效果")
			t.eq(_on(_from_picture(db, key, on), key), on, "%s 图 %d 照着摆就是这一种" % [key, on])


## 把提示里的图照样摆到棋盘上（占的格子对得上哪个方向就转哪个方向）
static func _from_picture(db: ItemDatabase, key: StringName, on: int) -> GridInventory:
	var rows: Array = Outfits.PICTURES[key][on - 1]
	var g := GridInventory.new(Vector2i((rows[0] as String).length(), rows.size()), 1, false)
	for k in 3:
		var cells: Array[Vector2i] = []
		for y in rows.size():
			for x in (rows[y] as String).length():
				if (rows[y] as String)[x] == str(k):
					cells.append(Vector2i(x, y))
		var inst := ItemInstance.create(db.get_def(Outfits.SETS[key][k]))
		for rot in 4:
			var spots := inst.def.cells_rotated(rot)
			for c in cells:
				if g.items().has(inst):
					break
				var at := c - spots[0]
				if spots.size() == cells.size() and spots.all(func(p: Vector2i) -> bool: return cells.has(p + at)):
					g.place(inst, at, rot)
	return g


static func run_turned_and_wrong(t: TestCase) -> void:
	t.begin("SET-01 · 转了方向照认；摆错一格不算；不参战的不算；同名多带一件不碍事")
	var db := U1._db()
	var turned := [[Outfits.SPADE, Vector2i(0, 2), 1], [Outfits.COAT, Vector2i(0, 0), 1], [Outfits.BELL, Vector2i(1, 3), 0]]
	t.eq(_on(_board(db, turned), &"mourner"), 1, "整条竖过来：外套、锹、铃")
	var same_side := [[Outfits.SPADE, Vector2i(2, 0), 0], [Outfits.COAT, Vector2i(0, 0), 0], [Outfits.BELL, Vector2i(2, 4), 0]]
	t.eq(_on(_board(db, same_side), &"mourner"), 0, "铃不在锹的另一边")
	var off := (LAYOUTS[&"wellkeeper"][1] as Array).duplicate()
	off[1] = [Outfits.BUCKET, Vector2i(4, 3), 0]
	t.eq(_on(_board(db, off), &"wellkeeper"), 0, "桶离最下一排差一格")
	var gap := (LAYOUTS[&"wellkeeper"][0] as Array).duplicate()
	gap[1] = [Outfits.BUCKET, Vector2i(0, 3), 0]
	t.eq(_on(_board(db, gap), &"wellkeeper"), 0, "绳和桶之间断开一格")
	var pair := (LAYOUTS[&"juggler"][1] as Array).duplicate()
	pair[1] = [Outfits.BALL, Vector2i(1, 0), 0]
	t.eq(_on(_board(db, pair), &"juggler"), 0, "只有两件挨着：两种都不是")
	var more := (LAYOUTS[&"mourner"][0] as Array) + [[Outfits.BELL, Vector2i(5, 5), 0]]
	t.eq(_on(_board(db, more), &"mourner"), 1, "多带一只铃")
	var both := [[Outfits.SPADE, Vector2i(0, 3), 1], [Outfits.COAT, Vector2i(0, 4), 1], [Outfits.BELL, Vector2i(0, 2), 0], [Outfits.BELL, Vector2i(3, 5), 0]]
	t.eq(_on(_board(db, both), &"mourner"), 1, "锹在外套和铃之间")


static func run_first_wins(t: TestCase) -> void:
	t.begin("SET-01 · 两种图样同时满足，取靠前的；换成贴着的一摆就变")
	var db := U1._db()
	# 铃压在外套正上方，锹横着贴住外套左边、又夹在铃和外套之间
	var rows := [[Outfits.COAT, Vector2i(1, 1), 0], [Outfits.SPADE, Vector2i(0, 0), 0], [Outfits.BELL, Vector2i(1, 0), 0], [Outfits.SPADE, Vector2i(3, 0), 0], [Outfits.BELL, Vector2i(4, 0), 0]]
	var g := _board(db, rows)
	t.eq(_on(g, &"mourner"), 1, "两种都有：第一种")
	g.remove(_last(g, Outfits.BELL))
	t.eq(_on(g, &"mourner"), 2, "拿走右边那只铃：第二种")
	t.eq(U1._spec(g).breakers[Outfits.KEY], {"mourner": 2}, "战斗读到的是第二种")


static func _last(g: GridInventory, id: StringName) -> int:
	var best := 0
	for it: ItemInstance in g.items():
		if it.def.id == id:
			best = maxi(best, it.uid)
	return best
#endregion


#region 战斗
static func run_mourner(t: TestCase) -> void:
	t.begin("SET-01 · 送葬人：排成一条，对手低于一半生命时锹打得更狠；铃在外套上头，第一次低于一半生命补一回护甲")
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
	var loose: BattleResult = _run(_board(db, [[Outfits.COAT, Vector2i(0, 0), 0], [Outfits.SPADE, Vector2i(4, 0), 0], [Outfits.BELL, Vector2i(2, 5), 0]]), _foe(db, &"greatsword"), 60.0, 7, 260.0)[0]
	t.check(loose.log.all(func(e: BattleEvent) -> bool: return e.name != BattleEvent.EFFECT_RESOLVED or e.get_int(&"amount") != Outfits.COAT_ARMOR * S), "摆错了不补")


static func run_juggler_three(t: TestCase) -> void:
	t.begin("SET-01 · 杂耍艺人挤成一团：飞刀每第 3 次自己出手连扔三把；摆散了没有")
	var db := U1._db()
	for on: int in [1, 2]:
		var g := _board(db, LAYOUTS[&"juggler"][on - 1])
		var uid := _uid(g, Outfits.KNIVES)
		var r: BattleResult = _run(g, _foe(db, &"warding_charm"), 20.0)[0]
		var auto := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO)).size()
		var hits := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid).size()
		@warning_ignore("integer_division")
		var extra := auto / Outfits.THROW_EVERY * Outfits.THROW_MORE if on == 1 else 0
		t.check(auto >= 6, "自己出手 %d 次" % auto)
		t.eq(hits, auto + extra, "第 %d 种：打中 %d 下" % [on, hits])


static func run_juggler_dodge(t: TestCase) -> void:
	t.begin("SET-01 · 杂耍艺人谁也不挨谁：闪一次，飞刀马上出手一次；闪过的那一下不掉血；没鞋就不闪")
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
	t.begin("SET-01 · 守井人：从上到下连着，每格挡 4 次钩马上出手一次；桶在最下一排，格挡更高、钩更慢")
	var db := U1._db()
	var g := _board(db, LAYOUTS[&"wellkeeper"][0])
	var r: BattleResult = _run(g, _foe(db), 30.0, 7, 4000.0)[0]
	var blocks := r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") > 0).size()
	@warning_ignore("integer_division")
	var want := blocks / Outfits.BLOCKS
	t.check(blocks >= 8, "格挡了 %d 次" % blocks)
	t.eq(_events(r, Outfits.EFFECT_FIRE).size(), want, "钩多出手 %d 次" % want)
	var loose := _board(db, [[Outfits.HOOK, Vector2i(0, 0), 1], [Outfits.BUCKET, Vector2i(3, 1), 0], [Outfits.ROPE, Vector2i(0, 3), 0]])
	var low := _board(db, LAYOUTS[&"wellkeeper"][1])
	var a := U1._spec(loose)
	var b := U1._spec(low)
	var stat := func(spec: CombatantSpec, board: GridInventory, id: StringName, key: StringName) -> float:
		return StatMath.to_float(spec.stats_of(_uid(board, id)).total_of(key))
	t.eq(stat.call(b, low, Outfits.BUCKET, BattleStats.BLOCK) - stat.call(a, loose, Outfits.BUCKET, BattleStats.BLOCK), float(Outfits.BUCKET_BLOCK), "格挡多几点")
	var count := func(board: GridInventory) -> int:
		var res: BattleResult = _run(board, _foe(db, &"warding_charm"), 60.0)[0]
		return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == _uid(board, Outfits.HOOK)).size()
	t.check(count.call(low) < count.call(loose), "钩出手少了：%d → %d" % [count.call(loose), count.call(low)])


static func run_codec(t: TestCase) -> void:
	t.begin("SET-01 · 战斗输入写出再读回，图样的效果还在")
	var db := U1._db()
	for key: StringName in LAYOUTS:
		for on: int in [1, 2]:
			var spec := U1._spec(_board(db, LAYOUTS[key][on - 1]))
			var rules: Array[AbilityRule] = []
			var back := BattleInputCodec.decode(BattleInputCodec.encode(spec, rules, {}), rules)
			t.eq(back.breakers, spec.breakers, "%s 第 %d 种" % [key, on])
			t.eq(back.items.map(func(i: CompiledItem) -> int: return i.rules.size()), spec.items.map(func(i: CompiledItem) -> int: return i.rules.size()), "规则条数一样")
#endregion


#region 文字
static func run_tip(t: TestCase) -> void:
	t.begin("SET-01 · 提示：两种图样都画着，摆成哪种亮哪种；不是这几件的没有")
	var db := U1._db()
	var f := _in_run()
	var bell := ItemInstance.create(f.run.items.get_def(Outfits.BELL))
	var lit := func() -> Array: return Outfits.tip_lines(bell, f.run.board).filter(func(s: String) -> bool: return s.begins_with("[table")).map(func(s: String) -> bool: return s.contains("@grant"))
	t.eq(lit.call(), [false, false], "还没放进背包：都不亮")
	for r: Array in LAYOUTS[&"mourner"][1]:
		f.run.board.place(bell if r[0] == Outfits.BELL else ItemInstance.create(f.run.items.get_def(r[0])), r[1], r[2])
	t.eq(lit.call(), [false, true], "第二种亮着")
	f.run.board.remove(_uid(f.run.board, Outfits.COAT))
	t.eq(lit.call(), [false, false], "少了外套就灭")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	t.eq(Outfits.tip_lines(ItemInstance.create(db.get_def(&"halberd")), null), [] as Array[String], "戟没有")
	for key: StringName in Outfits.SETS:
		for on: int in [1, 2]:
			t.check(not Outfits.says(key, on).contains("%d"), Outfits.says(key, on))
#endregion
