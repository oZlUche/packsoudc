## ROLE-EVENT-01-MARCUS 「点名」（docs/collaboration/推进/发布/ROLE-EVENT-01-MARCUS.md）：正式局里走上去就是它，别的角色没有；
## 三面不同，都在那四面里；读档不重抽；选哪面发哪面，只发一面，读档不再发
extends RefCounted

const PREFIX := "user://role_event_marcus"
const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const EVENT := &"event_marcus_roll"
const SHIELDS: Array[StringName] = [&"steel_round_shield", &"kite_shield", &"wax_shield", &"riposte_buckler"]


static func run_walk(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-MARCUS · 正式出征，走到普通事件就是它；别的角色没有")
	var c := Link._content()
	var f := Link._flow(t, c, 5, true, &"marcus")
	var r := f.run
	r.meta.set_flag(RoleEvents.flag(&"marcus"), RoleEvents.DUE)
	var here := r.travel.current_id
	var n: MapNode = r.map.get_node(r.map.edges_of(here)[0].other(here))
	n.type = &"event"
	n.content = {"event": String((r.node_rules.events_by_type["event"] as Dictionary).keys()[0])}
	r.events.handle(n)
	t.eq(r.events.pending_event().id, EVENT, "弹的是点名")
	for ch: CharacterDef in GameFlow.load_characters():
		r.character_id = ch.id
		t.eq(RoleRun.of(r).own_events(false).has(EVENT), ch.id == &"marcus", "%s" % ch.id)
	r.character_id = &"marcus"
	Support.cleanup(Link.PREFIX)


static func _at(f: GameFlow, seed_: int) -> RunState:
	NodeTrial.leave(f)
	NodeTrial.enter(f, {"id": String(EVENT), "character": "marcus", "items": "knife", "seed": seed_})
	return f.run


static func _offer(run: RunState) -> Array:
	return range(3).map(func(i: int) -> StringName: return EventRewards.frozen(run.events.pending_node(), StringName("shield:%d" % i))[0])


static func run_offer(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-MARCUS · 四面盾里出三面，互不重样、机会一样；名字中英文都写在选项上")
	var f := NodeTrial.new_flow(PREFIX)
	f.hunter_defs = {}
	var seen := {}
	for s in 80:
		var run := _at(f, s)
		var ids := _offer(run)
		t.check(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "互不重样：%s" % [ids])
		for i in 3:
			var d := run.items.get_def(ids[i])
			seen[ids[i]] = int(seen.get(ids[i], 0)) + 1
			t.check(SHIELDS.has(ids[i]) and d.has_tag(&"shield") and d.rarity >= 2, "%s" % d.id)
			t.check(Names.of(d) in M4._label(run, i, "") and Names.of(d) in M4._label(run, i, "en"), "两种语言的选项都写着是哪面：%s" % d.id)
	for id in SHIELDS:
		t.check(absi(int(seen.get(id, 0)) - 60) <= 16, "80 次里约 60 次有它：%s %d" % [id, seen.get(id, 0)])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_take(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-MARCUS · 读档不重抽；选哪面哪面落地，只一面；再读档不多发")
	var f := NodeTrial.new_flow(PREFIX)
	f.hunter_defs = {}
	for i in 3:
		var ids := _offer(_at(f, 7))
		t.check(f.continue_run(), "读档")
		t.eq(_offer(f.run), ids, "还是那三面")
		t.check(f.choose_event(i), "拿走第 %d 面" % i)
		t.eq(_shields(f.run), [ids[i]], "只有这一面，落在地上")
		f.save()     # 关掉结果那一屏时也是这样存
		t.check(f.continue_run(), "拿完再读档")
		t.eq(_shields(f.run), [ids[i]], "没有多发")
		t.check(f.run.events.pending_event() == null, "不再问一次")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _shields(run: RunState) -> Array:
	return (run.storage.items() + run.board.items()).filter(func(it: ItemInstance) -> bool: return SHIELDS.has(it.def.id)).map(func(it: ItemInstance) -> StringName: return it.def.id)
