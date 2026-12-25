## TECH-NEW-01（docs/plans/2026-12-24-new-techs.md）：预演和活结两项各两级走一遍（夹层、换柄作者 12-24 去掉了，收尾在 test_closed_mechanics.gd）。
## 预演不改存档、不固定那场的随机、不给经验；活结读档不变；没点出来时和原来一样
extends RefCounted

const PREFIX := "user://tech_new_01"
const ALL := [&"rehearsal", &"quick_release"]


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
	t.begin("科技表：两项各两级、前置照设计稿、说明中英都有")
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
