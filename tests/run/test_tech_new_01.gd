## TECH-NEW-01（docs/plans/2026-12-24-new-techs.md）：四项新工艺各两级走一遍。
## 预演不改存档、不固定那场的随机、不给经验；夹层在战败、放弃、撤离三种结局下各对；活结和换柄读档不变；没点出来时和原来一样
extends RefCounted

const PREFIX := "user://tech_new_01"
const ALL := [&"false_bottom", &"rehearsal", &"quick_release", &"spare_handles"]


static func _flow(levels: Dictionary, spec: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	for id: StringName in levels:
		f.meta.tech_levels[String(id)] = levels[id]
	var why := NodeTrial.enter(f, {"seed": 3}.merged(spec, true))
	if why != "":
		push_error(why)
	return f


static func _item(f: GameFlow, id: StringName) -> ItemInstance:
	for it: ItemInstance in f.run.board.items():
		if it.def.id == id:
			return it
	return null


static func _close(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _json(run: RunState) -> String:
	return JSON.stringify(run.to_dict())


static func run_techs(t: TestCase) -> void:
	t.begin("科技表：四项各两级、前置照设计稿、说明中英都有")
	var f := NodeTrial.new_flow(PREFIX)
	for id: StringName in ALL:
		var def: TechDef = null
		for d: TechDef in f.tech_defs:
			if d.id == id:
				def = d
		t.not_null(def, String(id))
		t.eq([def.tiers.size(), def.tiers[0].insight, def.tiers[1].insight, def.tiers[0].funds], [2, 1, 2, 0], "%s 两级" % id)
		for lv: int in [1, 2]:
			t.check(UiText.TEXT.has("techrule.%s_%d" % [id, lv]), "%s %d 级有字" % [id, lv])
	NodeTrial.remove_saves(f)


static func run_nothing(t: TestCase) -> void:
	t.begin("没点出来：没有模块、没有按钮、棋盘就是原来那块、存档里没有这一样")
	var f := _flow({}, {"kind": "battle", "id": "raider", "items": "broadsword,knife"})
	var run := f.run
	t.check(run.module(KnackModule.ID) == null and not (run.to_dict()["modules"] as Dictionary).has("knacks"), "没有模块")
	t.eq(run.battle_board(), run.board, "同一块棋盘")
	t.eq(Rehearsal.why_not(run), "no", "没有预演")
	t.eq(Rehearsal.run_it(run), [], "算不了")
	t.eq(SpareHandle.choices(run, _item(f, &"broadsword")), [], "不能换柄")
	_close(f)


static func run_rehearsal(t: TestCase) -> void:
	t.begin("预演：两次各写一行；除了次数存档一字不差；真打的那一场和没预演时一样；经验不变；下一场不带过去")
	var spec := {"kind": "battle", "id": "raider", "items": "broadsword,knife"}
	var fought: Array[BattleResult] = []
	var plain := _flow({&"rehearsal": 2}, spec)
	plain.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool) -> void: fought.append(r))
	plain.run.events.start_pending_battle()
	_close(plain)
	var f := _flow({&"rehearsal": 2}, spec)
	var run := f.run
	var m := KnackModule.of(run)
	var before := _json(run)
	var started := BattleSim.started
	var est := Rehearsal.estimate(run)
	t.eq([est.size(), _json(run) == before, BattleSim.started], [2, true, started], "只算：什么都没动")
	t.eq(Rehearsal.estimate(run), est, "再算一样")
	var xp := LevelModule.of(run).xp if LevelModule.of(run) != null else 0.0
	t.eq(Rehearsal.run_it(run), est, "一次")
	t.check(float(est[0]) > 0.0 and int(est[1]) in range(0, 11), "%s" % [est])
	_item(f, &"broadsword").set_benched(true)
	run.board.touch()
	var weak := Rehearsal.run_it(run)
	t.check(int(weak[1]) >= int(est[1]) and weak != est, "少一把：%s 不如 %s" % [weak, est])
	_item(f, &"broadsword").set_benched(false)
	t.eq([Rehearsal.rows(run).size(), m.left(KnackModule.REHEARSE), Rehearsal.why_not(run)], [2, 0, "knack.rehearse_used"], "用完了，两行都在")
	t.eq(LevelModule.of(run).xp if LevelModule.of(run) != null else 0.0, xp, "没有经验")
	var after: Dictionary = JSON.parse_string(_json(run))
	var was: Dictionary = JSON.parse_string(before)
	(after["modules"] as Dictionary).erase("knacks")
	(was["modules"] as Dictionary).erase("knacks")
	t.eq(JSON.stringify(after), JSON.stringify(was), "存档只多了次数")
	run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool) -> void: fought.append(r))
	run.events.start_pending_battle()
	t.eq([fought[1].duration, fought[1].winner, fought[1].log.size()], [fought[0].duration, fought[0].winner, fought[0].log.size()], "真打的一样")
	t.eq(Rehearsal.rows(run), [], "打完就不提了")
	_close(f)

	f = _flow({&"rehearsal": 1}, spec)
	t.check(not Rehearsal.run_it(f.run).is_empty() and Rehearsal.run_it(f.run).is_empty(), "一级一次")
	_close(f)

	t.begin("看不到敌情、不是走进去的那一场：不给")
	f = _flow({&"rehearsal": 2}, spec)
	f.run.events.pending_battle["kind"] = NodeEvents.AMBUSH_FIGHT
	t.eq(Rehearsal.why_not(f.run), "knack.rehearse_blind", "伏击")
	f.run.events.pending_battle["kind"] = "node"
	t.eq(Rehearsal.why_not(f.run), "", "普通的")
	f.run.difficulty = DifficultyDef.new()
	f.run.difficulty.intel_range = 1
	f.run.intel_seen.clear()
	t.eq(Rehearsal.why_not(f.run), "knack.rehearse_blind", "敌情看不到")
	f.run.difficulty = null
	_close(f)


static func run_quick_release(t: TestCase) -> void:
	t.begin("活结：放地上的不参战、不占格、不算重量；读档还放着；打完一格不差地在原处；一级一次、二级三次")
	var f := _flow({&"quick_release": 1}, {"kind": "battle", "id": "raider", "items": "broadsword,knife,iron_spear"})
	var run := f.run
	run.player_baseline = CombatantBaseline.with_hp(100000.0)
	var sword := _item(f, &"broadsword")
	var home := [sword.origin, sword.rotation, sword.uid]
	var weight := run.carry_weight()
	var m := KnackModule.of(run)
	t.eq(m.aside_why(_item(f, &"knife")), "", "能放")
	for bag: ItemInstance in run.board.bags():
		t.eq(m.aside_why(bag), "no", "包不能放")
	t.not_null(run.compile_player().item_of(sword.uid), "本来参战")
	t.check(m.toggle_aside(sword), "放下")
	t.check(run.compile_player().item_of(sword.uid) == null and not run.battle_board().has_item(sword.uid) and run.board.has_item(sword.uid), "这一场里没有它")
	t.eq(run.battle_board().free_cell_count(), run.board.free_cell_count() + sword.cells().size(), "那几格空着")
	t.eq(run.on_fight_board(run.carry_weight), weight - ItemWeight.of_in(sword, run.board), "轻了")
	t.eq(run.carry_weight(), weight, "走路照旧算")
	t.eq(m.left(KnackModule.LOOSE), 1, "还没开打，不算用掉")
	t.check(m.toggle_aside(_item(f, &"knife")) and m.aside_uid() == _item(f, &"knife").uid, "换一件")
	m.toggle_aside(sword)
	f.save()
	var text := _json(run)
	f.continue_run()
	run = f.run
	run.player_baseline = CombatantBaseline.with_hp(100000.0)
	m = KnackModule.of(run)
	sword = _item(f, &"broadsword")
	t.eq(JSON.parse_string(_json(run)), JSON.parse_string(text), "存读一样")
	t.eq(m.aside_uid(), sword.uid, "读档还放着")
	var got: Array[CombatantSpec] = []
	run.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, _w: bool) -> void: got.append(run.events.last_battle["player"]))
	run.events.start_pending_battle()
	t.check(got.size() == 1 and got[0].item_of(sword.uid) == null and got[0].item_of(_item(f, &"knife").uid) != null, "打的时候没有它")
	t.eq([sword.origin, sword.rotation, sword.uid], home, "原处")
	t.eq([m.left(KnackModule.LOOSE), m.aside_uid(), m.aside.is_empty()], [0, GridInventory.EMPTY_UID, true], "用掉一次，拿回来了")
	t.not_null(run.compile_player().item_of(sword.uid), "又算它了")
	_close(f)
	f = _flow({&"quick_release": 2}, {"kind": "battle", "id": "raider", "items": "broadsword,knife"})
	t.eq(KnackModule.of(f.run).left(KnackModule.LOOSE), 3, "二级三次")
	KnackModule.of(f.run).toggle_aside(_item(f, &"knife"))
	f.retreat_battle()
	t.eq([KnackModule.of(f.run).aside_uid(), KnackModule.of(f.run).left(KnackModule.LOOSE)], [GridInventory.EMPTY_UID, 3], "退回：没打，不算")
	_close(f)


static func run_spare_handles(t: TestCase) -> void:
	t.begin("换柄一级：折短一格、伤害 −15%；同一次休息装不回去，读档不变，下次休息装回去；不在休息点不行")
	var f := _flow({&"spare_handles": 1}, {"kind": "rest", "items": "broadsword,iron_spear,knife"})
	var run := f.run
	var spear := _item(f, &"iron_spear")
	var def := spear.def
	var full := _damage(run, spear)
	t.eq(SpareHandle.choices(run, _item(f, &"knife")), [], "短的不行")
	t.eq(SpareHandle.choices(run, spear), [{"act": "cut", "why": ""}], "能折")
	t.check(SpareHandle.act(run, spear, "cut") != "", "折")
	t.eq([spear.cells().size(), _count(run, SpareHandle.ITEM)], [3, 0], "三格，一级没有柄")
	t.check(absf(_damage(run, spear) / full - 0.85) <= 0.02, "−15%")
	t.eq(SpareHandle.choices(run, spear), [{"act": "back", "why": "handle.next_rest"}], "这次装不回去")
	f.save()
	var text := _json(run)
	f.continue_run()
	run = f.run
	spear = _item(f, &"iron_spear")
	t.eq(JSON.parse_string(_json(run)), JSON.parse_string(text), "存读一样")
	t.eq([spear.cells().size(), SpareHandle.by_of(spear)], [3, SpareHandle.CUT], "还是短的")
	run.travel.history.append(run.travel.current_id)
	t.check(SpareHandle.act(run, spear, "back") != "", "下次休息装回去")
	t.eq([spear.def, spear.state.has(SpareHandle.KEY), run.board.has_item(spear.uid)], [def if spear.def == def else run.items.get_def(&"iron_spear"), false, true], "原样")
	t.check(absf(_damage(run, spear) - full) <= 0.01, "伤害回来")
	_close(f)

	t.begin("换柄二级：折下来的留在原来那一格，装在另一件上 +10%、长一格；下次卸下来，再装回原主")
	f = _flow({&"spare_handles": 2}, {"kind": "rest", "items": "broadsword,iron_spear"})
	run = f.run
	spear = _item(f, &"iron_spear")
	var sword := _item(f, &"broadsword")
	var cells := TestSupport.cells_of(spear)
	var base := _damage(run, sword)
	SpareHandle.act(run, spear, "cut")
	var stick := SpareHandle.spare(run)
	t.check(stick != null and run.board.has_item(stick.uid) and cells.has(stick.origin), "柄在原来那一格")
	t.check(stick.def.description == "" and stick.def.is_commission(), "说明空着，卖不掉、带不走")
	t.eq(SpareHandle.choices(run, sword).map(func(c: Dictionary) -> String: return c["act"]), ["cut", "fit"], "大剑能折能装")
	t.check(SpareHandle.act(run, sword, "fit") != "", "装")
	t.eq([sword.cells().size(), SpareHandle.spare(run)], [4, null], "四格，柄用掉了")
	t.check(absf(_damage(run, sword) / base - 1.1) <= 0.02, "+10%")
	run.travel.history.append(run.travel.current_id)
	t.eq(SpareHandle.choices(run, spear), [{"act": "back", "why": "handle.none"}], "柄在别人身上")
	t.check(SpareHandle.act(run, sword, "off") != "" and SpareHandle.spare(run) != null, "卸下来")
	t.check(SpareHandle.act(run, spear, "back") != "" and SpareHandle.spare(run) == null, "装回原主")
	t.eq([spear.cells().size(), sword.cells().size()], [4, 3], "都和原来一样")
	SpareHandle.act(run, spear, "cut")
	spear.close_run()
	t.eq([spear.cells().size(), spear.state.has(SpareHandle.KEY)], [4, false], "回营变回原样")
	_close(f)

	t.begin("换柄：每一件能折的都折得、装得，邻接标记不压在自己身上，读回来一样")
	var items := ItemDatabase.new()
	items.load_dir()
	var n := 0
	for id: StringName in items.ids():
		if not SpareHandle.def_ok(items.get_def(id)):
			continue
		n += 1
		for by: int in [SpareHandle.CUT, SpareHandle.ADD]:
			var it := ItemInstance.create(items.get_def(id), 0)
			it.state[SpareHandle.KEY] = {"by": by, "at": "1:1"}
			SpareHandle.restore(it)
			var was := items.get_def(id)
			t.eq([it.def.shape.cell_count(), it.def.shape.is_valid(), ItemValue.of(it.def)], [was.shape.cell_count() + by, true, ItemValue.of(was)], "%s %d" % [id, by])
			if was.adjacency != null:
				for field: String in ["grant_cells", "receive_cells", "load_cells"]:
					t.check(not (it.def.adjacency.get(field) as Array).any(func(c: Vector2i) -> bool: return it.def.shape.cells.has(c)), "%s %s 不压自己" % [id, field])
					t.eq((it.def.adjacency.get(field) as Array).is_empty(), (was.adjacency.get(field) as Array).is_empty(), "%s %s 没丢光" % [id, field])
			var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())), items)
			t.eq([back.cells(), JSON.stringify(back.state)], [it.cells(), JSON.stringify(it.state)], "%s 读回来" % id)
	t.check(n >= 40, "长条武器 %d 件" % n)


static func _damage(run: RunState, inst: ItemInstance) -> float:
	return run.compile_player(true).item_of(inst.uid).stats.total_of(BattleStats.DAMAGE)


static func _count(run: RunState, id: StringName) -> int:
	return run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()


## 一局空背包，中间放一只腰包（武器耗耐 −20%），夹层装第一行
static func _packed(level: int, bag_id: StringName = &"treasure_satchel") -> Array:
	var f := _flow({&"false_bottom": 2}, {"kind": "rest", "items": ""})
	var run := f.run
	run.board.clear()
	var bag := ItemInstance.create(run.items.get_def(bag_id), 0)
	run.board.place(bag, Vector2i(1, 1), 0)
	if level > 0:
		FalseBottom.put(run.board, bag, 0, level)
	return [f, bag]


static func _drop_in(run: RunState, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var it := ItemInstance.create(run.items.get_def(id), 0)
	return it if run.board.place(it, at, rot) else null


static func run_false_bottom(t: TestCase) -> void:
	t.begin("夹层：没有加成的包装不了；装上加成全没、拆掉全回来；转向、存读那一行跟着走；一次一只")
	var p := _packed(0)
	var f: GameFlow = p[0]
	var run := f.run
	var bag: ItemInstance = p[1]
	var plain := ItemInstance.create(run.items.get_def(&"bag_leather"), 0)
	t.check(not FalseBottom.bag_ok(plain) and FalseBottom.action(run.board, plain, 2) == null, "皮革包没有加成可丢")
	t.check(FalseBottom.action(run.board, bag, 0) == null, "没研究")
	var def := bag.def
	t.eq([def.bag_value_mult, def.bag_weight_mult], [1.25, 0.5], "百宝囊本来的加成")
	FalseBottom.action(run.board, bag, 1).run.call()
	t.eq([bag.def.bag_value_mult, bag.def.bag_weight_mult, FalseBottom.has_bonus(bag.def)], [1.0, 1.0, false], "全都不生效")
	t.eq(FalseBottom.cells_of(bag).keys().size(), 3, "三格")
	t.check(FalseBottom.cells_of(bag).has(Vector2i(1, 1)) and FalseBottom.cells_of(bag).has(Vector2i(3, 1)), "第一行")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())), run.items)
	t.eq([JSON.stringify(back.to_dict()), back.def.bag_value_mult], [JSON.stringify(bag.to_dict()), 1.0], "存读")
	run.board.remove(bag.uid)
	run.board.place(bag, Vector2i(1, 1), 1)
	t.check(FalseBottom.cells_of(bag).keys().all(func(c: Vector2i) -> bool: return c.x == 2), "转了 90°，那一行竖过来")
	var second := ItemInstance.create(run.items.get_def(&"fanny_pack"), 0)
	run.board.place(second, Vector2i(4, 1), 0)
	FalseBottom.put(run.board, second, 0, 1)
	t.eq([FalseBottom.is_on(bag), bag.def, FalseBottom.is_on(second)], [false, def, true], "换到另一只，前一只变回来")
	var rack := BagRack.new()
	run.board.remove(second.uid)
	rack.insert(second)
	t.eq([FalseBottom.is_on(second), second.def.bag_mods.size()], [false, run.items.get_def(&"fanny_pack").bag_mods.size()], "放回包架就拆掉")
	_close(f)

	t.begin("每一只能装的包：装上以后身上一条加成都不剩，拆掉原样")
	var items := ItemDatabase.new()
	items.load_dir()
	var able: Array[StringName] = []
	for id: StringName in items.ids():
		var it := ItemInstance.create(items.get_def(id), 0)
		if not it.def.is_bag or not FalseBottom.bag_ok(it):
			continue
		able.append(id)
		var board := GridInventory.new(Vector2i(8, 8), 0, true)
		board.place(it, Vector2i.ZERO, 0)
		FalseBottom.put(board, it, 0, 1)
		t.check(not FalseBottom.has_bonus(it.def) and it.def.bag_accept_tags == items.get_def(id).bag_accept_tags, "%s：加成没了，收什么照旧" % id)
		FalseBottom.drop(it)
		t.eq(it.def, items.get_def(id), "%s 原样" % id)
	t.check(able.size() >= 12 and not able.has(&"sacrifice_box") and not able.has(&"messenger_pack") and not able.has(&"mirror_pack"), "%s" % [able])

	t.begin("重量：一级照算，二级夹层里的不算；半件在外面的照算")
	for level: int in [1, 2]:
		p = _packed(level)
		run = (p[0] as GameFlow).run
		var ingot := _drop_in(run, &"iron_ore", Vector2i(1, 1), 1)
		var out := _drop_in(run, &"iron_ore", Vector2i(3, 1))     # 竖着：一格在夹层里、一格在外面
		t.check(ingot != null and out != null, "两块都摆下了")
		t.eq([ItemWeight.of_in(ingot, run.board), ItemWeight.of_in(out, run.board)], [0 if level == 2 else ItemWeight.of(ingot.def), ItemWeight.of(out.def)], "%d 级" % level)
		_close(p[0])

	t.begin("三种结局：战败、放弃 —— 夹层里的带回来，外面的、跨着的、任务的、活物都没有；撤离 —— 全带回来")
	for how: StringName in [&"boss_lost", &"abandoned", &"extracted"]:
		p = _packed(1)
		f = p[0]
		run = f.run
		var kept := _drop_in(run, &"iron_ore", Vector2i(1, 1), 1)     # 横着，整件在第一行
		var lost := _drop_in(run, &"iron_ore", Vector2i(1, 2), 1)
		var tall := _drop_in(run, &"iron_ore", Vector2i(3, 1))     # 竖着，跨出夹层一格
		t.check(kept != null and lost != null and tall != null, "三块都摆下了")
		t.check(FalseBottom.holds(run.board, kept) and not FalseBottom.holds(run.board, lost) and not FalseBottom.holds(run.board, tall), "只有横在第一行的那块整件在里面")
		t.check(not FalseBottom.fits(ItemInstance.create(run.items.get_def(&"stray_pup"), 0)), "活物不算")
		if how == &"extracted":
			run.force_extract()
		else:
			run.fail(how)
		var r := RunResult.settle(run)
		var home := r.sacrifice_items.map(func(i: ItemInstance) -> int: return i.uid)
		if how == &"extracted":
			t.eq([home, r.tucked], [[], 0], "撤离：没有夹层这笔账")
			t.check(r.carried.has(kept) and r.carried.has(lost), "照平常带回")
		else:
			t.eq([home, r.tucked], [[kept.uid], 1], "%s：只有整件在里面的" % how)
			t.check(r.lost_items.has(lost) and r.lost_items.has(tall) and r.lost_items.has(p[1]), "别的连包都丢了")
		var had := f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore").size()
		f.meta.absorb(r)
		if how != &"extracted":
			t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"iron_ore").size(), had + 1, "进了仓库")
		else:
			t.check(not FalseBottom.is_on(p[1]) and (p[1] as ItemInstance).def.bag_value_mult == 1.25, "回营：包变回来")
		_close(f)
