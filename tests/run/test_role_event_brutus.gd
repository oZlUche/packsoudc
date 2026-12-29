## ROLE-EVENT-01-BRUTUS 「没人搬得动」（docs/collaboration/推进/发布/ROLE-EVENT-01-BRUTUS.md）：正式局里走上去就是它，别的角色没有；
## 三件不同、都够重、不超过传说；读档不重抽；选哪件发哪件，只发一件，读档不再发
extends RefCounted

const PREFIX := "user://role_event_brutus"
const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const EVENT := &"event_brutus_heavy"


static func run_walk(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-BRUTUS · 正式出征，走到普通事件就是它；别的角色没有")
	var c := Link._content()
	var f := Link._flow(t, c, 5, true, &"brutus")
	var r := f.run
	r.meta.set_flag(RoleEvents.flag(&"brutus"), RoleEvents.DUE)
	var here := r.travel.current_id
	var n: MapNode = r.map.get_node(r.map.edges_of(here)[0].other(here))
	n.type = &"event"
	n.content = {"event": String((r.node_rules.events_by_type["event"] as Dictionary).keys()[0])}
	r.events.handle(n)
	t.eq(r.events.pending_event().id, EVENT, "弹的是没人搬得动")
	for ch: CharacterDef in GameFlow.load_characters():
		r.character_id = ch.id
		t.eq(RoleRun.of(r).own_events(false).has(EVENT), ch.id == &"brutus", "%s" % ch.id)
	r.character_id = &"brutus"
	Support.cleanup(Link.PREFIX)


static func _at(f: GameFlow, seed_: int) -> RunState:
	NodeTrial.leave(f)
	NodeTrial.enter(f, {"id": String(EVENT), "character": "brutus", "items": "knife", "seed": seed_})
	return f.run


static func _offer(run: RunState) -> Array:
	return range(3).map(func(i: int) -> StringName: return EventRewards.frozen(run.events.pending_node(), StringName("heavy:%d" % i))[0])


static func run_offer(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-BRUTUS · 三件不同、都够重、最高传说；名字中英文都写在选项上；锁着的不出")
	var f := NodeTrial.new_flow(PREFIX)
	f.hunter_defs = {}
	var ranks := {}
	for s in 60:
		var run := _at(f, s)
		var ids := _offer(run)
		t.check(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "互不重样：%s" % [ids])
		for i in 3:
			var d := run.items.get_def(ids[i])
			ranks[d.rarity] = int(ranks.get(d.rarity, 0)) + 1
			t.check(d.has_tag(&"weapon") and ItemWeight.of(d) >= 25 and d.rarity <= 4, "%s" % d.id)
			t.check(Names.of(d) in M4._label(run, i, "") and Names.of(d) in M4._label(run, i, "en"), "两种语言的选项都写着是哪件：%s" % d.id)
	t.eq(ranks.size(), 5, "普通到传说都出得来：%s" % ranks)
	var outcome := (f.event_defs[EVENT] as EventDef).options[0].outcomes[0] as GiveHeavyItem
	var tiers := outcome.candidates(f.items)
	for id: StringName in tiers[4]:
		t.check(FileAccess.file_exists("res://data/authoring/smith_recipes/forge_%s.json" % id), "传说都是铁匠铺打得出的，不是首领身上的：%s" % id)
	f.items.set_locked([&"meteor_maul"])
	t.check(tiers[3].has(&"meteor_maul") and not outcome.candidates(f.items)[3].has(&"meteor_maul"), "没解锁的不出")
	f.items.set_locked([])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_take(t: TestCase) -> void:
	t.begin("ROLE-EVENT-01-BRUTUS · 读档不重抽；选哪件哪件落地，只一件；再读档不多发")
	var f := NodeTrial.new_flow(PREFIX)
	f.hunter_defs = {}
	for i in 3:
		var ids := _offer(_at(f, 7))
		t.check(f.continue_run(), "读档")
		t.eq(_offer(f.run), ids, "还是那三件")
		t.check(f.choose_event(i), "扛走第 %d 件" % i)
		t.eq(_heavy(f.run), [ids[i]], "只有这一件，落在地上")
		f.save()     # 关掉结果那一屏时也是这样存
		t.check(f.continue_run(), "拿完再读档")
		t.eq(_heavy(f.run), [ids[i]], "没有多发")
		t.check(f.run.events.pending_event() == null, "不再问一次")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _heavy(run: RunState) -> Array:
	return (run.storage.items() + run.board.items()).filter(func(it: ItemInstance) -> bool: return ItemWeight.of(it.def) >= 25).map(func(it: ItemInstance) -> StringName: return it.def.id)
