## ASTRO-MORE-01 占星师的借星、合相（docs/plans/2026-12-17-astrologer-mutations.md）：借得到盘外那件和借不到各一次；
## 合相横排竖排都算、斜着不算；同线那一次追加只有一回；改信停用、恢复无信接着算；没选时编译结果不变
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Bags := preload("res://tests/run/test_star_opening.gd")
const PREFIX := "astro_more_01"
const ONE := StatMath.ONE


## 【构造】占星师的一局，棋盘换成：星轨仪在左上（4×2），右边、下面各接一个普通包
static func _start(t: TestCase, cards: Array[StringName]) -> RunState:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 7)
	t.not_null(run, "开局")
	f.pick_spawn(run.map.entry_ids[0])
	run.character_id = &"astrologer"
	LevelModule.of(run).paused = false
	for id in cards:
		LevelModule.of(run).taken[String(id)] = 1
	_clear(run)
	return run


static func _clear(run: RunState, turned: int = 0) -> ItemInstance:
	run.board = GridInventory.new(Vector2i(10, 8), 1, true)
	var chart := ItemInstance.create(run.items.get_def(&"star_ruler"))
	run.board.place(chart, Vector2i.ZERO, turned)
	chart.set_pinned(true, true)
	if turned == 0:
		run.board.place(Bags._bag(5, 6), Vector2i(4, 0))
		run.board.place(Bags._bag(4, 4), Vector2i(0, 2))
	else:
		run.board.place(Bags._bag(2, 4), Vector2i(0, 4))
	return chart


static func _put(t: TestCase, run: RunState, id: StringName, at: Vector2i, rot: int = 0) -> int:
	var it := ItemInstance.create(run.items.get_def(id))
	t.check(run.board.place(it, at, rot), "%s 放在 %s" % [id, at])
	return it.uid


static func _end(run: RunState) -> void:
	run.dispose()
	Support.cleanup(PREFIX)


static func _armor(spec: CombatantSpec) -> int:
	return spec.baseline.total_of(BattleStats.MAX_ARMOR)


static func _amp(spec: CombatantSpec, id: StringName) -> DamageAmp:
	for a in spec.amps:
		if a.id == id:
			return a
	return null


static func run_borrow_out(t: TestCase) -> void:
	t.begin("借星 · 借到盘外紧挨线尾的一件，四种元素各给一种增益")
	var run := _start(t, [StarColumns.BORROW])
	var last := 0
	for row in [[&"shortsword", "D"], [&"steam_vent", "C"], [&"bandage", "B"], [&"round_shield", "A"]]:
		if last > 0:
			run.board.remove(last)
		LevelModule.of(run).taken[String(StarColumns.BORROW)] = 0
		last = _put(t, run, row[0], Vector2i(4, 0))
		var plain := run.compile_player(true)
		LevelModule.of(run).taken[String(StarColumns.BORROW)] = 1
		var spec := run.compile_player(true)
		var got := StarColumns.borrowed(run)
		t.eq([got["uid"], got["letter"], got["plate"] > 0], [last, row[1], true], "借到盘外的 %s" % row[0])
		var gain := [_armor(spec) - _armor(plain), (spec.role as AstrologerBattle).guide_haste if spec.role != null else 0,
			(spec.role as AstrologerBattle).first_heal if spec.role != null else 0, _amp(spec, StarColumns.BORROW) != null]
		t.eq(gain, [StatMath.mul(plain.max_hp, StatMath.from_percent(5)) if row[1] == "A" else 0, 25 if row[1] == "D" else 0,
			25 if row[1] == "B" else 0, row[1] == "C"], "%s 只给自己那一种" % row[1])
		t.check(StarColumns.element_name(row[1]) in LevelModule.of(run).card_text(StarColumns.BORROW), "牌面写着借到什么")

	t.begin("借星 · 借来的那件接进配方")
	_put(t, run, &"whetstone", Vector2i(0, 0))
	_put(t, run, &"whetstone", Vector2i(1, 0))
	var with := _armor(run.compile_player(true))
	LevelModule.of(run).taken[String(StarColumns.BORROW)] = 0
	var without := run.compile_player(true)
	t.eq(with - _armor(without), 4 * ONE + StatMath.mul(without.max_hp, StatMath.from_percent(5)), "两块磨刀石多接一面盾：+4，再加自己的 5%")
	_end(run)


static func run_borrow_in(t: TestCase) -> void:
	t.begin("借星 · 借不到：读棋盘上从上到下、从左到右第一件，只给增益")
	var run := _start(t, [StarColumns.BORROW])
	t.eq(StarColumns.borrowed(run), {}, "空棋盘：休眠")
	t.eq(LevelModule.of(run).card_text(StarColumns.BORROW).contains(UiText.t("astro.borrow_none")), true, "牌面说清楚")
	_put(t, run, &"bandage", Vector2i(2, 3))
	var vent := _put(t, run, &"steam_vent", Vector2i(6, 1))
	var salve := _put(t, run, &"salve", Vector2i(7, 1))
	var got := StarColumns.borrowed(run)
	t.eq([got["uid"], got["letter"], got["plate"]], [vent, "C", 0], "先看行，再看列")
	t.eq(StarColumns.tail(run, run.board.bags()[0].uid), [], "没有接进线里")
	run.board.remove(vent)
	t.eq(StarColumns.borrowed(run)["uid"], salve, "拿走以后换下一件")

	t.begin("借星 · 星轨仪转过去，线尾跟着转")
	var chart := _clear(run, 1)
	var line: Array = StarColumns.lines(run, chart)[0]
	var beyond: Vector2i = line[-1] + (line[-1] - line[-2])
	t.eq([line[-1] - line[-2], run.board.bag_at(beyond) == chart.uid], [Vector2i.DOWN, false], "线朝下，再下一格在盘外")
	t.eq(StarColumns.borrowed(run), {}, "空着")
	var uid := _put(t, run, &"bandage", beyond)
	t.eq([StarColumns.borrowed(run)["uid"], StarColumns.borrowed(run)["plate"]], [uid, chart.uid], "借到下面那件")
	_end(run)


static func run_join(t: TestCase) -> void:
	t.begin("合相 · 横排竖排都算，斜着不算")
	var run := _start(t, [])
	var stone := _put(t, run, &"whetstone", Vector2i(4, 4), 1)
	var sword := _put(t, run, &"shortsword", Vector2i(6, 2))
	var salve := _put(t, run, &"salve", Vector2i(7, 4))
	var base := run.compile_player(true).item_of(sword).stats.total_of(BattleStats.DAMAGE)
	LevelModule.of(run).taken[String(StarColumns.JOIN)] = 1
	t.eq(StarColumns.joined(run), [{"uid": sword, "stat": BattleStats.DAMAGE, "line": false}], "地、风、水横着排：中间是剑")
	var spec := run.compile_player(true)
	t.eq([spec.item_of(sword).stats.total_of(BattleStats.DAMAGE), _amp(spec, StarColumns.JOIN)], [base + StatMath.from_float(1.6), null], "短剑本身 8 → 9.6（磨刀石贴着加的 1 照旧另加），不在线上没有追加")
	run.board.remove(salve)
	salve = _put(t, run, &"salve", Vector2i(7, 3))
	t.eq(StarColumns.joined(run), [], "药挪高一格，和磨刀石不在一行：不算")
	run.board.remove(salve)
	salve = _put(t, run, &"salve", Vector2i(7, 5))
	t.eq(StarColumns.joined(run), [], "斜着挨：不算")
	run.board.remove(salve)
	var other := _put(t, run, &"knife", Vector2i(7, 4))
	t.eq(StarColumns.joined(run), [], "两件同色：不算")
	for uid in [stone, sword, other]:
		run.board.remove(uid)

	_put(t, run, &"steam_vent", Vector2i(5, 1))
	var mid := _put(t, run, &"salve", Vector2i(5, 2))
	_put(t, run, &"knife", Vector2i(5, 3))
	t.eq(StarColumns.joined(run), [{"uid": mid, "stat": StarColumns.HEAL, "line": false}], "火、水、风竖着排：中间是药")
	t.eq(_heal_of(run.compile_player(true).item_of(mid)).amount, 54.0, "伤药 45 → 54")
	t.eq(_heal_of_def(run, &"salve").amount, 45.0, "道具定义没被改")

	t.begin("合相 · 盾按整数加，磨刀石这类没有主属性的不算")
	_clear(run)
	_put(t, run, &"salve", Vector2i(4, 0))
	var shield := _put(t, run, &"round_shield", Vector2i(5, 0))
	_put(t, run, &"knife", Vector2i(7, 0))
	t.eq(run.compile_player(true).item_of(shield).stats.total_of(BattleStats.BLOCK), 6 * ONE, "圆盾 5 → 6")
	_clear(run)
	_put(t, run, &"salve", Vector2i(4, 0))
	_put(t, run, &"whetstone", Vector2i(5, 0))
	_put(t, run, &"knife", Vector2i(6, 0))
	t.eq(StarColumns.joined(run), [], "中间是磨刀石")
	t.check(UiText.t("astro.join_apart") in LevelModule.of(run).card_text(StarColumns.JOIN), "颜色够了：说没排成")
	_clear(run)
	_put(t, run, &"salve", Vector2i(4, 0))
	var lack := LevelModule.of(run).card_text(StarColumns.JOIN)
	t.check(not UiText.t("astro.join_apart") in lack and StarColumns.element_name("C") in lack, "颜色不够：写缺哪几种")
	_end(run)


static func _heal_of(item: CompiledItem) -> ChangeResource:
	return item.rules[0].effects[0] as ChangeResource


static func _heal_of_def(run: RunState, id: StringName) -> ChangeResource:
	return run.items.get_def(id).combat.rules[0].effects[0] as ChangeResource


## 【构造】线上：药、横放的剑或伤药在中间
static func _ring(spec: CombatantSpec) -> BattleContext:
	var foe := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(5000)))
	return BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())


static func _hit(ctx: BattleContext, uid: int, auto := true) -> float:
	var p := DamagePacket.create(DamageTypes.PHYSICAL, 100 * ONE, ctx.sides[1], 0, uid, DamagePacket.Route.ATTACK)
	p.auto_weapon = auto
	return StatMath.to_float(DamageResolver.resolve(ctx, p))


static func run_line(t: TestCase) -> void:
	t.begin("合相 · 三件同在一条线上，首次生效再加 50%，只有一回")
	var run := _start(t, [StarColumns.JOIN])
	_put(t, run, &"steam_vent", Vector2i(0, 0))
	var knife := _put(t, run, &"knife", Vector2i(1, 0))
	_put(t, run, &"whetstone", Vector2i(2, 0))
	t.eq(StarColumns.joined(run), [{"uid": knife, "stat": BattleStats.DAMAGE, "line": true}], "同线")
	var ctx := _ring(run.compile_player(true))
	t.eq([_hit(ctx, knife), _hit(ctx, knife)], [150.0, 100.0], "第一下 +50%，第二下照常")
	t.eq(_hit(_ring(run.compile_player(true)), knife), 150.0, "下一场又有一回")

	_clear(run)
	_put(t, run, &"steam_vent", Vector2i(0, 0))
	var salve := _put(t, run, &"salve", Vector2i(1, 0))
	_put(t, run, &"whetstone", Vector2i(2, 0))
	var spec := run.compile_player(true)
	ctx = _ring(spec)
	var me := ctx.sides[0] as CombatantRuntime
	var heal := _heal_of(spec.item_of(salve))
	var rt: RuleRuntime = null
	for r in me.rules:
		if (r as RuleRuntime).source_uid == salve:
			rt = r
	var rc := RuleContext.create(ctx, me, rt)
	var got: Array[float] = []
	heal.apply(rc)     # 满血：没回上，不算用掉
	me.resources.change(BattleStats.RES_HP, -150 * ONE, &"test")
	for _i in 2:
		var before := me.resources.current(BattleStats.RES_HP)
		heal.apply(rc)
		got.append(StatMath.to_float(me.resources.current(BattleStats.RES_HP) - before))
	t.eq(got, [81.0, 54.0] as Array[float], "伤药 45 → 54，第一次有效的 81")
	_end(run)


static func run_borrow_fight(t: TestCase) -> void:
	t.begin("借星 · 火和水在战斗里都只用一次")
	var run := _start(t, [StarColumns.BORROW])
	_put(t, run, &"steam_vent", Vector2i(4, 0))
	var a := _put(t, run, &"knife", Vector2i(6, 0))
	var b := _put(t, run, &"shortsword", Vector2i(7, 0))
	var ctx := _ring(run.compile_player(true))
	t.eq([_hit(ctx, a, false), _hit(ctx, b), _hit(ctx, a)], [100.0, 130.0, 100.0], "被带出来的不算；谁先自己打中算谁的，全场一次")
	_clear(run)
	_put(t, run, &"bandage", Vector2i(4, 0))
	ctx = _ring(run.compile_player(true))
	var me := ctx.sides[0] as CombatantRuntime
	t.eq(me.heal(ctx, 10 * ONE), 0, "满血不算")
	me.resources.change(BattleStats.RES_HP, -100 * ONE, &"test")
	t.eq([me.heal(ctx, 20 * ONE), me.heal(ctx, 20 * ONE)], [25 * ONE, 20 * ONE], "第一次有效治疗 +25%")
	_end(run)


static func run_faith(t: TestCase) -> void:
	t.begin("改信后停用，恢复无信接着算；没选、别的角色都不变")
	var run := _start(t, [StarColumns.BORROW, StarColumns.JOIN])
	_put(t, run, &"steam_vent", Vector2i(0, 0))
	var knife := _put(t, run, &"knife", Vector2i(1, 0))
	_put(t, run, &"whetstone", Vector2i(2, 0))
	_put(t, run, &"steam_vent", Vector2i(4, 0))
	var on := _state(run, knife)
	t.eq(on, [2, 5.8], "两条加成都在，匕首 4 → 4.8（磨刀石另加 1）")
	run.choose_starting_faith(&"earth")
	t.eq(_state(run, knife), [0, 5.0], "信了神：停用")
	run.choose_starting_faith(&"")
	t.eq(_state(run, knife), on, "回到无信：接着算")
	run.character_id = &"brutus"
	t.eq(_state(run, knife), [0, 5.0], "别的角色没有")
	run.character_id = &"astrologer"
	LevelModule.of(run).taken.clear()
	t.eq(_state(run, knife), [0, 5.0], "没选：没有")
	var bare := run.compile_player(true)
	var role := bare.role as AstrologerBattle
	t.check(role == null or role.first_heal == 0 and role.guide_haste == 0, "战斗里也没有多出来的东西")
	t.check(_amp(bare, StarColumns.BORROW) == null and _amp(bare, StarColumns.JOIN) == null, "没有多出来的加伤害")
	for id in [StarColumns.BORROW, StarColumns.JOIN]:
		t.check(LevelModule.of(run).rules().is_qual(id) and LevelModule.of(run).eligible(id), "%s 能出在质变位" % id)
	_end(run)


static func _state(run: RunState, uid: int) -> Array:
	var spec := run.compile_player(true)
	var n := int(_amp(spec, StarColumns.BORROW) != null) + int(_amp(spec, StarColumns.JOIN) != null)
	return [n, snappedf(StatMath.to_float(spec.item_of(uid).stats.total_of(BattleStats.DAMAGE)), 0.01)]


static func run_across(t: TestCase) -> void:
	t.begin("跨着星轨仪和别的包：压得多的那只算。随身的、借来的盘都照这条")
	var run := _start(t, [])
	var plate := StarColumns.plates(run)[0]
	_put(t, run, &"knife", Vector2i(1, 0))
	var sword := _put(t, run, &"shortsword", Vector2i(0, 0))
	t.eq([run.board.whole_in(sword), run.board.bag_of(sword)], [GridInventory.EMPTY_UID, plate.uid], "两格在星轨仪、一格在下面：算星轨仪的")
	t.eq(StarHint.formed(run).map(func(h: Dictionary) -> String: return h["id"]), ["DD"], "接成顺风")
	run.board.remove(sword)
	sword = _put(t, run, &"shortsword", Vector2i(0, 1))
	t.check(run.board.bag_of(sword) != plate.uid, "只有一格在星轨仪：算下面的")
	t.check(BagStrap.bag_def_ok(run.items.get_def(&"bag_star_ruler")), "借来的经尺一样")
	_end(run)
