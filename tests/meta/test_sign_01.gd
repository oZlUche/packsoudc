extends RefCounted
## SIGN-01 立一块牌子：七种木片各立一次、下次各用一次，用过的褪色；第三块换掉一块；换角色看得见、营地里每对说一次；
## 固定地图、小型区域立不了；没立过时各图逐种子不变。

const FS := preload("res://tests/run/flow_support.gd")
const PREFIX := "sign01"
const CH := &"free_mode"
const MAINS: Array[StringName] = [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood", &"stranded_hulk"]


static func _flow() -> GameFlow:
	var f := FS.flow(TestSupport.load_content("free_mode", ["events", "loadouts", "characters"]), PREFIX)
	f.chapters = GameFlow.load_chapters()
	for c in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(c.id)))
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	return f


static func _begin(f: GameFlow, chapter: StringName = CH, s: int = 7, who: StringName = &"") -> RunState:
	f.meta.board = null
	var c := f.chapter_of(chapter)     # 和出征页一样：规模、出生点先挑好
	var scale: StringName = c.map_source.scale_options()[0]["id"]
	var run := f.begin(c, null, s, [] as Array[int], null, [], null, scale, 0, c.map_source.resolve(s, scale).entry_ids[0])
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	if who != &"":
		run.character_id = who
	return run


static func _end(f: GameFlow) -> void:
	f.run._set_phase(RunState.Phase.DEFEATED, &"abandoned")
	f._settle_run()


static func _row(tiles: Array, who: String = "marcus", depth: int = 40) -> Dictionary:
	return {"tiles": tiles, "depth": depth, "char": who, "day": "2026-12-24", "used": [], "reply": ""}


## 站到一个清掉的普通点上，手里有木料
static func _clear_spot(run: RunState, wood: bool = true) -> MapNode:
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not run.map.entry_ids.has(id) and RoadSigns.at(run, id).is_empty() and n.layout.size() >= 0:
			node = n
			break
	node.state = MapNode.State.VISITED
	run.travel.current_id = node.id
	if wood:
		run.storage.admit(ItemInstance.create(run.items.get_def(&"hardwood_plank")))
	return node


## 到牌子跟前：只走到，不进点里的事
static func _reach(run: RunState, i: int = 0) -> Dictionary:
	var row: Dictionary = RoadSigns.standing(run)[i]
	run.travel.current_id = int(row["node"])
	RoadSigns.arrive(run, int(row["node"]))
	return row


static func run_unchanged(t: TestCase) -> void:
	t.begin("SIGN-01 · 没立过：七张主图逐字不变；立着一块：只多牌子和「小心」照见的，点原来的内容不动，走得到")
	for at in MAINS:
		var f := _flow()
		var plain := _begin(f, at)
		var before := JSON.stringify(plain.map.to_dict())
		t.check(not before.contains(RoadSigns.KEY) and not f.meta.to_dict().has("signs") and not f.meta.to_dict().has("sign_talks"), "%s：一个字也不多" % at)
		RoadSigns.place(plain, f.meta)
		t.eq(JSON.stringify(plain.map.to_dict()), before, "%s：什么也不做" % at)
		f.meta.signs[String(at)] = [_row([["onward", 0], ["food", 2]], "marcus", 40), _row([["care", 0]], "marcus", 80)]
		var run := _begin(f, at)
		var up := RoadSigns.standing(run)
		t.eq(up.size(), 2, "%s：两块都站着" % at)
		if up.size() != 2:
			continue
		var depths := EnemyPlacer.depths_of(run.map)
		var from: Array[int] = [run.travel.current_id]
		var reach := MapGenerator.reachable_from(run.map, from)
		t.check(up[0]["node"] != up[1]["node"], "不在同一个点")
		for u: Dictionary in up:
			t.check(reach.has(u["node"]) and absf(float(depths[u["node"]]) - float(u["depth"]) / 100.0) < 0.25, "%s：差不多深（%.2f / %d）" % [at, depths[u["node"]], u["depth"]])
		for id: int in up[1]["shows"]:
			run.map.get_node(id).content.erase(NodeEvents.PEEKED)
		run.map.layout_meta.erase(RoadSigns.KEY)
		t.eq(JSON.stringify(run.map.to_dict()), before, "%s：拿掉牌子，和没立过一样" % at)
	FS.cleanup(PREFIX)


static func run_put(t: TestCase) -> void:
	t.begin("SIGN-01 · 立：清掉的普通点、一份木料、一趟一次；拼不成的不收；木料用掉一份")
	var f := _flow()
	var run := _begin(f)
	t.eq(RoadSigns.why_put(run), RoadSigns.WHY_SPOT, "出生点上立不了")
	var node := _clear_spot(run, false)
	t.eq(RoadSigns.why_put(run), RoadSigns.WHY_WOOD, "没有木料")
	node.state = MapNode.State.UNVISITED
	t.eq(RoadSigns.why_put(run), RoadSigns.WHY_SPOT, "没清掉的点立不了")
	_clear_spot(run)
	run.storage.admit(ItemInstance.create(run.items.get_def(&"hardwood_plank")))
	t.eq(RoadSigns.why_put(run), "", "能立")
	var planks := func() -> int:
		var n := 0
		for i in run.storage.items():
			n += i.stack_count() if i.def.id == &"hardwood_plank" else 0
		return n
	var had: int = planks.call()
	for bad: Array in [[], [["care", 5]], [["onward", 4]], [["care", 0], ["care", 1]], [["rest", 0], ["food", 2]], [["what", 0]]]:
		t.eq(RoadSigns.put(run, bad, "2026-12-24"), RoadSigns.WHY_EMPTY, "%s 不收" % [bad])
	t.eq(planks.call(), had, "没立成不花木料")
	t.eq(RoadSigns.put(run, [["food", 3], ["rest", 0]], "2026-12-24"), "", "立好了")
	t.eq(planks.call(), had - 1, "花一份木料")
	t.eq(RoadSigns.mine(run), node.id, "立在脚下")
	t.eq(RoadSigns.why_put(run), RoadSigns.WHY_DONE, "一趟一次")
	t.eq(f.meta.signs, {}, "局外还没有")
	_end(f)
	var rows: Array = f.meta.signs[String(CH)]
	t.eq(rows.size(), 1, "输了也留下")
	t.eq(rows[0]["tiles"], [["rest", 0], ["food", 3]], "从左到右")
	t.eq(rows[0]["used"], [], "这一趟自己用不上")
	FS.cleanup(PREFIX)


static func run_each(t: TestCase) -> void:
	t.begin("SIGN-01 · 七种木片：立一次，下次用一次，用过的褪色，再下次还在、没用了")
	for id: String in RoadSigns.TILES:
		var f := _flow()
		var run := _begin(f, CH, 7, &"marcus")
		_clear_spot(run)
		t.eq(RoadSigns.put(run, [[id, 1]], "2026-12-24"), "", "%s 立好" % id)
		_end(f)
		f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items)
		for turn in 2:
			run = _begin(f, CH, 8 + turn, &"brutus")
			t.eq(RoadSigns.standing(run).size(), 1, "%s 第 %d 回还站着" % [id, turn + 1])
			var fresh := turn == 0
			run.vitality.current = 1
			var at: int = RoadSigns.standing(run)[0]["node"]
			# 别处留一件
			var other: int = run.map.neighbors(at)[0]
			run.leave_on_node(other, [ItemInstance.create(run.items.get_def(&"bandage"))])
			var row := _reach(run)
			t.eq(run.vitality.current, 2 if fresh and id == RoadSigns.FOOD else 1, "%s：体力" % id)
			t.eq(RoadSigns.take_say(run).get("i", -1), 0, "弹出来看")
			t.check(RoadSigns.take_say(run).is_empty(), "只弹一次")
			t.eq(RoadSigns.can_gather(run), fresh and id == RoadSigns.REST, "%s：搬东西" % id)
			if RoadSigns.can_gather(run):
				t.eq(RoadSigns.gather(run), 1, "搬来一件")
				t.eq(run.storage.item_count(), 1, "在脚下")
				t.eq(RoadSigns.gather(run), 0, "一次")
			var to: int = run.travel.available_moves()[0]
			var free := fresh and id == RoadSigns.ONWARD
			var clock := run.travel.clock.total
			t.eq(run.travel.cost_of(MapNavigator.resolve_step(run.map, at, to)) == 0, free, "%s：预告的花费" % id)
			run.travel.arrival_gate = Callable()
			run.travel.on_node_event = Callable()
			run.travel.step_to(to)
			t.eq(run.travel.clock.total == clock, free, "%s：头一步" % id)
			t.check(not RoadSigns.free_step(run, MoveIntent.step(at, to, 1)), "只有头一步")
			t.eq(RoadSigns.shop_open(run, 901), fresh and id == RoadSigns.DOUBT, "%s：头一家店" % id)
			t.eq(RoadSigns.shop_open(run, 901), fresh and id == RoadSigns.DOUBT, "同一家再进还写着")
			t.check(not RoadSigns.shop_open(run, 902), "第二家没有")
			t.eq((row["used"] as Array).has(id), not RoadSigns.PLAIN.has(id), "%s：褪色" % id)
			t.eq((row.get("shows", []) as Array).is_empty(), not (fresh and id == RoadSigns.CARE), "%s：照见周围" % id)
			if id == RoadSigns.THANKS:
				t.eq(row["reply"], "brutus", "有人回了")
			_end(f)
			t.eq(f.meta.signs[String(CH)][0]["used"], [] if RoadSigns.PLAIN.has(id) else [id], "%s：局外记着" % id)
			t.eq(f.meta.signs[String(CH)][0]["tiles"], [[id, 1]], "话还在")
	FS.cleanup(PREFIX)


static func run_onward(t: TestCase) -> void:
	t.begin("SIGN-01 · 「往前走」只免一次：画的路两次从牌子出发，第二次照收钟；数星星免掉的步不用掉它；被赶回去不褪色")
	for s in 4:
		for sky: bool in [false, true]:
			var f := _flow()
			var run := _begin(f, CH, s)
			run.travel.arrival_gate = Callable()
			run.travel.on_node_event = Callable()
			var foot := run.travel.current_id
			var to: int = run.travel.available_moves()[0]
			var row := {"i": 0, "node": foot, "tiles": [[RoadSigns.ONWARD, 0]], "used": [], "read": true, "reply": "", "char": "marcus"}
			run.map.layout_meta[RoadSigns.KEY] = {"up": [row]}
			run.wire_free_steps()
			for id: int in [foot, to]:
				run.map.get_node(id).state = MapNode.State.VISITED
			if sky:
				run.buff_defs = RunBuffs.load_all()
				BuffModule.of(run).grant(SkyEvents.COUNTED)
			run.pen.start(foot)
			for i in 6:
				run.pen.add(run.map, to if i % 2 == 0 else foot)
			var told: Array = run.pen.bill(run)["clock"]
			var from := run.travel.clock.total
			var real := []
			for i in 6:
				run.step_to(to if i % 2 == 0 else foot)
				real.append(run.travel.clock.total - from)
				if i == 0:
					t.eq((row["used"] as Array).has(RoadSigns.ONWARD), not sky, "种子 %d 头一步：%s" % [s, "数星星免的，木片还在" if sky else "褪色"])
			t.eq(told, real, "种子 %d：画的和真走一样 %s" % [s, real])
			t.eq(real, [0, 0, 0, 1, 1, 2] if sky else [0, 1, 2, 3, 4, 5], "种子 %d：各免各的" % s)
			_end(f)
	var g := _flow()
	var back := _begin(g, CH, 1)
	var at := back.travel.current_id
	var line := {"i": 0, "node": at, "tiles": [[RoadSigns.ONWARD, 0]], "used": [], "read": true, "reply": "", "char": "marcus"}
	back.map.layout_meta[RoadSigns.KEY] = {"up": [line]}
	back.wire_free_steps()
	back.travel.arrival_gate = func(_i: MoveIntent, _f: bool) -> bool: return true
	back.travel.step_to(back.travel.available_moves()[0])
	t.check(back.travel.is_holding() and line["used"] == [], "拦在半路：还没褪")
	back.travel.cancel_arrival()
	t.check(line["used"] == [] and not line.has(RoadSigns.GOING), "被赶回去：木片还在")
	_end(g)
	FS.cleanup(PREFIX)


static func run_care(t: TestCase) -> void:
	t.begin("SIGN-01 · 「小心」：牌子周围 1 步的「？」写着是什么，揭开和写的一样")
	var f := _flow()
	var hits := 0
	for s in 12:
		f.meta.signs = {"sunken_mine": [_row([["care", 0]], "marcus", 20 + s * 5)]}
		var run := _begin(f, &"sunken_mine", 20 + s)
		var row: Dictionary = RoadSigns.standing(run)[0]
		var near := [int(row["node"])] + Array(run.map.neighbors(int(row["node"])))
		var said := RoadSigns.labels(run)
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			var want: bool = near.has(id) and n.type == &"random"
			t.eq(said.has(id), want, "点 %d" % id)
			if want:
				hits += 1
				var type := run.events.reveal(n)
				t.eq(said[id], NodeText.label_of(type), "写的就是揭开的")
	t.check(hits > 3, "碰到过 %d 个" % hits)
	FS.cleanup(PREFIX)


static func run_swap(t: TestCase) -> void:
	t.begin("SIGN-01 · 每张图两块，第三块换掉挑中的那块；别的图不动；存读一样，坏档丢掉")
	for swap in 2:
		var f := _flow()
		f.meta.signs = {String(CH): [_row([["care", 0]]), _row([["me", 0]])], "sunken_mine": [_row([["food", 0]])]}
		var run := _begin(f)
		_clear_spot(run)
		t.eq(RoadSigns.put(run, [["thanks", 4]], "2026-12-25", swap), "", "立第三块")
		var kept := JSON.stringify(MapGraph.normalize(run.to_dict()["map"]))
		t.check(kept.contains("\"put\""), "跟着这一局存")
		_end(f)
		var rows: Array = f.meta.signs[String(CH)]
		t.eq(rows.map(func(r: Dictionary) -> String: return r["tiles"][0][0]), ["thanks", "me"] if swap == 0 else ["care", "thanks"], "换掉第 %d 块" % swap)
		t.eq(f.meta.signs["sunken_mine"].size(), 1, "别的图不动")
		var text := JSON.stringify(f.meta.to_dict()["signs"])
		var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items)
		t.eq(JSON.stringify(back.to_dict()["signs"]), text, "存读逐字相同")
	t.eq(RoadSigns.from_save({"a": [{"tiles": [["care", 9]]}, 3, {"tiles": []}], "b": 7}), {}, "坏的不收")
	t.eq(RoadSigns.from_save([]), {}, "坏的不收")
	FS.cleanup(PREFIX)


static func run_talk(t: TestCase) -> void:
	t.begin("SIGN-01 · 别的角色看见「我来过」，营地里两个人说一次；自己看自己的不说；55 对都写了，中英文")
	var f := _flow()
	f.meta.signs = {String(CH): [_row([["me", 0]], "marcus")]}
	_begin(f, CH, 7, &"marcus")
	_reach(f.run)
	_end(f)
	t.eq(f.meta.sign_talks, {}, "自己的不算")
	for turn in 2:
		_begin(f, CH, 8, &"andreus")
		var row := _reach(f.run)
		t.check("；".join(RoadSignText.notes(row)).contains("2026-12-24"), "写着哪一天")
		_end(f)
		t.eq(RoadSigns.talk_waiting(f.meta), "andreus+marcus" if turn == 0 else "", "第 %d 回" % (turn + 1))
		t.eq(f.hear_sign_talk().size(), 2 if turn == 0 else 0, "说一次")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items)
	t.eq(back.sign_talks, {"andreus+marcus": true}, "记着说过了")
	var ids := GameFlow.load_characters().map(func(c: CharacterDef) -> String: return String(c.id))
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for a: String in ids:
			t.check(SignLines.REPLIES.has(a) and RoadSignText.who(a) != UiText.t("sign.someone"), "%s 会回话" % a)
			for b: String in ids:
				if a < b:
					var two := RoadSignText.talk(RoadSigns.pair_of(b, a))
					t.check(two.size() == 2 and two.all(func(s: Array) -> bool: return s[0] != "" and s[1] != ""), "%s 和 %s" % [a, b])
	UiText.lang = "zh"
	FS.cleanup(PREFIX)


static func run_where(t: TestCase) -> void:
	t.begin("SIGN-01 · 固定地图、小型区域立不了，也不站以前的；接着走下一张图：第一张图的账记下，整趟还是一次")
	var f := _flow()
	f.meta.signs = {String(CH): [_row([["food", 0]])]}
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider"}), "", "一张固定的小图")
	t.eq(RoadSigns.standing(f.run), [], "没有牌子")
	var here := f.run.current_node()
	here.state = MapNode.State.VISITED
	f.run.storage.admit(ItemInstance.create(f.items.get_def(&"hardwood_plank")))
	t.eq(RoadSigns.why_put(f.run), RoadSigns.WHY_SPOT, "立不了")
	f = _flow()
	f.meta.signs = {String(CH): [_row([["food", 0]])]}
	var run := _begin(f)
	run.vitality.current = 1
	_reach(run)
	_clear_spot(run)
	t.eq(RoadSigns.put(run, [["me", 0]], "2026-12-24"), "", "立一块")
	var leg: Dictionary = JSON.parse_string(JSON.stringify(LinkedTrip.record(run, [] as Array[ItemInstance])))
	t.check(LinkedTrip.ON_MAP.has(RoadSigns.SPENT), "整趟一次")
	RoadSigns.commit(f.meta, CH, leg.get("signs", {}), String(run.character_id))
	var rows: Array = f.meta.signs[String(CH)]
	t.eq(rows.size(), 2, "第一张图的账")
	t.eq(rows[0]["used"], ["food"], "用过的褪色")
	t.eq(rows[1]["tiles"], [["me", 0]], "新立的")
	FS.cleanup(PREFIX)


static func run_side(t: TestCase) -> void:
	t.begin("SIGN-01 · 每张小型区域：立不了，以前立的也不站出来")
	var f := _flow()
	var seen := 0
	for c in f.chapters:
		if not SideAreas.is_side(c):
			continue
		seen += 1
		f.meta.core_clears.append(c.side_area.requires_core)
		f.meta.signs[String(c.id)] = [_row([["food", 0]])]
		var run := f.begin(c, null, 7)
		t.not_null(run, "%s 开得了" % c.id)
		if run != null:
			if run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(run.map.entry_ids[0])
			t.eq(RoadSigns.standing(run), [], "%s：没有牌子" % c.id)
			run.current_node().state = MapNode.State.VISITED
			run.storage.admit(ItemInstance.create(run.items.get_def(&"hardwood_plank")))
			t.eq(RoadSigns.why_put(run), RoadSigns.WHY_SPOT, "%s：立不了" % c.id)
			for id in run.map.node_ids():
				run.travel.current_id = id
				run.map.get_node(id).state = MapNode.State.VISITED
				t.eq(RoadSigns.why_put(run), RoadSigns.WHY_SPOT, "%s 点 %d" % [c.id, id])
	t.eq(seen, 4, "四张都看了")
	FS.cleanup(PREFIX)


static func run_reload(t: TestCase) -> void:
	t.begin("SIGN-01 · 半路读档：看过的不再弹，免的那一步还在，立过了还是立过了；局外只在结束时记一次")
	var f := _flow()
	f.meta.signs = {String(CH): [_row([["onward", 0], ["food", 2]], "andreus")]}
	var run := _begin(f, CH, 7, &"marcus")
	_clear_spot(run)
	t.check(f.plant_sign([["care", 2]]), "立好了，当场存盘")
	run.vitality.current = 1
	_reach(run)
	RoadSigns.take_say(run)
	f.save()
	f._flush()
	t.eq(f.meta.signs[String(CH)][0]["used"], [], "局外还没记")
	var g := FS.flow(TestSupport.load_content("free_mode", ["events", "loadouts", "characters"]), PREFIX, 10000.0, null, true)
	g.chapters = f.chapters
	g.meta = MetaSave.read(f.items, FS.paths(PREFIX)["meta"], f.meta_rules, f.tech_defs)
	g.meta.signs = f.meta.signs.duplicate(true)
	t.check(g.continue_run(), "接着玩")
	var back := g.run
	t.eq(RoadSigns.why_put(back), RoadSigns.WHY_DONE, "立过了")
	t.check(RoadSigns.take_say(back).is_empty(), "不再弹")
	t.eq(back.vitality.current, 2, "体力只回一次")
	var here := back.travel.current_id
	RoadSigns.arrive(back, here)
	t.eq(back.vitality.current, 2, "再到也不回")
	t.eq(back.travel.cost_of(MapNavigator.resolve_step(back.map, here, back.travel.available_moves()[0])), 0, "头一步还是免的")
	_end(g)
	var rows: Array = g.meta.signs[String(CH)]
	t.eq(rows.size(), 2, "两块")
	t.eq(rows[0]["used"], ["food"], "「有吃的」褪了，「往前走」没用过")
	t.eq(rows[1]["tiles"], [["care", 2]], "新的一块")
	FS.cleanup(PREFIX)
