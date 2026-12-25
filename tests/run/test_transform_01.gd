## TRANSFORM-01（docs/plans/2026-12-24-things-that-change.md）：六件会变样的东西各走到变样；差一次不变；放不下就等；进度跟着那一件走
extends RefCounted

const U := preload("res://tests/battle/test_unique_01.gd")
const PREFIX := "user://test_transform_01"
const AT := Vector2i(1, 1)


static func _trial(spec: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	var why := NodeTrial.enter(f, spec)
	if why != "":
		push_error(why)
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## 背包换成四只皮包（6×6 都能放），左上角附近放这一件
static func _hold(f: GameFlow, id: StringName, at: Vector2i = AT) -> ItemInstance:
	f.run.board.clear()
	for bag in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		_put(f, &"bag_leather", bag)
	return _put(f, id, at)


static func _put(f: GameFlow, id: StringName, at: Vector2i) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	if not f.run.board.place(it, at, 0):
		push_error("放不下 %s %s" % [id, at])
	return it


static func _hit(side: int, uid: int, extra: Dictionary = {}) -> BattleEvent:
	var e := BattleEvent.new()
	e.name = BattleEvent.DAMAGE
	e.side = side
	e.payload = {"type": "physical", "source_side": 1 - side, "uid": uid, "amount": StatMath.ONE, "block": 0, "absorbed": 0, "direct": true, "route": DamagePacket.Route.ATTACK, "provokes": true}
	e.payload.merge(extra, true)
	return e


## 当作打完了一场：战斗记录里就这些
static func _fought(run: RunState, lines: Array[BattleEvent], won: bool = true, enemy: String = "raider") -> void:
	var r := BattleResult.new()
	r.log.assign(lines)
	r.winner = 0 if won else 1
	run.events.last_battle = {"content": {"enemy": enemy}, "type": "battle"}
	ItemChangeRun.on_battle(run, r, won)


static func run_catalog(t: TestCase) -> void:
	t.begin("TRANSFORM-01 · 六件普通搜索搜得到，变完的五件搜不到；占格、稀有度照稿；说明留空")
	var db := U._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var want := {&"rusty_sword": [3, 1], &"closed_bud": [1, 1], &"cracked_shield": [4, 1], &"heavy_sack": [4, 1], &"stray_pup": [1, 1], &"blank_book": [2, 1]}
	t.eq(want.keys(), ItemChange.TABLE.keys(), "就这六件")
	for id: StringName in want:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.description], want[id] + [""], String(id))
		t.check(cands.has(id), "%s 搜得到" % id)
	var after := {&"bare_sword": 3, &"open_flower": 4, &"mended_shield": 4, &"grown_dog": 4, &"full_book": 2}
	for id: StringName in after:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.description], [after[id], 3, ""], String(id))
		t.check(not cands.has(id) and d.is_no_random_source(), "%s 搜不到" % id)
	t.eq(db.get_def(&"heavy_sack").weight, 12, "口袋重 12")


static func run_sword(t: TestCase) -> void:
	t.begin("生锈的剑 · 第 60 次命中才变；没打中、别的武器打的、自己挨的不算；编号、词条、经历都还在；同名两件各算各的")
	var f := _trial({"kind": "event"})
	var run := f.run
	var sword := _hold(f, &"rusty_sword")
	var twin := _put(f, &"rusty_sword", Vector2i(3, 1))
	sword.state["story"] = {"from": "search"}
	var lines: Array[BattleEvent] = []
	for _i in 59:
		lines.append(_hit(1, sword.uid))
	lines.append(_hit(1, sword.uid, {"cancelled": true}))
	lines.append(_hit(1, sword.uid, {"route": DamagePacket.Route.REACTION, "direct": false}))
	lines.append(_hit(0, sword.uid))
	lines.append(_hit(1, twin.uid))
	_fought(run, lines)
	t.eq([sword.def.id, ItemChange.count(sword), ItemChange.count(twin)], [&"rusty_sword", 59, 1], "差一次不变，另一把自己数自己的")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(sword.to_dict())), f.items)
	t.eq([ItemChange.count(back), typeof(back.state[ItemChange.KEY])], [59, TYPE_INT], "存读不丢")
	sword.close_run()
	t.eq(ItemChange.count(sword), 59, "回营地还在")
	var uid := sword.uid
	_fought(run, [_hit(1, sword.uid)] as Array[BattleEvent])
	t.eq([sword.def.id, sword.uid, sword.origin, sword.state], [&"bare_sword", uid, AT, {"story": {"from": "search"}}], "第 60 次变了，还是那一件")
	t.eq([run.board.get_item(uid), run.board.cell_uid(AT), twin.def.id], [sword, uid, &"rusty_sword"], "棋盘上就是它，另一把没变")
	t.eq([run.change_news.size(), run.change_news[0]["inst"], (run.change_news[0]["was"] as ItemDef).id], [1, sword, &"rusty_sword"], "等着弹一张")
	_done(f)


static func run_bud(t: TestCase) -> void:
	t.begin("花苞 · 四边都是包里的空格，打完 6 场；旁边有东西、贴着包边的不算；放不下就等，腾出来马上变")
	var f := _trial({"kind": "event"})
	var run := f.run
	var b := run.board
	var bud := _hold(f, &"closed_bud")
	var one: Array[BattleEvent] = [_hit(1, 0)]
	for i in 5:
		_fought(run, one, i % 2 == 0)
	t.eq([bud.def.id, ItemChange.count(bud)], [&"closed_bud", 5], "输赢都算")
	var salt := _put(f, &"salve", AT + Vector2i.RIGHT)
	_fought(run, one)
	t.eq(ItemChange.count(bud), 5, "右边有东西，不算")
	t.check("".join(ItemChange.tip_lines(bud, b)).contains(UiText.t("change.not_alone")), "写着不算数")
	b.remove(salt.uid)
	b.remove(bud.uid)
	b.place(bud, Vector2i.ZERO, 0)
	_fought(run, one)
	t.eq(ItemChange.count(bud), 5, "贴着边，不算")
	b.remove(bud.uid)
	b.place(bud, AT, 0)
	var corners: Array[ItemInstance] = []
	for c in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
		corners.append(_put(f, &"salve", c))
	_fought(run, one)
	t.eq([bud.def.id, ItemChange.done(bud)], [&"closed_bud", true], "够了，四个角都占着，开不了")
	t.check("".join(ItemChange.tip_lines(bud, b)).contains(UiText.t("change.need_room")), "写着腾地方")
	ItemChangeRun.settle(run)
	t.eq(bud.def.id, &"closed_bud", "没腾就一直等")
	b.remove(corners[3].uid)
	run.settle_changes()
	t.eq([bud.def.id, bud.origin, b.cell_uid(Vector2i(2, 2))], [&"open_flower", AT, bud.uid], "腾出右下角，往那边开")
	_done(f)


static func frame_watch(t: TestCase, _root: Window) -> void:
	t.begin("放不下的那件 · 玩家一挪开东西，不用打也不用走，自己就变")
	var f := _trial({"kind": "event"})
	var pup := _hold(f, &"stray_pup", Vector2i(0, 0))
	var a := _put(f, &"salve", Vector2i(1, 0))
	pup.state[ItemChange.KEY] = 8
	t.check(ItemChangeRun.waiting(f.run), "在等")
	f.run.board.remove(a.uid)
	t.eq(pup.def.id, &"stray_pup", "这一下拖放还没收尾，先不动")
	f.run.settle_changes()     # 推迟到这一帧末尾的就是它
	t.eq(pup.def.id, &"grown_dog", "变了")
	_done(f)


static func run_shield(t: TestCase) -> void:
	t.begin("裂了的盾 · 只数自己挡下的，满 300 才变；带进真打的一场，记录里挡下多少就记多少")
	var f := _trial({"kind": "battle"})
	var run := f.run
	var shield := _hold(f, &"cracked_shield")
	var lines: Array[BattleEvent] = [_hit(0, 0, {"block": 299 * StatMath.ONE, "block_uid": shield.uid}), _hit(0, 0, {"block": 50 * StatMath.ONE, "block_uid": shield.uid + 1})]
	_fought(run, lines)
	t.eq([shield.def.id, ItemChange.count(shield)], [&"cracked_shield", 299], "差 1 点")
	_fought(run, [_hit(0, 0, {"block": StatMath.ONE, "block_uid": shield.uid})] as Array[BattleEvent])
	t.eq([shield.def.id, shield.origin], [&"mended_shield", AT], "变了")
	_done(f)
	f = _trial({"kind": "battle"})
	shield = _hold(f, &"cracked_shield")
	var uid := shield.uid
	var seen: Array[BattleResult] = []
	f.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool): seen.append(r))
	f.run.events.start_pending_battle()
	var want := 0
	for e: BattleEvent in seen[0].log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block_uid") == uid:
			want += e.get_int(&"block")
	t.check(want > 0 and ItemChange.count(shield) == StatMath.to_int(want), "真打一场挡下 %d" % StatMath.to_int(want))
	_done(f)


static func run_mended(t: TestCase) -> void:
	t.begin("锔好的盾 · 格挡 9；整个挡住的一下回 1 点耐力，没全挡住的不回")
	var db := U._db()
	for row: Array in [[6.0, true], [12.0, false]]:
		var b := U._board()
		U._put(b, db, &"mended_shield", AT)
		var me := U._spec(b, 200.0, 50.0)
		var foe_b := U._board()
		var foe_sword := U._put(foe_b, db, &"rusty_sword", AT)
		var foe := U._spec(foe_b, 100000.0, 100000.0)
		foe.stats_of(foe_sword.uid).set_base(BattleStats.DAMAGE, StatMath.from_float(row[0]))
		var me_rt := CombatantRuntime.from_spec(me, 0)
		me_rt.resources.change(BattleStats.RES_STAMINA, -40 * StatMath.ONE, &"test")
		var was := me_rt.resources.current(BattleStats.RES_STAMINA)
		var ctx := BattleContext.create(me_rt, CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())
		var r := BattleSim.run_context(ctx, 5.5)
		var hits: Array = r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0)
		var got := StatMath.to_int(me_rt.resources.current(BattleStats.RES_STAMINA) - was)
		t.eq([hits.size() >= 4, got], [true, hits.size() if row[1] else 0], "每下 %d：挨了 %d 下，回了 %d" % [row[0], hits.size(), got])


static func run_first_crit(t: TestCase) -> void:
	t.begin("露出刃的剑 · 伤害是生锈时的 1.6 倍；每场头一击必暴，第二下照常")
	var db := U._db()
	var b := U._board()
	var sword := U._put(b, db, &"bare_sword", AT)
	var spec := U._spec(b, 200.0, 500.0)
	t.eq([db.get_def(&"rusty_sword").combat.base_stats["damage"], db.get_def(&"bare_sword").combat.base_stats["damage"]], [12, 19.2], "12 → 19.2")
	var second := 0
	for n in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + n
		var r := BattleSim.run(spec, U._dummy(), rng, 3.5)
		var crits: Array = r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == sword.uid).map(func(e: BattleEvent) -> bool: return bool(e.payload["crit"]))
		t.check(crits.size() >= 2 and crits[0], "第 %d 场头一击暴了" % n)
		second += int(crits[1])
	t.check(second < 10, "第二下照常掷：20 场里 %d 次" % second)


static func run_sack(t: TestCase) -> void:
	t.begin("口袋 · 第 40 步解开：三件稀有掉在脚下，弹「获得」，口袋没了；39 步不开；读档重来开出一样的；放在地上不算步")
	var got: Array = []
	for _i in 2:
		var f := _trial({"kind": "event"})
		var run := f.run
		run.events.pending = {}
		var sack := _hold(f, &"heavy_sack")
		run.board.remove(sack.uid)
		sack.uid = 777001     # 两次用同一只
		run.board.place(sack, AT, 0)
		sack.state[ItemChange.KEY] = 38
		var there := MapNavigator.resolve_step(run.map, run.travel.current_id, NodeTrial.SPAWN)
		var far := 1 + there.passes_through.size()
		sack.state[ItemChange.KEY] = 39 - far
		t.check(run.step_to(there.to_id), "走一步")
		t.eq([ItemChange.count(sack), run.board.has_item(sack.uid)], [39, true], "39 步，还没开")
		var before := run.storage.items().size()
		t.check(run.step_to(NodeTrial.TARGET), "再走一步")
		t.check(not run.board.has_item(sack.uid), "口袋没了")
		var gifts: Array = run.change_news[0]["gifts"]
		t.eq([gifts.size(), gifts.all(func(it: ItemInstance) -> bool: return it.def.rarity == 2 and not it.def.is_no_random_source()), run.change_news[0]["inst"]], [3, true, null], "三件稀有")
		t.check(gifts.all(func(it: ItemInstance) -> bool: return run.storage.has_item(it.uid)), "都在脚下（原来有 %d 件）" % before)
		got.append(gifts.map(func(it: ItemInstance) -> StringName: return it.def.id))
		_done(f)
	t.eq(got[0], got[1], "同一局同一只，开出来一样：%s" % [got[0]])


static func run_pup(t: TestCase) -> void:
	t.begin("小狗 · 挨着食物打赢 8 场；打输、没挨着的不算；变完占 2×2")
	var f := _trial({"kind": "event"})
	var run := f.run
	var pup := _hold(f, &"stray_pup", Vector2i(3, 1))
	var one: Array[BattleEvent] = [_hit(1, 0)]
	_fought(run, one)
	t.eq(ItemChange.count(pup), 0, "没有食物")
	t.check("".join(ItemChange.tip_lines(pup, run.board)).contains(UiText.t("change.not_fed")), "写着不算数")
	_put(f, &"ration", Vector2i(2, 1))
	_fought(run, one, false)
	t.eq(ItemChange.count(pup), 0, "打输不算")
	for _i in 7:
		_fought(run, one)
	t.eq([pup.def.id, ItemChange.count(pup)], [&"stray_pup", 7], "差一场")
	_fought(run, one)
	t.eq([pup.def.id, pup.def.cell_count(), pup.origin], [&"grown_dog", 4, Vector2i(3, 1)], "变了")
	_done(f)


static func run_book(t: TestCase) -> void:
	t.begin("册子 · 12 种不同的敌人写满，同一种只记一次，输了也算遇到；记过的敌人多打 4%，写满 12%；没记过的不加；写满后不再记；清单跟着存档")
	var f := _trial({"kind": "battle", "id": "raider"})
	var run := f.run
	var pending := run.events.pending_battle.duplicate(true)
	var foe := String((pending["content"] as Dictionary)["enemy"])
	var book := _hold(f, &"blank_book")
	var sword := _put(f, &"rusty_sword", Vector2i(2, 0))
	var amp := func() -> int:
		var out := 0
		for a: DamageAmp in run.compile_player(true).amps:
			if a.id == &"item_book":
				out += a.bonus
		return out
	t.eq(amp.call(), 0, "还没记过")
	_fought(run, [], false, foe)
	_fought(run, [], true, foe)
	t.eq([ItemChange.foes_of(book), amp.call()], [[foe], StatMath.from_float(0.04)], "记下 %s，多打 4%%" % foe)
	for i in 10:
		_fought(run, [], true, "foe_%d" % i)
	t.eq([book.def.id, ItemChange.count(book)], [&"blank_book", 11], "差一种")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(book.to_dict())), f.items)
	t.eq(ItemChange.foes_of(back), ItemChange.foes_of(book), "清单跟着存档")
	_fought(run, [], true, "last")
	t.eq([book.def.id, amp.call()], [&"full_book", StatMath.from_float(0.12)], "写满，12%")
	_fought(run, [], true, "thirteenth")
	t.eq(ItemChange.foes_of(book).size(), 12, "写满后不再记")
	run.events.start_pending_battle()
	var me: CombatantSpec = run.events.last_battle["player"]
	t.eq(me.amps.filter(func(a: DamageAmp) -> bool: return a.id == &"item_book").size(), 1, "真打的那场也加")
	t.check(sword != null and run.events.fight_foe == "", "打完放下")
	_done(f)


static func run_sealed(t: TestCase) -> void:
	t.begin("托付 · 封进托付格的不再记数、不变样，做到的数还在；读坏了的当没做过")
	var f := _trial({"kind": "event"})
	var sword := _hold(f, &"rusty_sword")
	sword.state[ItemChange.KEY] = 59
	var safe := SafeModule.of(f.run)
	safe.sealed[sword.uid] = true
	_fought(f.run, [_hit(1, sword.uid)] as Array[BattleEvent])
	t.eq([sword.def.id, ItemChange.count(sword)], [&"rusty_sword", 59], "封着，不动")
	_done(f)
	for bad: Variant in ["x", -3, [], null]:
		var st := {ItemChange.KEY: bad, ItemChange.FOES_KEY: bad}
		ItemChange.normalize_state(st)
		t.eq(st, {}, "坏值拿掉 %s" % [bad])
	var st2 := {ItemChange.KEY: 7.0, ItemChange.FOES_KEY: ["a", "a", 3, ""]}
	ItemChange.normalize_state(st2)
	t.eq(st2, {ItemChange.KEY: 7, ItemChange.FOES_KEY: ["a"]}, "还原")


static func run_vows(t: TestCase) -> void:
	t.begin("守着规矩出征：自己变样的东西不丢 —— 定了不动照样变；一样一件时已经有成品的先不变，种子先留着")
	var db := U._db()
	for id: StringName in ItemChange.TABLE:
		if id == ItemChange.SACK:
			continue
		var to := db.get_def(ItemChange.TABLE[id]["to"])
		for rule: StringName in [BoardVow.STILL, BoardVow.EACH_ONCE]:
			for corner in 2:
				var g := GridInventory.new(Vector2i(8, 8), 0, false)
				g.vow = BoardVow.new(rule)
				var it := ItemInstance.create(db.get_def(id))
				g.place(it, (g.size - it.def.shape.size_rotated(0)) * corner)
				if rule == BoardVow.EACH_ONCE:
					var twin := ItemInstance.create(to)
					t.check(g.try_add(twin, true), "%s 先有一件" % to.id)
				var turned := ItemChange.change(g, it, to)
				t.eq([turned, g.get_item(it.uid), it.def.id], [rule == BoardVow.STILL, it, to.id if rule == BoardVow.STILL else id], "%s %s 角 %d" % [id, rule, corner])
				if turned:
					t.check(g.vow.may_place(g, it, it.origin, it.rotation), "新位置就是定下的位置")
	var bed := GridInventory.new(Vector2i(8, 8), 0, false)
	bed.vow = BoardVow.new(BoardVow.EACH_ONCE)
	var crop := U._put(bed, db, &"big_pumpkin", Vector2i.ZERO)
	var seed_ := U._put(bed, db, &"iron_spear", Vector2i(5, 0))
	t.eq(GardenerSeeds._spot(bed, crop.def, seed_), {}, "已经有这种作物：种子先留着")
	bed.remove(crop.uid)
	t.check(not GardenerSeeds._spot(bed, crop.def, seed_).is_empty(), "拿走以后长得回来")
	# 自己挪了地方的：拿起来照样放得回去
	var box := GridInventory.new(Vector2i(8, 8), 0, true)
	box.vow = BoardVow.new(BoardVow.STILL)
	var bag := ItemInstance.create(db.get_def(&"bag_leather"))
	box.place(bag, Vector2i(3, 3), 2)     # 倒着放：往左长
	FungusBag.seed_state(bag)
	var ring := U._put(box, db, Cursed.RING, Vector2i(3, 3))
	t.check(FungusBag.grow(box, bag) and bag.origin != Vector2i(3, 3), "菌袋往左长了一格")
	t.check(box.shift(ring.uid, Vector2i(1, 0)), "戒指自己挪了一格")
	t.check(box.vow.may_place(box, ring, ring.origin, ring.rotation), "戒指放得回现在这格")
	var held := box.detach_bag(bag.uid)
	t.check(box.attach_bag(held, bag.origin, bag.rotation) and box.has_item(ring.uid), "菌袋连里面的一起拿起来，放得回去")
