## BELL-01（docs/plans/2026-12-23-camp-facilities-2.md 第二节）：校钟室 —— 一局一次，这一次的时间先欠着，之后头两步还清
extends RefCounted

const PREFIX := "user://test_bell_01"
const HOME := NodeTrial.SPAWN
const HERE := NodeTrial.TARGET


static func _open(spec: Dictionary, rep: int = 75) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	f.meta.commissions.rep["society"] = rep
	for d: DifficultyDef in f.difficulties:
		f.meta.grant_unlock(d.requires_unlock)
	NodeTrial.enter(f, spec)
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _bell(f: GameFlow) -> BellModule:
	return BellModule.of(f.run)


static func _total(f: GameFlow) -> int:
	return f.run.travel.clock.total


## 搜索 / 歇完，把开着的都收掉，站在地图上
static func _clear(f: GameFlow) -> void:
	f.run.close_sessions()
	f.run.events.pending = {}
	f.run.pending_loot = null


static func _walk(f: GameFlow, to: int) -> int:
	var was := _total(f)
	_clear(f)
	f.run.step_to(to)
	return _total(f) - was


## 商店点上配一则花时间的事件（现在的店里没有花时间的事）
static func _shop_event(f: GameFlow) -> void:
	var node := f.run.current_node()
	f.run.close_sessions()
	var def: EventDef = f.event_defs[&"event_supply_bundle"]
	f.run.events.set_pending(node, def, &"shop")


static func run_split(t: TestCase) -> void:
	t.begin("BELL-01 · 各还一半，单数第一步多还 1")
	t.eq(BellModule.split(1), [1] as Array[int], "1")
	t.eq(BellModule.split(2), [1, 1] as Array[int], "2")
	t.eq(BellModule.split(3), [2, 1] as Array[int], "3")


static func run_reputation(t: TestCase) -> void:
	t.begin("BELL-01 · 魔法师协会 75 声望才有")
	var f := _open({"kind": "search"}, 74)
	t.check(_bell(f) == null and not f.run.to_dict()["modules"].has("bell"), "74：没装，存档里也没有")
	t.check(not f.choose_event(0, true) and _total(f) == 1, "欠不了，也没花时间")
	_done(f)
	f = _open({"kind": "search"})
	t.check(_bell(f) != null and _bell(f).offered(f.run.current_node()), "75：每趟自带")
	_done(f)


static func run_three_places(t: TestCase) -> void:
	for row in [["search", 0, 1], ["rest", 1, 2], ["shop", 0, 1]]:
		t.begin("BELL-01 · %s 欠一次，头两步还清，总时间一样" % row[0])
		var totals: Array[int] = []
		for owe: bool in [false, true]:
			var f := _open({"kind": row[0], "vitality": 1})
			if row[0] == "shop":
				_shop_event(f)
			var was := _total(f)
			var waits := [0]
			var ticks := [0]
			f.run.events.waited.connect(func(_n: MapNode, _a: int) -> void: waits[0] += 1)
			f.run.stepped.connect(func(_id: int, _r: StringName) -> void: ticks[0] += 1)
			var n := f.run.events.option_time(row[1])
			t.eq(n, row[2], "这一项花的时间")
			t.check(f.choose_event(row[1], owe), "选了")
			t.eq(_total(f) - was, 0 if owe else n, "欠着：钟不走")
			t.eq(waits[0], 0 if owe else 1, "欠着：猎手和时效也没有这一回合")
			if owe:
				t.check(not _bell(f).offered(f.run.current_node()) and f.run.events.owe_refusal(row[1]) != "", "欠着时不能再欠")
			var parts := BellModule.split(n)
			t.eq(_walk(f, HOME), 1 + (parts[0] if owe else 0), "第一步")
			t.eq(waits[0], 1, "那一回合补上，不多不少")
			t.eq(_walk(f, HERE), 1 + (parts[1] if owe and parts.size() > 1 else 0), "第二步")
			t.eq(_walk(f, HOME), 1, "第三步照常")
			t.eq(waits[0], 1, "不再补")
			t.eq(ticks[0], 4, "时效走的步数一样")
			totals.append(_total(f))
			_done(f)
		t.eq(totals[0], totals[1], "总时间一样")


static func run_erosion(t: TestCase) -> void:
	t.begin("BELL-01 · 侵蚀等到还的时候才动，走完一样深")
	var rows := []
	for owe: bool in [false, true]:
		var f := _open({"kind": "rest", "vitality": 1, "difficulty": "ascension_10"})
		var field := f.run.travel.erosion
		t.check(field != null, "这一档有侵蚀")
		var at := field.actions_left()
		f.choose_event(1, owe)
		t.eq(at - field.actions_left(), 0 if owe else 2, "歇完离下一次推进少了几步")
		_walk(f, HOME)
		_walk(f, HERE)
		rows.append([field.eroded_bands, field.next_at_action, _total(f), CountdownModule.of(f.run).left()])
		_done(f)
	t.eq(rows[0], rows[1], "层数、下次推进、钟、倒计时都一样")


static func run_no_time(t: TestCase) -> void:
	t.begin("BELL-01 · 剩的时间不够还就欠不了")
	var f := _open({"kind": "rest", "vitality": 1})
	var cd := CountdownModule.of(f.run)
	f.run.travel.clock.spend(cd.left() - 2)
	t.eq(f.run.events.owe_refusal(1), UiText.t("bell.no_time"), "剩 2 欠 2：不行")
	t.check(not f.choose_event(1, true) and f.run.events.pending_event() != null and not _bell(f).used, "没选成，什么都没用掉")
	t.eq(f.run.events.owe_refusal(0), "", "剩 2 欠 1：行")
	t.eq(f.run.events.owe_refusal(f.event_defs[&"rest_default"].options.size() - 1), UiText.t("bell.no"), "不花时间的没得欠")
	_done(f)


static func run_settle(t: TestCase) -> void:
	for how in ["extract", "fail", "teleport", "expel"]:
		t.begin("BELL-01 · 当场结清：%s" % how)
		var f := _open({"kind": "rest", "vitality": 1, "hunters": how == "expel", "difficulty": "ascension_10"})
		if how == "expel":     # 猎手先撞上来了：那一场了结，接着进点
			_clear(f)
			t.check(f.run.resume_arrival(), "接着进点")
		t.check(f.choose_event(1, true), "欠下 2")
		_clear(f)
		var was := _total(f)
		match how:
			"extract":
				f.run.force_extract()
			"fail":
				f.run.fail(&"vitality_depleted")
			"teleport":
				t.check(f.run.relocate(MoveIntent.teleport(HERE, HOME, 1)), "传送")
				was += 1
			"expel":
				f.run.hunters.expel_player()
				t.eq(f.run.travel.current_id, HOME, "赶回去了")
		t.eq(_total(f) - was, 2, "欠的 2 点一次还清")
		t.eq(_bell(f).owed(), 0, "不欠了")
		_done(f)


static func run_reload(t: TestCase) -> void:
	t.begin("BELL-01 · 读档后欠的还在，用过的不能再用")
	var f := _open({"kind": "rest", "vitality": 1})
	f.choose_event(1, true)
	_walk(f, HOME)
	f.save()
	t.check(f.continue_run(), "读得回来")
	var bell := _bell(f)
	t.check(bell.used and bell.parts == ([1] as Array[int]) and not bell.turn_due, "还欠 1，回合补过了")
	t.eq(_walk(f, HERE), 2, "接着还")
	_done(f)


static func run_preview(t: TestCase) -> void:
	t.begin("BELL-01 · 走之前看到的倒计时和真走的一样")
	var f := _open({"kind": "rest", "vitality": 1, "difficulty": "ascension_10"})
	f.choose_event(1, true)
	_clear(f)
	var cd := CountdownModule.of(f.run)
	for to: int in [HOME, HERE, HOME]:
		var p := ActionPreview.of(f.run, [to] as Array[int])
		var left := cd.left()
		_walk(f, to)
		t.eq(left - cd.left(), int(p[ActionPreview.COUNTDOWN]), "去 %d" % to)
	_done(f)


static func run_unused(t: TestCase) -> void:
	t.begin("BELL-01 · 有校钟没用：和没有校钟的一局一样")
	var saves := []
	for rep: int in [74, 75]:
		var f := _open({"kind": "search", "difficulty": "ascension_10", "hunters": true, "seed": 7}, rep)
		f.choose_event(0)
		_walk(f, HOME)
		_walk(f, HERE)
		var d := f.run.to_dict()
		(d["modules"] as Dictionary).erase("bell")
		saves.append(JSON.stringify(d).replace(String(f.run.run_id), "run"))
		_done(f)
	t.check(saves[0] == saves[1], "存档逐字相同")
