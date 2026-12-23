## 456（作者 2026-12-05）：矿脉 / 林地 / 遗骸 / 符文堆合成一种「资源点」—— 进去以后选这一次搜哪一种，搜完可以换一种再搜
extends RefCounted

const KIND_TAGS := {"mine": ["mineral", "bullion"], "grove": ["plant", "beast_part"], "remains": ["crafted"], "runes": ["crystal", "magic"]}


static func _start(p_seed: int) -> RunState:
	var c := TestSupport.load_content("free_mode", PackedStringArray(["events"]))
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets)
	s.event_defs = c.events.duplicate()
	return s


static func _resource(s: RunState, want_runes: bool = false) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if ResourceNodes.is_resource(n) and (not want_runes or ResourceNodes.kinds_of(n).has("runes")):
			return n
	return null


static func run_unify(t: TestCase) -> void:
	t.begin("456 · 开局：每个资源点能搜这张图上的常见种类；符文只在掷中名额的那几处；按固定顺序排")
	var found_runes := false
	for seed_ in range(1, 41 if OS.get_environment("PACKSDC_DEEP") == "1" else 9):
		var s := _start(seed_)
		var common := {}
		for id in s.map.node_ids():
			var k := String(s.map.get_node(id).content.get("search_kind", ""))
			if k != "" and k != "runes":
				common[k] = true
		for id in s.map.node_ids():
			var n := s.map.get_node(id)
			if not ResourceNodes.is_resource(n):
				continue
			var kinds := ResourceNodes.kinds_of(n)
			for k in common:
				t.check(kinds.has(k), "种子 %d 点 %d：能搜 %s（%s）" % [seed_, id, k, kinds])
			var own_runes := String(n.content["search_kind"]) == "runes"
			t.eq(kinds.has("runes"), own_runes, "种子 %d 点 %d：符文只在掷中名额的那处" % [seed_, id])
			found_runes = found_runes or own_runes
			t.eq(kinds, ResourceNodes.ordered(kinds), "按矿脉、林地、遗骸、符文的顺序")
			t.eq(MapNodeStyle.key_of(n), &"search_resource", "图上一个长相")
	t.check(found_runes, "八个种子里至少有一处带符文")
	var plain := MapNode.new()
	plain.type = &"search"
	t.eq(ResourceNodes.kinds_of(plain), [], "普通搜索点不是资源点")
	var old := MapNode.new()
	old.type = &"search"
	old.content["search_kind"] = "grove"
	t.eq(ResourceNodes.kinds_of(old), ["grove"], "老存档：只给原来那一种")
	t.eq(ResourceNodes.kind_of(old), "grove", "老存档：照原来那一种搜")


static func run_pick_each_search(t: TestCase) -> void:
	t.begin("456 · 倾向开了：事件屏的「搜索」拆成每种一项；选了哪种按哪种搜；搜完回到「再搜」那屏还能换一种")
	var s := _start(3)
	s.set_resource_pick(true)
	var n := _resource(s)
	t.not_null(n, "图上有资源点")
	if n == null:
		return
	n.content["search_curve"] = [0.0]     # 不遭遇，专看种类
	var base := s.events.def_by_id(&"search_default")
	s.events.set_pending(n, base, &"search")
	var def := s.events.pending_event()
	var kinds := ResourceNodes.kinds_of(n)
	t.check(String(def.id).contains(NodeEvents.RESOURCE_SUFFIX), "换成拆过选项的那份（%s）" % def.id)
	t.eq(def.options.size(), base.options.size() - 1 + kinds.size(), "开搜索那一项拆成 %d 项" % kinds.size())
	t.eq((def.options[0] as EventOption).label_for("zh").begins_with("搜" + NodeText.label_of(StringName("search_" + String(kinds[0])))), true, "选项写【搜 + 种类】（%s）" % (def.options[0] as EventOption).label_for("zh"))
	t.check((def.options[0] as EventOption).label_for("zh").contains("倒计时"), "代价那半句留着")
	t.check(base.options.size() == 2 and not String(base.id).contains("@"), "原事件没被改")
	var second := String(kinds[1])
	t.check(s.events.choose(1), "选第二种")
	t.eq(String(n.content.get(ResourceNodes.PICK, "")), second, "记下这一次搜哪一种")
	var session := s.events.current_search
	t.not_null(session, "开了搜索会话")
	if session == null:
		return
	t.eq(session.only_tags, KIND_TAGS[second], "按 %s 的标签抽" % second)
	t.eq(session.searches_done, 1, "搜了一次")
	t.check(s.events.pause_search(), "关屏回到「再搜 / 走」")
	var again := s.events.pending_event()
	t.check(again != null and String(again.id).begins_with("search_again" + NodeEvents.RESOURCE_SUFFIX), "再搜那屏也拆了（%s）" % (again.id if again != null else &"-"))
	t.check(s.events.choose(0), "这次选第一种")
	t.eq(String(n.content.get(ResourceNodes.PICK, "")), String(kinds[0]), "换了一种")
	t.eq(s.events.current_search.only_tags, KIND_TAGS[String(kinds[0])], "按新选的那一种抽")
	t.eq(s.events.current_search.searches_done, 2, "第二次")


static func run_random_when_locked(t: TestCase) -> void:
	t.begin("456 · 倾向没开：不拆选项，每搜一次随机一种（能搜的里面），同一个点同一次搜读档重来一样")
	var seen := {}
	for seed_ in range(1, 41 if OS.get_environment("PACKSDC_DEEP") == "1" else 7):
		var s := _start(seed_)
		t.check(not s.resource_pick, "直接开局 = 没开")
		for id in s.map.node_ids():
			var n := s.map.get_node(id)
			if not ResourceNodes.is_resource(n):
				continue
			n.content["search_curve"] = [0.0]
			var base := s.events.def_by_id(&"search_default")
			s.events.set_pending(n, base, &"search")
			t.eq(s.events.pending_event(), base, "种子 %d 点 %d：不拆选项" % [seed_, id])
			t.check(s.events.choose(0), "搜")
			var k := String(n.content.get(ResourceNodes.PICK, ""))
			t.check(ResourceNodes.offers(n, k), "随机到的能搜（%s）" % k)
			t.eq(s.events.current_search.only_tags, KIND_TAGS[k], "按随机到的那一种抽")
			seen[k] = true
			s.events.current_search.leave()
			break
	t.check(seen.size() >= 2, "随机得到不止一种（%s）" % [seen.keys()])


static func run_save_and_misc(t: TestCase) -> void:
	t.begin("456 · 合成的事件按 id 读档还原；种类、选过的跟着图存；《核实矿脉》到能搜矿脉的资源点就算；浮窗列能搜的种类")
	var s := _start(5)
	s.set_resource_pick(true)
	var n := _resource(s)
	if n == null:
		t.check(false, "图上有资源点")
		return
	s.events.set_pending(n, s.events.def_by_id(&"search_default"), &"search")
	var id := StringName(String(s.events.pending.get("event", "")))
	var c := TestSupport.load_content("free_mode", PackedStringArray(["events"]))
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读得回来")
	if back == null:
		return
	back.event_defs = c.events.duplicate()
	t.check(back.resource_pick and back.events.resource_pick, "能不能选跟着存档")
	var ev := back.events.pending_event()
	t.check(ev != null and ev.id == id, "等着选的那屏还在（%s）" % id)
	t.eq(ResourceNodes.kinds_of(back.map.get_node(n.id)), ResourceNodes.kinds_of(n), "能搜的种类跟着图存")
	t.check(ResourceNodes.offers(n, "mine"), "资源点能搜矿脉")
	var tip := NodeTooltip.text_for(s, s.chapter, n)
	t.check(tip.contains(NodeTooltip.kind_names(n)), "浮窗列出能搜的种类（%s）" % tip)
	t.eq(NodeText.label_of(&"search_resource"), "资源点", "名字")
	t.not_null(MapNodeStyle.icon(&"search_resource"), "先借矿脉的图标")
