## GLOVE-01（docs/plans/2026-12-24-gloves-and-boots.md）：四副手套靠增益槽认哪把武器、各自做什么；三双靴子穿没穿着、各自做什么
extends RefCounted

const U := preload("res://tests/battle/test_unique_01.gd")
const PREFIX := "user://test_glove_01"


static func _spec(board: GridInventory, stamina: float = 500.0) -> CombatantSpec:
	return U._spec(board, 200.0, stamina)


static func _bag(db: ItemDatabase, cells: Array[Vector2i] = [Vector2i(1, 1)]) -> GridInventory:
	var g := GridInventory.new(Vector2i(8, 6), 0, true)
	for at in cells:
		g.place(ItemInstance.create(db.get_def(&"bag_leather"), 0), at, 0)
	return g


static func _fired(r: BattleResult, uid: int) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid)


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("GLOVE-01 · 七件都在：形状、重量、稀有度、材质、说明留空；普通搜索搜得到；各有一张配方")
	var db := U._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var smith := SmithRecipeDef.load_all().map(func(r: SmithRecipeDef) -> StringName: return r.output)
	var want := {&"rope_gloves": [2, 1, 1, "cloth"], &"falconer_glove": [2, 1, 2, "leather"], &"mailed_fists": [2, 4, 2, "metal"], &"left_glove": [1, 1, 3, "leather"],
		&"felt_boots": [2, 2, 1, "cloth"], &"nailed_boots": [2, 4, 2, "leather"], &"soft_soles": [2, 1, 3, "leather"]}
	t.eq(want.keys(), (Gloves.IDS + Boots.IDS).filter(func(id: StringName) -> bool: return not id in [Gloves.ECHO, Boots.RAIN]), "就这七件（合出来的两件在 test_fuse_01）")
	for id: StringName in want:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.weight, d.rarity, d.material, d.description], want[id] + [""], String(id))
		t.check(cands.has(id) and not d.is_no_random_source(), "%s 搜得到" % id)
		t.check(smith.has(id), "%s 有配方" % id)
#endregion


#region 认哪把
static func run_slots(t: TestCase) -> void:
	t.begin("认武器 · 增益槽上的武器按格位先后取头一把，先两侧后两头；转一下手套就换一把；没站在槽上就空着")
	var db := U._db()
	for id in Gloves.IDS:
		var d := db.get_def(id)
		t.check(d.adjacency != null and d.adjacency.has_grant() and RuleBreakers.is_all_round(d, 0, d.adjacency.grant_cells), "%s 四周都是增益槽" % id)
	var b := U._board()
	var glove := U._put(b, db, &"rope_gloves", Vector2i(3, 2))
	t.eq(Gloves.pairs(b), {}, "旁边没有武器")
	var right := U._put(b, db, &"shortsword", Vector2i(4, 2))
	t.eq(Gloves.pairs(b), {glove.uid: right.uid}, "右侧那把")
	var left := U._put(b, db, &"shortsword", Vector2i(2, 2))
	t.eq(Gloves.pairs(b), {glove.uid: left.uid}, "两侧都有：朝左的槽在前")
	b.remove(glove.uid)
	b.place(glove, Vector2i(3, 2), 2)
	t.eq(Gloves.pairs(b), {glove.uid: right.uid}, "掉个头：换成右边那把")
	right.set_benched(true)
	t.eq(Gloves.pairs(b), {glove.uid: left.uid}, "不参战的武器不算")
	b.remove(glove.uid)
	b.place(glove, Vector2i(6, 0), 0)
	t.eq(Gloves.pairs(b), {}, "挪开就不认了")


static func run_two_gloves(t: TestCase) -> void:
	t.begin("认武器 · 两副争一把：靠上靠左的赢；输的那副空着，不改认别的；两副麻绳手套不叠")
	var db := U._db()
	var b := U._board()
	var sword := U._put(b, db, &"shortsword", Vector2i(3, 1))
	var low := U._put(b, db, &"rope_gloves", Vector2i(4, 2))
	var high := U._put(b, db, &"rope_gloves", Vector2i(2, 1))
	t.eq(Gloves.pairs(b), {high.uid: sword.uid}, "靠上的那副")
	t.eq([Gloves.served(b, low), Gloves.served(b, high)], [[] as Array[int], [sword.uid] as Array[int]], "只有一副真的给")
	var me := CombatantRuntime.from_spec(_spec(b), 0)
	t.eq(snappedf(StatMath.to_float(me.item_cost_factor(sword.uid)), 0.001), 0.8, "只少一份")
	t.check("".join(Gloves.tip_lines(low, _packed(db, [[&"shortsword", Vector2i(2, 1)], [&"rope_gloves", Vector2i(1, 1)]], low))).contains(UiText.t("tip.glove_taken").trim_prefix("%s")), "说明写着已经戴了别的")
	b.remove(high.uid)
	t.eq(Gloves.pairs(b), {low.uid: sword.uid}, "拿走就轮到另一副")


## 装在皮革包里的一盘，末了把 [param last] 放到 (3, 1)
static func _packed(db: ItemDatabase, rows: Array, last: ItemInstance) -> GridInventory:
	var g := _bag(db)
	for row: Array in rows:
		U._put(g, db, row[0], row[1])
	g.place(last, Vector2i(3, 1), 0)
	return g


static func run_marks(t: TestCase) -> void:
	t.begin("格位 · 点中手套画出四周的增益槽，只有真吃到效果的那件亮着；断弦同名的第二件不亮")
	var db := U._db()
	var b := U._board()
	var glove := U._put(b, db, &"falconer_glove", Vector2i(3, 1))
	var left := U._put(b, db, &"knife", Vector2i(2, 1))
	U._put(b, db, &"knife", Vector2i(4, 1))
	var view := InventoryView.make(b, ThemeDB.fallback_font, true)
	var lit := func(on: InventoryView, it: ItemInstance) -> Array:
		var marks := {}
		var p := it.def.adjacency
		on._collect_markers(marks, it, p.grant_cells, p.grant_filter, p.grant_filter_all, "grant")
		return [marks.size(), marks.keys().filter(func(at: Vector2i) -> bool: return bool(marks[at][0][1]))]
	t.eq(lit.call(view, glove), [6, [Vector2i(2, 1), Vector2i(2, 2)]], "只亮左边那把（匕首占两格）")
	U._put(b, db, &"pet_ember_pup", Vector2i(3, 3))
	t.eq(lit.call(view, glove), [6, [Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 3)]], "宠物那格也亮")
	t.eq(Gloves.served(b, glove).size(), 2, "一把武器、一只宠物")
	b.remove(left.uid)
	t.eq((lit.call(view, glove)[1] as Array).has(Vector2i(4, 1)), true, "左边拿走，右边那把亮")
	var c := U._board()
	var cord := U._put(c, db, &"snapped_string", Vector2i(0, 0))
	U._put(c, db, &"knife", Vector2i(1, 0))
	var spare := U._put(c, db, &"snapped_string", Vector2i(2, 0))
	view.free()
	view = InventoryView.make(c, ThemeDB.fallback_font, true)
	t.eq([(lit.call(view, cord)[1] as Array).is_empty(), (lit.call(view, spare)[1] as Array).is_empty()], [false, true], "断弦：只有起作用的那件亮")
	view.free()


static func run_left_needs_one_hand(t: TestCase) -> void:
	t.begin("左手的手套 · 只认单手武器：旁边的双手剑跳过")
	var db := U._db()
	var b := U._board()
	var glove := U._put(b, db, &"left_glove", Vector2i(2, 1))
	U._put(b, db, &"greatsword", Vector2i(3, 0))
	t.eq(Gloves.pairs(b), {}, "双手剑不行")
	var axe := U._put(b, db, &"hand_axe", Vector2i(1, 1))
	t.eq(Gloves.pairs(b), {glove.uid: axe.uid}, "单手斧行")
#endregion


#region 四副手套
static func run_rope(t: TestCase) -> void:
	t.begin("麻绳手套 · 戴着的那把耗耐少两成，别的不变")
	var db := U._db()
	var b := U._board()
	var sword := U._put(b, db, &"shortsword", Vector2i(1, 1))
	var axe := U._put(b, db, &"hand_axe", Vector2i(5, 1))
	U._put(b, db, &"rope_gloves", Vector2i(2, 1))
	var me := CombatantRuntime.from_spec(_spec(b), 0)
	t.eq([sword, axe].map(func(i: ItemInstance) -> float: return snappedf(StatMath.to_float(me.item_cost_factor(i.uid)), 0.001)), [0.8, 1.0], "只有戴着的那把 0.8")
	t.eq(U._dmg(_spec(b), sword), 8.0, "伤害不变")


static func run_falconer(t: TestCase) -> void:
	t.begin("架鹰手套 · 每命中三次，挨着的宠物马上出手一次；两次之间至少 4 秒；没有宠物什么都不做")
	var db := U._db()
	var b := U._board()
	var knife := U._put(b, db, &"knife", Vector2i(1, 1))
	var glove := U._put(b, db, &"falconer_glove", Vector2i(2, 1))
	var r0 := U._fight(_spec(b), U._dummy(), 10.0)
	t.eq(U._effect(r0, "falconer_glove").size(), 0, "没有宠物")
	var pup := U._put(b, db, &"pet_ember_pup", Vector2i(3, 1))
	var spec := _spec(b)
	t.eq(spec.breakers[Gloves.KEY], {knife.uid: {"id": "falconer_glove", "uid": glove.uid, "pet": pup.uid}}, "编进这一场")
	var r := U._fight(spec, U._dummy(), 10.0)
	var calls := U._effect(r, "falconer_glove")
	t.check(calls.size() >= 2, "10 秒里叫了 %d 次" % calls.size())
	t.eq(calls.size(), _fired(r, pup.uid).filter(func(e: BattleEvent) -> bool: return e.get_name(&"kind") == RuleEngine.KIND_EXTRA).size(), "叫一次出一次手")
	t.eq(_fired(r, knife.uid).filter(func(e: BattleEvent) -> bool: return e.time <= calls[0].time).size(), 3, "第一次在第三下")
	for i in range(1, calls.size()):
		t.check(calls[i].time - calls[i - 1].time >= 4 * StatMath.ONE, "隔了 4 秒")
	var again := U._fight(_spec(b), U._dummy(), 10.0)
	t.eq(U._effect(again, "falconer_glove").size(), calls.size(), "下一场从头数")


static func run_fists(t: TestCase) -> void:
	t.begin("铁手套 · 武器出手后 1 秒里格挡 +3，过了就没；加在取完最高的那面之上")
	var db := U._db()
	var b := U._board()
	U._put(b, db, &"greatsword", Vector2i(0, 0))     # 2 秒一下
	U._put(b, db, &"round_shield", Vector2i(5, 1))
	U._put(b, db, &"mailed_fists", Vector2i(3, 4))
	var spec := _spec(b)
	var rng := RandomNumberGenerator.new()
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(U._dummy(), 1), rng)
	var me := ctx.sides[0]
	var r := BattleSim.run_context(ctx, 2.5)
	t.eq(StatMath.to_float(me.stat(BattleStats.BLOCK)), 8.0, "圆盾 5 + 3")
	var on: Array = r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and String(e.payload.get("buff", "")) == "mailed_guard")
	t.eq(on.size(), 1, "2.5 秒里大剑出手一次，给一次")
	var r2 := U._fight(_spec(b), U._dummy(), 3.9)
	var off: Array = r2.log.filter(func(e: BattleEvent) -> bool: return String(e.payload.get("buff", "")) == "mailed_guard" and e.name != BattleEvent.STATUS_STACKED and e.name != BattleEvent.STATUS_APPLIED)
	t.check(off.size() >= 1 and off[0].time - on[0].time == StatMath.ONE, "1 秒后收掉")
	var def: BuffDef = ContentLibrary.buffs()[Gloves.GUARD]
	t.eq([def.axis_stacks_per(StatAxes.BLOCK), def.duration_sec, def.is_debuff], [3, 1.0, false], "+3、1 秒、是增益")


static func run_left(t: TestCase) -> void:
	t.begin("左手的手套 · 大约一成半再出一次；不耗耐、伤害六成；再出的那次不会再触发")
	var db := U._db()
	var b := U._board()
	var sword := U._put(b, db, &"shortsword", Vector2i(1, 1))
	U._put(b, db, &"left_glove", Vector2i(2, 1))
	var fires := 0
	var more := 0
	var dmg := {}
	for s in 24:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + s
		var r := BattleSim.run(_spec(b, 5000.0), U._dummy(), rng, 12.0)
		var all := _fired(r, sword.uid)
		var extra := {}
		for e: BattleEvent in all:
			if e.get_name(&"kind") == RuleEngine.KIND_EXTRA:
				extra[e.seq] = true
				var parent := all.filter(func(p: BattleEvent) -> bool: return p.seq == e.get_int(&"parent"))
				t.check(parent.size() == 1 and parent[0].get_name(&"kind") != RuleEngine.KIND_EXTRA, "由自己到点的那一下带出来")
		t.eq(U._effect(r, "left_glove").size(), extra.size(), "掷中一次出一次")
		more += extra.size()
		fires += all.size() - extra.size()
		var last := -1
		for e: BattleEvent in r.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
				last = e.seq
			elif e.name == BattleEvent.DAMAGE and e.side == 1 and not bool(e.payload.get("crit", false)):
				(dmg.get_or_add(extra.has(last), {}) as Dictionary)[StatMath.to_float(e.get_int(&"amount"))] = true
	t.check(more * 100 > fires * 9 and more * 100 < fires * 21, "%d 下里再出 %d 次" % [fires, more])
	t.eq([dmg[false].keys(), dmg[true].keys()], [[8.0], [4.8]], "8 → 4.8")
#endregion


#region 靴子
static func run_worn(t: TestCase) -> void:
	t.begin("靴子 · 碰到背包最下一排才算穿着；挪开马上失效；两双只算靠左的；图标没穿上就变淡")
	var db := U._db()
	var g := _bag(db, [Vector2i(1, 1), Vector2i(4, 1)])
	t.eq(Boots.bottom_row(g), 3, "最下一排是包的最下一排，不是棋盘的")
	var felt := U._put(g, db, &"felt_boots", Vector2i(4, 3))
	t.eq([Boots.worn(g), Boots.idle(g, felt)], [felt, false], "穿着")
	var nailed := U._put(g, db, &"nailed_boots", Vector2i(1, 3))
	t.eq([Boots.worn(g), Boots.idle(g, felt)], [nailed, true], "左边那双")
	g.remove(nailed.uid)
	g.place(nailed, Vector2i(1, 2), 0)
	t.eq([Boots.worn(g), Boots.idle(g, nailed), Boots.idle(g, felt)], [felt, true, false], "离开最下一排就不算")
	t.check("".join(Boots.tip_lines(nailed, g)).contains(UiText.t("tip.boots_off")), "写着没穿上")
	g.remove(nailed.uid)
	g.place(nailed, Vector2i(1, 2), 1)
	t.eq(Boots.worn(g), nailed, "竖着放，脚尖碰到也算")


static func _trial(spec: Dictionary, boots: StringName) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	var why := NodeTrial.enter(f, spec)
	if why != "":
		push_error(why)
	put_on(f, boots)
	return f


## 最下一排腾出两格，放上这双
static func put_on(f: GameFlow, boots: StringName) -> ItemInstance:
	var b := f.run.board
	for it: ItemInstance in b.items().duplicate():
		if Boots.is_boots(it.def):
			b.remove(it.uid)
	var row := Boots.bottom_row(b)
	for x in b.size.x - 1:
		var here := [Vector2i(x, row), Vector2i(x + 1, row)]
		if not here.all(func(c: Vector2i) -> bool: return b.is_covered(c)):
			continue
		for c: Vector2i in here:
			if b.cell_uid(c) != GridInventory.EMPTY_UID:
				b.remove(b.cell_uid(c))
		var it := ItemInstance.create(f.items.get_def(boots), 0)
		if b.place(it, here[0], 0):
			return it
	return null


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_felt(t: TestCase) -> void:
	t.begin("毡靴 · 头两次超重多付的各少 1；预览不用掉、连走几步的预览会数；第三次照旧；存读记得；脱了就没有")
	var f := _trial({"kind": "event"}, &"felt_boots")
	var run := f.run
	run.events.pending = {}
	var trav := run.travel
	var heavy := func(_i: MoveIntent) -> int: return 2     # 背包一动就按真的负重重算，动过要再接一次
	trav.step_mult = heavy
	var there := MapNavigator.resolve_step(run.map, trav.current_id, NodeTrial.SPAWN)
	var base := there.action_cost
	t.eq([trav.cost_of(there), run.boots], [base * 2 - 1, {}], "少 1，看看不算用")
	t.eq(int(trav.quote(there, trav.paid_steps, -1, {}, -1, 2).actions), base * 2, "预览里已经用过两次的就照旧")
	trav.step_mult = func(_i: MoveIntent) -> int: return 1
	t.eq(trav.cost_of(there), base, "不超重不少")
	trav.step_mult = heavy
	t.check(trav.apply(there), "走")
	t.eq([trav.last_cost, run.boots], [base * 2 - 1, {"felt": 1}], "用掉一次")
	var felt := Boots.worn(run.board)
	var at := felt.origin
	run.board.remove(felt.uid)
	trav.step_mult = heavy
	var back := MapNavigator.resolve_step(run.map, trav.current_id, NodeTrial.TARGET)
	t.eq(trav.cost_of(back), back.action_cost * 2, "脱了就没有")
	run.board.place(felt, at, 0)
	trav.step_mult = heavy
	t.check(trav.apply(back), "走回来")
	t.eq([run.boots, trav.cost_of(there)], [{"felt": 2}, base * 2], "第三次照旧")
	t.eq(BootsRun.from_save(JSON.parse_string(JSON.stringify(run.to_dict()["boots"]))), {"felt": 2}, "存读记得")
	_done(f)
	t.eq([BootsRun.from_save(null), BootsRun.from_save({"felt": "x", "soft": 3})], [{}, {}], "坏档当没用过")


static func _armor(f: GameFlow) -> float:
	return StatMath.to_float(f.run.compile_player(true).baseline.total_of(BattleStats.MAX_ARMOR))


static func run_nailed(t: TestCase) -> void:
	t.begin("钉靴 · 战斗点那一场多 24 点护甲；船骸和山径 48；搜索遭遇、地图上不给；预览和真打一样")
	for row: Array in [["free_mode", 24.0], ["stranded_hulk", 48.0], ["thunder_ridge", 48.0]]:
		var f := _trial({"kind": "battle", "chapter": row[0]}, &"nailed_boots")
		var worn := _armor(f)
		var boots := Boots.worn(f.run.board)
		var at := boots.origin
		f.run.board.remove(boots.uid)
		var bare := _armor(f)
		f.run.board.place(boots, at, 0)
		t.eq(worn - bare, row[1], "%s" % row[0])
		var pending := f.run.events.pending_battle
		pending["kind"] = "search"
		t.eq(_armor(f), bare, "被缠上的那种不给")
		pending["kind"] = "node"
		f.run.events.start_pending_battle()
		var me: CombatantSpec = f.run.events.last_battle["player"]
		t.eq([StatMath.to_float(me.baseline.total_of(BattleStats.MAX_ARMOR)), f.run.events.node_fight], [worn, false], "真打的一样，打完放下")
		_done(f)


static func run_soft(t: TestCase) -> void:
	t.begin("软底鞋 · 普通战斗点走过去：敌人和东西留着，点没算打过，回来还在；每图一次、读档不重置；精英、首领、搜索遭遇、没穿着都不给")
	var f := _trial({"kind": "battle"}, &"soft_soles")
	var run := f.run
	var node := run.current_node()
	var content := JSON.stringify(node.content)
	t.check(BootsRun.can_pass(run), "能走过去")
	var pending := run.events.pending_battle
	for bad: Array in [["type", "elite", "battle"], ["type", "core", "battle"], ["kind", "search", "node"]]:
		pending[bad[0]] = bad[1]
		t.check(not BootsRun.can_pass(run), "%s 不给" % bad[1])
		pending[bad[0]] = bad[2]
	var soles := Boots.worn(run.board)
	var at := soles.origin
	run.board.remove(soles.uid)
	t.check(not BootsRun.can_pass(run), "没穿着")
	run.board.place(soles, at, 0)
	var life := run.vitality.current
	var clock := run.travel.clock.total
	t.check(f.walk_past(), "走过去")
	t.eq([run.events.pending_battle, node.is_visited(), JSON.stringify(node.content) == content], [{}, false, true], "没打，点和敌人都还在")
	t.eq([run.vitality.current, run.travel.clock.total, run.pending_loot, f.screen], [life, clock, null, GameFlow.Screen.MAP], "不扣体力、不多花时间、没有东西")
	t.eq([BootsRun.from_save(run.to_dict()["boots"]), BootsRun.pass_by(run)], [{"soft": true}, false], "用掉了，存档记得")
	t.check(run.step_to(NodeTrial.EXIT), "接着走")
	run.events.pending = {}
	t.check(run.step_to(NodeTrial.TARGET), "再回来")
	t.check(not run.events.pending_battle.is_empty() and not BootsRun.can_pass(run), "那一场还等着，这回得打")
	_done(f)
	var e := _trial({"kind": "elite"}, &"soft_soles")
	t.check(not e.run.events.pending_battle.is_empty() and not BootsRun.can_pass(e.run), "真的精英点也不给")
	_done(e)
#endregion
