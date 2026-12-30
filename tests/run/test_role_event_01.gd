## ROLE-EVENT-01 角色专属事件（docs/plans/2026-12-26-role-events.md）：什么时候出现、保底、留给下一趟；占星师「空着的山头」每个选项；
## 三块盘各读各的线，进战斗、进【星轨】页、进存档；走完收回
extends RefCounted

const PREFIX := "user://role_event_01"
const Link := preload("res://tests/run/test_link_01.gd")
const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const HILL := &"event_astro_hill"
const BACK := &"event_astro_hill_back"
const PLATES: Array[StringName] = [&"bag_star_ruler", &"bag_star_cross", &"bag_star_fork"]
const OF := {"A": &"whetstone", "B": &"bandage", "C": &"steam_vent", "D": &"knife"}


#region 什么时候出现
## 在这一局里装作走到一则普通事件：返回弹的是不是专属的
static func _meet(r: RunState, id: int, plain: String) -> bool:
	var n := MapNode.new()
	n.id = id
	n.type = &"event"
	n.content = {"event": plain}
	RoleEvents.opening(r, n, &"event")
	var first := String(n.content["event"])
	RoleEvents.opening(r, n, &"event")
	return first == String(n.content["event"]) and RoleRun.of(r).own_events(false).has(StringName(first))


static func run_when(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01 · 第一则约七成，第二则必出，一趟一则；上一趟落空第一则必出；别的角色没有；不是普通事件的不顶、不算")
	var c := Link._content()
	var f := Link._flow(t, c, 5, true, &"astrologer")
	var r := f.run
	var flag := RoleEvents.flag(&"astrologer")
	var plain := String((r.node_rules.events_by_type["event"] as Dictionary).keys()[0])
	var hits := 0
	var seed_ := r.run_seed
	for i in 400:
		r.run_seed = i
		r.map.layout_meta.erase(RoleEvents.KEY)
		t.check(not _meet(r, 900, "event_donkey_home"), "连环事件不顶")
		var first := _meet(r, 901, plain)
		hits += int(first)
		t.eq(_meet(r, 902, plain), not first, "第二则：第一则没出就必出，出过就不再出")
		t.check(not _meet(r, 903, plain), "一趟一则")
	t.check(absf(hits / 400.0 - RoleEvents.FIRST) < 0.07, "第一则 %d / 400" % hits)
	r.run_seed = seed_
	for due: int in [RoleEvents.DUE, RoleEvents.PROMISED]:
		r.meta.set_flag(flag, due)
		for i in 20:
			r.run_seed = i
			r.map.layout_meta.erase(RoleEvents.KEY)
			var n := MapNode.new()
			n.id = 901
			n.type = &"random"
			n.content = {"event": plain}
			RoleEvents.opening(r, n, &"event")
			t.eq(StringName(n.content["event"]), BACK if due == RoleEvents.PROMISED else HILL, "欠着的第一则就来，随机点揭成事件也算")
	r.run_seed = seed_
	r.character_id = &"gardener"
	r.map.layout_meta.erase(RoleEvents.KEY)
	RoleEvents.opening(r, MapNode.new(), &"event")
	t.check(not RoleEvents.active(r) and not r.map.layout_meta.has(RoleEvents.KEY), "还没有专属事件的角色没有")
	r.character_id = &"astrologer"

	t.begin("ROLE-EVENT-01 · 留给下一趟：没碰到记一笔，碰到了清掉，约好的一直等到兑现")
	for row: Array in [[{}, 0, 1], [{}, 1, 1], [{}, 2, 2], [{"met": true}, 1, 0], [{"met": true}, 2, 0], [{"met": true, "promise": true}, 0, 2]]:
		r.map.layout_meta[RoleEvents.KEY] = row[0]
		r.meta.set_flag(flag, row[1])
		RoleEvents.ending(r)
		t.eq(r.meta.flag(flag), row[2], "%s，原来 %d" % [row[0], row[1]])
	Support.cleanup(Link.PREFIX)


static func run_walk(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01 · 真走上去就是它；换到第二张图不再来，改星还多一次")
	var c := Link._content()
	var f := Link._linked(t, c, [], func(g: GameFlow) -> void:
		var r0 := g.run
		r0.meta.set_flag(RoleEvents.flag(&"astrologer"), RoleEvents.DUE)
		var n: MapNode = r0.map.get_node(r0.map.neighbors(r0.travel.current_id)[0]) if r0.map.has_method("neighbors") else r0.map.get_node(r0.map.edges_of(r0.travel.current_id)[0].other(r0.travel.current_id))
		n.type = &"event"
		n.content = {"event": String((r0.node_rules.events_by_type["event"] as Dictionary).keys()[0])}
		r0.events.handle(n)
		t.eq(r0.events.pending_event().id, HILL, "弹的是空着的山头")
		var stars := AstrologerChart.stars(r0)
		t.check(r0.events.choose(1), "照背面写的改一改")
		t.eq(AstrologerChart.stars(r0), stars + 2, "本图多两次"), &"astrologer")
	var r := f.run
	t.eq([AstrologerChart.stars(r), bool(r.map.layout_meta[RoleEvents.KEY]["met"])], [3, true], "第二张图多一次，这一趟已经来过")
	Support.cleanup(Link.PREFIX)
#endregion


#region 选项
static func _at(f: GameFlow, eid: StringName, seed_ := 1) -> RunState:
	NodeTrial.leave(f)
	NodeTrial.enter(f, {"id": String(eid), "character": "astrologer", "items": "knife", "seed": seed_})
	return f.run


static func run_options(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01 · 每个选项：中英文齐；拿到的盘写在选项上、落在地上、不能卖；经验；约下一趟")
	var f := NodeTrial.new_flow(PREFIX)
	f.hunter_defs = {}
	for eid: StringName in [HILL, BACK]:
		var run := _at(f, eid)
		var def := run.events.pending_event()
		t.eq([def.id, def.titles.has("en"), def.texts.has("en"), def.options.size()], [eid, true, true, 3 if eid == HILL else 4], "%s" % eid)
		for i in def.options.size():
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	var got := {}
	for s in 60:
		var run := _at(f, HILL, s)
		var id: StringName = EventRewards.frozen(run.events.pending_node(), &"plate:0")[0]
		t.check(Names.of(run.items.get_def(id)) in M4._label(run, 0, ""), "写着是哪一块")
		got[id] = int(got.get(id, 0)) + 1
	t.eq(got.size(), 3, "三种都有：%s" % got)
	t.check(int(got[&"bag_star_ruler"]) > int(got[&"bag_star_fork"]), "三岔盘最少见")
	for i in 3:
		var run := _at(f, BACK)
		t.check(f.choose_event(i), "拿第 %d 块" % i)
		var ground := run.storage.items().filter(func(it: ItemInstance) -> bool: return it.def.id == PLATES[i])
		t.eq(ground.size(), 1, "落在地上")
		var plate: ItemInstance = ground[0]
		t.check(plate.is_issued() and not plate.is_pinned(), "记着是借的，能随便摆")
		t.check(ShopSession.new(MapNode.new(), null, f.items, Wallet.new(0), 0.5).refuse_reason(plate) != "", "不能卖")
		run.storage.remove(plate.uid)
		for it: ItemInstance in run.board.items():
			if not it.is_pinned():
				run.board.remove(it.uid)
		t.check(run.board.try_add(plate, true), "%s 放得进占星师的背包" % PLATES[i])
		t.eq(run.star_core.found_plate(run), plate, "认得第三块盘")
		run._set_phase(RunState.Phase.EXTRACTED, &"extract")
		t.check(not RunResult.settle(run).carried.any(func(it: ItemInstance) -> bool: return it.def.id == PLATES[i]), "走完收回")
	var last := _at(f, HILL)
	var xp := LevelModule.of(last).xp
	t.check(f.choose_event(2), "压回去")
	t.check(LevelModule.of(last).xp > xp and bool(last.map.layout_meta[RoleEvents.KEY]["promise"]), "经验，约了下一趟")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


#region 第三块盘
## 只剩星轨仪，把 [param id] 摆在 (4, 0)
static func _with(t: TestCase, id: StringName) -> RunState:
	var r := Astro._start(t, [])
	for bag: ItemInstance in r.board.bags():
		if not bag.is_pinned():
			r.board.remove(bag.uid)
	var plate := ItemInstance.create(r.items.get_def(id))
	plate.state[ItemInstance.ISSUED_KEY] = "event"
	t.check(r.board.place(plate, Vector2i(4, 0)), "%s 摆上" % id)
	return r


static func _ids(r: RunState) -> Array:
	var out := StarHint.formed(r).map(func(h: Dictionary) -> String: return h["id"])
	out.sort()
	return out


static func run_plates(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01 · 十字盘两条、三岔盘三条，中间一件几条共用；开战、【星轨】页、存档都认；挪走中间那件每条都短")
	var cases := {
		&"bag_star_cross": {"A": [Vector2i(1, 1)], "B": [Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2)]},
		&"bag_star_fork": {"A": [Vector2i(1, 1)], "B": [Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2), Vector2i(0, 0), Vector2i(2, 2)]},
	}
	for id: StringName in cases:
		var r := _with(t, id)
		var tiny := {"A": preload("res://tests/run/test_star_read_01.gd")._tiny(r, "A"), "B": preload("res://tests/run/test_star_read_01.gd")._tiny(r, "B")}
		var middle := 0
		for letter: String in cases[id]:
			for at: Vector2i in cases[id][letter]:
				var uid := Astro._put(t, r, tiny[letter], at + Vector2i(4, 0))
				if letter == "A":
					middle = uid
		var n: int = (cases[id]["B"] as Array).size() >> 1
		var want: Array = []
		want.resize(n)
		want.fill("BAB")
		t.eq(_ids(r), want, "%s 读出 %d 条" % [id, n])
		t.check(StarHint.chart(r)["on"].size() > 0, "【星轨】页写着")
		var fought := func() -> Array: return r.compile_player(true).stars.lines.map(func(l: Dictionary) -> String: return l["id"])
		t.eq((fought.call() as Array).count("BAB") > 0, true, "进了战斗：%s" % [fought.call()])
		r.compile_player(false)
		r.star_core.found.evaluate([{"id": "ABA"}], true)
		var again := preload("res://core/run/star_core_state.gd").new()
		again.restore(JSON.parse_string(JSON.stringify(r.star_core.to_dict())))
		t.eq(again.found.to_dict(), r.star_core.found.to_dict(), "换名记录进存档")
		r.board.remove(middle)
		want.fill("BB")
		t.eq(_ids(r), want, "中间一件拿走，每条都短一截")
		var near := StarHint.near(r)
		t.check(near.any(func(s: Dictionary) -> bool: return s["cell"] == Vector2i(5, 1) and s["id"] == "BAB"), "空心星画在中间那格")
		t.eq((fought.call() as Array).count("BAB"), 0, "战斗里也没了")
		Astro._end(r)
	var ruler := _with(t, &"bag_star_ruler")
	for x in 2:
		Astro._put(t, ruler, OF["B"], Vector2i(4 + x, 0))
	t.eq(_ids(ruler), ["BB"], "拿到的经尺照经尺读")
	t.check(not ruler.star_core.to_dict().has("found"), "没记名就不往存档里写")
	Astro._end(ruler)
#endregion
