## THROW-01：回旋刃、拴绳鱼叉、投石索、三把小斧、扔包 —— 扔出去以后那几格算空，回来恢复；打完一件不少
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const W1 := preload("res://tests/battle/test_weapon_habits.gd")
const NEW: Array[StringName] = [&"returning_blade", &"fish_spear", &"sling_stones", &"juggling_axes", &"last_resort"]


static func _phase(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, Throws.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


static func _times(list: Array) -> Array:
	return list.map(func(e: BattleEvent) -> float: return W1._sec(e.time))


static func _stat(spec: CombatantSpec, uid: int, key: StringName) -> float:
	return StatMath.to_float(spec.item_of(uid).stats.total_of(key))


## 停在 [param sec] 秒：我方那一刻的样子
static func _at(me: CombatantSpec, sec: float) -> CombatantRuntime:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(me, U1._dummy(), rng, sec).final_sides[0]


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("THROW-01 · 五件都在：格数、稀有度、重量、材质，说明留空，搜得到")
	var db := U1._db()
	var want := {&"returning_blade": [3, 2, 3, "wood"], &"fish_spear": [4, 2, 6, "metal"], &"sling_stones": [2, 1, 1, "cloth"], &"juggling_axes": [1, 3, 2, "metal"], &"last_resort": [1, 2, 1, "cloth"]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	for id in NEW:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.weight, d.material, d.description], want[id] + [""], "%s 照稿" % id)
		t.check(not d.is_no_random_source() and cands.has(id), "%s 搜得到" % id)
	var box: GridInventory = LootPacker.pack([&"juggling_axes"] as Array[StringName], Vector2i(4, 4), db)["board"]
	t.eq(box.items().size(), 3, "三把小斧搜到一次是三把")
#endregion


#region 各打一场
static func run_blade(t: TestCase) -> void:
	t.begin("回旋刃：扔出去 1.5 秒后回来再打一下，伤害减半；回来以后才开始冷却")
	var db := U1._db()
	var spec := W1._steady(W1._kit(db, [[&"returning_blade", Vector2i(2, 2)]]))
	var r := U1._fight(spec, U1._dummy(), 12.0)
	var uid := W1._uid(spec, &"returning_blade")
	var dmg := roundi(_stat(spec, uid, BattleStats.DAMAGE))
	var cd: float = (spec.item_of(uid).rules[0].cadence as CooldownCadence).seconds
	var hits := W1._hits(r)
	t.eq(hits.slice(0, 3), [[cd, dmg], [cd + 1.5, roundi(dmg * 0.5)], [cd * 2 + 1.5, dmg]], "先打、回来打一半、再等满一轮")
	t.eq(_times(_phase(r, Throws.BACK)).slice(0, 2), [cd + 1.5, cd * 2 + 3.0], "回来的时刻")


static func run_thrown_gone(t: TestCase) -> void:
	t.begin("110 · 开战那一刻从背包里吃掉要扔的那把（【玉石俱焚】）：这一场照样扔")
	var db := U1._db()
	var fight := func(eaten: bool) -> Array:
		var board := U1._board()
		U1._put(board, db, &"returning_blade", Vector2i(2, 2), 0)
		var spec := W1._steady(U1._spec(board, 100000.0, 1000.0, 100.0))
		if eaten:
			board.remove(W1._uid(spec, &"returning_blade"))
		return _times(_phase(U1._fight(spec, U1._dummy(), 12.0), Throws.BACK))
	var kept: Array = fight.call(false)
	t.check(kept.size() > 1, "平时扔得回来")
	t.eq(fight.call(true), kept, "吃掉以后回来的时刻不变")


static func run_spear(t: TestCase) -> void:
	t.begin("拴绳鱼叉：2 秒后拉回来，对手最快就绪的武器推迟 0.3 秒")
	var db := U1._db()
	var spec := W1._steady(W1._kit(db, [[&"fish_spear", Vector2i(2, 1)]]))
	var foe := W1._kit(db, [[&"toll_pike", Vector2i(2, 1)]])
	var r := U1._fight(spec, foe, 12.0)
	var backs := _phase(r, Throws.BACK)
	var late := W1._phase(r, WeaponHabits.DELAY)
	t.check(backs.size() >= 2, "回来过 %d 次" % backs.size())
	t.eq(_times(late), _times(backs), "每次回来推一下")
	t.eq(late.map(func(e: BattleEvent) -> float: return W1._sec(e.get_int(&"fp"))).min(), 0.3, "推 0.3 秒")
	t.eq(_times(backs)[0] - _times(_phase(r, Throws.OUT))[0], 2.0, "飞 2 秒")


static func run_sling(t: TestCase) -> void:
	t.begin("投石索：先扔挨着的里最重的，伤害 = 重量 × 倍数；没挨着的不扔，扔完就停、不耗耐力；材料都还在")
	var db := U1._db()
	var board := U1._board()
	U1._put(board, db, &"sling_stones", Vector2i(3, 2))
	var heavy := U1._put(board, db, &"dense_basalt", Vector2i(4, 2))
	var light := U1._put(board, db, &"flint", Vector2i(2, 2))
	U1._put(board, db, &"gravestone_shard", Vector2i(7, 5))
	U1._put(board, db, &"rope_coil", Vector2i(3, 1))
	var before := board.items().size()
	var spec := W1._steady(U1._spec(board, 100000.0, 1000.0, 0.0))
	var per := ThrowOut.of_rules(spec.item_of(W1._uid(spec, &"sling_stones")).rules).per_weight
	var r := U1._fight(spec, U1._dummy(), 20.0)
	t.eq(_phase(r, Throws.OUT).map(func(e: BattleEvent) -> int: return e.get_int(&"target")), [heavy.uid, light.uid], "先重后轻，隔着的和绳子不扔")
	t.eq(W1._hits(r).map(func(h: Array) -> int: return h[1]), [roundi(ItemWeight.of_in(heavy, board) * per), roundi(ItemWeight.of_in(light, board) * per)], "伤害 = 重量 × %s" % per)
	t.eq(W1._fires(r, spec, &"sling_stones").size(), 2, "扔完就不再出手")
	t.eq(_phase(r, Throws.BACK).size(), 0, "这一场不回来")
	t.eq([board.items().size(), board.has_item(heavy.uid), board.has_item(light.uid)], [before, true, true], "打完一份不少")
	var bare := U1._fight(W1._kit(db, [[&"sling_stones", Vector2i(3, 2)]]), U1._dummy(), 10.0)
	t.eq([W1._hits(bare).size(), U1._count(bare, BattleEvent.ITEM_FIRED, 0)], [0, 0], "手边没有石料：不扔")


static func run_axes(t: TestCase) -> void:
	t.begin("三把小斧：轮流扔，天上已经有两把时下一把伤害 +50%；只带一把没有")
	var db := U1._db()
	var spec := W1._steady(W1._kit(db, [[&"juggling_axes", Vector2i(1, 1)], [&"juggling_axes", Vector2i(3, 1)], [&"juggling_axes", Vector2i(5, 1)]]))
	var r := U1._fight(spec, U1._dummy(), 14.0)
	var dmg := roundi(_stat(spec, W1._uid(spec, &"juggling_axes"), BattleStats.DAMAGE))
	var air := {}
	var ok := true
	var boosted := 0
	var hits: Array = []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			var raw := StatMath.to_float(e.get_int(&"raw"))
			var want := dmg * 1.5 if air.size() >= 2 else float(dmg)
			ok = ok and is_equal_approx(raw, want)
			boosted += 1 if air.size() >= 2 else 0
			hits.append(W1._sec(e.time))
		elif e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == Throws.EFFECT:
			if e.payload["phase"] == Throws.OUT:
				air[e.get_int(&"target")] = true
			else:
				air.erase(e.get_int(&"target"))
	t.check(ok and boosted >= 3, "天上两把以上才加（%d 下加过，共 %d 下）" % [boosted, hits.size()])
	t.check(range(1, 6).all(func(i: int) -> bool: return hits[i] > hits[i - 1]), "一把接一把，不同时出手：%s" % [hits.slice(0, 6)])
	var one := W1._steady(W1._kit(db, [[&"juggling_axes", Vector2i(1, 1)]]))
	t.check(W1._hits(U1._fight(one, U1._dummy(), 12.0)).all(func(h: Array) -> bool: return h[1] == dmg), "只有一把：没有加成")


static func run_pack(t: TestCase) -> void:
	t.begin("扔包：生命低于三成时把整场没动过的最重一件扔出去，每场一次；那件的效果这一场没了，打完还在")
	var db := U1._db()
	var board := U1._board()
	var pack := U1._put(board, db, &"last_resort", Vector2i(0, 0))
	var log_ := U1._put(board, db, &"oak_log", Vector2i(2, 0))
	var coat := U1._put(board, db, &"plate_cuirass", Vector2i(4, 0))
	U1._put(board, db, &"warhammer", Vector2i(0, 3), 1)
	t.check(pack != null and log_ != null and coat != null, "摆得下")
	var spec := U1._spec(board, 120.0, 1000.0, 100.0)
	var foe := W1._kit(db, [[&"steel_broadsword", Vector2i(0, 0)], [&"steel_broadsword", Vector2i(3, 0)]])
	var r := U1._fight(spec, foe, 60.0)
	var outs := _phase(r, Throws.OUT)
	t.eq(outs.size(), 1, "只扔一次")
	if outs.is_empty():
		return
	var idle := spec.throws.weights.keys().filter(func(u: int) -> bool: return u != pack.uid and W1._fires(r, spec, board.get_item(u).def.id).is_empty())
	idle.sort_custom(func(a: int, b: int) -> bool: return int(spec.throws.weights[a]) > int(spec.throws.weights[b]) or (int(spec.throws.weights[a]) == int(spec.throws.weights[b]) and a < b))
	var gone: int = (outs[0] as BattleEvent).get_int(&"target")
	t.eq(gone, idle[0], "没动过的里最重的：%s" % board.get_item(gone).def.id)
	var per := ThrowOut.of_rules(spec.item_of(pack.uid).rules).per_weight
	t.check(W1._hits(r).has([W1._sec((outs[0] as BattleEvent).time), roundi(int(spec.throws.weights[gone]) * per)]), "伤害 = 重量 × %s" % per)
	t.eq(board.items().size(), 4, "打完还在")
#endregion


#region 格子空出来
static func run_empty_cells(t: TestCase) -> void:
	t.begin("扔出去的时候格子算空：留白扣多回耐，羊角弓加伤，断弦不再管它；回来都恢复")
	var db := U1._db()
	var board := U1._board()
	var blade := U1._put(board, db, &"returning_blade", Vector2i(3, 2))
	var clasp := U1._put(board, db, &"blank_clasp", Vector2i(2, 2))
	var bow := U1._put(board, db, &"ram_horn_bow", Vector2i(0, 3))
	var spec := U1._spec(board, 100000.0, 1000.0, 10.0)
	t.check(bow != null and spec.throws != null, "摆得下，带着差额表")
	var gone := spec.throws.row([blade.uid] as Array[int])
	var lone := U1._board()
	for pair: Array in [[&"blank_clasp", Vector2i(2, 2)], [&"ram_horn_bow", Vector2i(0, 3)]]:
		U1._put(lone, db, pair[0], pair[1])
	var bare := U1._spec(lone, 100000.0, 1000.0, 10.0)
	for pair: Array in [[clasp.uid, &"blank_clasp", BattleStats.REGEN_STAMINA], [bow.uid, &"ram_horn_bow", BattleStats.DAMAGE]]:
		var set_ := spec.item_of(pair[0]).stats.clone()
		Throws._add(set_, (gone["items"] as Dictionary).get(pair[0], {}), 1)
		var want := _stat(bare, W1._uid(bare, pair[1]), pair[2])
		t.eq(StatMath.to_float(set_.total_of(pair[2])), want, "%s 和旁边真空着时一样（%s）" % [pair[1], want])
		t.check(want > _stat(spec, pair[0], pair[2]), "%s 比旁边占着时多" % pair[1])
	t.eq(spec.throws.row([] as Array[int])["items"], {}, "都在时没有差额")


static func run_round_trip(t: TestCase) -> void:
	t.begin("真打：飞着的时候合计变，回来一分不差；它自己停手，别的武器照常")
	var db := U1._db()
	var kit := [[&"returning_blade", Vector2i(3, 2)], [&"blank_clasp", Vector2i(2, 2)], [&"round_shield", Vector2i(5, 2)], [&"juggling_axes", Vector2i(3, 1)], [&"longsword", Vector2i(0, 0)]]
	var spec := W1._kit(db, kit)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(U1._dummy(), 1), RandomNumberGenerator.new())
	var me := ctx.sides[0]
	var was := _shape(me)
	var blade := W1._uid(spec, &"returning_blade")
	var axe := W1._uid(spec, &"juggling_axes")
	var rc := RuleContext.create(ctx, me, me.rules.filter(func(x: RuleRuntime) -> bool: return x.source_uid == blade)[0])
	me.throws.throw_away(rc, blade, StatMath.ONE)
	var one := _shape(me)
	t.check(one != was and me.throws.is_out(blade) and not me.throws.is_out(axe), "扔出一把：合计变了")
	Throws.aside(me, func() -> void: t.eq(_shape(me), was, "母鹫、编目的人动手之前先当全在"))
	t.eq(_shape(me), one, "办完照旧少着那一把")
	me.throws.throw_away(rc, axe, 2 * StatMath.ONE)
	ctx.now = StatMath.ONE
	Throws.resolve_due(ctx)
	t.check(not me.throws.is_out(blade) and me.throws.is_out(axe), "先回来一把")
	ctx.now = 2 * StatMath.ONE
	Throws.resolve_due(ctx)
	t.eq(_shape(me), was, "都回来了：和扔之前一分不差")


## 这一方摆法带来的全部数：单位级合计、每件的属性、格挡层、连着谁
static func _shape(who: CombatantRuntime) -> Dictionary:
	var items := {}
	for uid: int in who.item_base:
		items[uid] = _nonzero(who.item_base[uid])
	return {"base": _nonzero(who.base), "items": items, "blocks": who.block_layers.duplicate(true), "links": who.item_links.duplicate(true), "breakers": who.breakers.duplicate(true)}


static func _nonzero(set_: StatSet) -> Dictionary:
	var out := {}
	for key: StringName in set_.keys():
		if set_.total_of(key) != BattleStats.default_base(key):
			out[key] = set_.total_of(key)
	return out


static func run_lamp(t: TestCase) -> void:
	t.begin("矿灯头顶压着回旋刃：扔出去才亮，回来就熄")
	var db := U1._db()
	var spec := W1._kit(db, [[&"returning_blade", Vector2i(3, 2)], [&"miners_lamp", Vector2i(3, 4)]])
	var lamp := spec.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"miners_lamp")[0] as ItemInstance
	t.check(spec.item_of(lamp.uid) == null, "平时熄着，不参战")
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(U1._dummy(), 1), RandomNumberGenerator.new())
	var me := ctx.sides[0]
	var blade := W1._uid(spec, &"returning_blade")
	t.check(me.throws.is_out(lamp.uid), "开战时停着")
	me.throws.throw_away(RuleContext.create(ctx, me, me.rules[0]), blade, StatMath.ONE)
	t.check(not me.throws.is_out(lamp.uid), "头顶空了：亮")
	ctx.now = StatMath.ONE
	Throws.resolve_due(ctx)
	t.check(me.throws.is_out(lamp.uid), "回来：熄")
#endregion


#region 诊断包、提示、战报
static func run_diag(t: TestCase) -> void:
	t.begin("诊断包打完补一笔，重跑和当时一致；没带会扔的字节不变")
	var db := U1._db()
	var spec := W1._kit(db, [[&"returning_blade", Vector2i(3, 2)], [&"blank_clasp", Vector2i(2, 2)], [&"sling_stones", Vector2i(0, 0)], [&"flint", Vector2i(1, 0)], [&"last_resort", Vector2i(7, 5)]], 400.0, 20.0, 3.0)
	var foe := W1._kit(db, [[&"steel_broadsword", Vector2i(0, 0)]], 900.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pack := BattleDiagPack.capture(spec, foe, rng, 30.0, null)
	var r := BattleSim.run(spec, foe, rng, 30.0)
	pack.learn(spec, foe)
	t.eq(BattleDiagPack.summary(pack.rerun()), BattleDiagPack.summary(r), "重跑一致")
	t.check(not BattleInputCodec.encode(foe, [] as Array[AbilityRule], {}).has("throws"), "没带的不写")


static func run_texts(t: TestCase) -> void:
	t.begin("提示写清扔几秒、回来怎样；战报写谁扔了什么；中英文都在")
	var db := U1._db()
	for id in NEW:
		var fx := ThrowOut.of_rules(db.get_def(id).combat.rules)
		for loc: String in ["zh", "en"]:
			UiText.lang = loc
			var line := fx.describe()
			t.check(line != "" and not line.contains("%") or line.contains("%") and not line.contains("%s") and not line.contains("%d") and not line.contains("fx."), "%s %s：%s" % [id, loc, line])
	UiText.lang = "zh"
#endregion
