## CHAIN-01 掉队的驴：三段的每个选项各走一遍，喂过口粮的多 15 金；后一段标出来的点一定走得到，走不到、被侵蚀、用掉了就撤；
## 读档还在同一段；六张主图约两成、一局一回；没掷中一个字不动；附近没地方标时那一项选不了
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const FS := preload("res://tests/run/flow_support.gd")
const IDS: Array[StringName] = [&"event_donkey_rope", &"event_donkey_found", &"event_donkey_home", &"event_donkey_home_fed"]


## 一条直路：出生 1 — 事件 2 — 搜索 3 — 事件 4、5、6 — 撤离 7，头一段在 2
static func _road(eid: StringName = &"event_donkey_rope") -> RunState:
	var c: TestSupport.Content = E._content()
	var s := RunState.start(TestSupport.on_map(c.chapter, "four_events_line"), 5, c.items, c.enemies, c.sets, [&"bag_leather", &"ration"] as Array[StringName])
	s.event_defs = c.events.duplicate()
	s.pick_spawn(1)
	s.map.get_node(2).content["event"] = String(eid)
	return s


static func _at(eid: StringName) -> RunState:
	var s := _road(eid)
	s.step_to(2)
	return s


## 走到标着的点；路上的事件都选最后一项
static func _go(s: RunState) -> int:
	var to := int(s.event_chain.get("node", -1))
	while to >= 0 and s.travel.current_id != to:
		s.step_to(s.travel.current_id + signi(to - s.travel.current_id))
		while s.travel.current_id != to and s.events.pending_event() != null:
			if not s.events.choose(s.events.pending_event().options.size() - 1):
				return -1
		if s.events.current_search != null and s.travel.current_id != to:
			s.events.current_search.leave()
	return to


static func _ground(s: RunState) -> int:
	return s.storage.items().reduce(func(a: int, i: ItemInstance) -> int: return a + maxi(1, i.stack_count()), 0)


static func run_content(t: TestCase) -> void:
	t.begin("CHAIN-01 · 四则都导进来了，中英文齐，没有剩下的占位符")
	for eid in IDS:
		var s := _at(eid)
		var def := s.events.pending_event()
		t.eq(def.id if def != null else &"", eid, "%s 弹得出来" % eid)
		if def == null:
			continue
		t.eq([def.options.size(), def.titles.has("en"), def.texts.has("en")], [3, true, true], "%s 三个选项，中英文" % eid)
		for i in 3:
			for lang in ["", "en"]:
				t.check(not M4._label(s, i, lang).contains("{"), "没有占位符：%s" % M4._label(s, i, lang))
		s.dispose()


static func run_whole(t: TestCase) -> void:
	t.begin("CHAIN-01 · 一路走完：标出来的点都走得到、在三步以内，喂不喂口粮差 10 金，读档还在同一段")
	for fed in [false, true]:
		var s := _at(&"event_donkey_rope")
		var c: TestSupport.Content = E._content()
		t.check(s.events.choose(0), "跟着蹄印走")
		var to := int(s.event_chain.get("node", -1))
		t.check(to >= 3 and to <= 5, "标在三步以内：%d" % to)
		t.eq(EventChain.marks(s), {to: "蹄印"}, "地图上写着蹄印")
		var before := String(s.map.get_node(to).content.get("event", ""))
		t.check(before != "event_donkey_found", "没走到之前，那个点还是原来的")
		s = RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, c.items, c.enemies, c.sets)
		s.event_defs = c.events.duplicate()
		t.eq(EventChain.marks(s), {to: "蹄印"}, "读档：标记还在同一个点")
		_go(s)
		t.eq(s.events.pending_event().id, &"event_donkey_found", "走上去就是第二段")
		t.eq(s.event_chain, {}, "走到了，标记收掉")
		var clock := s.travel.clock.total
		var rations := s.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"ration").size()
		t.check(s.events.choose(2 if fed else 0), "牵上它")
		t.eq(s.travel.clock.total - clock, 0 if fed else 1, "倒计时")
		t.eq(s.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"ration").size(), rations - (1 if fed else 0), "口粮")
		t.eq(EventChain.marks(s).values(), ["货袋上的地址"], "标出第三段")
		_go(s)
		t.eq(s.events.pending_event().id, &"event_donkey_home_fed" if fed else &"event_donkey_home", "第三段")
		var gold := s.wallet.balance
		t.check(s.events.choose(0), "卸货")
		t.eq(s.wallet.balance - gold, 80 if fed else 70, "报酬")
		t.eq([s.event_chain, EventPlacer.used_counts(s.map).get("event_donkey_rope", 0)], [{}, 1], "到此为止，不会再来一回")
		s.dispose()


static func run_other_options(t: TestCase) -> void:
	t.begin("CHAIN-01 · 其余选项：给的东西对得上，链子就断在这里")
	var s := _at(&"event_donkey_rope")
	t.check(s.events.choose(1), "解下缰绳")
	t.eq([s.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id), s.event_chain], [[&"rope_coil"], {}], "麻绳卷，不标后一段")
	s = _at(&"event_donkey_rope")
	t.check(s.events.choose(2), "不管")
	t.eq([_ground(s), s.event_chain], [0, {}], "什么也没有")
	s = _at(&"event_donkey_found")
	t.check(s.events.choose(1), "卸一只货袋")
	t.eq([_ground(s), s.event_chain], [1, {}], "一件，不标后一段")
	for fed in [false, true]:
		var eid := &"event_donkey_home_fed" if fed else &"event_donkey_home"
		var extra := 15 if fed else 0
		s = _at(eid)
		var gold := s.wallet.balance
		t.check(s.events.choose(1), "货袋都拿走")
		t.eq([_ground(s), s.wallet.balance - gold], [2, extra], "两件")
		s = _at(eid)
		gold = s.wallet.balance
		s.vitality.spend(2, &"test")
		var hp := s.vitality.current
		var clock := s.travel.clock.total
		t.check(s.events.choose(2), "坐下来等一等")
		t.eq([s.wallet.balance - gold, s.vitality.current - hp, s.travel.clock.total - clock], [30 + extra, 1, 2], "30 金、体力 1、倒计时 2")


static func run_withdraw(t: TestCase) -> void:
	t.begin("CHAIN-01 · 走不到、被侵蚀盖住、那个点用掉了：标记撤掉，那个点还是原来的；没口粮、没地方标时选不了")
	var s := _at(&"event_donkey_rope")
	s.events.choose(0)
	var to := int(s.event_chain["node"])
	var kept := s.map.get_node(to).content.duplicate(true)
	var edge: MapEdge = null
	for e: MapEdge in s.map.edges:
		if [e.from_id, e.to_id] == [to - 1, to]:
			edge = e
	edge.directed = true
	edge.from_id = to
	edge.to_id = to - 1
	s.map._index_valid = false
	t.eq(EventChain.marks(s), {}, "路只剩回头一个方向：地图上不写了")
	EventChain.sync(s)
	t.eq([s.event_chain, s.map.get_node(to).content], [{}, kept], "撤掉，点没动过")
	s = _at(&"event_donkey_rope")
	s.events.choose(0)
	to = int(s.event_chain["node"])
	s.map.get_node(to).state = MapNode.State.VISITED
	EventChain.sync(s)
	t.eq(s.event_chain, {}, "那个点用掉了")
	s = _at(&"event_donkey_rope")
	s.events.choose(0)
	to = int(s.event_chain["node"])
	var field := ErosionField.new()
	field.setup(s, ErosionMechanic.new())
	s.travel.erosion = field
	EventChain.sync(s)
	t.check(not s.event_chain.is_empty(), "侵蚀还没到：标记还在")
	field.eroded_bands = s.map.get_node(to).erosion_band
	EventChain.sync(s)
	t.eq(s.event_chain, {}, "被侵蚀盖住")
	s = _road(&"event_donkey_found")
	for id in [3, 4, 5, 6]:
		s.map.get_node(id).state = MapNode.State.VISITED
	s.step_to(2)
	t.eq(s.events.option_state(0).get("why", ""), "附近没有走得到的地方", "没地方标：写明原因")
	t.check(not s.events.choose(0), "选不了")
	t.check(s.events.choose(1), "别的照样能选")


static func run_place(t: TestCase) -> void:
	t.begin("CHAIN-01 · 六张主图约两成的局有头一段，只占一则普通事件；没掷中一个字不动；真的开局会放")
	for ch in EventChain.CHAPTERS:
		var c: TestSupport.Content = E._content(String(ch))
		var s := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName])
		var hits := 0
		var fair := true
		for i in 150:
			s.run_seed = 1000 + i
			var was := {}
			for id in s.map.node_ids():
				was[id] = s.map.get_node(id).content.get("event", "")
			var at := EventChain.place(s)
			hits += int(at >= 0)
			for id in s.map.node_ids():
				fair = fair and (s.map.get_node(id).content.get("event", "") == was[id]) != (id == at)
			if at >= 0:
				fair = fair and not EventChain._open_from(s, at, EventChain.WITHIN).is_empty()
				s.map.get_node(at).content["event"] = was[at]
		t.check(hits >= 15 and hits <= 48, "%s：150 局里 %d 局" % [ch, hits])
		t.check(fair, "%s：只动那一个点，后一段标得出来" % ch)
	var c1: TestSupport.Content = E._content()
	var f: GameFlow = FS.flow(c1, "chain_01")
	var found := 0
	for p_seed in range(1, 31):
		var run := f.begin(c1.chapter, null, p_seed)
		found += int(EventPlacer.used_counts(run.map).get("event_donkey_rope", 0))
	t.check(found >= 1 and found <= 14, "三十次真开局放了 %d 处" % found)
	FS.cleanup("chain_01")
