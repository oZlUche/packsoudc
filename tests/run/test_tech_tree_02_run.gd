## TECH-TREE-02：定搜、听风、余粮在一局里 —— 用试用台直接站到搜索点 / 休息点上，新旧两种各走一遍
extends RefCounted

const PREFIX := "user://test_tech_tree_02_run"


static func _flow(levels: Dictionary, picks: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	for id in levels:
		f.meta.tech_levels[id] = levels[id]
	f.derive_techs()
	for id in picks:
		f.choose_tech(StringName(id), StringName(picks[id]))
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _labels(f: GameFlow) -> Array:
	return NodeTrial.options_of(f).map(func(o: Dictionary) -> String: return String(o["label"]))


static func _looks(f: GameFlow) -> int:
	return TechModeModule.of(f.run).looks_left


## 站上一个不会遇敌的搜索点
static func _at_search(t: TestCase, f: GameFlow, curve: Array = [0.0], run_seed: int = 1) -> MapNode:
	t.eq(NodeTrial.enter(f, {"kind": "search", "seed": run_seed}), "", "站到搜索点上")
	var node := f.run.current_node()
	node.content["search_curve"] = curve
	return node


## 换种子直到两份的类别 [param same]（只抽两份，不开局）
static func _seed_node(f: GameFlow, node: MapNode, same: bool) -> bool:
	for i in 200:
		node.content_seed = 1000 + i
		node.content.erase(LookTwo.KEY)
		if LookTwo.draw(f.run, node) and LookTwo.same_kind(LookTwo.state_of(node)) == same:
			node.content.erase(LookTwo.KEY)
			return true
	return false


static func run_standard(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 没换选法：不装模块、不多存一键、搜索点上没有多出来的选项，次数照旧加")
	var f := _flow({"thorough_search": 2, "scouting": 1, "endurance": 2}, {})
	_at_search(t, f)
	t.check(TechModeModule.of(f.run) == null, "没装")
	t.check(not (f.run.to_dict()["modules"] as Dictionary).has("tech_modes"), "存档没有这一键")
	t.check(not f.run.vitality.to_dict().has("cover"), "体力也没多一键")
	t.eq(_labels(f).size(), 2, "搜索、离开")
	t.check(f.choose_event(0), "搜")
	t.eq(f.run.events.current_search.max_total(), f.run.events.rules.search.max_searches + 2, "广搜 2 级多搜 2 次")
	t.eq(NodeTrial.enter(f, {"kind": "rest", "vitality": 1}), "", "休息点")
	NodeTrial.play(f)
	t.eq(f.run.vitality.current, mini(f.run.vitality.maximum, 1 + f.run.events.rules.rest_restore), "照旧回体力")
	_done(f)


static func run_look(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 定搜：先看不花时间；读档两份不变；挑一份就搜到那一份；一个点只看一次")
	var f := _flow({"thorough_search": 2}, {"thorough_search": "look"})
	var node := _at_search(t, f)
	t.check(_seed_node(f, node, false), "两份不同类的点")
	f.run.events.set_pending(node, f.run.event_defs[&"search_default"], &"search")
	t.eq(_looks(f), 4, "2 级 4 次")
	t.eq(_labels(f).size(), 3, "搜索、先看两样、离开：%s" % [_labels(f)])
	t.check(String(_labels(f)[1]).contains("4"), "写着剩几次")
	var clock := f.run.travel.clock.total
	t.check(f.choose_event(1), "先看两样")
	t.eq(f.run.travel.clock.total, clock, "不花时间")
	t.eq(_looks(f), 3, "用掉一次")
	var shown := _labels(f)
	t.eq(shown.size(), 3, "两类、离开：%s" % [shown])
	var state := LookTwo.state_of(node).duplicate(true)
	t.check(f.continue_run(), "读档")
	node = f.run.current_node()
	t.eq(_labels(f), shown, "读档：选项一样")
	t.eq(LookTwo.state_of(node)["sets"], state["sets"], "读档：两份内容一样")
	t.eq(_looks(f), 3, "读档：次数一样")
	node.content["search_curve"] = [0.0]
	t.check(f.choose_event(1), "挑第二份")
	t.check(f.run.travel.clock.total > clock, "搜还是要花时间")
	var session := f.run.events.current_search
	t.eq(session.found.map(func(i: StringName) -> String: return String(i)), state["sets"][1], "搜到的就是第二份")
	t.eq(session.haul_box.item_count(), (state["sets"][1] as Array).size(), "都在收获箱里")
	t.eq(session.max_total(), f.run.events.rules.search.max_searches, "不再多搜")
	f.run.events.pause_search()
	t.eq(f.run.events.pending_event().id, &"search_again", "接着是平常的再搜一次，不能再看")
	_done(f)


static func run_look_same(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 定搜：两份同类不扣次数，只剩一项；打听好的点先不看；次数用完没有这一项")
	var f := _flow({"thorough_search": 1}, {"thorough_search": "look"})
	var node := _at_search(t, f)
	var def: EventDef = f.run.event_defs[&"search_default"]
	t.check(_seed_node(f, node, true), "两份同类的点")
	f.run.events.set_pending(node, def, &"search")
	t.check(f.choose_event(1), "先看两样")
	t.eq(_looks(f), 2, "同类：不扣")
	t.eq(_labels(f).size(), 2, "一类、离开：%s" % [_labels(f)])
	node.content.erase(LookTwo.KEY)
	node.content[SearchSession.TIP_KEY] = {"id": "knife", "at": 0, "found": false}
	t.eq(LookTwo.variant(f.run.events, node, def), def, "打听好的还没搜到：先不看")
	node.content.erase(SearchSession.TIP_KEY)
	TechModeModule.of(f.run).looks_left = 0
	t.eq(LookTwo.variant(f.run.events, node, def), def, "用完了")
	_done(f)


## CHK-1225-46：机关沙漏的点会多翻到一只包，两份里是同一只 —— 挑哪份都拿得到，不拿它定类别
static func run_look_shared_bag(t: TestCase) -> void:
	t.begin("定搜 · 两份都有的那只包不改类别：有包没包，两份写的类别一样")
	var f := _flow({"thorough_search": 2}, {"thorough_search": "look"})
	var node := _at_search(t, f)
	var plain := f.run.chapter
	var kinds: Array = []
	var shared := 0
	for chance: float in [0.0, 1.0]:
		f.run.chapter = plain.duplicate()
		f.run.chapter.search_bag_chance = chance
		var row: Array = []
		for i in 60:
			node.content_seed = 1000 + i
			node.content.erase(LookTwo.KEY)
			t.check(LookTwo.draw(f.run, node), "抽得出两份")
			var d := LookTwo.state_of(node)
			row.append(d["kinds"])
			var is_bag := func(id: String) -> bool: return f.run.items.get_def(StringName(id)).is_bag
			if chance > 0.0 and (d["sets"] as Array).all(func(ids: Array) -> bool: return ids.any(is_bag)):
				shared += 1
		kinds.append(row)
	f.run.chapter = plain
	t.eq(shared, 60, "机会拉满：每个点两份都有包")
	t.eq(kinds[1], kinds[0], "类别和没有包时一样")
	t.eq(LookTwo.own_part(["a", "b", "b"], ["b", "c"]), [&"a", &"b"] as Array[StringName], "一件抵一件")
	t.eq(LookTwo.own_part(["b"], ["b", "c"]), [&"b"] as Array[StringName], "没有自己的就照整份算")
	_done(f)


static func run_look_encounter(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 定搜：挑好以后遇敌，打赢了接着搜，拿到的还是挑好的那份")
	var f := _flow({"thorough_search": 1}, {"thorough_search": "look"})
	var node := _at_search(t, f, [1.0, 0.0])
	_seed_node(f, node, false)
	f.run.events.set_pending(node, f.run.event_defs[&"search_default"], &"search")
	f.choose_event(1)
	var want: Array = LookTwo.state_of(node)["sets"][0]
	t.check(f.choose_event(0), "搜第一份")
	var session := f.run.events.current_search
	t.check(not session.encounter.is_empty() and session.found.is_empty(), "遇敌，什么都没翻到")
	f.run.events.pending = {}
	f.run.events._after_battle(node, "search", true)
	t.eq(_labels(f).size(), 2, "只剩挑好的那一类、离开：%s" % [_labels(f)])
	t.check(f.run.events.choose(0), "接着搜")
	t.eq(session.found.map(func(i: StringName) -> String: return String(i)), want, "还是那一份")
	_done(f)


static func run_ration(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 余粮：头一次休息多回一点；歇满了就留着抵下一次扣的，存读还在；第二次没有了")
	var f := _flow({"endurance": 2}, {"endurance": "ration"})
	t.eq(NodeTrial.enter(f, {"kind": "rest", "vitality": 1}), "", "休息点")
	var base := f.run.events.rules.rest_restore
	f.run.vitality.maximum = 1 + base + 3
	NodeTrial.play(f)
	t.eq(f.run.vitality.current, 1 + base + 1, "多回 1")
	t.eq(f.run.vitality.cover, 0, "没留")
	f.run.events._proceed(f.run.current_node(), &"rest")
	t.eq(f.run.vitality.current, mini(f.run.vitality.maximum, 1 + base + 1 + base), "第二次照旧")
	t.eq(NodeTrial.enter(f, {"kind": "rest"}), "", "另一局，满体力")
	var v := f.run.vitality
	f.run.events._proceed(f.run.current_node(), &"rest")
	t.eq(v.cover, 1, "留着")
	t.eq(Vitality.from_dict(JSON.parse_string(JSON.stringify(v.to_dict()))).cover, 1, "存读还在")
	var full := v.current
	v.spend(1, BrutusPayment.REASON)
	t.eq([v.current, v.cover], [full - 1, 1], "自己付的不抵")
	t.eq(v.spend(2, &"battle_lost"), 1, "扣 2 抵 1")
	t.eq([v.current, v.cover], [full - 2, 0], "抵完就没了")
	_done(f)


static func run_listen(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 听风：范围内最近的隐形猎手报方向和远近；看得见的不报；存读还在")
	var f := _flow({"scouting": 1}, {"scouting": "listen"})
	f.meta.grant_unlock(&"ascension_3")
	t.eq(NodeTrial.enter(f, {"kind": "event", "id": "event_clock_vendor", "difficulty": "ascension_3", "hunters": true}), "", "进得去")
	var run := f.run
	var hs := run.hunters
	var m := TechModeModule.of(run)
	t.eq(m.heard_nearest(), {}, "还没有猎手")
	var h := Hunter.new()
	h.uid = 7
	h.def_id = &"hunter_1"
	h.node_id = NodeTrial.EXIT
	hs.defs = {&"hunter_1": hs.defs[&"hunter_1"].duplicate()}
	hs.defs[&"hunter_1"].visibility = HunterDef.Visibility.HIDDEN     # 小地图才三个点：当他走到跟前也看不见
	hs.hunters.assign([h])
	hs.changed.emit()
	t.check(hs.visible_hunters().is_empty(), "看不见")
	t.eq(m.heard_nearest(), {"from": NodeTrial.TARGET, "to": NodeTrial.EXIT, "trend": 0}, "头一次听到：只有方向")
	run.travel.clock.total += 1
	h.node_id = NodeTrial.TARGET
	hs.changed.emit()
	t.eq(int(m.heard_nearest()["trend"]), -1, "近了")
	var back := TechModeModule.new()
	back.restore(JSON.parse_string(JSON.stringify(m.to_dict())))
	t.eq(back.to_dict(), m.to_dict(), "存读一样")
	run.travel.clock.total += 1
	h.node_id = NodeTrial.SPAWN
	hs.changed.emit()
	t.eq(int(m.heard_nearest()["trend"]), 1, "远了")
	m.modes["listen"] = 0
	t.eq(m.heard_nearest(), {}, "范围外")
	m.modes["listen"] = 5
	hs.defs[&"hunter_1"].visibility = HunterDef.Visibility.VISIBLE
	t.eq(m.heard_nearest(), {}, "看得见的不报")
	_done(f)
